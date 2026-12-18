#!/usr/bin/env bash
# Package skills for claude.ai (Customize > Skills > Upload, or org provisioning).
#   bin/build-claude-ai.sh <plugin>/<skill> [...]   ->  dist/claude-ai/<skill>.zip
# claude.ai runs skills in a sandbox with no access to your machine: no ~/projects repos,
# no gh/aws/cf, no plugin agents or hooks. A skill only belongs on claude.ai if everything
# it needs is inside its own folder (SKILL.md plus references/, assets/, scripts/).
set -euo pipefail
cd "$(dirname "$0")/.."; out=dist/claude-ai; mkdir -p "$out"
[ $# -gt 0 ] || { echo "usage: $0 <plugin>/<skill> [...]"; exit 1; }
for arg in "$@"; do
  dir="plugins/${arg%%/*}/skills/${arg#*/}"; skill="$(basename "$dir")"
  [ -f "$dir/SKILL.md" ] || { echo "no SKILL.md in $dir"; exit 1; }
  hits="$(grep -nE '~/projects|\$HOME|_HOME`|CLAUDE_PLUGIN_ROOT|subagent_type|AskUserQuestion|(^|[ `])(gh|aws|cf|wrangler|sam) ' -r "$dir" || true)"
  if [ -n "$hits" ]; then
    echo "WARN $skill uses things claude.ai can't reach:"; printf '%s\n' "$hits" | head -8 | sed 's/^/  /'
    [ "${FORCE:-}" = 1 ] || { echo "  skipped (FORCE=1 to package anyway)"; continue; }
  fi
  rm -f "$out/$skill.zip"
  (cd "$(dirname "$dir")" && zip -qr "$OLDPWD/$out/$skill.zip" "$skill" -x '*.DS_Store')
  echo "built $out/$skill.zip"
done
