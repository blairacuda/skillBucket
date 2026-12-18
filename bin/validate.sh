#!/usr/bin/env bash
# Check the marketplace before committing. Exit 1 on any error.
#   - claude plugin validate on the marketplace and every plugin
#   - every plugin folder is listed in marketplace.json and the other way round
#   - every SKILL.md: name matches its folder, name <= 64 chars, description <= 1024 chars
#   - a plugin whose files changed since HEAD must also change its version
#   - plugin test scripts (plugins/*/scripts/test-*.sh) pass
set -uo pipefail
cd "$(dirname "$0")/.."; err=0
fail(){ echo "ERROR: $*"; err=1; }

claude plugin validate . >/dev/null 2>&1 || fail "marketplace.json (run: claude plugin validate .)"
listed="$(jq -r '.plugins[].source' .claude-plugin/marketplace.json | sed 's|^\./||' | sort)"
present="$(ls -d plugins/*/ | sed 's|/$||' | sort)"
[ "$listed" = "$present" ] || fail "marketplace.json plugins differ from plugins/ folders: listed=[$listed] present=[$present]"

for p in plugins/*/; do p="${p%/}"
  claude plugin validate "$p" >/dev/null 2>&1 || fail "$p (run: claude plugin validate $p)"
  v="$(jq -r '.version // empty' "$p/.claude-plugin/plugin.json")"
  [ -n "$v" ] || fail "$p: plugin.json has no version"
  if git rev-parse -q --verify HEAD >/dev/null && git cat-file -e "HEAD:$p/.claude-plugin/plugin.json" 2>/dev/null; then
    old="$(git show "HEAD:$p/.claude-plugin/plugin.json" | jq -r '.version // empty')"
    if [ -n "$(git status --porcelain -- "$p")" ] && [ "$old" = "$v" ]; then
      fail "$p changed but its version is still $v: bump it in $p/.claude-plugin/plugin.json"
    fi
  fi
  for s in "$p"/skills/*/SKILL.md; do [ -e "$s" ] || continue
    dir="$(basename "$(dirname "$s")")"
    fm="$(awk 'NR==1&&/^---$/{f=1;next} f&&/^---$/{exit} f' "$s")"
    name="$(printf '%s\n' "$fm" | sed -n 's/^name: *//p' | head -1)"
    desc="$(printf '%s\n' "$fm" | sed -n 's/^description: *//p' | head -1)"
    [ "$name" = "$dir" ] || fail "$s: name '$name' must match folder '$dir'"
    [ ${#name} -le 64 ] || fail "$s: name longer than 64 chars"
    [ -n "$desc" ] || fail "$s: no description"
    [ ${#desc} -le 1024 ] || fail "$s: description is ${#desc} chars (max 1024)"
  done
  for t in "$p"/scripts/test-*.sh; do [ -e "$t" ] || continue
    "$t" >/dev/null || fail "$t failed"
  done
done
[ $err = 0 ] && echo "validate: OK"; exit $err
