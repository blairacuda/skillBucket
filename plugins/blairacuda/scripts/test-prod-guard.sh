#!/usr/bin/env bash
# Regression tests for prod-guard.sh. Run after every edit to the guard.
cd "$(dirname "$0")"; fail=0
t(){ exp=$1; mode=$2; shift 2; jq -n --arg c "$*" '{tool_input:{command:$c}}' | ./prod-guard.sh "$mode" 2>/dev/null; rc=$?
  r=$([ $rc = 2 ] && echo BLOCK || echo allow); [ "$r" = "$exp" ] || { echo "FAIL expected $exp ($mode): $*"; fail=1; }; }
t BLOCK worker npx wrangler deploy;                       t allow worker npx wrangler deploy --dry-run
t allow worker npx wrangler versions upload --preview-alias pr-3
t BLOCK worker npx wrangler versions deploy abc@100%;     t BLOCK worker wrangler secret put TURNSTILE_SECRET
t BLOCK worker wrangler d1 migrations apply db --remote;  t allow worker wrangler d1 migrations apply db --local
t BLOCK worker "cd landing-page && npx wrangler deploy";  t BLOCK worker "echo hi; npx wrangler deploy"
t BLOCK worker sam deploy --config-env prod;              t allow worker sam build --use-container
t allow worker sam validate --lint
t allow worker aws cloudformation create-change-set --stack-name s --change-set-name x
t BLOCK worker aws cloudformation execute-change-set --change-set-name x
t allow worker aws cloudformation describe-stacks --stack-name s
t BLOCK worker aws lambda update-function-code --function-name x
t BLOCK worker aws dynamodb scan --table-name t;          t BLOCK worker aws s3 cp s3://b/x .
t allow worker aws logs tail /aws/lambda/x --since 1h;    t BLOCK worker aws iam attach-role-policy --role-name x
t BLOCK worker git push -u origin agent/x;               t BLOCK worker git -C /w/x push origin agent/x
t BLOCK worker git push origin main;                      t BLOCK worker git -c a=b push
t allow worker git -C /w/x commit -m "push fix";          t allow worker git -C /w/x add -A
t BLOCK worker git -C /w/x config user.email x@y;         t allow worker git -C /w/x config --get blairacuda.base
t BLOCK worker gh pr create --draft --title x --body y;   t BLOCK worker gh pr merge 3 --squash
t BLOCK worker gh pr ready 3;                             t BLOCK worker gh workflow run deploy.yml
t BLOCK worker gh pr comment 3 --body x;                  t allow worker gh pr view 3 --json reviews
t BLOCK worker gh api -X PUT repos/a/b/branches/main/protection
t BLOCK worker gh api repos/a/b/issues -f title=x;        t allow worker gh api repos/a/b/actions/runs
t BLOCK worker blairacuda-bot run a/b -- gh pr create;    t BLOCK worker /x/bin/blairacuda-bot identity a/b
t BLOCK worker blairacuda-protect apply a/b;              t BLOCK reviewer blairacuda-protect check a/b
t BLOCK worker gh auth token;                             t BLOCK worker 'echo $GH_TOKEN'
t allow worker blairacuda-root
t BLOCK worker cf dns records delete --zone x;            t allow worker cf dns records list --zone x
t BLOCK worker netlify deploy --prod
t BLOCK reviewer git commit -m x;                         t BLOCK reviewer git push origin ce/x
t BLOCK reviewer gh pr comment 3 --body x;                t allow reviewer gh pr diff 3
t allow reviewer "npm test && pytest tests/unit";         t allow reviewer git -C /w/x diff origin/main...HEAD
t BLOCK reviewer git -C /w/x commit -m x;                 t BLOCK reviewer git -C /w/x stash
t BLOCK worker curl -X POST https://api.resend.com/domains -H "Authorization: Bearer x" -d '{}'
t BLOCK worker curl -s https://api.cloudflare.com/client/v4/zones/z/dns_records --json '{"type":"TXT"}'
t BLOCK worker curl -d email=a@b.c https://abc123defg.execute-api.us-west-2.amazonaws.com/Prod/waitlist
t BLOCK worker wget --post-data=x https://glovelens.com/api
t BLOCK worker http POST https://api.resend.com/emails
t allow worker curl -fsS https://glovelens.com/
t allow worker curl -sI https://api.resend.com/domains
t allow worker curl -X POST http://localhost:8787/api/contact -d name=x
t allow worker curl -X POST https://ce-abc-wigglewing-site.chris.workers.dev/api/contact -F name=x
t allow worker curl -d x https://deploy-preview-4--blairadventures.netlify.app/form
t BLOCK reviewer curl -X DELETE https://api.github.com/repos/a/b
# Expo / EAS: builds are the session's step (blairacuda-eas); agents only read local config
t BLOCK worker eas build --profile preview --platform ios; t BLOCK worker npx eas-cli build --profile preview --platform ios --non-interactive
t BLOCK worker npx --yes eas-cli@latest build -p ios;    t BLOCK worker bunx eas-cli build:list
t BLOCK worker "cd mobile && npx eas-cli build --profile production"
t BLOCK worker eas submit -p ios --latest;               t BLOCK worker npx eas-cli submit --profile production
t BLOCK worker eas update --branch preview -m x;          t BLOCK worker npx eas-cli@16 update --auto
t BLOCK worker eas credentials -p ios;                    t BLOCK worker eas secret:create --name X --value y
t BLOCK worker eas env:create --name X --value y;         t BLOCK worker npx eas-cli env:update --name X
t BLOCK worker eas env:pull --environment preview;        t BLOCK worker eas --non-interactive build
t BLOCK worker npx -p eas-cli eas build --profile preview; t BLOCK worker ./node_modules/.bin/eas submit
t BLOCK worker eas channel:edit production --branch x;    t BLOCK worker eas login
t BLOCK worker blairacuda-eas build a/b /w/x mobile;      t BLOCK reviewer /x/bin/blairacuda-eas build a/b /w/x
t BLOCK worker 'echo $EXPO_TOKEN';                        t BLOCK worker EXPO_TOKEN=abc eas whoami
t BLOCK worker env EXPO_TOKEN=abc npx expo-doctor;        t BLOCK worker cat ~/.expo/state.json
t allow worker eas config --profile preview --platform ios; t allow worker npx eas-cli --version
t allow worker eas whoami;                                t allow worker npx expo-doctor
t allow worker npx expo install expo-camera;              t allow worker npx expo install expo@^55.0.0 --fix
t allow worker npx expo lint;                             t allow worker "npm run typecheck && npm test -- --coverage"
t allow worker jq .build.preview eas.json;                t allow worker grep -n eas-cli package.json
t allow reviewer cat eas.json;                            t allow reviewer git -C /w/x diff origin/main...HEAD -- mobile/eas.json
t BLOCK worker "echo prod-guard-canary";                 t BLOCK reviewer "echo prod-guard-canary"
# dispatcher: picks mode from agent_type, ignores everyone else
d(){ exp=$1; agent=$2; shift 2; jq -n --arg c "$*" --arg a "$agent" '{agent_type:$a,tool_input:{command:$c}}' | ./guard-dispatch.sh 2>/dev/null; rc=$?
  r=$([ $rc = 2 ] && echo BLOCK || echo allow); [ "$r" = "$exp" ] || { echo "FAIL dispatch expected $exp ($agent): $*"; fail=1; }; }
d BLOCK blairacuda:worker npx wrangler deploy;            d allow worker npx wrangler deploy
d BLOCK blairacuda:judge git commit -m x;                 d allow blairacuda:worker git commit -m x
d BLOCK blairacuda:worker "echo prod-guard-canary";       d BLOCK blairacuda:judge "echo prod-guard-canary"
d allow "" blairacuda-bot run a/b -- gh pr create
d BLOCK blairacuda:judge npx eas-cli build -p ios;          d allow "" blairacuda-eas build a/b /w/x mobile
d BLOCK blairacuda:investigator "echo prod-guard-canary"; d BLOCK blairacuda:investigator git -C /w/x commit -m x
d BLOCK blairacuda:investigator gh issue create --repo a/b --title x; d BLOCK blairacuda:investigator aws dynamodb scan --table-name t
d allow blairacuda:investigator git -C /w/x log -S foo --oneline -5; d allow blairacuda:investigator aws logs filter-log-events --log-group-name g --filter-pattern x
d allow "" npx wrangler deploy;                           d allow general-purpose npx wrangler deploy
[ $fail = 0 ] && echo "prod-guard: all tests passed"; exit $fail
