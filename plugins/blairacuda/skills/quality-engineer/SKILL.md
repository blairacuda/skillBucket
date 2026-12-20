---
name: quality-engineer
description: Add, fix or backfill tests in any repo the studio owns, with no behaviour change, the standard way. A worker writes the tests, a judge checks them against the studio standards and the tests checklist, then a bot opens the PR and it merges when the owner approves. Three modes. A task (add tests for X, fix flaky test Y). backfill <owner/repo> [area] measures line coverage per project against the 85% floor, writes the missing tests in one or more ordered PRs, and turns on CI enforcement in the last one. audit [owner/repo] is a read-only table of coverage and test smells with no PR. Use when the user types /blairacuda:quality-engineer <task> | backfill <owner/repo> [area] | audit [owner/repo], gives a tests-only PR or issue, or asks about test coverage, missing tests, flaky tests or test quality in wigglewing or blairacuda repos. Changes that alter behaviour belong to the area's own skill.
argument-hint: "<task> | <PR or issue> | backfill <owner/repo> [backend|mobile|worker|web] [--hold-enforcement] | audit [owner/repo]   [--repo owner/name] [--rounds N]"
---

# /blairacuda:quality-engineer: tests only → worker → judge → PR as the bot → owner approves → merges

`PLUGIN` = output of `blairacuda-root`. `QE` = `PLUGIN/skills/quality-engineer`. `GEN` = `blairacuda-coverage-config` (on PATH). `SCAN` = `python3 QE/smell-scan.py`. `TMP` = `$(mktemp -d)`, made once per run: every coverage file, report, venv and measurement checkout goes there, never into a repo or this folder.

## 0. Pick the mode
1. First word `audit` → section 4. It never runs the flow.
2. First word `backfill` → section 3.
3. Anything else (a task, a PR, an issue) → section 2.

## 1. Projects and the area under test
A **project** is one folder with its own test runner. Its area under test sets the test stack and the extra standards:

| Area under test | A project is a folder with | Test stack | Extra standards |
|---|---|---|---|
| backend | `template.yaml` and Python in `src/` | pytest, pytest-cov, pytest-timeout, moto; config in `pyproject.toml` `[tool.pytest.ini_options]`; dev deps in `requirements-dev.txt` | `python-backend.md`, `aws.md`, `dynamodb.md` (if the code under test uses DynamoDB) |
| mobile | `package.json` with an `expo` dependency, or named `@wigglewing/design-system` (its `src/`) | jest, jest-expo, @testing-library/react-native; config in the `package.json` `"jest"` key; `npm test` = `jest --coverage` | `expo.md` |
| worker | `wrangler.jsonc` or `wrangler.toml` with a `main` script, and its own `package.json` | vitest, `@cloudflare/vitest-pool-workers` (tests run in the Workers runtime with local bindings from the wrangler config), `@vitest/coverage-istanbul`; config in `vitest.config.ts` (`defineWorkersConfig`) importing the generated `coverage-exemptions.vitest.json`; `npm test` = `vitest run --coverage` | `cloudflare.md` |
| web | `package.json` with `vite` and `vitest` in `devDependencies` and a React app in `src/` (no wrangler `main` script) | vitest, `@vitest/coverage-istanbul` and the DOM test libraries `web-app.md` names; config in `vitest.config.ts` importing the generated `coverage-exemptions.vitest.json`; `npm test` = `vitest run --coverage` | `web-app.md` |

Rules:
1. Areas for the flow: **tests** only. Never pick the area under test (its checklist scores behaviour changes); add its extra standards to `STANDARDS` with `coverage.md`. A change under `.github/workflows/` (section 3.6 d) also picks **infra**.
2. A folder that matches both worker and web is a **worker**. Worker tests never call production bindings, Turnstile or email: they use the pool's local bindings and stub outbound `fetch` (`cloudflare.md`).
3. A project on the area's canonical stack (`areas.md`) but not on its test stack (jest config in a `jest.config.*` file, no `pyproject.toml`, missing pytest-cov or pytest-timeout, a Worker or web app with no vitest, coverage provider `v8` instead of istanbul, a `vitest.config.ts` that doesn't import `coverage-exemptions.vitest.json`, suites that fail to start) is moved onto the test stack by its first PR, as test setup. That is allowed by checklist Q2 and is that PR's first commit.
4. Code not on the canonical stack (native Swift, a site framework) is not a project: stop and ask the owner in backfill and task mode (flow 0.4); in audit, list it as `off-stack`.

