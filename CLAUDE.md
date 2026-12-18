# skillBucket

The studio's skill library and Claude Code plugin marketplace (`skillbucket`). Skills here are the **one shared definition** of how a task is done, so that every session, however long it has run, follows the same steps. If a session does a task differently from its skill, fix the skill (or the session), never fork the procedure.

## Layout
- `.claude-plugin/marketplace.json`: the plugin list. Every folder in `plugins/` must be listed, and the other way round.
- `plugins/blairacuda/`: the one plugin, so every skill and agent is named `blairacuda:<name>`. Add new skills here; don't start a second plugin unless it needs a different namespace. `.claude-plugin/plugin.json` (with `version`), `skills/<name>/SKILL.md`, `agents/*.md`, `hooks/hooks.json`, `scripts/`.
- `templates/skill/SKILL.md`: start every new skill from this.
- `bin/validate.sh`: run before every commit.
- `bin/build-claude-ai.sh <plugin>/<skill>`: zip a self-contained skill for claude.ai into `dist/claude-ai/`.

## Rules for skills
- **Procedure here, data elsewhere.** Skills, agents, hooks and guard scripts live here. Standards, inventories, histories and generated work stay in each domain's own repo (`cloudEngineer`, `marketing`), found through an env var with a `~/projects/<repo>` default. Installed plugins are read-only copies, so a skill must never write into its own folder.
- Folder name = `name:` in the frontmatter. Name at most 64 chars, description at most 1024. The description says what it does and when to use it, including the slash form.
- Write steps as numbered, checkable actions with exact commands and exact output shapes. Leave no "use your judgment" where a rule exists.
- Every gate on production, publishing or sending says plainly that it needs the owner's approval in the current session.
- **Bump the plugin's `version`** in `plugin.json` on every change (patch for wording, minor for new steps or skills, major for changed outputs or gates). Installed sessions only pick up a new version, and `bin/validate.sh` fails if you forget.
- Plugin agents ignore `hooks`, `mcpServers` and `permissionMode` in their frontmatter. Put hooks in the plugin's `hooks/hooks.json`, dispatch on `agent_type`, and add a canary the agent must see blocked (see `plugins/blairacuda/scripts/guard-dispatch.sh`).
- Refer to plugin agents by their namespaced type, e.g. `subagent_type: "blairacuda:cloud-worker"`, and to other skills as the `blairacuda:<skill>` skill.
- A skill for claude.ai must be self-contained: everything it needs in its own folder (`references/`, `assets/`), with no local paths, CLIs, agents or AskUserQuestion. `bin/build-claude-ai.sh` refuses skills that break this.

## Releasing
1. Edit, bump the version, run `bin/validate.sh`, commit, push.
2. Each machine: `claude plugin marketplace update skillbucket`, then `/reload-plugins` in open sessions (or restart them).
