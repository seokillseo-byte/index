# Index Assist — Project Status

Updated: 2026-11-30

## Current implementation state

- Product target: multi-tenant backlink URL discovery and indexing-workflow SaaS with Google and Bing provider integrations.
- Capacity target: 32 vCPU / 64 GB RAM / 2 TB NVMe / 1 Gbps; this is a target specification, not a measured throughput result.
- Main baseline: `568e00af228c64249f5da6e4ec22f29e6cbe10be`.
- Active consolidated implementation branch: `aistudio-main` (selectively based on provider-engine HEAD; 63 commits ahead of `feature/provider-job-engine`, 0 behind at the latest comparison).
- The most recent confirmed CI checkpoint (#560 on `5af7009d78ef7b7017e1b21fe72d4fa321eec2c0`) is historical evidence for the provider-engine branch, not validation of the consolidated branch. Combined status and workflow-run lookups for the latest consolidated checkpoint `62565b01241c5084efe0c5c456cd21bdb4350051` returned empty arrays; current consolidated-branch CI is unconfirmed.
- Consolidated scope now includes the public web/CMS, customer workspace, admin dashboard, billing/platform-admin APIs and existing provider-engine functionality. Route/source reconciliation has been performed, but browser/runtime validation remains outstanding.
- Review PR #6 remains open and unmerged on the provider-engine line; do not merge or rebase it automatically into the consolidated branch. `aistudio-main` is the current integration workspace, not a production release branch.
- No local working-tree status is available in this workflow; this status reflects GitHub branch/PR data only.

## Authentication and tenant isolation

- Email verification is single-use, expires after 30 minutes, and is required before login/refresh can issue sessions.
- MFA/TOTP enrollment and login, hashed single-use recovery codes, MFA challenge lockout after five failed attempts, password recovery, and server-side session management are implemented.
- Password reset and MFA disable revoke existing sessions.
- Tenant/session isolation tests cover JWT session binding, tenant-switch rejection, and session revocation ownership.
- MFA enrollment, disable, and single-active challenge issuance are transactionally serialized.
- API Jest tests and database regression tests cover MFA lockout, auth-token replay, recovery-code replay, and tenant RLS.

## Provider job engine

- Tenant-aware project/backlink verification and verified-property binding; URL-prefix matching enforces path-segment boundaries.
- Google Search Console and Bing Webmaster integrations with AES-256-GCM encrypted credentials.
- Provider job persistence, transactional outbox, Kafka `provider.jobs` topic, and isolated provider worker.
- Google URL Inspection queue admission and worker execution enforce per-property daily/minute limits; worker reservations are serialized in PostgreSQL across worker instances.
- Bing URL submission checks live DailyQuota/MonthlyQuota.
- Retry/backoff, dead-letter handling, lease recovery, batch draining, idempotency, provider job history, attempt timestamps, and provider-job indexes are implemented.
- Provider acceptance and Google inspection evidence are not treated as proof of indexing.

## CI validation

- CI #184 passed on commit `1a9be1d87fa541866777475f28d0a6c3fe682bb4`: [workflow run](https://github.com/seokillseo-byte/index/actions/runs/46107552896).
- CI #276 passed on commit `6f2abb0263cd52618f16add28c371f0d4045ddbc`: [workflow run](https://github.com/seokillseo-byte/index/actions/runs/46110245705). CI #277 passed on `f61dc7ffb1605e32c93b2b623277f5d70bfb40f6`: [workflow run](https://github.com/seokillseo-byte/index/actions/runs/46110358016), including Redis reconnect/recovery. CI #286 passed on `da76342e9d0e295e565c45e3e541778f59565f5d`: [workflow run](https://github.com/seokillseo-byte/index/actions/runs/46110473131), all three jobs successful. CI #306 passed on `bd152d3b6c324720cfdf3047cd73510f54390def`: [workflow run](https://github.com/seokillseo-byte/index/actions/runs/46111164620). It verifies YAML syntax for both Compose files and Redpanda templates, Node typecheck/build/Jest, mocked backup safety, real age encryption/decryption using two independent recipients (both identities can restore), invalid/duplicate/empty recipient rejection, Go race/vet, and database regressions.
- CI #340, #341 and #346 passed all three jobs. Validation includes database migrations plus tenant RLS/MFA/auth-token/recovery-code regression SQL; crawler Go race tests and vet; Node dependency install, typecheck, build, Jest, worker syntax checks, backup/restore safety, Redpanda YAML and merged Compose validation, secure provisioning mock tests and age encryption regression tests.
- Earlier backup security checkpoints also passed: CI #180 validates real age encryption/decryption and wrong-identity rejection; CI #183 validates owner-only age identity permissions.
- CI coverage does not replace a live PostgreSQL restore drill, provider-account E2E, or production-like capacity benchmark.
- Any later source change requires its own CI run. CI #306 passed the multi-recipient age backup source/tests. CI #340 passed the latest Redpanda secure Compose/provisioning changes and mock tests; CI #341 passed the documentation checkpoint.

## Backup and recovery

- PostgreSQL custom-format backups are created in a private temporary directory, validated, age-encrypted before final storage, checksummed and manifested; plaintext temporary dumps are removed.
- Restore verifies checksum, enforces owner-only age identity file permissions, decrypts to a private temporary directory, validates the archive and requires explicit non-production/empty-target operator confirmations.
- CI tests use mocked PostgreSQL utilities; age cryptography is exercised with ephemeral test identities.
- Backup encryption now supports multiple independent age recipients and records public recipients in the manifest; a runbook documents off-site replication, retention and recovery-key custody requirements. No remote object-storage destination, retention lifecycle, PITR, protected identity custody or independent recovery-key retrieval test has been configured or completed. No live PostgreSQL restore drill has been completed.

## Benchmark checkpoint

- A dedicated non-production PostgreSQL queue benchmark harness and runbook exist.
- Harness measures PostgreSQL queue claim/update throughput only; it does not call Google/Bing and cannot prove end-to-end provider submission throughput.
- No benchmark has yet been run against dedicated non-production hardware.
- No evidence currently establishes 1,000,000 URLs/day.

## Shared API rate limiting

- Replaced process-local Nest throttler storage with a Redis-backed storage adapter using one atomic Lua operation for counters/block windows.
- Redis URL is required; the API does not silently fall back to per-process counters. Redis connection/command failure returns HTTP 503 for rate-limited requests.
- API Compose startup waits for Redis health; API readiness now checks both PostgreSQL and Redis; Redis uses `noeviction` so memory pressure cannot silently discard throttle counters; `.env.api.example` documents `REDIS_URL` using the same password configured by infrastructure Redis. Client retry backoff now continues reconnect attempts after transient outages while rate-limited requests remain fail-closed during reconnect.
- Unit tests cover atomic command arguments, lazy connection, missing configuration and fail-closed outage behavior. A Redis-backed integration test uses two independent storage instances to verify shared counters/block state; CI now provisions Redis for the Node job. The integration test and reconnect/recovery regression passed in CI #276/#277/#286. A deployed Redis outage drill remains outstanding.

## Kafka / Redpanda transport security

- Added shared KafkaJS TLS/SCRAM-SHA-512 configuration for outbox relay and provider worker, and a Go kafka-go TLS/SCRAM-SHA-512 dialer for crawler.
- Production worker/crawler containers set `NODE_ENV=production`; both client implementations reject plaintext Kafka configuration in production and require a CA file plus dedicated SCRAM identity.
- Added unit tests, environment examples, read-only CA mounts, a Redpanda TLS/SASL listener example and `docs/deployment/kafka-security.md` with least-privilege ACL plan and negative test gates.
- The base development Compose service still pins EOL `v24.3.7` and remains plaintext. Added a separate secure non-production overlay targeting `v26.3.1` on a new `redpanda_data_secure` volume, mounting Kafka/Admin TLS material and first-start bootstrap. Static review caught and corrected a missing `redpanda.enable_sasl: true` setting in the broker template; the secure-config test now asserts SASL activation, Kafka ACL authorization, Kafka TLS and loopback Admin API TLS/binding. The broker and provisioner now fail early if their required certificate/password files are unreadable; the runbook explains how to align private-file ownership with the exact image's unprivileged UID/GID. The `redpanda-init` sidecar now shares the broker network namespace; secure mode reads the bootstrap admin password and three service SCRAM passwords from Docker secret files, creates the existing topics, provisions the outbox/crawler/provider principals and applies the least-privilege topic/group/idempotent-write ACL matrix. Provisioning scripts include repeat-safe checks and mock tests; CI #340 passed YAML and merged Compose validation, Node typecheck/build/Jest, shell syntax, topic provisioning mock tests, secure SCRAM user/ACL repeat-safety tests, Go race/vet and database regressions: [workflow](https://github.com/seokillseo-byte/index/actions/runs/46119413495). CI #341 passed the current documentation checkpoint: [workflow](https://github.com/seokillseo-byte/index/actions/runs/46119449767). No live broker, certificate or credential has been used. The old v24.3.7 volume is deliberately untouched and no data-format upgrade has been rehearsed. Live SCRAM/TLS handshake, positive/negative ACL tests and service restart/recovery remain release gates. Do not deploy production workloads until all gates pass.

## Remaining release gates

1. Execute queue benchmark on dedicated non-production database/hardware; record jobs/sec, p50/p95/p99 queue latency, DB CPU/IO, connections and saturation.
2. Execute sustained queue/backpressure and worker failure/recovery protocols; retain metrics and evidence.
3. Run real Google/Bing end-to-end tests with non-production provider accounts.
4. [x] Implement shared Redis-backed API throttling with atomic Lua counters and fail-closed 503 behavior; two-client integration and reconnect/recovery tests passed in CI #276/#277/#286. Live outage drill remains pending.
5. [x] Prepare an isolated v26.3.1 secure non-production Compose overlay and authenticated provisioning scripts; live broker upgrade/TLS/SCRAM/ACL validation and denied-access tests remain pending.
6. Configure protected off-site encrypted backups, retention, age identity recovery/key escrow and execute a non-production restore drill.
7. Implement metrics/logging/alerting, define thresholds/owners and test alert delivery in non-production.
8. Complete independent security/dependency review and resolve findings.
9. Complete production VPS, HTTPS and DNS validation only after prior gates and explicit release approval.
10. Assess the 1,000,000 URL/day target only from measured end-to-end capacity; no current claim is made.

## Immediate next step

Next: provision actual non-production certificates and secret files, bring up the isolated v26.3.1 overlay on its separate volume, verify TLS/SCRAM and positive/negative ACL behavior, then rehearse the v24.3.7 data-volume upgrade on a separate cold copy with a rollback plan. Off-site object storage, key custody, restore drills and benchmark execution require external non-production infrastructure and operator-controlled credentials. Do not use production credentials/data, merge into `main`, deploy production, or add unrelated features.


## 2026-11-28 — Secure Redpanda configuration checkpoint

- CI #351 passed on branch head `651aa595da71c1c70e6ed6bee31ac3ca25b5d6c1`: [workflow run](https://github.com/seokillseo-byte/index/actions/runs/46167799041). All three jobs passed: database migrations/security regressions, Node typecheck/build/Jest plus Compose/Redpanda YAML, shell syntax and backup/Redpanda mock tests, and crawler Go race/vet.
- Static review corrections validated by this run: explicitly enable `redpanda.enable_sasl: true`; assert Kafka ACL/TLS and loopback Admin API TLS settings; check secret/certificate readability for the non-root image; escape container-shell variables from Compose interpolation.
- CI is static/mock validation only. It does not start a Redpanda broker or prove TLS/SCRAM handshakes, ACL allow/deny, restart recovery, volume upgrade or rollback.
- The Kafka security runbook UID/GID `printf` example was checked for newline escaping; no runtime behavior is changed by that example.
- PR #6 remains open, unmerged and mergeable=false. No merge, rebase, production deployment, secret change or destructive operation was performed.


## 2026-11-29 — Redpanda Compose secret expansion guard

- Follow-up review found the one-shot `redpanda-init` command substitution for the Admin password was not explicitly escaped for Docker Compose interpolation. Updated it to `$$(cat ...)` so the container shell, not Compose, performs the secret-file read.
- Added a regression assertion to `infra/redpanda/tests/compose-secure-config-mock.sh` that requires the escaped form.
- Current branch head: `98c9527242933868675a1e357e3d04003ba4238d`. No CI run for this latest checkpoint was visible through the available PR-run/status lookup at review time; treat the change as pending CI until a run is confirmed.
- PR #6 remains open, unmerged and `mergeable=false`; branch comparison reports 361 commits ahead and 1 behind `main`. No merge/rebase/deployment or live broker action was performed.


## 2026-11-29 — Secure Redpanda Compose topology regression guard

- Extended `infra/redpanda/tests/compose-secure-config-mock.sh` to inspect the fully merged Compose model, not just YAML syntax. The test now asserts that the secure overlay keeps both broker and provisioner on Redpanda v26.3.1, preserves the provisioner's shared broker network namespace and healthy-broker dependency, uses only the isolated `redpanda_data_secure` volume, and does not publish the Admin API port.
- Latest implementation checkpoint: `11ae3cd1b9c8e2bf222475ee1602fc783061b139`. The available GitHub PR-run/status lookup returned no run/status entries for this SHA; CI is therefore pending/unconfirmed, not passed.
- This validates the merged Compose topology statically in CI when the test runs. It does not start Redpanda or verify TLS/SCRAM/ACL behavior against a live broker.
- PR #6 remains open and unmerged; no merge/rebase, deployment, secret change, volume migration or destructive action was performed.


## 2026-11-29 — Secure Redpanda provisioner negative-path coverage

- Expanded `infra/redpanda/tests/provision-secure-cluster-mock.sh` to assert fail-closed behavior for plaintext Kafka, Admin API without TLS, a non-SCRAM mechanism, missing bootstrap Admin password, a too-short service SCRAM password and an unreadable CA file.
- The short-password case temporarily removes the outbox principal from the mock state so the provisioner must validate the supplied password instead of taking the idempotent existing-user path. The test then restores the fixture and asserts rejected configurations did not mutate topic/user/ACL counts.
- Latest code checkpoint: `dca6ddaeba566a3f2d40b4c7ef7f8b992b9f1e66`. These tests are wired into the Node CI job, but this workflow cannot execute repository shell commands; latest CI run/status remains unconfirmed through the available GitHub Actions lookup.
- No live broker, VPS, credentials, certificates or persistent data volume was accessed.


## 2026-11-29 — Redpanda CA negative-path coverage follow-up
- Extended secure provisioner mock rejection coverage to include missing Kafka CA, missing Admin API CA and an empty Admin API CA file.
- These are source-level regression cases wired into the Node CI job; execution on the current branch head is not confirmed by the available workflow/status lookup.
- Live broker TLS/SCRAM/ACL, credential/CA handshake, restart/recovery and cold-copy volume migration remain unverified release gates.


## 2026-11-29 — Complete empty-CA rejection coverage
- Added an explicit mock case for an empty Kafka CA file, alongside the missing Kafka CA, missing Admin API CA and empty Admin API CA cases.
- Secure provisioner mock coverage now checks missing, empty and unreadable CA inputs; all invalid-input cases are followed by resource-count assertions to detect unintended topic/user/ACL mutation.
- These are CI-wired regression tests only. CI execution on the current branch head and live Redpanda validation remain unconfirmed.


## 2026-11-29 — Redpanda service-secret negative paths
- Added mock rejection cases for a missing service SCRAM password file and an empty service SCRAM password file. Each case temporarily removes the outbox principal from mock state to exercise the new-user validation path, then restores the fixture.
- Invalid-input resource-count assertions remain in place for topics, SCRAM principals and ACLs. These are mock regressions wired into CI; latest CI execution and live broker validation are not confirmed.


## 2026-11-29 — Full service-secret mapping coverage
- Expanded the missing/empty SCRAM password-file mock cases from the outbox principal to crawler and provider principals. The test now exercises all three `*_PASSWORD_FILE` environment mappings on the new-user path, with each mock principal restored after its rejection cases.
- The existing final no-mutation assertions still check topic, user and ACL counts. This is CI-wired test source only; CI execution and live broker behavior remain unverified.


## 2026-11-29 — Secure provisioner secret wiring assertions
- Extended the merged-Compose mock validation to assert that outbox, crawler and provider SCRAM secrets are mounted into `redpanda-init` at the exact paths consumed by the provisioner; checked the declared host secret-file mappings and both Kafka/Admin CA environment paths.
- This is static merged-config regression coverage. The workflow has not been confirmed on the latest commit, and no live broker test is claimed.


## 2026-11-29 — Broker and provisioner secret permission assertions
- Extended secure merged-Compose regression checks to cover all six Redpanda broker secret mounts (CA, broker/admin certificates and private keys, bootstrap password), their exact in-container targets, and expected file modes.
- Extended the checks to verify restrictive modes for all five secrets mounted into the one-shot provisioner and host-file declarations for all nine secure-overlay secrets. Mode parsing normalizes YAML integer/octal representations before comparison.
- This is static configuration test coverage only. CI execution and live broker/container readability remain unconfirmed.


## 2026-11-29 — Secure broker startup and healthcheck assertions
- Extended the secure merged-Compose regression test to inspect broker startup guards for readable CA/certificate/key material, bootstrap password minimum length and colon rejection; it also asserts the broker healthcheck authenticates with the Admin SCRAM identity and verifies Admin API TLS using the mounted CA.
- Corrected provisioner secret-mode normalization to handle YAML octal/integer representations consistently with broker secret-mode checks. This was identified by static source inspection; no local Compose/test execution is claimed.
- CI execution on the latest commit and live container/broker behavior remain unverified.


## 2026-11-29 — Reject empty broker certificate material
- Tightened the secure broker entrypoint guard so each mounted CA/certificate/private-key file must be both readable and non-empty before Redpanda starts. Extended the merged-Compose regression assertion to require both checks for all five certificate-material paths.
- This closes a static configuration gap where a readable but empty bind-mounted file could pass the startup preflight. CI execution and real container behavior remain unverified.


## 2026-11-29 — Compose-safe explicit certificate preflight
- Replaced the startup certificate loop's shell-variable expansion with five explicit `test -r` and `test -s` checks. This avoids Compose interpolating an unescaped `$file` variable before the container shell runs while preserving readable/non-empty checks for every certificate path.
- Updated the merged-Compose regression assertion to match the explicit checks. Source was re-fetched from the branch; no local shell/Compose execution or CI pass is claimed.


## 2026-11-29 — Secure Redpanda bootstrap identity consistency guard

- Hardened the secure Compose overlay so first-start bootstrap refuses a `REDPANDA_ADMIN_USER` value that does not match the superuser declared by `.bootstrap.yaml.example` (`index-assist-admin`). This prevents a configuration mismatch where bootstrap could create one identity while the Admin healthcheck/provisioner expects another.
- Added merged-Compose regression assertions for the bootstrap Admin API authentication flag, declared superuser and runtime identity guard.
- This remains static/mock validation only; CI execution on the new checkpoint and live broker validation are still outstanding.
\n\n## 2026-11-29 — Secure Redpanda provisioning mock coverage refinement\n\n- Strengthened the secure provisioning mock so SCRAM user creation is accepted only when a non-empty password and the required SCRAM-SHA-512 mechanism are supplied. This validates the command contract without exposing or requiring real credentials.\n- Existing topic/user/ACL repeatability and invalid TLS/SASL/secret-file rejection checks remain in place.\n- No live Redpanda broker or production secret was accessed; runtime TLS/SCRAM/ACL validation remains an environment gate.\n

## 2026-11-29 — Secure Redpanda ACL matrix regression coverage

- Strengthened `infra/redpanda/tests/provision-secure-cluster-mock.sh` so the mock now records the SCRAM mechanism used for each created application principal and compares the resulting three-user set against the expected SCRAM-SHA-512 identities.
- Added an exact expected ACL-set comparison covering all 11 least-privilege ACL tuples, in addition to the existing count and repeat-run checks. This catches missing, extra or incorrectly scoped ACLs rather than only verifying that 11 entries were produced.
- This remains static/mock validation. No live Redpanda broker, TLS/SCRAM handshake, denied-access test, restart/recovery test or volume migration was executed. CI execution on this new checkpoint remains to be confirmed.
 

## 2026-11-29 — Verification checkpoint after exact ACL matrix coverage

- Current branch head: `c2f530c5b8e5888902add0670d6480b14a68d88e`.
- PR #6 remains open, unmerged and GitHub reports `mergeable=false`; branch comparison is 438 commits ahead and 1 behind `main`.
- The available commit workflow-run lookup and combined-status lookup return no entries for this latest checkpoint. CI is therefore **unconfirmed**, not passed.
- No local test execution, live Redpanda broker, VPS, production credentials, existing data volume, merge or rebase was performed.
- Exact mock ACL/user coverage is now in place; the next gate is runtime non-production Redpanda validation.


## 2026-11-29 — Correct SCRAM mock fixture restoration after mechanism tracking

- Static review of the exact user-matrix test found that the negative-path fixture cleanup still matched old one-column mock user records after the mock was upgraded to record `username mechanism`.
- Corrected all service-principal removal/restoration paths to match the username field and restore `SCRAM-SHA-512` records. This prevents the new exact-user assertion format from invalidating the existing negative-path tests.
- No production behavior changed. No local test execution or live broker validation was claimed.

## 2026-11-29 — Explicit Redpanda deny-test matrix prepared

- Expanded the Kafka security runbook with an explicit live negative-test matrix for cross-topic reads/writes, cross-consumer-group reads, topic creation/cluster-admin operations and wildcard/superuser ACL inspection.
- Updated the implementation checklist to track this runtime-test preparation separately from the actual environment-dependent execution.
- No broker, VPS, credentials, certificates or persistent volumes were accessed. Runtime TLS/SCRAM/ACL enforcement, restart/recovery and cold-copy volume upgrade/rollback remain outstanding.


## 2026-11-29 — Final SCRAM fixture format audit

- A follow-up read of the current mock source found two stale fixture operations left after the earlier mechanism-format change: outbox restoration without its mechanism, and crawler/provider cleanup matching a one-column record.
- Updated the outbox restoration to `index-assist-outbox SCRAM-SHA-512` and changed crawler/provider removal to match the first field (username), preserving the mechanism column.
- Re-fetched the updated test source and confirmed the reviewed cleanup paths now consistently use the two-column record format. This is source inspection only; no shell test or CI pass is claimed.
- Live Redpanda TLS/SCRAM/ACL, restart/recovery and cold-copy volume upgrade/rollback remain environment-dependent release gates.


## 2026-11-29 — Latest branch and CI checkpoint

- Latest PR #6 head after fixture and documentation corrections: `763c2988a939c55aee691a2147f9d828eb65e327` on `feature/provider-job-engine`.
- GitHub reports PR #6 OPEN, unmerged and `mergeable=false`. Compare against `main`: 453 commits ahead, 1 behind (diverged).
- The available commit workflow-run and combined-status lookups returned empty results for this PR head. CI is **unconfirmed**, not passed.
- No local shell/test execution, live broker, VPS, credentials, certificate, persistent volume, merge, rebase or production deployment was performed.

## 2026-11-29 — Redpanda existing-principal mechanism guard
- Fixed a provisioning idempotency gap: existing service usernames are now reusable only when their reported mechanism is `SCRAM-SHA-512`; a same-name principal with another mechanism causes a fail-closed error.
- Added a mock negative-path regression for an existing `PLAIN` crawler principal. The fixture restores the expected SCRAM record before the final no-mutation checks.
- This is source-level hardening only. The mock test has not been executed locally in this environment, latest CI remains unconfirmed, and live `rpk` output/ACL enforcement is still a non-production release gate.

## 2026-11-29 — Redpanda CLI output compatibility qualification
- Source and mock regression for non-SCRAM existing-principal rejection are present.
- Upstream `rpk security user list` documentation lists supported output formats but does not define the exact text table schema assumed by the new parser. The mock's `USER MECHANISM` shape is not evidence of real CLI compatibility.
- This check remains fail-closed, but its idempotent existing-user path must be validated against the pinned Redpanda v26.3.1 CLI in disposable non-production before release. No live broker or local test was run in this turn.


## 2026-11-29 — Redpanda user-list parser fail-closed hardening

- The secure provisioner now validates the `rpk security user list --format text` header and requires exactly two fields in each non-empty row before deciding whether a service principal exists.
- Unknown/malformed output now aborts provisioning before user creation rather than being interpreted as an empty user list.
- Added mock rejection cases for empty output, a missing header and malformed row. These tests are source changes wired into Node CI; execution on the latest commit is not yet confirmed.
- This does not establish the real v26.3.1 CLI output schema. Actual non-production CLI capture remains required; no broker was started or accessed.


## 2026-11-29 — Latest Redpanda parser hardening checkpoint

- Latest branch head: `a8aad77643fdb17c72967d1b46a7fb679fbe2ab6`; PR #6 remains open, unmerged and GitHub reports `mergeable=false`. Branch comparison: 478 commits ahead and 1 behind `main`.
- The user-list parser rejects empty output, an unexpected header and malformed rows before creating service principals. Matching mock regression cases are present.
- Latest workflow/status lookup returned no runs/statuses. Do not treat CI as passed. Actual Redpanda v26.3.1 CLI output and live TLS/SCRAM/ACL validation remain environment-dependent release gates.


- Additional hardening: duplicate principal rows in the user-list output are rejected as ambiguous; a mock regression covers this case. This remains parser/fixture validation only, not live CLI compatibility evidence.


## 2026-11-29 — Duplicate principal parser guard checkpoint

- Current source and test checkpoint: user-list parsing now rejects empty output, invalid header, malformed rows and duplicate principal rows before service-user provisioning. Mock cases cover all four invalid-output classes.
- CI workflow includes the secure provisioning mock test and push trigger for this branch. However, workflow-run and combined-status lookups for the latest checkpoint returned no entries; CI execution is unconfirmed.
- PR #6 remains open/unmerged and GitHub reports mergeable=false. Current compare: 487 commits ahead and 1 behind main. No merge/rebase/deployment was performed.
- Real Redpanda v26.3.1 CLI output and non-production broker validation remain outstanding.


- Additional regression precision: mock coverage now separately rejects a missing header, an unexpected header name, malformed rows, empty output, and duplicate principal rows with conflicting mechanisms. The source comment now describes the header as the fixture's expected contract, not as an upstream-observed schema.


## 2026-11-29 — Latest parser regression checkpoint

- Latest source/documentation HEAD before this status refresh: `e46510e80ceb984bbbde7a67c1a9f00230ba9500`.
- Mock parser coverage now distinguishes empty output, missing header, unexpected header name, malformed row, and duplicate principal rows with conflicting mechanisms. Source comment explicitly identifies the schema as fixture-defined, not upstream-confirmed.
- PR #6 remains open and unmerged; GitHub reports mergeable=false, 496 commits ahead and 1 behind main. Workflow/status lookup for this head returned no entries; CI is unconfirmed.
- Actual CLI output from Redpanda v26.3.1 and all live broker checks remain outstanding. No broker or VPS was accessed.


## Current working checkpoint — 2026-11-29

- Expanded Redpanda parser fixture rejects empty output, missing/wrong headers, malformed rows and duplicate principal rows with conflicting mechanisms. The source and runbook explicitly avoid claiming that the fixture schema is an upstream CLI contract.
- Latest PR head is recorded by GitHub; the available workflow-run and combined-status queries returned no entries for the current checkpoint. CI is therefore unconfirmed, not passed.
- PR #6 remains open/unmerged and mergeable=false; current comparison is 500 commits ahead and 1 behind main. No merge, rebase, deployment or secrets change was performed.
- Actual Redpanda v26.3.1 CLI output, live TLS/SCRAM/ACL checks, restart/upgrade rehearsal and PostgreSQL restore drill remain outstanding.


## 2026-11-29 — Compose validation CI repair

- Inspected failed CI runs #502/#503 and job logs. Node/database/crawler jobs had otherwise passed; the Node job failed only in `infra/redpanda/tests/compose-secure-config-mock.sh` because the Ruby validator called `YAML.load_file(ARGV.fetch(0))` without receiving the merged Compose file path.
- Fixed the test invocation to pass `$TMP/compose.merged.yml` as the Ruby script argument.
- CI #504 passed on `ca792c682122fe293084db49bd17facadce7534f`: Node, database and crawler jobs all succeeded. Node included shell syntax, backup/restore mocks, Redpanda topic/security mocks and the repaired secure Compose validation.
- PR #6 remains open/unmerged and mergeable=false; branch is 505 commits ahead and 1 behind main. No merge, rebase, deployment, secret change or live broker operation.


## 2026-11-29 — Literal ACL lookup hardening

- Static review of the current Redpanda CLI reference identified that `rpk security acl list` defaults resource matching to `any`, which can include prefixed and literal ACLs. The secure provisioner previously treated any matching list output as proof that the exact topic/group ACL existed.
- Updated topic/group ACL existence checks to pass `--resource-pattern-type literal`, preventing a prefix ACL from satisfying the exact-resource check.
- Tightened the provisioning mock so topic/group ACL list calls fail unless the literal filter is supplied. Updated the Kafka security runbook and implementation checklist.
- This is source-level hardening only. CI for the new checkpoint and live ACL export/deny tests remain outstanding; no live broker or credentials were used.


## 2026-11-29 — ACL wildcard-host idempotency hardening

- Static review of `rpk security acl list` filters found that omitting `--allow-host` can match host-restricted ACLs as well as wildcard-host grants. The provisioner previously treated any matching principal/resource/operation result as sufficient.
- Updated topic, group and cluster ACL existence checks to explicitly require `--allow-host "*"`, matching the wildcard host behavior of ACLs created without a host restriction.
- Updated the provisioning mock to reject ACL list commands without the wildcard-host filter; literal topic/group resource matching remains enforced.
- Updated the Kafka security runbook and implementation checklist. This is source/mock hardening only; CI and live broker ACL host-field/deny validation remain outstanding.


## 2026-11-29 — ACL host-restricted fixture coverage

- Extended the secure Redpanda mock ACL model to include the host dimension and added a regression scenario where a host-restricted grant must not satisfy a wildcard-host lookup; provisioning must add a separate wildcard-host grant.
- This is source-level mock coverage only. Latest CI execution and real v26.3.1 ACL host-filter semantics remain unconfirmed; no live broker was accessed.


## 2026-11-29 — ACL host-filter regression checkpoint

- Added a host-aware ACL mock fixture and regression scenario proving that a host-restricted grant is not accepted as equivalent to a wildcard-host grant; the provisioner must add a distinct wildcard-host ACL.
- Re-fetched the mock after the final edit and confirmed it stores wildcard host on ACL creation and uses the requested host filter for lookups. This is source inspection, not test execution.
- Latest branch head: `7be963dc79bea647f106b7c13226d9a0ac31d113`; PR #6 remains open, unmerged and mergeable=false. Compare reports 526 commits ahead and 1 behind main.
- Latest CI is unconfirmed: the available PR workflow-run and combined-status lookups returned no entries. No local shell test or live Redpanda broker test was run.


## 2026-11-29 — ACL mock output formatting correction

- Corrected an over-escaped newline in the mock `rpk security acl list` response. The fixture now emits a real newline instead of a literal backslash-n sequence, keeping simulated CLI output faithful to the other mock commands.
- Source re-fetch confirms the corrected format string. This is static inspection only; no local shell execution or CI pass is claimed.


## 2026-11-29 — Final ACL mock checkpoint refresh

- Latest branch head: `80f24c3bdb1f56e21c0d29245e45b460d76698db`; PR #6 is open and unmerged, with GitHub reporting `mergeable=false`. Branch is 534 commits ahead and 1 behind `main`.
- Re-fetched the secure provisioner and ACL mock after the newline correction. The mock now returns a real newline for ACL-list output; ACL lookup compares the requested host and ACL creation stores wildcard host. The restricted-host fixture asserts a separate wildcard grant is created.
- CI remains unconfirmed because available workflow-run and combined-status lookups returned no entries. No local shell tests or live broker checks were run.


## 2026-11-29 — Release and operations gate reconciliation

- Current GitHub branch head at this review: `ab8a183489c6df48da397bebdc2676c2cdc6e6c0`; PR #6 is open, unmerged and GitHub reports `mergeable=false`. The branch is 540 commits ahead and 1 behind `main` (diverged). No rebase, merge, deployment or secret change was performed.
- CI #504 passed on `ca792c682122fe293084db49bd17facadce7534f`, including Node, database and crawler jobs after repairing the secure Compose mock invocation. This is the latest explicitly evidenced pass in the reviewed changelog; workflow-run and combined-status lookups for current HEAD returned empty arrays. Therefore CI for `ab8a183...` is unconfirmed, not passed.
- Reviewed the current CI workflow: it has pull-request and feature-branch push triggers plus manual dispatch; Node job runs typecheck/build/Jest, Redis service integration, YAML/Compose and Redpanda mocks, backup/restore mocks and shell syntax; crawler job runs Go race/vet; database job applies migrations and tenant/auth regression SQL.
- Reconciled release gates: live Redpanda v26.3.1 CLI/user-list schema and TLS/SCRAM/ACL allow/deny checks; service restart/recovery and cold-copy volume upgrade/rollback; PostgreSQL off-site backup/key retrieval/restore drill; non-production queue capacity/backpressure/failure recovery; Google/Bing provider-account E2E; deployed Redis outage test; observability/alert delivery; independent security/dependency review; production VPS/HTTPS/DNS only after approval.
- Existing docs and mocks are preparation/static coverage only. No live broker, VPS, PostgreSQL restore target, provider credentials, benchmark hardware or alert receiver was accessed. No production readiness or 1M URLs/day claim is made.


## 2026-11-29 — CI supply-chain hardening

- Pinned all four external GitHub Actions in `.github/workflows/ci.yml` to immutable upstream commit SHAs: checkout v4, pnpm/action-setup v4, setup-node v4 and setup-go v5. The GitHub API confirmed the three direct commit signatures as valid and the pnpm v4 annotated tag signature as valid, resolving to its commit target.
- Set checkout `persist-credentials: false`; the workflow only needs read access to source and does not push changes.
- This closes the repository's mutable-action-tag finding for the current workflow. It does not replace periodic reviewed SHA updates, dependency/SBOM scanning or independent security sign-off.
- The workflow change has not yet been validated by a new CI run. No local tests, production infrastructure, secrets or live services were accessed.


## CI action-pin completion checkpoint — 2026-11-29

- Pinned all three checkout invocations (Node, crawler and database jobs), plus pnpm/action-setup, setup-node and setup-go, to immutable upstream SHAs. Checkout credential persistence is disabled in each job.
- Latest workflow source commit before this documentation refresh: `7efcde6e8baf54d43deb069608ef13e6f2fcae3d`. CI workflow/status lookup remains unconfirmed; do not mark this change as passing until a GitHub Actions run is inspected.


## 2026-11-29 — Operational checkpoint refresh

- Verified PR #6 remains open and unmerged; GitHub reports mergeable=false. Branch comparison is diverged: 552 commits ahead and 1 behind main. No rebase or merge was attempted.
- Current branch HEAD is aec1741db1eb776adace453df40af672fa14b988. The available workflow-run and combined-status lookups returned empty arrays for this SHA; current-head CI is unconfirmed, not passed. The latest explicitly evidenced passing CI checkpoint remains #504 on ca792c682122fe293084db49bd17facadce7534f.
- Re-reviewed the operations gates. Static Compose/provisioner mocks and runbooks do not replace live Redpanda v26.3.1 CLI/TLS/SCRAM/ACL tests, disposable-volume upgrade/rollback, off-site backup/key-retrieval/restore drill, dedicated queue/load/recovery benchmark, provider-account E2E, deployed Redis outage test, or alert-delivery validation.
- No live broker, VPS, production service, provider account, benchmark host, off-site storage or PostgreSQL restore target is available through this GitHub-only workflow. No operational test, local shell test, production deployment, secret change or destructive action is claimed.
- Next safe sequence: obtain a confirmed CI run on current HEAD; then use operator-controlled non-production infrastructure to verify the pinned Redpanda CLI/parser and live TLS/SCRAM/ACL behavior; complete off-site backup/key recovery and restore drill; run queue/load/failure and provider E2E tests; validate Redis outage and alert delivery; obtain independent security sign-off. Production VPS/HTTPS/DNS and the 1M URLs/day claim remain blocked on evidence and explicit approval.


## 2026-11-29 — Current operational checkpoint

- GitHub PR #6 remains OPEN and unmerged; GitHub reports `mergeable=false`. Branch `feature/provider-job-engine` is diverged from `main`, 555 commits ahead and 1 behind. Current HEAD before this documentation checkpoint: `bdc7171f0dd308235845a2535f9e9ce55a7f0320`.
- Workflow-run and combined-status queries for that HEAD returned empty arrays. Current-head CI is therefore unconfirmed. The latest explicitly evidenced pass in the reviewed changelog remains CI #504 on `ca792c682122fe293084db49bd17facadce7534f`.
- Re-reviewed secure Redpanda parser, backup/restore, benchmark and observability runbooks. The parser's `USER MECHANISM` output contract remains fixture-defined until captured from the pinned v26.3.1 CLI. Backup documentation now uses the plural age-recipient variable in its example, matching the recommended multi-custodian configuration; it still requires off-site replication, key retrieval and a real restore drill.
- Clarified observability documentation: secure Redpanda overlay and CI/mock coverage are not live broker/monitoring evidence; base development Compose remains on EOL plaintext v24.3.7.
- No live broker, external backup destination, key custodian, PostgreSQL restore target, benchmark host, provider account, Redis deployment or alert receiver was available. No local tests, live operational tests, production deployment, secret changes, merge/rebase or destructive operation is claimed.


## 2026-11-29 — CI #560 and release-process correction

- Updated `docs/deployment/release-process.md` to remove stale claims that current-head CI was unconfirmed and to establish an ordered, evidence-based release gate sequence.
- CI #560 passed on `5af7009d78ef7b7017e1b21fe72d4fa321eec2c0`: https://github.com/seokillseo-byte/index/actions/runs/46257157179. All three jobs completed successfully: database migrations/security regressions, crawler Go race/vet, and Node typecheck/build/Jest plus Redis integration/recovery, backup/restore mocks, Redpanda provisioning/Compose mocks and shell syntax.
- This confirms repository CI only. It does not prove a live Redpanda v26.3.1 CLI schema, TLS/SCRAM/ACL behavior, volume upgrade/rollback, off-site backup/restore, dedicated queue capacity, provider E2E, deployed Redis outage recovery or alert delivery.
- PR #6 remains OPEN, unmerged and `mergeable=false`; at the verified comparison it was 561 commits ahead and 1 behind `main`. No merge/rebase/deployment/secrets change was performed.
- No evidence currently proves 1,000,000 URLs/day. Keep production release blocked on the outstanding gates below.


## 2026-11-29 — Redpanda secret-mode test maintenance

- Simplified the secure Compose mock's secret-mode normalization into one shared helper. Integer YAML modes are formatted as four-digit octal; string modes are padded consistently. Removed an accidental repeated nested ternary from the broker secret-mount assertion and reused the same helper for provisioner assertions.
- This is test-maintenance only; broker configuration, secret mappings, ACL policy and runtime behavior are unchanged.
- GitHub source was reviewed on `feature/provider-job-engine`; the mock source was updated through the GitHub contents API. No local shell/test execution or live broker validation is claimed. CI for the resulting commit remains to be confirmed.

## 2026-11-30 — AI Studio consolidation checkpoint

- Created consolidated branch `aistudio-main` from provider-engine HEAD `c49087d422b8d4b35a32cb23d6e24cbad90c911f`.
- Added the missing platform SaaS surface from `feature/admin-cms-saas-dashboards`: public web/customer/admin UI files, platform admin/billing/public API modules, proxy configuration and platform-admin bootstrap tooling.
- Preserved the newer provider-engine, Redis throttling, authentication/MFA, backup and secure Redpanda implementation instead of overwriting them with older branch versions.
- Renumbered the admin branch migrations to `0020_platform_admin_cms_ads.sql` and `0021_ad_event_idempotency.sql` because the consolidated branch already uses `0017`-`0019` for authentication security migrations.
- Added `AI_STUDIO_HANDOFF.md` as the read-only import/integrity handoff for continued development.
- No production deployment, secret change, main rewrite, rebase or destructive operation was performed.
- CI for the new consolidation commits has not been claimed as verified by this checkpoint.


## 2026-11-30 — Consolidation compatibility fixes

- Static reconciliation of the consolidated API found two integration issues that would have prevented the imported platform-admin surface from compiling cleanly against the provider-engine base: DatabaseService lacked the required withAdminTransaction() boundary, and admin.dto.ts was missing IsEmail, IsInt and Min validator imports.
- Added only the missing platform-admin transaction method to the existing provider-engine DatabaseService; the rest of the provider database implementation remains unchanged. Completed the admin DTO validator imports and removed an unused validator import immediately after review.
- This is source-level reconciliation, not a claim that the branch was locally built or tested. Fresh CI for the current consolidated HEAD remains pending/unconfirmed through the available GitHub workflow/status lookup.
- Preview state: the three web surfaces are present on aistudio-main (apps/web, apps/customer, apps/admin) with their Dockerfiles, proxy routing and API proxy routes. No live preview deployment has been created or claimed; visual/runtime verification still requires a non-production run environment.


## 2026-11-30 — Preview coherence fixes

- Replaced the stale admin/customer entry placeholders with functional dashboard entry screens using the already-existing platform-admin overview and customer billing-summary APIs.
- Corrected the public homepage signup CTA so it points to the existing customer registration surface instead of the missing `/register` route on the public site.
- These changes stay within the consolidated SaaS surface; no new product capability or external service was introduced. Live visual preview still requires running the stack in non-production.


## 2026-11-30 — Authentication/UI flow reconciliation

- Found and corrected a real consolidation mismatch in customer registration: the provider-engine auth service requires email verification and intentionally returns no session tokens, while the imported customer registration route was still attempting to create access/refresh cookies and redirect directly into the workspace.
- Registration now preserves the verification-required response and routes the customer to `/verify-email`. Added customer-side verification and resend proxies to the existing auth endpoints; no provider authentication implementation was replaced.
- This keeps the existing verified-email security model intact and closes the registration flow gap exposed by route-level review.


## 2026-11-30 — Admin layout and public CMS listing reconciliation

- Route-level review found nested AdminShell rendering on advertiser, campaign, creative and ad-slot pages: each page already supplied the shell while AdminActionDataPage wrapped a second shell. Added an opt-out wrapper mode and enabled it for those embedded tables.
- Connected the public blog index to the existing published CMS posts API, including empty-state behavior; it no longer displays a hard-coded disconnected placeholder.
- Verified the customer project list returns an array as expected, backlink list returns the summary/items shape consumed by the UI, and customer/admin proxy allowlists and API route prefixes match the controllers reviewed.
- This remains source-level inspection and targeted source correction. No local build, browser session, authenticated runtime, live provider call, or production deployment was performed.
- Live preview remains unavailable from the current repository-only execution context. Configured non-production app entrypoints are public website on port 3000, admin on 3001, customer on 3002, API on 4000; Caddy maps the configured hostnames in the deployment stack.


## 2026-11-30 — Container build-context and workspace install audit

- Confirmed the consolidated repository has no root `pnpm-lock.yaml`, while the web, customer and admin Dockerfiles previously ran `pnpm install --frozen-lockfile`; those image builds would fail before compiling the apps.
- Changed those three Dockerfiles to `--no-frozen-lockfile`, matching the API image's current install policy so a non-production image build can proceed while dependency lock generation remains outstanding.
- Added a root `.dockerignore` to prevent `.env` files, secret directories, local dependency trees, generated Next.js output, build artifacts and logs from entering Docker build contexts. Example env templates remain eligible for inclusion.
- Compose workload review confirmed the app/API healthcheck paths and the shared `index-assist-infrastructure_data` network naming align with the infrastructure Compose project name. This is source-level review only; Compose config/build/runtime were not executed.
- Important remaining build/release gate: generate and commit a reviewed `pnpm-lock.yaml`, then restore frozen installs in all Dockerfiles and CI. Current non-frozen install is a temporary build unblocker, not reproducible dependency pinning.
- No preview runtime, browser test, Docker build, typecheck or CI pass is claimed.

- Updated `.github/workflows/ci.yml` push branch filters to include `aistudio-main`, so future pushes to the consolidated branch trigger the existing Node/database/crawler CI jobs. The workflow trigger configuration is committed; execution result for the resulting HEAD is not yet verified.


## 2026-11-30 — Reproducible pnpm lockfile generation path

- Added a manually triggered GitHub Actions workflow using the repository-pinned pnpm 9.15.4 and Node 22 to generate a root workspace lockfile candidate from all workspace manifests.
- The workflow performs a second lockfile-only install in frozen mode before uploading `pnpm-lock.yaml` as a short-lived artifact. It has read-only repository permissions and does not commit or modify the branch.
- The workflow has been added to the branch but has not been dispatched. No lockfile artifact exists yet and no dependency resolution/build result is claimed.
- After an operator runs it, review the artifact diff and commit the generated lockfile; only then restore frozen-lockfile installs in the web/customer/admin Dockerfiles and CI.
