# Testing and evidence

A change without evidence is not done. Evidence is **real command output**, trimmed, with the command that produced it.

## Every change
- Run the repo's own checks first: whatever its CI, `package.json` scripts, `Makefile` or README says (lint, format, type check, unit tests). If CI exists, run the same commands CI runs.
- Test the changed behaviour itself, not only that the build passes. Add or update a test when the repo has a test suite.
- Record anything you could not test under **Untested**, with the reason. Never describe an untested change as tested.

## By kind
| Change | Minimum evidence |
|---|---|
| Python / SAM | `ruff format --check`, `ruff check`, `pytest --cov` (coverage per `coverage.md`); `sam validate --lint`; `sam build`; for template changes a CloudFormation **change set** against the live stack (create, describe, delete), with its resource list |
| Expo app | `npm run typecheck`, `npm run lint`, `npm test` (coverage per `coverage.md`), `npx expo-doctor`; an EAS **preview build** that finished, with its build URL (run by the skill's session with `blairacuda-eas` at the worker's commit, flow 1.a2; agents never run `eas`) |
| Marketing site page | a **preview version** loaded with curl showing the change; Lighthouse (mobile) scores for each changed page; a link check over the preview |
| Cloudflare Worker / site config | `wrangler deploy --dry-run`; a **preview version** (`wrangler versions upload --preview-alias <slug>`) loaded with curl, showing the change |
| GitHub Actions | `actionlint` if available; every trigger and every deploy job's environment reasoned through |
| Netlify | a deploy preview URL loaded with curl |
| Docs / config only | the file renders or parses (`jq`, `yq`, a markdown preview) |

## What the judge does with it
The judge re-runs what it can. Output it could have reproduced but did not match fails the change.
