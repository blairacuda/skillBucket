# skillBucket

The studio's skill library and Claude Code plugin marketplace (`skillbucket`). Skills here are the **one shared definition** of how a task is done, so that every session, however long it has run, follows the same steps. If a session does a task differently from its skill, fix the skill (or the session), never fork the procedure.

## Layout
- `.claude-plugin/marketplace.json`: the plugin list. Every folder in `plugins/` must be listed, and the other way round.
- `plugins/blairacuda/`: the one plugin, so every skill and agent is named `blairacuda:<name>`. Add new skills here; don't start a second plugin unless it needs a different namespace. `.claude-plugin/plugin.json` (with `version`), `skills/<name>/SKILL.md`, `agents/*.md`, `hooks/hooks.json`, `scripts/`, `bin/` (on PATH when installed), `standards/`, `flow/` (shared procedures skills run).
- `templates/skill/SKILL.md`: start every new skill from this.
- `bin/validate.sh`: run before every commit.
- `bin/build-claude-ai.sh <plugin>/<skill>`: zip a self-contained skill for claude.ai into `dist/claude-ai/`.

## Rules for skills
- **Engineering skills share one flow:** worker (`blairacuda:worker`) → judge (`blairacuda:judge`) → PR opened as the bot → the owner's approval merges it. The flow is defined once, in `plugins/blairacuda/flow/engineering.md`; skills never restate it. A new engineering skill is a short `SKILL.md` that runs that flow, a `checklist.md` of its domain checks, and its row in `standards/areas.md` (each kind of change has exactly one owning area). Copy `skills/cloud-engineer/` as the starting point. Each area has one canonical stack: a repo off it is a question for the owner, not something to accommodate.
- **Standards are read on demand.** `standards/` files are small and single-topic; each skill names which ones a task needs. Never tell an agent to read all of them. This repo is public: no account IDs, endpoints, stack names or secret values in standards; those live in the private inventory.
- **Procedure here, data elsewhere.** Skills, agents, hooks, guard scripts and engineering standards live here. Inventories, marketing standards and brand data, histories and generated work stay in each domain's own repo (`cloudEngineer`, `marketing`), found through an env var with a `~/projects/<repo>` default. Installed plugins are read-only copies, so a skill must never write into its own folder.
- Folder name = `name:` in the frontmatter. Name at most 64 chars, description at most 1024. The description says what it does and when to use it, including the slash form.
- Write steps as numbered, checkable actions with exact commands and exact output shapes. Leave no "use your judgment" where a rule exists.
- Every gate on production, publishing or sending says plainly how the owner approves it: for engineering skills, approving the PR on GitHub; for anything without a PR (publishing a post, sending), explicit approval in the current session.
- **Bump the plugin's `version`** in `plugin.json` on every change (patch for wording, minor for new steps or skills, major for changed outputs or gates). Installed sessions only pick up a new version, and `bin/validate.sh` fails if you forget.
- Plugin agents ignore `hooks`, `mcpServers` and `permissionMode` in their frontmatter. Put hooks in the plugin's `hooks/hooks.json`, dispatch on `agent_type`, and add a canary the agent must see blocked (see `plugins/blairacuda/scripts/guard-dispatch.sh`).
- Refer to plugin agents by their namespaced type, e.g. `subagent_type: "blairacuda:worker"`, and to other skills as the `blairacuda:<skill>` skill.
- A skill for claude.ai must be self-contained: everything it needs in its own folder (`references/`, `assets/`), with no local paths, CLIs, agents or AskUserQuestion. `bin/build-claude-ai.sh` refuses skills that break this.

## Releasing
1. Edit, bump the version, run `bin/validate.sh`, commit, push.
2. Each machine: `claude plugin marketplace update skillbucket`, then `/reload-plugins` in open sessions (or restart them).
