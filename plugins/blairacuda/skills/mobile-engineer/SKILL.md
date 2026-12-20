---
name: mobile-engineer
description: Make a change to an Expo app the studio owns (screens, components, navigation, hooks, services, app.json/eas.json config, assets, permissions, bugs and features, Expo SDK and dependency upgrades) the standard way: a worker makes it, a judge checks it against the studio standards with typecheck, lint, jest coverage, expo-doctor and a finished EAS preview build, then a bot opens the PR and it merges when the owner approves. Use when the user types /blairacuda:mobile-engineer <task>, gives a PR or issue on an app repo, or asks for a screen, component, navigation, app config, Expo/React Native bug fix, feature or SDK upgrade in wigglewing or blairacuda repos (GloveLens, GlutenScan, LostPuzzles, design-system components).
argument-hint: "<task> | <PR url or owner/repo#n> | <issue url>  [--repo owner/name] [--app <dir>] [--rounds N]"
---

# /blairacuda:mobile-engineer: worker → judge (with an EAS preview build) → PR as the bot → owner approves → merges

`PLUGIN` = output of `blairacuda-root`.

Read `PLUGIN/flow/engineering.md` and run it exactly, with the argument as the task. This file adds only: section 1 after the flow's step 0.4, section 2 as its step 1.a2, section 3 in upgrade mode. Where they disagree, the flow wins.

## 1. Setup (after flow step 0.4, before 0.5)
1. The **mobile** area is always picked; add any other area the task touches (`standards/areas.md`).
2. **App dir.** `--app <dir>` if given. Otherwise list the folders holding both `eas.json` and `app.json` (or `app.config.ts`/`app.config.js`):
   `git -C <repo clone or WT> ls-files | grep -E '(^|/)eas\.json$' | xargs -n1 dirname`
   One folder → `APP_DIR` = it (`.` for the repo root). Several → pick the one the task names; if it names none, ask one question. None → stop: "no Expo app in <repo>".
3. **SDK and scripts.** From `APP_DIR/package.json`: `SDK` = the major of `dependencies.expo`, and check `scripts.typecheck`, `scripts.lint`, `scripts.test` exist.
   - A missing script, and the task is not itself "add the standard scripts" → stop and tell the owner in one line: `<app> has no <scripts>; run /blairacuda:mobile-engineer add the standard typecheck, lint and test scripts to <repo> <APP_DIR> first.` Don't add them inside a feature PR.
   - Add `app <APP_DIR>, Expo SDK <SDK>` to the flow's one-line start message (0.6). An SDK change never rides along in a feature PR; it is its own run in upgrade mode.
4. **Mode.** The task asks to upgrade the Expo SDK or the app's dependencies → `MODE=upgrade <target SDK>`. The target must be in the task; if it isn't, ask one question. One app per PR: a task naming several apps becomes one run per app. Otherwise `MODE=change`.
5. Continue with flow step 0.5. Extra inputs for the worker and judge (flow 1.a and 1.b): `APP_DIR`, `MODE`, `SDK`, and this line verbatim:
   `The EAS preview build is run by the session after your commit (blairacuda-eas). Never run eas or eas-cli yourself; the judge reads its result in SESSION_EVIDENCE.`

## 2. Session step (flow 1.a2): EAS preview build
Run after every worker round that returned a packet, in `WT` at the worker's commit, and before the judge.
1. `HEAD=$(git -C "$WT" rev-parse HEAD)`. If `HEAD` equals `$(git -C "$WT" rev-parse $BASE)`, the worker committed nothing: `SESSION_EVIDENCE` = `EAS_BUILD: skipped (no commit)`, go to the judge.
2. If an earlier round already built this exact `HEAD`, reuse that round's output as `SESSION_EVIDENCE` and go to the judge.
3. If `APP_DIR/node_modules/expo` is missing in `WT`: `npm ci --prefix "$WT/$APP_DIR"`.
4. Run, with the Bash tool's `run_in_background: true` (a build takes 10 to 40 minutes, longer than a foreground call), and wait for its completion notice:
   `blairacuda-eas build <owner/repo> "$WT" <APP_DIR>`
5. `SESSION_EVIDENCE` = the command's full output, unedited. It ends in `EAS_BUILD: ok` (exit 0) or `EAS_BUILD: failed` (exit 1, with the last 40 log lines).
6. Failed with `blairacuda-eas: AWS profile … is not signed in` → tell the owner `aws sso login --profile blairacuda` and wait for them to say it's done, then run step 4 once more. Failed with `no Expo robot token` → stop the run and give the owner the steps in section 4. Any other failure → run step 4 once more at most; the second result is the evidence either way (flow 1.a2).

## 3. Upgrade mode (`MODE=upgrade <SDK>`)
Passed to the worker as its procedure, in `APP_DIR`, in this order, each step's output in the packet:
1. `npx expo install expo@^<SDK>.0.0 --fix`
2. `npx expo install --fix` until it changes nothing, then `npx expo install --check` (all compatible).
3. `npx expo-doctor`: every check passes.
4. `@wigglewing/design-system`: its `peerDependencies` are satisfied by the new versions (`npm ls --depth=0` shows no `invalid` or `missing` peer).
5. The SDK's release notes and upgrade guide (`https://expo.dev/changelog`, the "Upgrading" section for `<SDK>`) read; every breaking change that touches the app listed in the packet with what was done about it.
6. Typecheck, lint and tests as for any change. No feature changes and no refactors in the same PR.

## 4. Owner setup (state the missing item, with these exact steps, when a run needs it)
- **Expo robot token** (needed for every session step):
  1. On expo.dev, open the Expo account (organization) that owns the app's EAS project → Settings → Robot users → Create robot user, role **Developer**, then Create access token. Every app the skill builds must be owned by that account.
  2. Store it: `aws secretsmanager create-secret --profile blairacuda --region us-west-2 --name wigglewing/expo/robot-token --secret-string <token> --tags Key=owner,Value=wigglewing Key=area,Value=expo`
  3. To rotate later: `aws secretsmanager put-secret-value --profile blairacuda --region us-west-2 --secret-id wigglewing/expo/robot-token --secret-string <new token>`, then revoke the old token on expo.dev.
- **iOS internal-distribution credentials** for the app (a non-interactive build fails without them): the owner runs once, in the app dir, `npx eas-cli build --profile preview --platform ios` interactively and lets EAS create the ad hoc provisioning profile; `npx eas-cli device:create` registers a new test device.
- **Private dependencies on EAS**: an app that installs `@wigglewing/design-system` from GitHub needs its `eas-build-pre-install` script and the EAS env var it reads, available to the `preview` environment. A build log ending in a git/SSH auth error during `npm ci` means this is missing; the owner adds it with `npx eas-cli env:create --environment preview --visibility secret --name <var>`.

## Rules you never bend
- Only `blairacuda-eas` builds, only the `preview` profile, only from this session. Never `production`, never `eas submit`, never `eas update`, never `eas credentials` or `eas env` writes, by anyone in this run.
- The Expo token is never printed, logged, passed to an agent or put in a packet, PR or comment. The build page URL is evidence; the install/artifact URL is not posted.
- Everything else (rounds, PR, auto-merge, exemptions) is exactly `PLUGIN/flow/engineering.md`.
