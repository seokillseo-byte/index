#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin"
export MOCK_TOPICS="$TMP/topics"
export MOCK_USERS="$TMP/users"
export MOCK_ACLS="$TMP/acls"
: > "$MOCK_TOPICS"; : > "$MOCK_USERS"; : > "$MOCK_ACLS"

cat > "$TMP/bin/rpk" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
case "$1 $2 $3" in
  "topic describe "*)
    grep -Fxq "$3" "$MOCK_TOPICS"
    ;;
  "topic create "*)
    printf '%s\n' "$3" >> "$MOCK_TOPICS"
    ;;
  "security user list")
    if [[ "${MOCK_USER_LIST_FORMAT:-valid}" == "empty-output" ]]; then
      :
    elif [[ "${MOCK_USER_LIST_FORMAT:-valid}" == "missing-header" ]]; then
      cat "$MOCK_USERS"
    elif [[ "${MOCK_USER_LIST_FORMAT:-valid}" == "wrong-header" ]]; then
      printf 'USERNAME MECHANISM\n'
      cat "$MOCK_USERS"
    elif [[ "${MOCK_USER_LIST_FORMAT:-valid}" == "malformed-row" ]]; then
      printf 'USER MECHANISM\nmalformed-user-record-with-extra-column\n'
    elif [[ "${MOCK_USER_LIST_FORMAT:-valid}" == "duplicate-user" ]]; then
      printf 'USER MECHANISM\nindex-assist-crawler SCRAM-SHA-512\nindex-assist-crawler PLAIN\n'
    else
      printf 'USER MECHANISM\n'
      cat "$MOCK_USERS"
    fi
    ;;
  "security user create")
    username="$4"
    password=""
    mechanism=""
    while (($#)); do
      case "$1" in
        --password) password="$2"; shift 2 ;;
        --mechanism) mechanism="$2"; shift 2 ;;
        *) shift ;;
      esac
    done
    [[ -n "$username" && -n "$password" && "$mechanism" == "SCRAM-SHA-512" ]]
    printf '%s %s\n' "$username" "$mechanism" >> "$MOCK_USERS"
    ;;
  "security acl list")
    principal=''; host_filter=''; resource_type=''; resource=''; operation=''; pattern_type=''
    while (($#)); do
      case "$1" in
        --allow-principal) principal="$2"; shift 2 ;;
        --allow-host) host_filter="$2"; shift 2 ;;
        --topic) resource_type=topic; resource="$2"; shift 2 ;;
        --group) resource_type=group; resource="$2"; shift 2 ;;
        --cluster) resource_type=cluster; resource=kafka-cluster; shift ;;
        --operation) operation="$2"; shift 2 ;;
        --resource-pattern-type) pattern_type="$2"; shift 2 ;;
        *) shift ;;
      esac
    done
    if [[ "$host_filter" != "*" ]]; then
      echo "ACL lookup must require wildcard host matching" >&2
      exit 3
    fi
    if [[ "$resource_type" != cluster && "$pattern_type" != literal ]]; then
      echo "topic/group ACL lookup must require literal resource matching" >&2
      exit 3
    fi
    grep -Fxq "$principal|$operation|$resource_type|$resource|$host_filter" "$MOCK_ACLS" && printf '%s\\n' "$principal" || true
    ;;
  "security acl create")
    principal=''; resource_type=''; resource=''; operation=''
    while (($#)); do
      case "$1" in
        --allow-principal) principal="$2"; shift 2 ;;
        --topic) resource_type=topic; resource="$2"; shift 2 ;;
        --group) resource_type=group; resource="$2"; shift 2 ;;
        --cluster) resource_type=cluster; resource=kafka-cluster; shift ;;
        --operation) operation="$2"; shift 2 ;;
        *) shift ;;
      esac
    done
    printf '%s|%s|%s|%s|*\n' "$principal" "$operation" "$resource_type" "$resource" >> "$MOCK_ACLS"
    ;;
  *)
    echo "unexpected rpk command" >&2
    exit 2
    ;;
esac
MOCK
chmod +x "$TMP/bin/rpk"
export PATH="$TMP/bin:$PATH"
export RPK_BROKERS=redpanda:9092
export RPK_ADMIN_HOSTS=localhost:9644
export REQUIRE_KAFKA_TLS_SASL=true
export RPK_TLS_ENABLED=true
export RPK_ADMIN_TLS_ENABLED=true
export RPK_SASL_MECHANISM=SCRAM-SHA-512
export RPK_USER=index-assist-admin
export RPK_PASS=ephemeral-admin-password
export RPK_ADMIN_TLS_CA="$TMP/ca.crt"
export RPK_TLS_CA="$TMP/ca.crt"
printf 'mock-ca\n' > "$TMP/ca.crt"

