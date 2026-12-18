#!/usr/bin/env bash
# Set up a machine from GitHub alone: clone the data repos the skills read, then install the plugins.
#   curl -fsSL https://raw.githubusercontent.com/blairacuda/skillBucket/main/bin/setup-machine.sh | bash
# Log gh in first (gh auth login): the data repos it clones are private.
# Needs: git with access to the blairacuda repos, gh, jq, claude. Safe to re-run.
set -euo pipefail
ORG=blairacuda; DIR="${PROJECTS_DIR:-$HOME/projects}"; mkdir -p "$DIR"
for r in cloudEngineer marketing; do
  if [ -d "$DIR/$r/.git" ]; then echo "have $DIR/$r"; else gh repo clone "$ORG/$r" "$DIR/$r"; fi
done
[ "$DIR" = "$HOME/projects" ] || echo "NOTE: add to your shell profile: export CLOUD_ENGINEER_HOME=$DIR/cloudEngineer MARKETING_HOME=$DIR/marketing"
# Old per-repo installs symlinked skills into ~/.claude; remove them so skills don't load twice.
for l in skills/cloud-engineer skills/marketing skills/competitive-research skills/social-post agents/cloud-worker.md agents/cloud-reviewer.md; do
  [ -L "$HOME/.claude/$l" ] && rm "$HOME/.claude/$l" && echo "removed old link ~/.claude/$l"
done
claude plugin marketplace add "$ORG/skillBucket" 2>/dev/null || claude plugin marketplace update skillbucket
claude plugin install cloud-engineer@skillbucket
claude plugin install marketing@skillbucket
echo "Done. Restart Claude Code."
