# skillBucket

The studio's skill library and Claude Code plugin marketplace. Every task with a skill is done the same way in every session, on every machine, at the same pinned version.

```
skillBucket (marketplace "skillbucket")
└── plugins/blairacuda       one plugin, so everything is named blairacuda:<name>
    ├── skills/cloud-engineer       /blairacuda:cloud-engineer   (reads ~/projects/cloudEngineer/inventory only)
    ├── skills/marketing, competitive-research, social-post   (data: ~/projects/marketing)
    ├── agents/worker, judge        shared by every engineering skill
    ├── standards/                  engineering standards, read on demand (github, testing, secrets, aws, …)
    ├── bin/blairacuda-*            bot identity, worktrees, branch protection (on PATH when installed)
    └── hooks + scripts/            prod-guard for the worker and judge
```

The procedures (skills, agents, hooks) live here. The data each one reads and writes stays in its own repo.

## Install in Claude Code (any machine)
Everything comes from GitHub, so no particular computer needs to be on. On a new machine, log `gh` in first (`gh auth login`; the data repos are private), then:
```sh
curl -fsSL https://raw.githubusercontent.com/blairacuda/skillBucket/main/bin/setup-machine.sh | bash
```
That clones `blairacuda/cloudEngineer` and `blairacuda/marketing` into `~/projects` (the skills read them), removes old symlinked installs, adds this marketplace and installs the plugin. Restart Claude Code afterwards. By hand, it is:
```sh
claude plugin marketplace add blairacuda/skillBucket
claude plugin install blairacuda@skillbucket
```

**Update:** `claude plugin marketplace update skillbucket`, then `/reload-plugins` in each open session. Long-running sessions keep the version they loaded until you do this.

## Install in claude.ai
claude.ai runs skills in a sandbox with no access to your machine, so only **self-contained** skills (everything in the skill's own folder) can go there.
```sh
bin/build-claude-ai.sh <plugin>/<skill>     # -> dist/claude-ai/<skill>.zip
```
Upload the zip in claude.ai under Customize > Skills > Upload a skill. On a Team or Enterprise plan an owner can provision it for the whole org. The script refuses skills that rely on local repos, CLIs or agents. **None of today's skills qualify**, because all of them read the cloudEngineer or marketing repos.

## Add or change a skill
1. Copy `templates/skill/SKILL.md` to `plugins/<plugin>/skills/<name>/SKILL.md` (or add a new plugin and list it in `.claude-plugin/marketplace.json`).
2. Bump `version` in that plugin's `.claude-plugin/plugin.json`.
3. `bin/validate.sh` (manifests, frontmatter, version bump, guard tests).
4. Commit, push, update on each machine.

The authoring rules are in `CLAUDE.md`.

## The prod-guard
Plugin agents can't carry their own hooks, so `plugins/blairacuda/hooks/hooks.json` runs `scripts/guard-dispatch.sh` on every Bash call. It applies `prod-guard.sh` only when the caller is `blairacuda:worker` (may edit and commit locally; no pushes, GitHub writes, credentials or deploys) or `blairacuda:judge` (read-only). Each agent's first command is `echo prod-guard-canary`. If that is not blocked, the agent returns `GUARD NOT ACTIVE` and the skill stops. Tests: `plugins/blairacuda/scripts/test-prod-guard.sh`.

## How engineering changes flow
```
task (or PR follow-up)
  └─► blairacuda:worker   edits + tests in ~/.blairacuda/work/<repo>/agent__<slug>, commits locally, returns the PR body
  └─► blairacuda:judge    fresh agent, re-runs checks, scores standards/review.md + the skill's checklist.md
        REVISE → worker again (up to 3 rounds)     REJECT / out of rounds → draft PR "[needs owner]"
  └─► APPROVE → the bot pushes, opens the PR, posts the judge's review, requests blairacuda, enables auto-merge
  └─► blairacuda approves on GitHub → merges → the repo's workflow deploys
```
| Repo owner | Agent acts as | Credentials |
|---|---|---|
| `blairacuda`, `wigglewing` | `blairacudabot[bot]` GitHub App (slug `blairacudabot`, public, installed on both) | Secrets Manager `blairacuda/github/agent-app` (`{"app_id", "private_key"}`), read with the `blairacuda` AWS SSO profile (`aws sso login --profile blairacuda`) |

App permissions: Contents, Pull requests, Issues, Workflows read and write; Metadata, Actions read-only; no Administration.

Auto-merge is only switched on where `blairacuda-protect check <owner/repo>` passes. `blairacuda-protect apply <owner/repo>` (run as the owner) adds the ruleset: 1 approval, approvals dismissed on push, latest push must be approved, no force-push or deletion, no bypass. After that nobody, including the owner, pushes straight to `main`.
