# Deploys

- **Production deploys only from `main`, only by GitHub Actions.** Merging the PR is the deploy trigger (or a `workflow_dispatch` from `main` where the inventory says so). Nobody deploys from a laptop, agents included.
- A repo without a deploy workflow gets one before its next production change; until then the PR says "manual deploy needed" under owner actions.
- Deploy jobs use a GitHub **environment** named after the target (`production`, `landing-page`, …), limited to `main`. Credentials live in that environment, not at repo level. AWS uses OIDC roles, not access keys.
- Every deploy workflow ends with a smoke test against the live URL, and fails the run if it fails.
- **Rollback** is planned before merge and is one of: revert the PR (redeploys the previous state), the previous Worker version id (`wrangler rollback <id>`), or the previous stack template. The PR states which, with exact steps.
- Preview environments never use production data or production secrets.
