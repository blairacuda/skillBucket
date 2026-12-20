# Web engineer checklist

Domain checks for the **web** area (React web apps such as admin consoles), which the worker meets and the judge scores alongside `review.md`. Each is `pass`, `fail` or `n/a` (with a reason). The rules are in `web-app.md` and `coverage.md`; this list says what evidence shows they were followed. The commands are in **Evidence commands** below; the worker puts their real output under `## Evidence` in the packet, and the judge re-runs W1 to W6 itself.

**Terms.** `APP_DIR` = the app folder the skill passed in. `PREVIEW` = the preview alias URL from **Preview**. **Changed screens** = every page or component file under `APP_DIR/src/` the diff adds or edits, plus the screens that render a changed component or hook. **Public screens** = screens reachable without signing in (login, set-new-password, not found).

## Build and tests
| # | Check | Passes when |
|---|---|---|
| W1 | **typecheck** | `npm run typecheck` exits 0 at the worker's commit. `tsconfig` still has `strict: true`. No new `any`, `as any`, `@ts-ignore` or `@ts-expect-error` in the diff without a comment on the same line saying why. |
| W2 | **lint** | `npm run lint` reports 0 errors, and no warning in a changed file that isn't also reported on `BASE`. The ESLint config keeps the rules in `web-app.md` Lint (if it lacks `jsx-a11y` or `no-console`, the packet lists that under Owner actions, unless this run is the setup run that adds them). No `eslint-disable` added without a reason on the same line. |
| W3 | **coverage** | From **Tests and coverage**: if the repo is enforced (`test.coverage.thresholds.lines` ≥ 85 in `vitest.config.ts`), total lines ≥ 85%; if not, the changed-lines check prints `OK` **and** the total is ≥ the `BASE` total. `blairacuda-coverage-config <WT> --check` exits 0, and `coverage-exemptions.yaml` gains only globs the owner approved in this session (passed in the prompt with the date). No `istanbul ignore`, `c8 ignore` or `v8 ignore` added. |
| W4 | **tests that count** | Every changed screen has a `@testing-library/react` test that renders it and asserts what the user sees and can do (queries by role, label or text, not `getByTestId` for controls; interactions through `user-event`), including its loading, empty and error states. Signed-in screens are rendered with the auth module mocked, once per role that may see them and once for a role that may not. API calls go through `msw` handlers with `onUnhandledRequest: "error"`; no test mocks the component or hook it is named after, calls Cognito, or reaches the network. |
| W5 | **build** | `npm run build` exits 0 at the worker's commit. The packet gives the size of `dist/assets` at `BASE` and at HEAD; a growth over 50 KB gzipped is explained. |
| W6 | **preview** | A preview version was uploaded from the worker's commit, and the judge: got 200 for `/` and for the route of every changed screen; found the preview's asset names equal to its own build of the commit (`SAME-BUILD`); found a new user-visible string from the diff in the preview's JS (quote it); and dumped the DOM of each changed public screen showing the change, and of one changed signed-in route showing the login form (the protected route redirects). Nobody signed in, submitted a form or sent a request other than `GET` to the preview. |

