# Quality engineer checklist (area: tests)

Domain checks the worker meets and the judge scores, alongside `review.md`. Each is `pass`, `fail` or `n/a` (with a reason). `QE` = `PLUGIN/skills/quality-engineer`. "New tests" = test files or test functions added or changed in `git diff <base>...HEAD`.

| # | Check | Passes when |
|---|---|---|
| Q1 | **asserts behaviour** | Every new test asserts an outcome of the code under test: a return value, a response's status **and** body, a stored or deleted item, a raised error, rendered text or an accessibility label, or a call made across a boundary the code doesn't own (AWS, HTTP, native module). For each handler under test there are tests for its error paths it implements: 400 bad input, 401 no or invalid claims, 403 wrong role, 404, 409. For each other function under test, at least one failure path. |
| Q2 | **no behaviour change** | The diff touches only: test files (`tests/`, `__tests__/`, `conftest.py`, `tests/fixtures/`), test config (`[tool.pytest.ini_options]`, the generated coverage block, `package.json` `jest`/`devDependencies`/`scripts.test`, `requirements-dev.txt`), `coverage-exemptions.yaml`, and in a backfill's final PR the CI test step. Any other changed file is a test seam the task names, and the packet says which. A bug the tests found is not fixed: its test is marked `pytest.mark.xfail(strict=True, reason="bug: …")` or `test.failing(…)`, and the bug is listed under Owner actions. |
| Q3 | **exemptions** | Every entry added or widened in `coverage-exemptions.yaml` is one the owner approved in this session (the prompt's list), with that date. `blairacuda-coverage-config <worktree> --check` exits 0. No new `pragma: no cover`, `istanbul ignore`, `c8 ignore` or `v8 ignore` in source (`coverage-pragma` in the smell scan). |
| Q4 | **coverage, before and after** | The packet has a coverage table per project: lines covered/total and % at the base and at HEAD, measured with the commands in SKILL.md section 5 (base from `git -C <worktree> archive <base>`), plus the % of every file the tests target. The judge re-runs the HEAD measurement and gets the same total (±0.1). Task mode: no project's total and no targeted file's % went down. Backfill: every file the plan targets is ≥ 85% or has an approved exemption; the final PR's project total is ≥ 85%. |
| Q5 | **deterministic and isolated** | The full suite passes **twice in a row** under the isolation env (SKILL.md section 5.4), and the new test files also pass when run alone. AWS is mocked with moto (`mock_aws`), never real; HTTP and native modules are mocked; time is frozen or injected, not slept on. No test depends on another's order or leftover state. |
| Q6 | **fixtures from real schemas** | moto DynamoDB tables are created from the key schema and GSIs in the repo's `template.yaml` (read in the fixture with a loader that ignores CloudFormation tags), or a test asserts the fixture's schema equals the template's. API events come from one helper shaped like an API Gateway REST proxy event with `requestContext.authorizer.claims`. TypeScript fixtures are typed with the app's own types: no `as any`, `@ts-ignore` or `@ts-expect-error` in new tests. Recorded external payloads live in `tests/fixtures/` or `__tests__/fixtures/` and contain no personal data, tokens or real account ids. |
| Q7 | **fast** | Python: `[tool.pytest.ini_options]` has `timeout` between 1 and 30 and `pytest-timeout` is in `requirements-dev.txt`. Jest: `testTimeout` is not raised above 5000. No new test takes over 2 s (`pytest --durations=10`; `jest --verbose` timings). The packet gives the suite's wall time before and after. |
| Q8 | **no smells** | `python3 QE/smell-scan.py <project>` reports nothing on a new test's lines. On a line the scan flags that the judge reads and finds legitimate, the packet explains why. |
| Q9 | **enforcement** (backfill final PR, else `n/a`) | Unless the owner held it: Python CI runs pytest with `--cov=src --cov-fail-under=85`; Jest `package.json` has `jest.coverageThreshold.global.lines: 85` and CI runs `npm test`. A workflow runs the tests on `pull_request`. `coverage-exemptions.yaml` exists (`[]` if empty) and the generated config matches it (Q3). The packet shows the enforced command passing. |
| Q10 | **plan slice** (backfill, else `n/a`) | The PR covers exactly the modules its plan part names (part k of n in the task), and the packet states the project's remaining gap in lines after this PR. |

## Smell scan
`python3 QE/smell-scan.py <project-dir>` prints `<smell>\t<path:line>\t<detail>` lines and a final count. Smells:

| Smell | Meaning |
|---|---|
| `no-assertion` | a test with no `assert`, `pytest.raises`, `.assert_*`/`assert_*`/`expect*` call |
| `mocks-subject` | a test patches a function of the module it is named after and calls that same function (Python), or `jest.mock`s the module it is named after (Jest) |
| `skipped` | `skip`, `skipif`, `.only`, `.todo`, `xit`, `fit` (a `skipif` on a missing env var under `tests/integration/` is allowed) |
| `sleep` | `time.sleep`, `asyncio.sleep(>0)`, or `setTimeout` without `jest.useFakeTimers` |
| `snapshot-only` | a Jest test whose only assertions are snapshots |
| `slow-timeout` | `jest.setTimeout`/`testTimeout` above 5000 |
| `no-timeout` | a Python project without `timeout` (1-30) in `[tool.pytest.ini_options]` |
| `coverage-pragma` | `pragma: no cover`, `istanbul ignore`, `c8 ignore`, `v8 ignore` in source: an exemption outside `coverage-exemptions.yaml` |
