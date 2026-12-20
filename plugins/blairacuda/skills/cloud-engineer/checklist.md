# Cloud engineer checklist

Domain checks the worker meets and the judge scores, alongside `review.md`. Each is `pass`, `fail` or `n/a` (with a reason).

| # | Check | Passes when |
|---|---|---|
| C1 | **live state** | The change was planned against what is live (inventory, `describe-*`/`list-*` reads, current DNS records), not only what the repo says. |
| C2 | **change set / dry run** | SAM template changes have a change set against the live stack, its resource list is in the packet, and it was deleted afterwards. Worker changes have `wrangler deploy --dry-run`. |
| C3 | **preview** | Site or Worker changes have a preview version or deploy preview that the judge loaded and saw the change on. |
| C4 | **stateful resources** | No DynamoDB table, S3 bucket, Cognito pool, D1 database or KMS key is replaced or deleted unless the task says so. |
| C5 | **deploy path** | The change reaches production through the repo's GitHub Actions workflow on merge (or the inventory's documented dispatch). If the repo has none, the packet says so under Owner actions. |
| C6 | **inventory** | If the change alters what is live, the packet lists the exact edits needed in `inventory/systems.yaml` under Owner actions. |
