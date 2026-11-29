# Index Assist — Release and deployment process

## Branching model

Use the existing feature branch for implementation work. Do not create a new branch for every small fix.

- `main`: production/release baseline after review and CI.
- `feature/*`: implementation and hardening work.
- Optional short-lived `fix/*`: only when a focused urgent fix must be isolated from a larger feature.

For the current provider/auth work, continue on `feature/provider-job-engine`. Do not rebase it onto `main` automatically while the historical one-commit divergence is still being reviewed.

## What gets deployed

The repository is designed to be deployed from a clean Git checkout. Do not copy secrets into Git.

Production configuration stays outside the repository in:

- `.env`
- `.env.api`
- `.env.worker`
- `.env.crawler`
- `.env.provider-worker`

Use the corresponding `*.example` files as configuration templates.

## Recommended release flow

1. Finish implementation on the feature branch.
2. Obtain a passing pull-request CI run for the exact candidate HEAD; inspect all jobs and record the run URL/SHA.
3. Review the effective PR diff against `main`, including the known one-commit divergence and overlapping provider-engine files.
4. Obtain explicit approval and merge the reviewed PR into `main`.
5. On the VPS, fetch the approved `main` revision.
6. Verify the working tree is clean before deployment.
7. Apply database migrations using the migration owner.
8. Build/restart the workload compose stack.
9. Verify readiness and inspect service logs.
10. Run the post-deployment smoke checks.
11. Keep the previous image/build available for rollback.

The deployment procedure must never copy production secrets from the repository or bake them into Docker images. Do not merge or deploy solely because an older CI checkpoint passed.

## VPS update

From the repository checkout on the VPS, the intended update pattern is:

```bash
git fetch origin
git checkout main
git pull --ff-only origin main

bash infra/postgres/migrate.sh

docker compose --env-file .env \
  -f infra/docker/compose.infrastructure.yml \
  -f infra/docker/compose.workloads.yml \
  up -d --build
```

Then verify:

```bash
curl -fsS http://127.0.0.1:4000/api/v1/health/ready
docker compose --env-file .env \
  -f infra/docker/compose.infrastructure.yml \
  -f infra/docker/compose.workloads.yml \
  ps
```

Do not run these commands against production until the release gates in `PROJECT_STATUS.md` are complete and explicit release approval has been given.

## Exporting code for deployment

A deployment archive is not required. Git is the preferred transport because it preserves the exact release revision and makes rollback auditable.

If an offline source archive is ever needed, create it from the approved release tag/revision rather than from an arbitrary working tree. Never include `.env` or real credentials in that archive.

## Rollback principle

Rollback application code to the last approved Git revision/image first. Database migrations must be backward-compatible with the running application before a release is considered rollback-safe. Do not blindly downgrade migrations in production.

## Current release blocker and verified state — 2026-11-29

The project is not production-release-ready. At this checkpoint:

- PR #6 is OPEN and unmerged; GitHub reports `mergeable=false`.
- `feature/provider-job-engine` is diverged from `main`: 560 commits ahead and 1 behind. The current HEAD is `e1438028b4c0d051635708439fc2105c0de9583c`.
- The available GitHub workflow-run and combined-status lookups returned no entries for that HEAD. Current-head CI is **unconfirmed**, not passed or failed. The latest explicitly evidenced passing CI checkpoint recorded in the project documents is CI #504 on `ca792c682122fe293084db49bd17facadce7534f`; that older pass does not validate later changes.
- No local repository/test execution, live infrastructure test, production deployment, merge or rebase is claimed.

Release gates, in execution order:

1. Obtain and inspect a passing CI run for the exact current candidate HEAD.
2. On disposable non-production infrastructure, capture the real `rpk security user list --format text` output from Redpanda v26.3.1 and validate the fail-closed parser against the observed schema. Do not assume the mock fixture is the real CLI contract.
3. Provision non-production certificates/secrets and run the isolated v26.3.1 secure overlay. Verify TLS certificate/SAN validation, each SCRAM identity, allowed and denied ACL operations, wrong-password and untrusted-CA rejection, ACL export, log redaction, and service restart/recovery.
4. Separately rehearse the legacy v24.3.7 data-volume upgrade using a verified cold copy/snapshot and a rollback plan. Never attach the production/legacy volume to the new broker as an experiment.
5. Configure off-site encrypted PostgreSQL backups, retention and independent age-key custody/retrieval; complete a non-production restore drill and post-restore integrity/tenant-isolation checks.
6. Run the existing queue benchmark on dedicated non-production hardware; record throughput, p50/p95/p99 latency, database and host CPU/IO, connection counts and saturation. Then run sustained backpressure and worker failure/recovery tests.
7. Run Google/Bing end-to-end tests with non-production provider accounts and verify quota, property scope, retries and recovery.
8. Run a deployed multi-instance Redis shared-limit, outage and recovery drill.
9. Deploy/choose approved observability, define thresholds and accountable owners, and prove alert delivery.
10. Complete independent security/dependency/SBOM review and document sign-off.
11. Only after all prior gates and explicit approval, validate production VPS, HTTPS, DNS and deployment/rollback procedures.

The secure Redpanda Compose overlay and CI mocks are configuration/source validation only; they do not prove live broker behavior. The backup mocks and age unit/integration checks do not prove off-site recovery or a PostgreSQL restore. The queue benchmark harness has not been run on dedicated hardware and does not call Google/Bing. No evidence currently proves 1,000,000 URLs/day. Do not claim production readiness or deploy until the relevant gates have recorded evidence.
