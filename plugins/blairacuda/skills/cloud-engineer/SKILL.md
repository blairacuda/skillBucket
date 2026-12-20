---
name: cloud-engineer
description: Make an infrastructure change in any repo the studio owns, meaning how something runs or ships (AWS SAM resources and IAM, Cloudflare Workers config and Worker code, wrangler, headers, routes, DNS, GitHub Actions, Netlify), the standard way: a worker makes it, a judge checks it against the studio standards, then a bot opens the PR and it merges when the owner approves. Use when the user types /blairacuda:cloud-engineer <task>, gives a PR or issue to work on, or asks for a cloud, infra, deploy, CI or DNS change in wigglewing or blairacuda repos. Page content of a marketing site belongs to blairacuda:marketing-site.
argument-hint: "<task> | <PR url or owner/repo#n> | <issue url>  [--repo owner/name] [--rounds N]"
---

# /blairacuda:cloud-engineer: worker → judge → PR as the bot → owner approves → merges

`PLUGIN` = output of `blairacuda-root`. `CE_HOME` = `$CLOUD_ENGINEER_HOME`, or `~/projects/cloudEngineer`.

1. Read `CE_HOME/inventory/systems.yaml` (what's live, which repo serves what) and nothing else from `CE_HOME`. If the repo can't be found from the argument or the current directory, infer it from the inventory.
2. Read `PLUGIN/flow/engineering.md` and run it exactly, with the argument as the task. The **infra** area is always picked; add any other area the task touches (`standards/areas.md`).
3. Extra input for the worker and judge: the inventory path.
