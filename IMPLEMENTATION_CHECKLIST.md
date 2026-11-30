# Index Assist — Implementation Checklist

## Authentication hardening

- [x] Email verification tokens are single-use and expire after 30 minutes.
- [x] Registration sends verification email and does not issue sessions before verification.
- [x] Login and refresh require verified email.
- [x] Verification and resend endpoints are rate-limited.
- [x] TOTP MFA enrollment and login challenge.
- [x] Single-use MFA recovery codes hashed at rest.
- [x] Password recovery uses single-use 30-minute tokens and revokes existing sessions.
- [x] Server-side session listing and revocation endpoints.
- [x] MFA endpoint rate limits and DTO validation hardening.
- [x] MFA login challenge invalidated after five failed TOTP/recovery attempts.
- [x] MFA enrollment/disable and active challenge issuance serialized transactionally.
- [x] API service tests for MFA lockout and challenge-token hashing.
- [x] Database tests for auth-token replay, recovery-code replay, and tenant RLS.
- [x] Application tests for JWT session binding, tenant-switch rejection, and session ownership.
- [x] CI install/typecheck/build/Jest/worker syntax checks pass on commit `af3fc9c8b9f2375dd945266ac0ce86d1975f2d9b` (run #46101301044).
- [x] CI validation of the docs/status checkpoint passes on commit `ac3bb0968ce1bc097337cdf2f9b22241e3fce057` (run #46101487019).
- [x] CI run #46102488732 passes on `8ee786ce6fec4448db0f5755b602345aeaefb39e`.
- [x] CI run #46102607623 passes on `0c50dc59380dabb99d597af5feabc17b641c8951`, including Node/Jest, worker syntax, Go race/vet and database security regressions.
- [x] CI run #46103232631 passes on `aca15d51d989d782e76f4fa4a9d433dfa2f998ec`.
- [x] CI run #46103336063 passes on `b12727cc29bd4b1800b189ef33423cdc7f9f88bd` after shared Google per-minute worker quota hardening.
- [x] CI run #46103551185 passes on `23808e3dc06c98bcb9c9538c856acb41521b7a55`, including new verified-property URL-scope regression tests.
- [x] CI run #46103822023 passes on `f0b8ac2c8b837553a765e10ac1456ef52c3a7636`, including provider quota-decision unit tests.
- [x] CI run #46107552896 passes on `1a9be1d87fa541866777475f28d0a6c3fe682bb4`: database migration/RLS/auth regressions, crawler Go race/vet, Node typecheck/build/Jest, worker syntax and age-encrypted backup/restore tests.
- [x] CI #276 passed Redis two-client integration, API typecheck/build/Jest, worker tests, crawler Go race/vet and database regression suites.
- [x] CI #277 passed the Redis reconnect/recovery regression test plus Redis two-client integration, API typecheck/build/Jest, worker tests, crawler Go race/vet and database regressions: [workflow](https://github.com/seokillseo-byte/index/actions/runs/46110358016).
- [x] Added Redis integration test with two independent storage clients to verify shared counters and blocked state; CI Node job now provisions Redis service.
- [x] Redis client is a Nest-managed provider and disconnects during application shutdown.
- [x] API readiness checks PostgreSQL and Redis; added controller tests for Redis-unavailable readiness.
- [x] Redis uses `noeviction`; rejected counter writes fail closed rather than evicting active throttle state.
- [x] Redis client retries transient reconnects with bounded backoff; rate-limited requests remain fail-closed until ready.
- [x] Added KafkaJS TLS/SCRAM-SHA-512 config for outbox relay/provider worker and kafka-go TLS/SCRAM-SHA-512 config for crawler.
- [x] Production worker/crawler startup rejects plaintext Kafka configuration; added Node/Go config tests, CA-file mounts and env examples.
- [x] Added Redpanda TLS/SASL example, loopback-only TLS Admin API template, first-start `.bootstrap.yaml` example and Kafka security/ACL rollout runbook.
- [x] Add a Redpanda v26.3.1 TLS/SASL/ACL broker template, loopback-only TLS Admin API and first-start Admin API bootstrap example; reviewed against current Redpanda security docs.
- [x] Add an isolated secure Compose overlay with a new `redpanda_data_secure` volume; it does not mount or modify the legacy EOL broker volume.
- [x] Move `redpanda-init` into the broker network namespace and add repeat-safe topic provisioning for existing topics.
- [x] Add secure one-shot provisioning for three service SCRAM principals and least-privilege topic/group/idempotent-write ACLs; passwords are read from Docker secret files.
- [x] Add mock tests for topic provisioning, TLS/SCRAM fail-closed guards, SCRAM user/ACL repeat-safety and secure Compose merge.
- [x] Explicitly enable `redpanda.enable_sasl: true` in the v26.3.1 broker template; strengthen the secure-config test to assert SASL activation, Kafka ACL authorization, Kafka TLS and loopback Admin API TLS/binding.
- [x] Add fail-fast readability checks for broker certificate/key, Admin bootstrap password, Kafka/Admin CA and service SCRAM password files; add an unreadable-CA regression test and document UID/GID alignment for the non-root Redpanda image.
- [x] CI #340 passed the secure overlay merge test, all Redpanda provisioning mocks, Node typecheck/build/Jest, Go race/vet and database security regressions: [workflow](https://github.com/seokillseo-byte/index/actions/runs/46119413495).
- [x] CI #341 passed the current documentation checkpoint: [workflow](https://github.com/seokillseo-byte/index/actions/runs/46119449767).
- [ ] Provision actual broker/Admin certificates and service password files; run the isolated secure overlay on non-production Redpanda and verify the Admin API/Kafka TLS/SCRAM handshakes.
- [ ] Verify positive/negative ACL operations, wrong-password/untrusted-CA rejection and workload restart/recovery on a live non-production broker.
- [ ] Rehearse the v24.3.7 persistent-volume upgrade on a disposable cold copy with a tested rollback plan; never change the active volume by merely changing the image tag.
- [x] CI #276 passed Redis and Kafka client changes; [workflow](https://github.com/seokillseo-byte/index/actions/runs/46110245705).
- [x] CI #277 passed the follow-up Redis reconnect regression test: [workflow](https://github.com/seokillseo-byte/index/actions/runs/46110358016).
- [x] CI #286 passed on the full documentation checkpoint: [workflow](https://github.com/seokillseo-byte/index/actions/runs/46110473131).
- [x] CI #306 passed multi-recipient age encryption/decryption using two independent identities, invalid/duplicate/empty recipient rejection, Bash safety tests, YAML syntax, Node typecheck/build/Jest, crawler Go race/vet and database regressions: [workflow](https://github.com/seokillseo-byte/index/actions/runs/46111164620).
- [x] Fresh CI for secure Redpanda Compose overlay and mock provisioning scripts passed in CI #340; docs checkpoint passed in CI #341.

## Provider Job Engine

- [x] Tenant-scoped provider job model and idempotency.
- [x] Verified property binding and URL coverage checks, including URL-prefix path-segment boundary validation.
- [x] Google URL Inspection daily/minute quota reservation at API admission.
- [x] Google URL Inspection per-minute attempt reservation shared across worker instances.
- [x] Worker quota-decision unit tests cover daily cap, rolling-minute cap, same-day retry prevention and next-day eligibility.
- [x] Bing live DailyQuota/MonthlyQuota checks.
- [x] Restricted runtime DB role for provider worker.
- [x] Kafka `provider.jobs` consumer and isolated worker.
- [x] Provider result persistence and acceptance/indexing distinction.
- [x] Retry/backoff, dead-letter, lease recovery and batch draining.
- [x] Provider job history, attempt tracking and indexes.
- [x] Runtime RLS claim and provider quota SQL tests.
- [x] CI database migrations and regression tests pass on both validation checkpoints above.

## Capacity and production readiness

- [x] Bounded non-production PostgreSQL queue benchmark harness and runbook.
- [x] Benchmark reports queue-latency percentiles, PostgreSQL counter deltas and connection snapshots; host CPU/disk IO are measured separately at host level.
- [x] CI validates benchmark metric instrumentation and all existing checks on commit `67f8447801b8837550fcdba607f09932be82eb29` (run #46102361891).
- [ ] Execute benchmark on dedicated non-production database/hardware.
- [ ] Record queue latency, jobs/sec, DB CPU/IO, connections and saturation.
- [x] Document controlled sustained queue/backpressure benchmark protocol.
- [ ] Execute sustained queue/backpressure benchmark and record metrics.
- [x] Document non-production worker failure/recovery protocol.
- [ ] Execute worker failure/recovery tests and record evidence.
- [ ] Validate 1,000,000 URLs/day using measured end-to-end capacity.
- [ ] Google/Bing end-to-end test with non-production provider accounts.
- [x] Add guarded PostgreSQL custom-format backup and non-production restore scripts with checksum/archive validation.
- [x] Encrypt backup artifacts with age before final storage; restore decrypts only into a private temporary directory and requires an external identity file.
- [x] Remove partial backup artifacts on failure and prevent interactive password prompts in unattended operations.
- [x] CI validates Bash syntax and runs backup/restore safety tests, including temporary plaintext cleanup, restore guard and checksum tamper rejection (CI #178 passed).
- [x] CI installs age and verifies real ephemeral-key encryption/decryption plus wrong-identity rejection (CI #180 passed); PostgreSQL itself remains mocked.
- [x] Restore rejects age identity files with group/other permissions; regression test and full CI passed on commit `e956c903a2a1d1522e5dc716b2ac03437604160f` (run #46107414623).
- [x] Document post-restore validation and operational limitations.
- [x] Add multi-recipient age encryption support and document independent key custody/off-site replication/retention requirements; CI #306 passed the two-identity crypto round-trip.
- [ ] Configure protected age identity storage/key recovery and off-site encrypted backup replication in a separate account/failure domain.
- [ ] Define approved backup frequency, RPO/RTO, retention and deletion policy; enable object versioning/immutability where supported.
- [ ] Execute non-production restore drill using a copy retrieved from off-site storage and record evidence.
- [x] Perform preliminary static security/configuration review and document findings.
- [x] Implement shared Redis-backed API throttler with atomic counter/blocking and fail-closed 503 behavior; two-client integration and reconnect/recovery regression passed CI #276/#277/#286.
- [ ] Resolve remaining security release findings: live Kafka TLS/auth/ACL, off-host encrypted backup and key custody, database TLS for multi-host, observability alert delivery and independent security review.
- [x] Perform observability/alerting gap assessment and document required signals.
- [ ] Deploy metrics/logging/alerting, define thresholds/owners, and test alert delivery in non-production.
- [ ] Production VPS deployment and HTTPS/DNS validation after release approval.

## Scope boundary

Google URL Inspection is inspection evidence, not an indexing request. Bing submission acceptance is not proof of indexing. No throughput target is considered achieved without measured evidence.


## Secure Redpanda validation checkpoint (2026-11-28)

- [x] CI #351 passed on `651aa595da71c1c70e6ed6bee31ac3ca25b5d6c1`: [workflow](https://github.com/seokillseo-byte/index/actions/runs/46167799041). Database, Node and crawler jobs all succeeded.
- [x] CI validates SASL activation, Kafka TLS/ACL and loopback Admin API TLS configuration, Compose merge/YAML, secret readability guards, shell syntax and secure provisioning mocks.
- [ ] Run a real v26.3.1 Redpanda broker in isolated non-production and verify TLS/SCRAM handshakes and positive/negative ACLs.
- [ ] Verify wrong-password/untrusted-CA rejection and workload restart/recovery on the live non-production broker.
- [ ] Rehearse old-volume migration using a disposable cold copy and a tested rollback plan.


## Redpanda Compose secret-expansion follow-up (2026-11-29)

- [x] Explicitly defer the Admin password command substitution in the one-shot provisioner to the container shell using Compose's escaped dollar syntax.
- [x] Add a mock regression assertion that the secure overlay retains the escaped command substitution.
- [ ] Await CI validation of branch head `98c9527242933868675a1e357e3d04003ba4238d`.
- [ ] Continue with isolated non-production broker TLS/SCRAM/ACL and restart/recovery tests; no live broker is available in this execution context.


## Secure Redpanda Compose topology checks (2026-11-29)

- [x] Added merged-Compose assertions for broker/provisioner image pin, provisioner network namespace, healthy-broker dependency, isolated secure data volume, and no Admin API port publication.
- [ ] CI validation for `11ae3cd1b9c8e2bf222475ee1602fc783061b139` — pending confirmation; the available run/status lookup returned no entries.
- [ ] Live non-production broker TLS/SCRAM, positive/negative ACL, invalid credential/CA and restart/recovery tests remain outstanding.
- [ ] Disposable cold-copy volume upgrade/rollback rehearsal remains outstanding.


## Secure Redpanda provisioner negative-path regression coverage (2026-11-29)

- [x] Add mock rejection cases for plaintext Kafka, disabled Admin API TLS, non-SCRAM mechanism, missing bootstrap Admin password, short service password and unreadable CA.
- [x] Ensure the short-password fixture exercises new-user creation rather than the existing-principal idempotency path.
- [x] Assert rejected configurations do not change mock topic, principal or ACL counts.
- [ ] CI execution/result for latest branch commit — pending confirmation.
- [ ] Live non-production TLS/SCRAM/ACL and restart/recovery validation — outstanding.


## Redpanda CA input validation follow-up (2026-11-29)

- [x] Add mock rejection cases for missing Kafka CA, missing Admin API CA and empty Admin API CA.
- [x] Keep invalid-input checks ahead of topic/user/ACL provisioning and retain the no-mutation assertions.
- [ ] Confirm CI execution on the updated branch head.
- [ ] Run live non-production broker TLS/SCRAM/ACL and restart/recovery validation.


## Empty Kafka CA regression (2026-11-29)

- [x] Add an empty Kafka CA rejection case to complement missing/unreadable Kafka CA and missing/empty Admin API CA cases.
- [x] Preserve final no-mutation assertions for topics, SCRAM users and ACLs after invalid configuration cases.
- [ ] Confirm CI execution on the latest branch commit.
- [ ] Validate real broker TLS/SCRAM/ACL and workload restart/recovery in non-production.


## Service SCRAM secret validation (2026-11-29)

- [x] Add missing service password-file rejection coverage on the new-user path.
- [x] Add empty service password-file rejection coverage on the new-user path.
- [x] Restore the existing-principal fixture after each negative case and retain no-mutation assertions.
- [ ] Confirm CI execution on the latest branch commit.
- [ ] Run live non-production broker TLS/SCRAM/ACL and recovery validation.


## All application SCRAM secret mappings (2026-11-29)

- [x] Verify missing and empty outbox password-file rejection.
- [x] Verify missing and empty crawler password-file rejection.
- [x] Verify missing and empty provider password-file rejection.
- [x] Preserve principal fixtures and final no-mutation assertions.
- [ ] Confirm CI execution on the latest branch commit.
- [ ] Validate real TLS/SCRAM/ACL behavior against a non-production broker.


## Secure Compose secret wiring (2026-11-29)

- [x] Assert outbox/crawler/provider SCRAM secret mounts and target paths.
- [x] Assert service secret declarations resolve to the expected host files.
- [x] Assert Kafka and Admin API CA environment paths match the mounted CA secret.
- [ ] Confirm the updated Compose mock test executes successfully in CI.
- [ ] Validate secret readability and authentication against a real non-production broker.


## Redpanda secret mount and permission coverage (2026-11-29)

- [x] Assert broker CA/certificate/private-key/bootstrap-password mounts and target paths.
- [x] Assert broker private keys and bootstrap password use mode `0400`; public CA/certificates use `0444`.
- [x] Assert all provisioner secret mounts, restrictive modes and host source-file mappings.
- [ ] Confirm the expanded merged-Compose test executes successfully in CI.
- [ ] Verify effective UID/GID and secret readability inside real non-production containers.


## Broker bootstrap and authenticated healthcheck regression coverage (2026-11-29)

- [x] Assert broker startup checks readability of CA, broker/admin certificates and private keys.
- [x] Assert bootstrap password minimum-length and colon guards are present.
- [x] Assert healthcheck uses the Admin SCRAM identity/password secret and Admin API TLS CA.
- [x] Normalize provisioner secret modes when YAML represents octal modes as integers.
- [ ] Confirm merged-Compose test passes in CI.
- [ ] Validate effective container UID/GID, TLS/SCRAM authentication and healthcheck against non-production Redpanda.


## Non-empty Redpanda certificate preflight (2026-11-29)

- [x] Require CA, broker/admin certificates and private keys to be readable and non-empty before broker startup.
- [x] Assert the merged secure Compose startup command includes both readability and non-empty checks.
- [ ] Confirm the updated test in CI and verify with real certificate files in non-production.


## Compose-safe certificate preflight (2026-11-29)

- [x] Use explicit per-file readability and non-empty checks to avoid Compose environment interpolation of a shell loop variable.
- [x] Assert all five certificate-material paths have the startup checks in merged Compose.
- [ ] Confirm CI and non-production runtime behavior.


## Secure Redpanda bootstrap consistency

- [x] Secure Compose first-start bootstrap refuses an Admin username that does not match the configured bootstrap superuser.
- [x] Secure Compose merged-config test asserts bootstrap Admin API authentication, superuser identity and runtime guard.
- [ ] Execute the secure overlay against a disposable non-production Redpanda v26.3.1 broker and verify authenticated bootstrap/healthcheck/provisioning behavior.
\n\n## Secure Redpanda provisioning command coverage\n\n- [x] Provisioning mock verifies SCRAM user creation includes a non-empty password and SCRAM-SHA-512 mechanism.\n- [x] Provisioning mock retains repeat-safe topic/user/ACL coverage and invalid TLS/SASL/secret rejection.\n- [ ] Run the provisioning script against a disposable non-production Redpanda v26.3.1 broker and verify real TLS/SCRAM/ACL behavior.\n

## Secure Redpanda ACL matrix regression coverage (2026-11-29)

- [x] Record the SCRAM mechanism in the provisioning mock and assert all three application principals use SCRAM-SHA-512.
- [x] Compare the complete 11-entry mock ACL set against the documented least-privilege matrix, not only the entry count.
- [x] Preserve repeat-run/idempotency checks after the exact user/ACL assertions.
- [ ] Confirm CI execution on the latest branch checkpoint.
- [ ] Run the real non-production TLS/SCRAM/positive-negative ACL test plan, including denied cross-topic/group access and wrong credential/CA cases.
- [ ] Rehearse restart/recovery and disposable cold-copy volume upgrade/rollback.


## ACL wildcard-host idempotency hardening (2026-11-29)

- [x] Secure provisioner ACL list checks require `--allow-host "*"` for topic, group and cluster grants.
- [x] Mock rejects ACL lookup without wildcard-host filter; existing literal-pattern assertion remains.
- [ ] Confirm CI on the latest code/documentation checkpoint.
- [ ] Validate real ACL host fields and expected allow/deny behavior on disposable Redpanda v26.3.1.


## Literal ACL lookup hardening (2026-11-29)

- [x] Secure provisioner explicitly filters existing topic/group ACL lookups to literal resource patterns rather than the `any` default.
- [x] Mock test rejects topic/group ACL lookup without `--resource-pattern-type literal`.
- [ ] Confirm CI on the latest code and documentation checkpoint.
- [ ] Inspect live ACL export on disposable Redpanda v26.3.1 and verify no unintended prefix/wildcard grants.


## Live Redpanda deny-test matrix preparation (2026-11-29)

- [x] Document explicit denied cross-topic reads/writes and cross-consumer-group access that must be verified with application credentials.
- [x] Document the requirement to reject topic creation/cluster-admin operations for application principals and to inspect the live ACL export for wildcard/superuser grants.
- [ ] Execute these positive/negative checks against disposable non-production Redpanda.

## Current secure Redpanda checkpoint (2026-11-29)

- [x] Exact mock assertion for the three application SCRAM-SHA-512 principals.
- [x] Exact mock assertion for all 11 documented least-privilege ACL tuples.
- [ ] Confirm CI execution/result for the latest checkpoint `c2f530c5b8e5888902add0670d6480b14a68d88e`.
- [ ] Execute the secure overlay on disposable non-production infrastructure and verify real TLS/SCRAM authentication plus positive/negative ACL behavior.
- [ ] Verify service restart/recovery and perform the separate cold-copy data-volume upgrade/rollback rehearsal.


## SCRAM mock fixture correction (2026-11-29)

- [x] Update negative-path user-fixture removal to match the username field after recording the SCRAM mechanism.
- [x] Restore service-principal fixtures with the expected `SCRAM-SHA-512` record format.
- [ ] Confirm CI execution on the corrected latest checkpoint.
- [ ] Run live non-production Redpanda TLS/SCRAM/ACL and recovery validation.


## SCRAM fixture follow-up audit (2026-11-29)

- [x] Ensure the outbox principal is restored with its SCRAM-SHA-512 mechanism after empty-secret negative tests.
- [x] Remove crawler/provider mock users by matching the username field, not the complete two-column record.
- [x] Re-fetch the test source and confirm no stale one-column principal cleanup remains in the reviewed fixture paths.
- [ ] Confirm the updated mock executes successfully in CI on the latest branch head.
- [ ] Run live non-production Redpanda TLS/SCRAM/ACL and recovery validation.


## Latest SCRAM fixture checkpoint (2026-11-29)

- [x] Corrected the final stale outbox/crawler/provider mock fixture operations after recording the SCRAM mechanism.
- [x] Re-fetched the test source and checked the principal removal/restoration patterns.
- [ ] Confirm CI execution for PR head `763c2988a939c55aee691a2147f9d828eb65e327`.
- [ ] Execute live Redpanda v26.3.1 TLS/SCRAM/ACL tests, including expected-deny and invalid-credential/CA cases.
- [ ] Verify effective container UID/GID and secret readability; test broker/workload restart and recovery.
- [ ] Rehearse cold-copy legacy-volume upgrade and rollback on disposable non-production infrastructure.

## 2026-11-29 — Existing Redpanda principal mechanism validation
- Tightened secure provisioning idempotency: an existing application principal is accepted only when `rpk security user list --format text` reports `SCRAM-SHA-512` for that username.
- Provisioning now fails closed when an expected service username already exists with another mechanism; it does not silently treat a PLAIN/other-mechanism identity as compliant.
- Added mock regression coverage for an existing crawler principal with `PLAIN`, restoring the fixture to SCRAM afterward.
- Source changes are committed, but execution on the latest branch head is not confirmed. Live broker user-list output/behavior remains to be verified against the pinned Redpanda release.

## 2026-11-29 — Redpanda user-list output compatibility gate
- Reviewed the upstream `rpk security user list` reference: it documents supported formats but does not specify the exact `--format text` columns consumed by the new existing-principal mechanism check.
- The mock test currently models `USER MECHANISM` with username in column 1 and mechanism in column 2. This proves the script's intended branch behavior only; it does not prove the pinned v26.3.1 CLI emits that schema.
- Keep provisioning fail-closed. Before non-production rollout, capture the actual CLI output from a disposable v26.3.1 broker and confirm the parser. If the output differs, revise parser and regression fixture together, then run CI. Do not treat live idempotency as verified yet.


- [x] Make secure Redpanda user provisioning fail closed when `rpk security user list --format text` has an empty output, an unexpected header or malformed row; add mock rejection coverage for both cases.
- [ ] Capture and verify the actual user-list output from the pinned Redpanda v26.3.1 CLI on a disposable non-production broker before relying on the parser.
- [ ] Confirm CI for the latest source and documentation checkpoint; the available workflow/status wrapper may not expose push-triggered runs.

- [x] Reject empty, header-mismatched and malformed `rpk security user list --format text` output before provisioning; matching mock cases are present in the feature branch.
- [ ] Latest checkpoint `a8aad77643fdb17c72967d1b46a7fb679fbe2ab6`: confirm push-triggered CI; workflow/status lookup returned no entries, so no pass is claimed.

- [x] Reject duplicate principal rows in the Redpanda user-list parser and cover the ambiguous-output case in the mock suite.

- [ ] Confirm CI on latest checkpoint `3486030c98e39aa9e53a16867d6d86f2bc99d9d6`; workflow-run and combined-status lookups returned no entries, so execution is unconfirmed.
- [ ] Verify actual `rpk security user list --format text` output with pinned Redpanda v26.3.1 on disposable non-production broker.

- [x] Distinguish missing and wrong user-list headers in mock coverage; reject duplicate principal rows even when mechanisms conflict.

- [x] Reject a wrong header name separately from a missing header; reject duplicate principal rows with conflicting SCRAM mechanisms.
- [ ] Confirm CI on `e46510e80ceb984bbbde7a67c1a9f00230ba9500`; current workflow/status lookup returned no entries.

- [ ] Confirm a passing CI run for the current branch head; latest workflow/status lookup returned no entries.
- [ ] Capture the actual user-list text output from pinned Redpanda v26.3.1 on disposable non-production infrastructure; reconcile the parser only against that evidence.

- [x] Fix secure Compose mock validator invocation by passing the merged Compose YAML path to Ruby; CI #504 passed all three jobs on `ca792c682122fe293084db49bd17facadce7534f`.
- [ ] Confirm actual Redpanda v26.3.1 CLI text output and run live non-production TLS/SCRAM/ACL tests.


## ACL host-restricted grant regression (2026-11-29)

- [x] Extend the Redpanda ACL mock records with an explicit host field.
- [x] Seed a host-restricted ACL and verify provisioning adds a separate wildcard-host grant instead of accepting the restricted grant as equivalent.
- [ ] Confirm this regression in GitHub Actions on the resulting branch checkpoint.
- [ ] Validate host-filter behavior and full ACL export against a disposable Redpanda v26.3.1 broker.


## ACL host-filter regression checkpoint (2026-11-29)

- [x] Mock ACL records now include host identity; the ACL-list mock matches principal, operation, resource and host filter.
- [x] Mock ACL creation records the wildcard host granted by the provisioner.
- [x] Regression scenario proves a host-restricted grant does not satisfy the wildcard-host lookup and that a separate wildcard grant is added.
- [ ] Confirm CI on latest branch head `7be963dc79bea647f106b7c13226d9a0ac31d113`; available workflow/status lookups returned no entries.
- [ ] Verify actual `rpk security acl list --allow-host "*"` behavior and export on disposable Redpanda v26.3.1.


- [x] Corrected the ACL-list mock's output newline escape so its simulated CLI response uses a real line terminator, consistent with the user-list and ACL-create fixtures.
- [ ] Confirm this test-only correction in GitHub Actions on the resulting branch head.


## Final checkpoint refresh — 2026-11-29

- Latest branch head: `80f24c3bdb1f56e21c0d29245e45b460d76698db`.
- PR #6 remains open/unmerged; GitHub reports `mergeable=false`. Branch compare: 534 ahead, 1 behind `main`.
- Available workflow-run and combined-status queries returned no entries; latest CI is unconfirmed.


## Release and operations gate reconciliation (2026-11-29)

- [x] Verify PR #6 state and compare branch against main: open/unmerged, mergeable=false, 540 ahead and 1 behind; do not rebase/merge automatically.
- [x] Review current CI workflow triggers and job coverage (Node/Redis, Compose and Redpanda mocks, backup/restore mocks, crawler Go race/vet, database migrations and tenant/auth SQL regressions).
- [x] Record the latest explicitly evidenced CI pass: #504 on `ca792c682122fe293084db49bd17facadce7534f`; current HEAD `ab8a183489c6df48da397bebdc2676c2cdc6e6c0` has no workflow runs or combined statuses exposed by the available GitHub lookups, so latest-head CI remains unconfirmed.
- [ ] Obtain and verify a passing CI run for the current branch HEAD.
- [ ] Capture actual `rpk security user list --format text` output from disposable Redpanda v26.3.1; reconcile parser/fixture only against observed output.
- [ ] Execute live broker TLS/SCRAM, ACL allow/deny, wrong-password/untrusted-CA, ACL export and restart/recovery tests.
- [ ] Rehearse v24.3.7 data migration on a cold disposable volume copy and prove rollback; leave the active legacy volume untouched.
- [ ] Configure off-site encrypted backup destination, approved retention, independent age-key custody/retrieval and complete a non-production PostgreSQL restore drill with post-restore tenant/security checks.
- [ ] Run queue benchmark on dedicated non-production hardware and record throughput, latency percentiles, DB/host CPU and IO, connections and saturation.
- [ ] Execute sustained queue/backpressure and worker failure/recovery tests; run Google/Bing E2E with non-production provider accounts.
- [ ] Run deployed multi-instance Redis shared-limit/outage/recovery test.
- [ ] Deploy/choose approved metrics, logs and alerting; define thresholds/owners and test alert delivery.
- [ ] Complete independent security/dependency review and document sign-off.
- [ ] Validate production VPS, HTTPS and DNS only after all prior gates and explicit release approval.
- [ ] Establish 1,000,000 URLs/day only from measured end-to-end capacity; no current evidence supports this claim.


## CI supply-chain hardening (2026-11-29)

- [x] Resolve upstream Git refs for checkout v4, pnpm/action-setup v4, setup-node v4 and setup-go v5 through the GitHub API.
- [x] Verify GitHub reports valid signatures for all four pinned commit/tag targets.
- [x] Pin every CI action invocation (all three checkout jobs plus pnpm/action-setup, setup-node and setup-go) to immutable full commit SHAs.
- [x] Disable persisted checkout credentials because the workflow does not push to the repository.
- [ ] Obtain a passing GitHub Actions run for this workflow change and current branch HEAD.
- [ ] Continue periodic action SHA updates after upstream security review; complete dependency/SBOM scan and independent security sign-off before production.


- [ ] Confirm the pinned-action workflow succeeds across Node, crawler and database jobs on the current branch head.


## 2026-11-29 — Operational checkpoint refresh

- [x] Re-verify PR #6 and branch comparison: open/unmerged, mergeable=false, 552 ahead and 1 behind main.
- [x] Query current HEAD workflow runs and combined status for `aec1741db1eb776adace453df40af672fa14b988`; both returned empty arrays, so CI remains unconfirmed.
- [x] Preserve the latest explicitly evidenced CI pass as #504 on `ca792c682122fe293084db49bd17facadce7534f`; do not mark current HEAD green without a run.
- [ ] Obtain passing CI for current HEAD.
- [ ] Live Redpanda v26.3.1 CLI parser compatibility, TLS/SCRAM, ACL allow/deny, invalid credential/CA and restart/recovery tests.
- [ ] Disposable cold-copy legacy volume upgrade and rollback rehearsal.
- [ ] Off-site encrypted backup replication, approved retention/RPO/RTO, independent age-key retrieval and non-production restore drill.
- [ ] Dedicated queue benchmark, sustained backpressure and worker failure/recovery evidence; Google/Bing non-production E2E.
- [ ] Deployed multi-instance Redis outage/recovery drill; metrics/logging/alert thresholds, owners and alert-delivery test.
- [ ] Independent security/dependency/SBOM review and sign-off.
- [ ] Production VPS/HTTPS/DNS only after all gates and explicit approval; 1,000,000 URLs/day remains unproven until measured end-to-end capacity exists.


## Current operational checkpoint — 2026-11-29

- [x] Re-verify PR #6: OPEN, unmerged, `mergeable=false`; branch diverged 555 ahead / 1 behind main.
- [x] Query workflow runs and combined status for HEAD `bdc7171f0dd308235845a2535f9e9ce55a7f0320`; both returned empty arrays, so latest-head CI is unconfirmed.
- [x] Re-review Redpanda, backup/restore, benchmark and observability operational runbooks.
- [x] Align backup runbook example with multi-recipient `BACKUP_AGE_RECIPIENTS` configuration.
- [x] Clarify that secure Redpanda overlay and CI mocks do not establish live broker or monitoring evidence.
- [ ] Obtain confirmed passing CI on the latest documentation HEAD.
- [ ] Capture and validate real Redpanda v26.3.1 user-list CLI output; then execute TLS/SCRAM, positive/negative ACL, bad-credential/CA and restart/recovery tests.
- [ ] Perform cold-copy volume upgrade/rollback rehearsal without touching the legacy volume.
- [ ] Complete off-site encrypted backup, approved retention, independent key retrieval and non-production PostgreSQL restore drill.
- [ ] Run dedicated queue benchmark, sustained backpressure and worker failure/recovery tests; collect host CPU/IO and connection saturation.
- [ ] Run Google/Bing provider E2E and deployed multi-instance Redis outage/recovery tests.
- [ ] Deploy approved observability, define thresholds/owners, and verify alert delivery.
- [ ] Obtain independent security/dependency/SBOM review and sign-off.
- [ ] Production VPS/HTTPS/DNS only after release gates and explicit approval; 1M URLs/day remains unproven.


## 2026-11-29 — CI #560 and operational release gates

- [x] Confirm push-triggered CI #560 passed on `5af7009d78ef7b7017e1b21fe72d4fa321eec2c0`: https://github.com/seokillseo-byte/index/actions/runs/46257157179.
- [x] Confirm all three CI jobs passed: database migrations and auth/tenant security regressions; crawler Go race/vet; Node typecheck/build/Jest, Redis integration/recovery, backup/restore mocks, Redpanda secure provisioning/Compose mocks and shell syntax checks.
- [x] Correct `docs/deployment/release-process.md` to distinguish current CI evidence from historical checkpoints and to list ordered release gates.
- [ ] Capture actual `rpk security user list --format text` output from pinned Redpanda v26.3.1 and validate the fail-closed parser against that output.
- [ ] Execute live non-production Redpanda TLS/SCRAM, ACL allow/deny, wrong-password/untrusted-CA, ACL export and service restart/recovery tests.
- [ ] Rehearse legacy v24.3.7 data-volume upgrade and rollback only on a verified cold disposable copy.
- [ ] Configure off-site encrypted PostgreSQL backup, approved retention/RPO/RTO, independent age-key custody/retrieval, and complete a non-production restore drill with tenant/security checks.
- [ ] Run the existing queue benchmark on dedicated non-production hardware; record jobs/sec, p50/p95/p99, database/host CPU and IO, connection counts and saturation.
- [ ] Execute sustained backpressure and worker failure/recovery tests; run Google/Bing E2E using non-production provider accounts.
- [ ] Run deployed multi-instance Redis shared-limit outage/recovery test.
- [ ] Configure approved monitoring, thresholds and accountable owners; prove alert delivery.
- [ ] Complete independent security/dependency/SBOM review and document sign-off.
- [ ] Validate production VPS, HTTPS and DNS only after all preceding gates and explicit approval.
- [ ] Prove 1,000,000 URLs/day only through measured end-to-end capacity; this target remains unverified.
- No live infrastructure, credentials, certificates, off-site storage, restore target, provider account or production system was accessed for CI #560.


## 2026-11-29 — Redpanda test maintenance checkpoint

- [x] Replace duplicated nested mode-formatting condition in secure Compose mock with a shared integer/octal and string-mode normalization helper.
- [x] Reuse the same normalization for broker and provisioner secret-mode assertions.
- [ ] Confirm GitHub Actions CI on the resulting branch HEAD; source edits are not treated as executed tests.
- [ ] Keep live Redpanda CLI/TLS/SCRAM/ACL/recovery, backup/restore, capacity, provider E2E, Redis outage and alert-delivery gates open until run against approved non-production infrastructure.

## AI Studio consolidation

- [x] Create a single consolidated development branch: `aistudio-main`.
- [x] Preserve latest provider-engine implementation as the base.
- [x] Add missing platform SaaS/admin/customer/public surface from the dedicated admin branch.
- [x] Add platform-admin database migrations as `0020` and `0021` to avoid migration filename collisions.
- [x] Add AI Studio read-only handoff/integrity instructions.
- [ ] Fresh CI validation of the consolidated branch.
- [ ] Runtime integration validation of the newly consolidated admin/customer/web/proxy surface.
- [ ] Production release gates remain open as documented in `AI_STUDIO_HANDOFF.md`.


## 2026-11-30 — Consolidation compatibility reconciliation

- [x] Reconcile imported platform-admin code with the provider-engine DatabaseService without replacing the provider implementation.
- [x] Add the required withAdminTransaction() RLS/admin transaction boundary to the existing database service.
- [x] Complete missing class-validator imports in apps/api/src/admin/admin.dto.ts.
- [ ] Confirm fresh CI on the current aistudio-main HEAD.
- [ ] Run the consolidated API/web/customer/admin stack in non-production and verify the visual/runtime preview.
- [ ] Keep production release gates unchanged; no deployment or secret changes.


## 2026-11-30 — Preview coherence fixes

- [x] Replace stale admin entry placeholder with the existing platform overview dashboard.
- [x] Replace stale customer entry placeholder with the existing workspace usage/billing summary dashboard.
- [x] Fix public homepage signup CTA to the existing customer registration route.
- [ ] Run the consolidated stack in non-production and verify the visual preview plus authenticated navigation.


## 2026-11-30 — Authentication/UI flow reconciliation

- [x] Align customer registration route with the provider auth contract requiring email verification before session creation.
- [x] Add customer `/verify-email` screen with token verification and resend-verification flow.
- [x] Add same-origin customer proxies for `auth/verify-email` and `auth/resend-verification`.
- [ ] Confirm fresh CI on the latest aistudio-main commit.
- [ ] Run registration → verification → login → workspace flow in non-production preview.


## 2026-11-30 — Admin layout and public CMS listing reconciliation

- [x] Prevent nested AdminShell rendering in advertiser, campaign, creative and ad-slot pages.
- [x] Add an explicit withShell option to AdminActionDataPage for both standalone and embedded use.
- [x] Connect public blog listing to the existing published CMS posts endpoint with an empty state.
- [x] Review customer Projects, Backlinks, Ingestion, Integrations and Billing UI/API route contracts against their controllers/services.
- [x] Review Admin customers, orders, CMS, advertisers, campaigns, creatives, slots, inquiries and audit route contracts against the admin controller.
- [ ] Run typecheck/build/CI on the latest consolidated HEAD.
- [ ] Run the website, customer, admin and API apps in non-production and verify browser navigation and authenticated actions.
- [ ] Obtain a real preview URL from an approved non-production deployment; do not treat repository source or static screenshots as a live preview.


## 2026-11-30 — Container build-context and workspace install audit

- [x] Add root Docker build-context exclusions for runtime env files, secrets, local dependencies and generated artifacts.
- [x] Remove frozen-lockfile install requirement from the three Next.js image builds because the consolidated repository currently has no root pnpm lockfile.
- [x] Review Compose app/API healthcheck paths and external network naming against the infrastructure Compose project name.
- [ ] Generate, review and commit the root `pnpm-lock.yaml`; restore `--frozen-lockfile` in every Dockerfile and CI before release.
- [ ] Run `docker compose config` using both infrastructure and workloads files with non-production env templates.
- [ ] Build API, website, customer and admin images in CI; resolve any compiler or dependency errors found.
- [ ] Run the full stack in non-production and verify healthchecks and browser routes.

- [x] Include `aistudio-main` in the CI workflow's push branch filters.
- [ ] Verify the CI run triggered by a subsequent push to `aistudio-main`; confirm Node, database and crawler jobs individually.


## 2026-11-30 — Lockfile generation workflow

- [x] Add a manual GitHub Actions workflow pinned to pnpm 9.15.4 / Node 22 to generate the workspace lockfile candidate.
- [x] Validate the generated candidate in frozen lockfile-only mode before artifact upload.
- [x] Keep workflow permissions read-only; it does not auto-commit generated dependency changes.
- [ ] Manually dispatch the workflow on `aistudio-main`, inspect and commit the resulting `pnpm-lock.yaml`.
- [ ] Restore `--frozen-lockfile` in all Dockerfiles and CI after the lockfile is committed.
- [ ] Confirm a fresh CI pass and build all application images.

- [x] Harden the lockfile workflow with a 20-minute job timeout, an exact pnpm 9.15.4 runtime assertion, and a non-empty lockfile check before artifact upload.
