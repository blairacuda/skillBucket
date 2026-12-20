# Engineering standards

Shared by every engineering skill in this plugin. **Read only the files a task needs**; each skill lists which ones. This repo is public: no account IDs, endpoints, stack names or secret values here. Those live in the private inventory (`$CLOUD_ENGINEER_HOME/inventory/systems.yaml`, default `~/projects/cloudEngineer`).

| File | Read when |
|---|---|
| `github.md` | Always: branches, bot identities, PRs, merging |
| `testing.md` | Always: what evidence a change needs |
| `secrets.md` | Always: the change touches config, credentials, env vars or CI |
| `aws.md` | The change touches AWS (SAM, Lambda, DynamoDB, S3, Cognito, IAM) |
| `cloudflare.md` | The change touches Cloudflare (Workers, DNS, D1, KV, R2, Turnstile) |
| `deploy.md` | The change touches CI, deploy workflows or how something reaches production |
| `email.md` | The change sends, receives or stores email, or touches a form that does |
| `review.md` | The judge, every review |