## 2. Task mode
1. Read `PLUGIN/flow/engineering.md` and run it exactly, with the argument as the task and the areas from section 1.
2. Extra inputs for the worker and the judge: "mode: task", the command `blairacuda-coverage-config` and the path `QE/smell-scan.py`, and section 5 of this file (the measuring commands), quoted.

## 3. Backfill mode: `backfill <owner/repo> [area] [--hold-enforcement]`
1. **Measure** the default branch (section 5) for every project of the given area, or of every area in section 1 if none is given. Keep the output unedited as `MEASURE`.
2. **Open backfill PRs:** `gh pr list --repo <owner/repo> --state open --search "head:agent/backfill-" --json headRefName,title`. Modules named in an open one's title are not planned again.
3. **Plan** each project below 85%. `GAP` = ceil(0.85 × total lines) − covered lines.
   - A **module** is the first folder under `src/` (`src/functions/<name>`, `src/layers/<name>`, `src/screens`); files directly in `src/` form the module `src/*`. Rank modules by uncovered lines, most first.
   - `GAP` ≤ 500: one PR, which is the final PR.
   - `GAP` > 500: fill parts greedily in ranked order, each covering at most 500 uncovered lines (a module bigger than that is a part on its own), until the parts cover `GAP`. Parts 1 to n−1 are run now, each from the default branch. Part n is the final PR and is run only when 1 to n−1 have merged: the owner re-runs this command, and it measures and plans again.
   - All projects ≥ 85% and not enforced (Q9) and no `--hold-enforcement`: one final PR that only turns on enforcement.
4. **Tell the owner the plan**, then continue (it is not a gate):
   ```
   Backfill <owner/repo> <area> <project>: <pct>% (<covered>/<total> lines), floor 85%, gap <GAP> lines, <n> PR(s).
   1/<n> <module>, <module> · <uncovered> lines · now
   <n>/<n> final: <modules> + enforcement · after 1-<n-1> merge
   ```
5. **Run the flow** (`PLUGIN/flow/engineering.md`, exactly) once per part to run now, one after another:
   - Task: `Backfill tests <project> part <k> of <n>: <modules>. Tests only. Bring each listed file to ≥ 85% lines, or request an exemption (flow section 5).` followed by the plan's file list (file, %, uncovered lines). The final PR adds: `Bring <project> to ≥ 85% and turn on enforcement as SKILL.md section 3.6 says.`, or with `--hold-enforcement`: `Do 3.6 a and b only; hold enforcement.`
   - Slug: `backfill-<area>-<k>of<n>` (a second project in the same area: `backfill-<area>-<project folder>-<k>of<n>`).
   - Extra inputs for the worker and the judge: "mode: backfill", `MEASURE`, the plan, this file's sections 3.6 and 5 quoted, and the command `blairacuda-coverage-config` and the path `QE/smell-scan.py`.
6. **Final PR**, done by the worker in that PR:
   a. `coverage-exemptions.yaml` at the repo root, with only owner-approved entries (`[]` if none).
   b. `GEN <worktree>` run and its output files committed; `GEN <worktree> --check` exits 0.
   c. Python: the CI pytest command has `--cov=src --cov-fail-under=85`. Jest: `package.json` `jest.coverageThreshold.global.lines` is `85` (other threshold keys unchanged) and CI runs `npm test`. Vitest: `vitest.config.ts` has `test.coverage.thresholds.lines: 85` (other threshold keys unchanged) and CI runs `npm test`.
   d. No workflow in `.github/workflows/` runs the project's tests on `pull_request`: add `.github/workflows/tests.yml` that does, on `pull_request` and on push to the default branch, installing the way section 5.2 does and running the enforced command. This picks the **infra** area too.
   e. Evidence: the enforced command's real output, passing.