for name in outbox crawler provider; do
  printf 'test-scram-password-for-%s-0123456789\n' "$name" > "$TMP/$name.pass"
done
export OUTBOX_PASSWORD_FILE="$TMP/outbox.pass"
export CRAWLER_PASSWORD_FILE="$TMP/crawler.pass"
export PROVIDER_PASSWORD_FILE="$TMP/provider.pass"

bash "$ROOT/infra/redpanda/provision-secure-cluster.sh"
[[ "$(wc -l < "$MOCK_TOPICS")" -eq 2 ]]
[[ "$(wc -l < "$MOCK_USERS")" -eq 3 ]]
[[ "$(wc -l < "$MOCK_ACLS")" -eq 11 ]]

cat > "$TMP/expected-users" <<'EOF'
index-assist-crawler SCRAM-SHA-512
index-assist-outbox SCRAM-SHA-512
index-assist-provider SCRAM-SHA-512
EOF
diff -u <(sort "$MOCK_USERS") "$TMP/expected-users"

cat > "$TMP/expected-acls" <<'EOF'
User:index-assist-crawler|describe|topic|url.ingestion|*
User:index-assist-crawler|read|group|index-assist-crawler-v1|*
User:index-assist-crawler|read|topic|url.ingestion|*
User:index-assist-outbox|describe|topic|provider.jobs|*
User:index-assist-outbox|describe|topic|url.ingestion|*
User:index-assist-outbox|idempotentwrite|cluster|kafka-cluster|*
User:index-assist-outbox|write|topic|provider.jobs|*
User:index-assist-outbox|write|topic|url.ingestion|*
User:index-assist-provider|describe|topic|provider.jobs|*
User:index-assist-provider|read|group|index-assist-provider-v1|*
User:index-assist-provider|read|topic|provider.jobs|*
EOF
diff -u <(sort "$MOCK_ACLS") "$TMP/expected-acls"

# Re-running after a successful/partial provision does not duplicate users, topics or ACLs.
bash "$ROOT/infra/redpanda/provision-secure-cluster.sh"
[[ "$(wc -l < "$MOCK_TOPICS")" -eq 2 ]]
[[ "$(wc -l < "$MOCK_USERS")" -eq 3 ]]
[[ "$(wc -l < "$MOCK_ACLS")" -eq 11 ]]

expect_rejected() {
  description="$1"
  shift
  if "$@" bash "$ROOT/infra/redpanda/provision-secure-cluster.sh" >/dev/null 2>&1; then
    echo "secure provisioning accepted invalid configuration: $description" >&2
    exit 1
  fi
}

expect_rejected 'plaintext Kafka' env RPK_TLS_ENABLED=false
expect_rejected 'Admin API without TLS' env RPK_ADMIN_TLS_ENABLED=false
expect_rejected 'non-SCRAM mechanism' env RPK_SASL_MECHANISM=PLAIN
expect_rejected 'missing bootstrap password' env -u RPK_PASS
expect_rejected 'missing Kafka CA file' env RPK_TLS_CA="$TMP/missing-kafka-ca.crt"
: > "$TMP/empty-kafka-ca.crt"
expect_rejected 'empty Kafka CA file' env RPK_TLS_CA="$TMP/empty-kafka-ca.crt"
expect_rejected 'missing Admin API CA file' env RPK_ADMIN_TLS_CA="$TMP/missing-admin-ca.crt"
: > "$TMP/empty-admin-ca.crt"
expect_rejected 'empty Admin API CA file' env RPK_ADMIN_TLS_CA="$TMP/empty-admin-ca.crt"
printf 'short\n' > "$TMP/short.pass"
awk '$1 != "index-assist-outbox"' "$MOCK_USERS" > "$TMP/users.without.outbox"
mv "$TMP/users.without.outbox" "$MOCK_USERS"
expect_rejected 'short service password' env OUTBOX_PASSWORD_FILE="$TMP/short.pass"
printf 'index-assist-outbox SCRAM-SHA-512\n' >> "$MOCK_USERS"
# Missing and empty service-secret files must be rejected on the new-user path.
awk '$1 != "index-assist-outbox"' "$MOCK_USERS" > "$TMP/users.without.outbox"
mv "$TMP/users.without.outbox" "$MOCK_USERS"
expect_rejected 'missing service password file' env OUTBOX_PASSWORD_FILE="$TMP/missing-service.pass"
printf 'index-assist-outbox SCRAM-SHA-512\n' >> "$MOCK_USERS"
: > "$TMP/empty-service.pass"
awk '$1 != "index-assist-outbox"' "$MOCK_USERS" > "$TMP/users.without.outbox"
mv "$TMP/users.without.outbox" "$MOCK_USERS"
expect_rejected 'empty outbox service password file' env OUTBOX_PASSWORD_FILE="$TMP/empty-service.pass"
printf 'index-assist-outbox SCRAM-SHA-512\n' >> "$MOCK_USERS"
# Exercise the crawler/provider environment-to-secret mappings as well.
for spec in 'crawler:index-assist-crawler:CRAWLER_PASSWORD_FILE' 'provider:index-assist-provider:PROVIDER_PASSWORD_FILE'; do
  IFS=: read -r service principal variable <<< "$spec"
  awk -v target="$principal" '$1 != target' "$MOCK_USERS" > "$TMP/users.without.service"
  mv "$TMP/users.without.service" "$MOCK_USERS"
  expect_rejected "missing $service service password file" env "$variable=$TMP/missing-$service.pass"
  : > "$TMP/empty-$service.pass"
  expect_rejected "empty $service service password file" env "$variable=$TMP/empty-$service.pass"
  printf '%s SCRAM-SHA-512\n' "$principal" >> "$MOCK_USERS"