## Auth and data
| # | Check | Passes when |
|---|---|---|
| W7 | **tokens and session** | `cognitoUserPoolsTokenProvider.setKeyValueStorage(sessionStorage)` is set next to `Amplify.configure`, and `git grep -n localStorage -- 'src/*'` in `APP_DIR` shows no auth or token use. Only `src/services/auth.ts` imports `aws-amplify`. If the diff touches auth: a test asserts that logout calls `signOut`, clears the query cache and lands on the login screen; a `NEW_PASSWORD_REQUIRED` challenge leads to the set-new-password screen, never to a `confirmSignIn` with the old password. |
| W8 | **roles** | Every role-gated route, menu item or action added or changed reads the role from the ID token claims through the auth module, and a missing or unknown role sees no admin screen (a test covers it). The packet names, for each gate, the backend handler that enforces the same role (`path:line` in the backend repo or folder); if the backend has no such check, it is a blocking finding and the **backend** area is added. The UI never sends a role or user id the API would trust. |
| W9 | **API client** | `git diff` adds no `fetch(`, `axios` or `XMLHttpRequest` outside `src/services/api.ts`. New endpoints get a typed function in the services layer; the client's timeout and typed error are kept. A screen that calls the API shows its error to the user in plain words with a retry, and a test asserts the 401 (signed out, sent to login) and 403 ("not allowed") paths where the screen can get them. |
| W10 | **config and secrets** | Every `VITE_*` name in `src/` and `.env*` (`git grep -ohE 'VITE_[A-Z0-9_]+'`) is one of the allowed kinds in `web-app.md` Config. No secret, API key or token in any `VITE_*`, `.env*` file, test fixture or the built `dist/` (**Secrets in the build** prints nothing). `.env.production` holds the production public values and no `.env*.local` file is committed. |
| W11 | **security in code** | The diff adds no `dangerouslySetInnerHTML`, `eval(`, `new Function(`, inline `<script>` in `index.html`, or URL built from data without `encodeURIComponent`. New external links have `rel="noopener noreferrer"`. No `console` call or error message includes a token, password or response body. |

## UI and dependencies
| # | Check | Passes when |
|---|---|---|
| W12 | **accessibility** | Every control added or changed has an accessible name and the test finds it by `getByRole(…, { name })` or `getByLabelText`; it works by keyboard (a `user-event` `tab`/`keyboard` test for new forms and dialogs); form errors use `role="alert"` or `aria-live`; new tables use `<th scope>`; new charts have a text or table alternative. If a public screen changed, Lighthouse accessibility on it at `PREVIEW` is ≥ 90. |
| W13 | **design system** | **Design tokens** prints nothing (no hex, `rgb(`, `hsl(` colour, arbitrary Tailwind value or inline style colour added under `src/` outside `src/styles/ds/` and the theme block in `src/index.css`). Files in `src/styles/ds/` are identical to `DS_HOME/web/css/…` or unchanged by the diff (if they were already stale at `BASE`, the packet says so under Owner actions). A value added to the theme block has a comment and an Owner action asking the design system for it. |
| W14 | **dependencies** | Each added or changed package is named in the packet with why it's needed, and `package-lock.json` changed in the same commit. Nothing duplicates the stack in `web-app.md`. No major of React, Vite, Tailwind, TypeScript, Amplify or vitest changes unless `MODE=upgrade`. `npm audit --omit=dev --audit-level=high` reports no high or critical issue that isn't also reported on `BASE`. |
| W15 | **area and stack** | No hosting file (`wrangler.jsonc`, `public/_headers`, `.github/workflows/`) changes unless the infra checklist is also in this task's checklists. No SSR framework, Worker `main` script, other auth library or other host is added. |
| W16 | **upgrade mode** | `MODE=upgrade` only, otherwise `n/a`. The packet lists each upgraded package's old and new version with a link to its release notes or migration guide, each breaking change that touches the app with what was done, and W1 to W6 pass. The diff has no feature change. |

## Evidence commands
Run in `$WT/$APP_DIR`. Reports, coverage and the judge's build go to `$T`, never into the worktree (`node_modules/` and `dist/` are ignored by git; `git status --porcelain` stays empty).

**Setup**
```bash
T=$(mktemp -d); cd "$WT/$APP_DIR"; npm ci
CHECK=$(command -v blairacuda-changed-coverage)
SUB=$APP_DIR   # the app folder relative to the repo root
```

**Typecheck and lint**: `npm run typecheck`, then `npm run lint`. For W2's warnings, run `npx eslint -f unix .` at HEAD and in the `BASE` copy below, and compare the lines for changed files.

