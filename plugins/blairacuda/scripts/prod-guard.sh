#!/usr/bin/env bash
# PreToolUse hook for the blairacuda:worker and blairacuda:judge agents.
# Blocks Bash commands that would change production or act on GitHub. See standards/github.md and deploy.md.
#   prod-guard.sh worker    - may edit and commit locally; no pushes, GitHub writes, credentials or deploys
#   prod-guard.sh reviewer  - read-only: also blocks commits and other history changes
# Exit 2 = block (stderr is shown to the agent). Exit 0 = allow.
set -uo pipefail

mode="${1:-worker}"
cmd="$(jq -r '.tool_input.command // empty' 2>/dev/null)"
[ -z "$cmd" ] && exit 0

# Canary: a guarded agent runs this first and must see it BLOCKED, which proves the hook is active.
case "$cmd" in *prod-guard-canary*) echo "BLOCKED by prod-guard ($mode): canary OK, guard is active" >&2; exit 2 ;; esac

block() {
  echo "BLOCKED by prod-guard ($mode): $1" >&2
  echo "Workers and judges never change production or GitHub. Put what should happen under Owner actions in your report." >&2
  exit 2
}

# Normalise: one line, squeeze spaces. Check each piece of a compound command.
flat="$(printf '%s' "$cmd" | tr '\n' ' ' | tr -s ' ')"
IFS=$'\n' read -r -d '' -a parts < <(printf '%s' "$flat" | sed -E 's/(&&|\|\||;|\|)/\n/g' && printf '\0')

# Checked on the whole command, before env prefixes like `EXPO_TOKEN=x` are stripped from each part.
printf '%s' "$flat" | grep -qE 'EXPO_TOKEN|\.expo/state\.json' && block "Expo credentials are for the skill's session only"

