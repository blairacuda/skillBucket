#!/usr/bin/env bash
# Plugin-level PreToolUse(Bash) hook. Plugin agents can't carry their own hooks, so this
# runs for every Bash call while the plugin is enabled and picks the guard mode from the
# calling agent. Calls from anything other than a cloud-* agent pass straight through.
set -uo pipefail
input="$(cat)"
agent="$(printf '%s' "$input" | jq -r '.agent_type // empty' 2>/dev/null)"
case "$agent" in
  cloud-worker|*:cloud-worker)     mode=worker ;;
  cloud-reviewer|*:cloud-reviewer) mode=reviewer ;;
  *) exit 0 ;;
esac
printf '%s' "$input" | "$(dirname "$0")/prod-guard.sh" "$mode"
