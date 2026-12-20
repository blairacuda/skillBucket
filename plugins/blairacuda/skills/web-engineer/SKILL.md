---
name: web-engineer
description: Make a change to a React web app the studio owns (today the GloveLens admin console; pages, components, routes, hooks, API calls, Cognito sign-in and roles, forms, tables, charts, bugs, features and dependency upgrades) the standard way. A worker makes it, a judge checks it against the studio standards with typecheck, lint, vitest coverage (85% floor), a build and a Cloudflare preview version it loads itself, then a bot opens the PR and it merges when the owner approves. Use when the user types /blairacuda:web-engineer <task>, gives a PR or issue on a web app, or asks for a screen, component, admin console or dashboard change, a React/Vite/Tailwind bug fix or feature, or a web dependency upgrade in wigglewing or blairacuda repos. Static marketing pages belong to blairacuda:marketing-site; Expo apps to blairacuda:mobile-engineer; hosting, headers and CI to blairacuda:cloud-engineer.
argument-hint: "<task> | <PR url or owner/repo#n> | <issue url>  [--repo owner/name] [--app <dir>] [--rounds N]"
---

# /blairacuda:web-engineer: worker → judge (with a preview version) → PR as the bot → owner approves → merges

`PLUGIN` = output of `blairacuda-root`. `DS_HOME` = `$DESIGN_SYSTEM_HOME`, or `~/projects/designSystem`; nothing in it is ever written by this skill or its agents.

Read `PLUGIN/flow/engineering.md` and run it exactly, with the argument as the task. This file adds only section 1, after the flow's step 0.4. Where they disagree, the flow wins.

## 1. Setup (after flow step 0.4, before 0.5)
1. The **web** area is always picked; add any other area the task touches (`standards/areas.md`), e.g. **infra** for `wrangler.jsonc`, `public/_headers` or `.github/workflows/`, **backend** when a role gate needs an API check that doesn't exist yet.
2. **App dir.** `--app <dir>` if given. Otherwise list the folders holding a Vite config:
   `git -C <repo clone or WT> ls-files | grep -E '(^|/)vite\.config\.(ts|mts|js|mjs)$' | xargs -n1 dirname`
   Keep those whose `package.json` has `react` in `dependencies` and no `expo`. One → `APP_DIR` = it (`.` for the repo root). Several → the one the task names; if it names none, ask one question. None → stop: "no React web app in <repo>".
3. **Stack check** (flow 0.4 for the web area), from `APP_DIR`:
   - `package.json` has `react`, `vite`, `typescript` and `tailwindcss`, and no `next`, `@remix-run/*` or `expo`. Otherwise stop and ask the owner; don't adapt the standards.
   - `APP_DIR/wrangler.jsonc` (or `.json`/`.toml`) exists with an `assets` block. If not, stop and tell the owner in one line: `<app> isn't served as Cloudflare Workers static assets; run /blairacuda:cloud-engineer move <repo> <APP_DIR> to Workers static assets first.`
   - `scripts.typecheck`, `scripts.lint`, `scripts.test` and `scripts.build` exist and `vitest` is a dev dependency. If not, and the task is not itself the setup, stop and tell the owner in one line: `<app> has no <missing>; run /blairacuda:web-engineer add the standard scripts, lint config and vitest setup to <repo> <APP_DIR> first.` Don't add them inside a feature PR.
4. **Mode.** The task asks to upgrade a major of React, Vite, Tailwind, TypeScript, Amplify or vitest → `MODE=upgrade <package> <target>`; the target must be in the task, else ask one question. One package family per PR. Otherwise `MODE=change`.
5. Add `app <APP_DIR>` to the flow's one-line start message (0.6).
6. Extra inputs for the worker and the judge (flow 1.a and 1.b): `APP_DIR`, `MODE`, `DS_HOME`, and these lines verbatim:
   - `The worker uploads the preview version itself (checklist Preview). Nobody in this run signs in to the app, enters credentials, creates Cognito users, submits a form on the preview or sends it anything but GET. Signed-in screens are proved by component tests.`
   - `The judge needs headless Chrome for the preview DOM check; if none is found, W6 fails with "Chrome not found" under Owner actions.`
7. This skill has no session step (flow 1.a2).

## Rules you never bend
- Nobody in a run signs in to a deployed or preview app, uses real admin credentials, or creates or changes Cognito users or app clients. The owner signs in to a preview themselves if they want to.
- Only `wrangler versions upload --preview-alias`. Never `wrangler deploy`, `wrangler versions deploy`, or anything that moves production traffic; merging deploys through the repo's workflow.
- Hosting, headers and CI are the **infra** area, never changed under the web checklist alone.
- Only the owner approves a coverage exemption, in this session (flow section 5). Everything else is exactly `PLUGIN/flow/engineering.md`.
