---
name: backend-engineer
description: Make a backend change in any repo the studio owns (Python 3.12 Lambda handlers on AWS SAM, API Gateway behaviour, Cognito auth, DynamoDB access patterns and data, and Python or library dependency upgrades) the standard way - a worker makes it, a judge checks it against the studio standards and the backend checklist (including the 85% coverage floor), then a bot opens the PR and it merges when the owner approves. Use when the user types /blairacuda:backend-engineer <task>, gives a PR or issue to work on, or asks to fix a bug, add or change an endpoint, change auth or roles, change how data is stored or queried in DynamoDB, or upgrade Python, boto3 or another backend dependency in wigglewing or blairacuda repos. Template resources, IAM and CI belong to blairacuda:cloud-engineer; tests-only work belongs to blairacuda:quality-engineer.
argument-hint: "<task> | <PR url or owner/repo#n> | <issue url>  [--repo owner/name] [--rounds N]"
---

# /blairacuda:backend-engineer: worker → judge → PR as the bot → owner approves → merges

`PLUGIN` = output of `blairacuda-root`. `CE_HOME` = `$CLOUD_ENGINEER_HOME`, or `~/projects/cloudEngineer`.

## 1. Set up
1. If the repo can't be found from `--repo`, the argument or the current directory's GitHub remote, read `CE_HOME/inventory/systems.yaml` (and nothing else from `CE_HOME`) and infer it from there. Still unclear: ask one question.
2. **Mode.** The task is a **dependency upgrade** when it asks to upgrade, bump or update the Python runtime or named packages (e.g. "upgrade boto3 to 1.35", "move the backend to Python 3.12", "bump moto") and asks for no behaviour change. Then `MODE` = `dependency-upgrade (<package> <old> → <new>, …)`; read `<old>` from the repo's `requirements*.txt` or `template.yaml`. Otherwise `MODE` = `change`. A task that does both (upgrade and change behaviour) is two runs: upgrade first.
3. **Stack check** (the flow's step 0.4 for the backend area). List the repo's SAM templates and their runtimes, as the owner (read-only):
   ```bash
   gh api "repos/<repo>/git/trees/HEAD?recursive=1" --jq '.tree[].path | select(endswith("template.yaml"))'
   gh api "repos/<repo>/contents/<path>" --jq .content | base64 -d | grep -nE 'Runtime:|CompatibleRuntimes'
   ```
   On stack: at least one template, and every `Runtime:` is `python3.12`. A `dependency-upgrade` whose new runtime is `python3.12` is also on stack (it brings the repo onto it). Anything else (no template, Node or another runtime, a Python version other than 3.12 as the target): stop and ask the owner; don't adapt the standards.

## 2. Run the flow
1. Read `PLUGIN/flow/engineering.md` and run it exactly, with the argument as the task. The **backend** area is always picked; add every other area the task touches (`standards/areas.md`), for example **infra** when `template.yaml` resources, IAM, a new table or GSI, or `.github/workflows/` change, and always for a Python runtime upgrade.
2. Extra inputs for the worker and judge, in every round:
   - `MODE: <MODE>` from step 1.2. In `dependency-upgrade` mode the checklist's upgrade items B21–B24 apply; in `change` mode they are `n/a`.
   - The inventory path `CE_HOME/inventory/systems.yaml` (for stack names and stages; never for reading user data).
3. The backend area has no session step (flow 1.a2): every backend check runs without the bot's or the owner's credentials.

## Rules you never bend
- Everything in `flow/engineering.md` "Rules you never bend".
- Only the owner approves a coverage exemption, in this session (flow section 5).
- No other stack: a repo whose backend isn't Python 3.12 Lambda + SAM stops at step 1.3.