for p in "${parts[@]}"; do
  p="$(printf '%s' "$p" | sed -E 's/^[[:space:]]+//; s/^(sudo|env [^ ]+=[^ ]+|[A-Z_]+=[^ ]+)[[:space:]]+//')"

  # --- Cloudflare ---------------------------------------------------------
  if printf '%s' "$p" | grep -qE '(^|/| )(npx |bunx |pnpm (dlx |exec )?)?wrangler( |$)'; then
    printf '%s' "$p" | grep -qE 'wrangler +deploy.*--dry-run' && continue
    printf '%s' "$p" | grep -qE 'wrangler +(deploy|publish|delete|rollback)( |$)' && block "wrangler production deploy/delete/rollback"
    printf '%s' "$p" | grep -qE 'wrangler +versions +deploy' && block "wrangler versions deploy shifts production traffic"
    printf '%s' "$p" | grep -qE 'wrangler +secret +(put|delete|bulk)' && block "changing Worker secrets"
    printf '%s' "$p" | grep -qE 'wrangler +(d1|kv|r2|queues|vectorize)' && printf '%s' "$p" | grep -qE -- '--remote|(create|delete|put|execute|migrations +apply|bulk|object +(put|delete))' \
      && ! printf '%s' "$p" | grep -qE -- '--local' && block "writing to remote Cloudflare data"
  fi
  if printf '%s' "$p" | grep -qE '^cf( |$)'; then
    printf '%s' "$p" | grep -qiE '(^| )(deploy|delete|create|update|edit|put|patch|purge|import|rollback|set)( |$)' && block "cf CLI write"
  fi
  if printf '%s' "$p" | grep -qE '(^| )netlify( |$)'; then
    printf '%s' "$p" | grep -qE 'deploy.*--prod|(^| )(env:set|env:unset|sites:delete|link)' && block "Netlify production change"
  fi

  # --- AWS ----------------------------------------------------------------
  if printf '%s' "$p" | grep -qE '(^| )sam( |$)'; then
    printf '%s' "$p" | grep -qE 'sam +(deploy|delete|sync)' && block "sam deploy/delete/sync"
  fi
  if printf '%s' "$p" | grep -qE '(^| )aws( |$)'; then
    # Change sets are the IaC equivalent of a plan: allowed.
    printf '%s' "$p" | grep -qE 'cloudformation +(create|describe|delete|list)-change-set' && continue
    printf '%s' "$p" | grep -qE 'cloudformation +(deploy|execute-change-set|create-stack|update-stack|delete-stack|cancel-update-stack|continue-update-rollback|update-termination-protection)' && block "CloudFormation stack change"
    # Buckets hold user images, so copying out is blocked too.
    printf '%s' "$p" | grep -qE 'aws +s3 +(cp|mv|rm|sync|mb|rb|presign)' && block "S3 object copy/write"
    # Reading user data is not allowed either.
    printf '%s' "$p" | grep -qE 'dynamodb +(scan|query|get-item|batch-get-item|execute-statement)|s3api +get-object|secretsmanager +get-secret-value|ssm +get-parameters?( |$).*--with-decryption' && block "reading user data or secrets"
    printf '%s' "$p" | grep -qE 'aws +[a-z0-9-]+ +(create|delete|put|update|modify|attach|detach|remove|terminate|run|start|stop|invoke|publish|tag|untag|execute|deploy|set|add|associate|disassociate|reboot|restore|enable|disable|admin|reset|rotate|import|register|deregister|revoke|authorize|change|copy|replace|upload|send)' && block "AWS write API"
  fi

  # --- Expo / EAS -----------------------------------------------------------
  # EAS builds are a session step (blairacuda-eas, flow 1.a2). Agents may only read local config.
  # Matches `eas …`, `npx [-y] eas-cli[@v] …`, `bunx`/`pnpm dlx`/`yarn [dlx]`/`npm exec` forms and paths to the binary.
  if printf '%s' "$p" | grep -qE '^((npx|bunx)( +(-y|--yes))? +|pnpm +(dlx|exec) +|yarn +(dlx +)?|npm +exec +(--yes +)?(-- +)?)?([^ ]*/)?(eas|eas-cli(@[^ ]+)?)( |$)'; then
    sub="$(printf '%s' "$p" | sed -E 's/^((npx|bunx)( +(-y|--yes))? +|pnpm +(dlx|exec) +|yarn +(dlx +)?|npm +exec +(--yes +)?(-- +)?)?([^ ]*\/)?(eas|eas-cli(@[^ ]+)?)//' \
      | tr ' ' '\n' | grep -vE '^(-.*)?$' | head -n 1)"
    printf '%s' "$sub" | grep -qE '^(config|diagnostics|whoami|help)$' && continue
    [ -z "$sub" ] && printf '%s' "$p" | grep -qE -- '(^| )(--version|-v|--help|-h)( |$)' && continue
    block "eas ${sub:-command}: EAS builds, submits, updates, credentials and env are for the skill's session only (blairacuda-eas)"
  fi
  # Other launch forms (`npx -p eas-cli eas build`, `node …/eas submit`): block on the subcommand anywhere.
  printf '%s' "$p" | grep -qE '(^|/| )(eas|eas-cli(@[^ ]+)?) +((-[^ ]+ +)*)(build|submit|update|credentials|secret|env|channel|branch|deploy|workflow|device|metadata|project|init|login|logout|webhook|account|upload)([: ]|$)' \
    && block "EAS write: builds, submits, updates, credentials and env are for the skill's session only (blairacuda-eas)"

  # --- Credentials ---------------------------------------------------------
  # Only the session running the skill acts as the bot; agents never touch tokens or repo rules.
  printf '%s' "$p" | grep -qE '(^|/| )blairacuda-(bot|protect|eas)( |$)' && block "bot credentials, EAS builds and repo rules are for the skill's session only"
  printf '%s' "$p" | grep -qE '(^| )gh +auth +(token|login|switch|refresh|setup-git)' && block "GitHub credentials"
  printf '%s' "$p" | grep -qE 'GH_TOKEN|GITHUB_TOKEN' && block "GitHub tokens"

  # --- Git / GitHub -------------------------------------------------------
  # Agents commit locally; the skill's session pushes and opens the PR as the bot after the judge approves.
  if printf '%s' "$p" | grep -qE '(^| )git( |$)'; then
    printf '%s' "$p" | grep -qE 'git( +-[Cc] +[^ ]+)* +push' && block "agents never push; the skill pushes as the bot after the judge approves"
    [ "$mode" = reviewer ] && printf '%s' "$p" | grep -qE 'git( +-[Cc] +[^ ]+)* +(commit|merge|rebase|reset --hard|tag|cherry-pick|am|apply|stash|restore|checkout +--? )' && block "judge is read-only"
    printf '%s' "$p" | grep -qE 'git( +-[Cc] +[^ ]+)* +config( +--[a-z]+)* +user\.' && block "agents don't change the commit identity"
  fi
  if printf '%s' "$p" | grep -qE '(^| )gh( |$)'; then
    printf '%s' "$p" | grep -qE 'gh +(pr|issue) +(create|edit|comment|review|close|reopen|ready|merge|lock|delete)|gh +workflow +(run|enable|disable)|gh +run +(rerun|cancel)|gh +release +(create|delete|edit|upload)|gh +secret|gh +variable +(set|delete)|gh +repo +(create|delete|edit|archive|rename|fork)|gh +api.*(-X|--method) *(PUT|POST|PATCH|DELETE)|gh +api.*(-f|-F|--field|--raw-field|--input)( |=)' && block "GitHub writes are for the skill's session only"
  fi

  # --- Raw HTTP (curl / wget / httpie / fetch scripts) ----------------------
  # Writes are allowed only to local dev servers and preview hosts (*.workers.dev, *.netlify.app deploy previews).
  if printf '%s' "$p" | grep -qE '(^| )(curl|wget|http|https|xh)( |$)'; then
    if printf '%s' "$p" | grep -qiE -- '(-X|--request) *(POST|PUT|PATCH|DELETE)|(^| )(-d|--data[a-z-]*|-F|--form|--json|-T|--upload-file|--post-data|--post-file|--method=(POST|PUT|PATCH|DELETE))( |=|$)|(^| )(http|https|xh) +(POST|PUT|PATCH|DELETE)( |$)'; then
      hosts="$(printf '%s' "$p" | grep -oE 'https?://[^/ "'"'"']+' | sed -E 's|https?://||; s|:[0-9]+$||')"
      [ -z "$hosts" ] && block "HTTP write with no visible URL"
      for h in $hosts; do
        printf '%s' "$h" | grep -qE '^(localhost|127\.0\.0\.1|0\.0\.0\.0|\[::1\])$|\.workers\.dev$|--[a-z0-9-]+\.netlify\.app$' \
          || block "HTTP write to $h (only localhost and preview hosts are allowed)"
      done
    fi
  fi
done
exit 0
