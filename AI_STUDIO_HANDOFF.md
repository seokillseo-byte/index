# AI Studio Development Handoff

## Source of truth

- Repository: `seokillseo-byte/index`
- Consolidated branch: `aistudio-main`
- Consolidated HEAD: follow the live `aistudio-main` branch ref in GitHub; do not rely on a pinned SHA in this handoff because this document is updated alongside ongoing commits.
- Base implementation branch: `feature/provider-job-engine`
- Base HEAD before consolidation: `c49087d422b8d4b35a32cb23d6e24cbad90c911f`
- PR #6 remains open and unmerged.
- `main` was not rewritten, merged, rebased, or replaced.

## Why this branch exists

`aistudio-main` is the single development snapshot intended for continued work in AI Studio. It starts from the latest provider-job implementation and adds the missing platform SaaS surface from `feature/admin-cms-saas-dashboards`.

The older search/backlink branches were reviewed against the provider branch. Their core backlink/search integration work is already represented in the provider branch's current tree; older conflicting versions must not overwrite the newer provider-job implementation.

## Included in this snapshot

- API, crawler, outbox relay and provider worker.
- Backlink discovery/verification and project/ingestion flows.
- Google Search Console and Bing Webmaster integrations.
- Verified-property binding and URL coverage enforcement.
- Google inspection and Bing submission provider-job queues.
- Provider quotas, retries, leases, dead-letter handling and history.
- Redis-backed distributed API throttling.
- Email verification, MFA/TOTP, recovery codes, password recovery and session controls.
- PostgreSQL RLS/tenant isolation and regression tests.
- Provider benchmark harness and operational runbooks.
- Encrypted PostgreSQL backup/restore scripts and tests.
- Secure Redpanda overlay, provisioning scripts and mock tests.
- Public web surface, customer dashboard and platform admin dashboard.
- Platform admin API, CMS/ads administration, billing API and public CMS/ads/plans API.
- Caddy reverse proxy configuration and VPS deployment documentation.
- Consolidated platform-admin database migrations renamed to `0020_platform_admin_cms_ads.sql` and `0021_ad_event_idempotency.sql` to avoid collision with the current authentication migrations `0017`-`0019`.

## Important consolidation rule

When continuing development, treat `aistudio-main` as the only code snapshot to modify.

Do not copy older versions of:
- `apps/api/src/integrations/*`
- `apps/worker/src/provider-jobs.mjs`
- provider migrations `0015`-`0019`
- Redis throttling
- authentication/MFA code
- secure Redpanda/backup code

Those areas are newer on the provider branch and were deliberately preserved.

## AI Studio first action

Before changing implementation code:

1. Read this file.
2. Read `PROJECT_STATUS.md`, `IMPLEMENTATION_CHECKLIST.md`, and `CHANGELOG.md`.
3. Perform a read-only repository integrity check.
4. Confirm that the following major directories/files exist:
   - `apps/api`
   - `apps/worker`
   - `services/crawler`
   - `database/migrations`
   - `database/tests`
   - `infra/docker`
   - `infra/postgres`
   - `infra/redpanda`
   - `infra/proxy`
   - `apps/web`
   - `apps/customer`
   - `apps/admin`
   - `.github/workflows`
5. Do not delete, replace, or downgrade existing implementation merely because an older branch contains a different version.

## Current release gates still open

- No claim that 1,000,000 URLs/day has been proven.
- No dedicated-hardware queue benchmark completed.
- No sustained-load/backpressure benchmark completed.
- No live Google/Bing non-production E2E completed.
- No real PostgreSQL restore drill completed.
- No live Redpanda TLS/SCRAM/ACL integration or restart/recovery test completed.
- No old-to-secure Redpanda data-volume upgrade/rollback completed.
- Off-site backup replication/retention/key-custody remains an environment/operator task.
- Redis outage/recovery monitoring and alert delivery still require operational validation.
- Independent security review/sign-off is not complete.
- Production VPS/HTTPS/DNS validation is not complete.

## Secrets

Do not put real credentials, provider tokens, private keys, passwords, certificates, or production `.env` files into AI Studio or this repository. Use the `.env.*.example` files only as configuration templates.

## Scope rule

Continue only the existing Index Assist scope. Do not introduce unrelated product features, replace working security controls, or remove completed functionality.
