# AWS

- **AWS first.** New backend services, storage, auth and queues go on AWS unless the owner says otherwise. Static sites and edge logic go on Cloudflare (`cloudflare.md`).
- **Account and region:** one account; primary region `us-west-2`. Exact IDs, stacks and outputs are in the inventory. Don't create resources in other regions without the request saying so.
- **Infrastructure as code:** AWS SAM (`template.yaml`, `samconfig.toml`). No console changes; anything changed by hand is brought back into the template.
- **Stacks:** `<app>-prod` is production and `<app>-dev` is staging; the inventory's `treat_as` field wins over the name.
- **Before any template change:** create a change set against the live stack, read every Add/Modify/Remove and Replacement, then delete it. A replacement of anything stateful (DynamoDB, S3, Cognito, KMS) that the request didn't ask for is blocking.
- **IAM:** least privilege, scoped to named resources; no `*` actions or resources unless the service requires it, with a comment saying why. No long-lived access keys for new things; use roles and GitHub OIDC for CI.
- **Lambda:** match the runtime the repo already uses; secrets read at runtime from Secrets Manager, never env vars with values.
- **Data:** never read user data (DynamoDB items, S3 objects) to test something; use test fixtures or staging.
- **Cost:** any new billable resource gets a rough monthly estimate in the PR.