done

# An existing principal with the wrong mechanism must not be accepted as SCRAM.
awk '$1 == "index-assist-crawler" { $2 = "PLAIN" } { print }' "$MOCK_USERS" > "$TMP/users.with-wrong-mechanism"
mv "$TMP/users.with-wrong-mechanism" "$MOCK_USERS"
expect_rejected 'existing service principal with non-SCRAM mechanism' env
expect_rejected 'empty user-list output' env MOCK_USER_LIST_FORMAT=empty-output
expect_rejected 'missing user-list header' env MOCK_USER_LIST_FORMAT=missing-header
expect_rejected 'unexpected user-list header' env MOCK_USER_LIST_FORMAT=wrong-header
expect_rejected 'malformed user-list row' env MOCK_USER_LIST_FORMAT=malformed-row
expect_rejected 'duplicate user-list principal' env MOCK_USER_LIST_FORMAT=duplicate-user
awk '$1 == "index-assist-crawler" { $2 = "SCRAM-SHA-512" } { print }' "$MOCK_USERS" > "$TMP/users.with-scram-mechanism"
mv "$TMP/users.with-scram-mechanism" "$MOCK_USERS"

chmod 000 "$TMP/ca.crt"
expect_rejected 'unreadable CA file' env
chmod 600 "$TMP/ca.crt"

# A host-restricted ACL must not satisfy a wildcard-host lookup. Keep the
# restricted grant, then verify provisioning adds the separate wildcard grant.
restricted_acl='User:index-assist-provider|read|topic|provider.jobs'
grep -Fxq "$restricted_acl|*" "$MOCK_ACLS"
grep -Fvx "$restricted_acl|*" "$MOCK_ACLS" > "$TMP/acls.without.wildcard"
mv "$TMP/acls.without.wildcard" "$MOCK_ACLS"
printf '%s|192.0.2.10\n' "$restricted_acl" >> "$MOCK_ACLS"
bash "$ROOT/infra/redpanda/provision-secure-cluster.sh"
grep -Fxq "$restricted_acl|192.0.2.10" "$MOCK_ACLS"
grep -Fxq "$restricted_acl|*" "$MOCK_ACLS"
[[ "$(wc -l < "$MOCK_ACLS")" -eq 12 ]]
# Remove only the synthetic restricted fixture; leave the newly provisioned
# wildcard grant and restore the normal 11-entry baseline for later checks.
grep -Fvx "$restricted_acl|192.0.2.10" "$MOCK_ACLS" > "$TMP/acls.without-restricted"
mv "$TMP/acls.without-restricted" "$MOCK_ACLS"
[[ "$(wc -l < "$MOCK_ACLS")" -eq 11 ]]

# Invalid configurations must be rejected before mutating broker resources.
[[ "$(wc -l < "$MOCK_TOPICS")" -eq 2 ]]
[[ "$(wc -l < "$MOCK_USERS")" -eq 3 ]]
[[ "$(wc -l < "$MOCK_ACLS")" -eq 11 ]]
echo 'Secure Redpanda provisioning mock tests passed'
