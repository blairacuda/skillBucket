# Areas

How the engineering flow (`flow/engineering.md`) decides which checklists and standards a task gets. Each kind of change has **exactly one** owning area. A task that touches several areas is one PR, and the judge scores every area's checklist.

**Always**, whatever the areas: `github.md`, `testing.md`, `secrets.md`.

| Area | Owning skill | Canonical stack | The task touches it when it changes… | Checklist | Standards |
|---|---|---|---|---|---|
| infra | `blairacuda:cloud-engineer` | AWS SAM; Cloudflare Workers + wrangler; GitHub Actions | how something runs or ships: `template.yaml` resources and IAM, `samconfig.toml`, `wrangler.jsonc`, `_headers`, routes, DNS, `.github/workflows/`, Worker code (a site's `worker/` or API), Netlify config | `skills/cloud-engineer/checklist.md` | `aws.md`, `cloudflare.md`, `deploy.md`, `email.md` (each only if touched), `coverage.md` (Worker code) |
| backend | `blairacuda:backend-engineer` | Python 3.12 Lambda + SAM, DynamoDB, Cognito | Lambda handler code and its tests (`src/`, `backend/src/`, `tests/`), API behaviour, auth, DynamoDB access patterns or schema | `skills/backend-engineer/checklist.md` | `python-backend.md`, `dynamodb.md`, `aws.md`, `coverage.md` |
| mobile | `blairacuda:mobile-engineer` | Expo + EAS + TypeScript, `@wigglewing/design-system` | an Expo app: `app.json`, `eas.json`, `App.tsx`, the app's `src/`, assets, native config | `skills/mobile-engineer/checklist.md` | `expo.md`, `coverage.md` |
| site | `blairacuda:marketing-site` | static HTML/CSS (+ minimal JS) on Cloudflare Workers static assets | what a site shows: HTML, CSS, images, copy, SEO/meta, accessibility, page performance | `skills/marketing-site/checklist.md` | `sites.md` |
| web | `blairacuda:web-engineer` | React + Vite + TypeScript strict + Tailwind on Cloudflare Workers static assets, Cognito (Amplify v6 auth), vitest | a React web app (e.g. `admin-console/`): its `src/`, `index.html`, `vite.config.ts`, `vitest.config.ts`, `package.json`, `.env.production`, `src/styles/ds/` | `skills/web-engineer/checklist.md` | `web-app.md`, `coverage.md` |
| tests | `blairacuda:quality-engineer` | the area's own test stack | tests only, with no behaviour change: adding missing tests, coverage backfill, flaky test fixes | `skills/quality-engineer/checklist.md` | `coverage.md` plus the standards of the area under test |

## Rules
- A path that fits two rows belongs to the more specific one: a Lambda's function definition in `template.yaml` is **infra**, its handler is **backend**; a site's `worker/` is **infra**, its pages are **site**.
- A web app's `wrangler.jsonc`, `public/_headers` and workflows are **infra**; its `src/` is **web**. A React app is **web**, a static HTML site is **site**.
- D1 schema and migrations: **infra** (with `d1.md`).
- designSystem's `src/`: **mobile** (it is consumed by the Expo apps) plus **site** for its `web/` output.
- A checklist file that doesn't exist yet means that area's skill isn't built: stop and tell the owner which area is missing. Don't run the task without it.
- A repo whose code for an area isn't on the canonical stack (e.g. native Swift, a site framework): stop and ask the owner. Don't adapt.