## 4. Audit mode: `audit [owner/repo]`, read-only
1. Repos: the argument, or with none every repo from `gh repo list wigglewing --no-archived --limit 200 --json nameWithOwner -q '.[].nameWithOwner'` and the same for `blairacuda`.
2. For each repo: check it out (5.1), find its projects and off-stack code (section 1), install and measure each project (5.2 to 5.4), run `SCAN <project>`, run `GEN <checkout> --check`, and read enforcement from `.github/workflows/` and `package.json` (Q9).
3. Print exactly these two tables and the next-step lines, nothing else:
   ```
   ## Coverage audit <YYYY-MM-DD>
   | Repo | Project | Area | Lines | Status | Enforced | Config |
   |---|---|---|---|---|---|---|
   | owner/repo | backend/ | backend | 93.1% (189/203) | ok | no | not generated |

   | Repo | Project | Smell | Where |
   |---|---|---|---|
   | owner/repo | backend/ | no-timeout | pyproject.toml:1 |

   Next: /blairacuda:quality-engineer backfill owner/repo backend
   ```
   - Status: `ok` (≥ 85%), `below: gap <n> lines`, `tests failing: <n>`, `suites fail to run: <first error line>`, `no tests`, `not measured: <reason>`, `off-stack: <what>`.
   - Enforced: `yes` (Q9 met), `local only` (threshold set but no CI runs it), `no`, or `yes, <n>%` for a different floor.
   - Config: `generated` (`GEN --check` exits 0), `stale` (exits 1), `not generated` (no `coverage-exemptions.yaml`), `error: <message>` (exits 2).
   - One `Next:` line per repo and area with a project not `ok` or not enforced.
4. Remove every checkout (`git -C "$B" worktree remove --force "$M"`) and `TMP`. No PR, comment, branch or file anywhere else.

## 5. Measure
Used by sections 3 and 4, and quoted to the worker and the judge for checklist Q4.
1. **Checkout** of the default branch, outside every repo:
   ```
   B="${BLAIRACUDA_WORK:-$HOME/.blairacuda/work}/<owner>__<repo>/base"
   [ -d "$B/.git" ] || gh repo clone <owner/repo> "$B" -- --quiet
   git -C "$B" fetch --quiet --prune origin && git -C "$B" remote set-head origin --auto >/dev/null
   M="$TMP/<repo>"; git -C "$B" worktree add --quiet --detach "$M" origin/HEAD
   ```
   The worker and the judge measure their worktree for HEAD, and the base with `mkdir "$TMP/base" && git -C <worktree> archive <base> | tar -x -C "$TMP/base"`, reusing the worktree's installed dependencies (`ln -s <worktree>/<project>/node_modules`, or the same venv).
2. **Install** the way the repo's CI does. Without CI: Python `python3.12 -m venv "$TMP/venv-<project>" && "$TMP/venv-<project>/bin/pip" install -q -r requirements-dev.txt pytest-cov pytest-timeout`; Jest and Vitest `npm ci`. A Vitest project without `@vitest/coverage-istanbul` installed is `not measured: no @vitest/coverage-istanbul` (adding it is the first PR's test setup, rule 1.3). A failed install is `not measured: install failed (<first error line>)`.
3. **Run** in the project folder, under the isolation env (5.4):
   - Python: `COVERAGE_FILE="$TMP/<project>.cov" <venv>/bin/python -m pytest -q -p no:cacheprovider --cov=src --cov-report=json:"$TMP/<project>.json"`
     - total: `jq -r '.totals | "\(.covered_lines) \(.num_statements) \(.percent_covered_display)"' "$TMP/<project>.json"`
     - files below 85%, most uncovered first: `jq -r '.files | to_entries[] | select(.value.summary.percent_covered < 85) | [.value.summary.missing_lines, (.value.summary.percent_covered | floor), .key] | @tsv' "$TMP/<project>.json" | sort -rn`
   - Jest: `npx jest --ci --coverage --coverageDirectory="$TMP/<project>" --coverageReporters=json-summary --coverageReporters=json --collectCoverageFrom='src/**/*.{ts,tsx}' --collectCoverageFrom='!src/**/__tests__/**' --collectCoverageFrom='!src/**/*.d.ts'`
     - total: `jq -r '.total.lines | "\(.covered) \(.total) \(.pct)"' "$TMP/<project>/coverage-summary.json"`
     - files below 85%: `jq -r 'del(.total) | to_entries[] | select(.value.lines.pct < 85) | [(.value.lines.total - .value.lines.covered), (.value.lines.pct | floor), .key] | @tsv' "$TMP/<project>/coverage-summary.json" | sed "s|$PWD/||" | sort -rn` (jest reports absolute paths; the `sed` makes them project-relative)
   - Vitest (worker and web): `npx vitest run --coverage.enabled --coverage.provider=istanbul --coverage.reporter=json-summary --coverage.reporter=json --coverage.reportsDirectory="$TMP/<project>" --coverage.reportOnFailure --coverage.thresholds.lines=0 --coverage.include='src/**/*.{js,jsx,ts,tsx}'`
     - total and files below 85%: the same two `jq` commands as Jest, on `$TMP/<project>/coverage-summary.json` (same shape, absolute paths).
   - Changed lines (task mode and every PR not yet enforced, `coverage.md`): from the project folder, `git diff --relative -U0 <base>...HEAD -- '*.py' | blairacuda-changed-coverage "$TMP/<project>.json" src` for Python, and `git diff --relative -U0 <base>...HEAD -- '*.ts' '*.tsx' '*.js' '*.jsx' | blairacuda-changed-coverage "$TMP/<project>/coverage-final.json" src` for Jest and Vitest (istanbul JSON, detected by shape). Exit 0 = every changed source line ran.
   - Exemptions apply through the generated config (`[tool.coverage.run] omit`, `coveragePathIgnorePatterns`, `coverage.exclude` from `coverage-exemptions.vitest.json`). A non-zero exit from an existing coverage threshold is not a failure; failing tests are (`tests failing: <n>`), and so are suites that don't start.