**Tests and coverage**
```bash
npm test -- --coverage.reportsDirectory="$T/cov" --coverage.reporter=text-summary \
  --coverage.reporter=json-summary --coverage.reporter=json
jq .total.lines.pct "$T/cov/coverage-summary.json"
# Changed lines are all covered (exits 1 and lists path:line otherwise):
git diff --relative -U0 "$BASE"...HEAD -- '*.ts' '*.tsx' '*.js' '*.jsx' | "$CHECK" "$T/cov/coverage-final.json" src
blairacuda-coverage-config "$WT" --check
# Base total (not needed for enforced repos; 0 if BASE has no vitest):
mkdir "$T/base"; git archive "$BASE" | tar -x -C "$T/base"
( cd "$T/base/$SUB" && npm ci && npx vitest run --coverage --coverage.reportsDirectory="$T/base-cov" --coverage.reporter=json-summary )
jq .total.lines.pct "$T/base-cov/coverage-summary.json"
```

**Build**
```bash
npm run build -- --outDir "$T/dist" --emptyOutDir
du -sk "$T/dist/assets"; gzip -c "$T"/dist/assets/*.js | wc -c
```

**Preview** (worker, once per round, after committing):
```bash
npm run build && npx wrangler versions upload --preview-alias <slug> --message "agent/<slug> $(git rev-parse --short HEAD)"
```
`<slug>` is the branch name without `agent/`. `PREVIEW` is the `https://<slug>-<worker-name>.<subdomain>.workers.dev` URL in the output. Put the full output in the packet's `## Preview` with the commit it was built from. `wrangler deploy`, `wrangler versions deploy` and anything that moves production traffic are forbidden.

**Preview checks** (judge; after **Build**, which gives `$T/dist`):
```bash
curl -sS -o "$T/p.html" -w '%{http_code}\n' "$PREVIEW/"                      # 200
curl -sS -o /dev/null -w '%{http_code}\n' "$PREVIEW<route>"                   # 200, per changed screen
diff <(grep -oE '/assets/[^"]+' "$T/p.html" | sort) <(grep -oE '/assets/[^"]+' "$T/dist/index.html" | sort) && echo SAME-BUILD
for a in $(cd "$T/dist" && ls assets/*.js); do curl -fsS "$PREVIEW/$a"; done | grep -cF '<new user-visible string>'
CHROME=$(command -v google-chrome chromium 2>/dev/null | head -1); : "${CHROME:=/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
"$CHROME" --headless=new --disable-gpu --virtual-time-budget=15000 --dump-dom "$PREVIEW<route>" > "$T/dom.html"
grep -c 'type="password"' "$T/dom.html"   # ≥ 1 for a signed-in route: it redirected to login
```
For a changed public screen, quote the changed text from `$T/dom.html`, and run Lighthouse for W12: `npx --yes lighthouse@12 "$PREVIEW<route>" --only-categories=accessibility --output=json --output-path="$T/lh.json" --quiet --chrome-flags="--headless=new"; jq '.categories.accessibility.score*100' "$T/lh.json"`.

**Design tokens** (W13):
```bash
git diff "$BASE"...HEAD -U0 -- 'src/*.ts' 'src/*.tsx' 'src/*.css' ':!src/styles/ds/*' \
  | grep -E '^\+' | grep -vE '^\+\+\+' \
  | grep -E '#[0-9a-fA-F]{3,8}\b|rgba?\(|hsla?\(|-\[[^]]+\]|style=\{\{[^}]*(color|background)'
```
Hits inside the theme block of `src/index.css` are allowed when commented (W13); `#` hits that are URL fragments are allowed. Anything else is a hard-coded value.
Sync check (`src/styles/ds/` mirrors `DS_HOME/web/css/`; prints nothing when in sync):
```bash
(cd src/styles/ds && find . -name '*.css') | while read -r f; do diff -q "src/styles/ds/$f" "$DS_HOME/web/css/$f"; done
```
`DS_HOME` must be on its default branch with no local changes (`git -C "$DS_HOME" status -sb`); say which commit in the packet.

**Secrets in the build** (W10), each prints nothing:
```bash
grep -rlE 'AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY|sk_live_|ghp_[A-Za-z0-9]{20}|xox[abp]-|client_secret' "$T/dist"
git -C "$WT" ls-files "$SUB" | grep -E '\.env.*\.local$'
```