4. **Isolation env**, for every test run: prefix the command with `env -u AWS_PROFILE AWS_ACCESS_KEY_ID=testing AWS_SECRET_ACCESS_KEY=testing HTTP_PROXY=http://127.0.0.1:9 HTTPS_PROXY=http://127.0.0.1:9 NO_PROXY=`. A test that needs the network or real AWS fails under it. Inside the Workers pool the proxy env doesn't reach `fetch`: Worker tests stub outbound `fetch` themselves (rule 1.2), and the judge reads them for it (Q5).

## Coverage config: how it is generated
`coverage-exemptions.yaml` (repo root, format in `coverage.md`) is the only list. `GEN <repo>` is the only writer of the config made from it, and `GEN <repo> --check` writes nothing, prints a diff and exits 1 if anything would change (2 on an error). Paths in the YAML are repo-relative and go to the deepest project containing them, with the project folder stripped.
- **pytest-cov:** every `pyproject.toml` with `[tool.pytest.ini_options]` gets one marked block, `[tool.coverage.run]` with `source = ["src"]` and `omit = [<globs>]`, between `# BEGIN coverage-config` and `# END coverage-config`. Another `[tool.coverage.run]` table is an error: move its settings to `[tool.coverage.report]`.
- **jest:** every `package.json` with a `"jest"` key gets `collectCoverageFrom` = `["src/**/*.{ts,tsx}", "!src/**/__tests__/**", "!src/**/*.d.ts"]` and `coveragePathIgnorePatterns` = `["/node_modules/", "^<rootDir>/<glob as regex>$", …]`. A `jest.config.*` file is an error: move it into `package.json`.
- **vitest:** every `package.json` with `vitest` in `devDependencies` (or `dependencies`) gets a generated `coverage-exemptions.vitest.json` beside it: `include` = `["src/**/*.{js,jsx,ts,tsx}"]`, `exclude` = `["src/**/__tests__/**", "src/**/*.{test,spec}.{js,jsx,ts,tsx}", "src/**/*.d.ts", <globs>…]`, and the exemptions with reasons. `vitest.config.ts` (or `vite.config.ts` without one) is never generated; it must contain `import coverageFiles from "./coverage-exemptions.vitest.json";` and `coverage: { provider: "istanbul", include: coverageFiles.include, exclude: coverageFiles.exclude }`. Without that, `GEN` exits 2 and names the line to add. A `package.json` with both a `jest` key and vitest is an error.

## Output
Task and backfill: what the flow returns (PR URL, one-line summary, Owner actions), and for backfill the plan from 3.4 first. Audit: the tables from 4.3.

## Rules you never bend
- Tests only. Behaviour changes, and fixes for bugs the tests find, go to the area's own skill; the bug is listed under Owner actions.
- Exemptions are approved only by the owner in this session (flow section 5). Nobody hand-edits the generated coverage config.
- Coverage numbers come from real command output in this run, never from memory, a README or an old report.
- Audit writes nothing outside `TMP` and leaves no worktree behind.
- Enforcement is turned on only in a backfill's final PR, and only with the project at ≥ 85% on real output.
