# Backend engineer checklist

Domain checks the worker meets and the judge scores, alongside `review.md`. Each is `pass`, `fail` or `n/a` (with a reason). The rules themselves are in the standards named; this list says what evidence shows they were followed. The commands are in **Evidence commands** below; both agents run them the same way.

## API and handlers
| # | Check | Passes when |
|---|---|---|
| B1 | **thin handler** | Every changed handler only parses, validates, calls a function and returns (`python-backend.md` Handlers). The function doing the work has unit tests that call it directly, without an API Gateway event. |
| B2 | **identity from claims** | Every changed handler takes the caller's identity from `requestContext.authorizer.claims` only. No user id, role or owner from the body, query or path is trusted without checking it against the claims. |
| B3 | **auth tests** | Every changed endpoint has tests asserting 401 with no claims, 403 for a wrong role (if the endpoint checks a role), and 403 or 404 for another user's resource (if it reads or writes one). The role check runs before any data access: the 403 test asserts no table or service call was made. |
| B4 | **input validation** | Every field the changed code reads from the request is checked for type, length and allowed values, and writes reject unknown fields. Tests assert 400 for at least one bad value per new or changed field and for one unknown field. |
| B5 | **responses** | Responses go through the repo's one shared response helper, with the status codes in `python-backend.md` Responses. A test asserts that the 500 body for the changed endpoint contains no exception text, stack trace or internal names. |
| B6 | **logs** | No changed log call writes tokens, emails, receipts, request bodies or other personal data (the judge reads every changed `logger.` / `print` line). Admin actions and deletes log who (claims `sub`), what, target id and result. |
| B7 | **error paths** | Only exceptions the code handles are caught. Each handled AWS error has a test (e.g. `ConditionalCheckFailedException` → 409, a missing item → 404); anything else becomes a logged 500. |
| B8 | **API contract** | Existing response fields, status codes and paths are unchanged, or the packet's Summary lists each breaking change with the clients that call it (app, admin console, site) and how they keep working (e.g. a released app version still in use). New fields are additive. |
| B9 | **bounded lists** | A new or changed list endpoint reads one page (`Limit` set) and returns a cursor for the next one. No endpoint returns "all items". |
| B10 | **runtime secrets** | Secrets are read at runtime through the repo's cached Secrets Manager helper (`secrets.md`). No secret value, or a variable holding one, appears in code, tests, fixtures, `template.yaml` or the packet. |

## Data (DynamoDB)
| # | Check | Passes when |
|---|---|---|
| B11 | **access patterns** | A new table, GSI or item type, or a new way of reading an existing one, is listed in the packet's Summary as access patterns (who reads what, by which key and index), and the keys in the code serve each one with `GetItem` or `Query` (`dynamodb.md`). |
| B12 | **no scans in request paths** | `git diff` adds no `.scan(` or `get_paginator("scan")` in code an API handler can reach. A scan in an offline job (schedule, stream) is paginated and finishes inside the function's `Timeout`, with the packet stating the item count it was sized for. |
| B13 | **safe writes** | Writes that must not overwrite use a `ConditionExpression`; counters and balances use conditional updates; items that change together use `TransactWriteItems`. Each has a test of the condition failing. |
| B14 | **additive schema** | No key schema, key attribute name or existing attribute's type changes, and no LSI is added. Code reading a changed item type handles items written before the change (missing new attributes); a test reads an item in the old shape. A new GSI or table also picks the **infra** area. |
| B15 | **table protection** | Every table the changed code uses still has, in `template.yaml`: `DeletionPolicy: Retain`, `UpdateReplacePolicy: Retain`, point-in-time recovery, and deletion protection for production. New expiring data sets the table's TTL attribute on write. |
| B16 | **fixtures match the template** | Each moto table the changed tests use has the same key schema, attribute definitions and GSIs as that table in `template.yaml` (the judge compares them). New fixtures build the table from `template.yaml`, not from a hand-written schema. |

## Tests and coverage
| # | Check | Passes when |
|---|---|---|
| B17 | **checks re-run** | The judge re-ran **Lint**, **Tests and coverage** and **Build** below, and got the same results as the packet. |
| B18 | **coverage floor** | If the repo is **enforced** (its CI or pytest config has `--cov-fail-under` / `fail_under` of 85 or more): total coverage is ≥ 85%. If not: the changed-lines check passes **and** total coverage is ≥ the base branch's total (both totals from **Tests and coverage**, in the packet's Evidence). |
| B19 | **tests that count** | Every new or changed test asserts behaviour. None mocks the function under test, none has no assertion, none calls real AWS or the network (moto for AWS, `pytest-timeout` set). Tests for error paths and 401/403 exist where B3 and B7 require them. |
| B20 | **exemptions** | `coverage-exemptions.yaml` gains only globs the owner approved in this session (passed in the prompt with the date), and the coverage `omit` config matches the file exactly. |

## Dependency upgrades (`MODE: dependency-upgrade` only; otherwise `n/a`)
| # | Check | Passes when |
|---|---|---|
| B21 | **changelog read** | The packet's Evidence lists, for each upgraded package (or Python), the old and new version, a link to the release notes covering every version in between, each breaking change or deprecation they name, and `grep -rn` output showing whether the repo's source uses each affected API. Every hit is changed or explained. |
| B22 | **pins** | The new version is pinned with `==` in every `requirements*.txt` that lists the package, and the same version everywhere (layer and functions). `pip check` in the fresh environment prints `No broken requirements found.` |
| B23 | **full run** | The whole test suite ran with no `-k`, `-m`, `--deselect` or skipped test files that the base doesn't also skip, and `sam build` succeeded. If the build contains compiled extensions, every one matches the function `Architectures` (**Build** below). |
| B24 | **runtime aligned** | (Python upgrades only.) Every `Runtime:` and `CompatibleRuntimes:` in `template.yaml`, ruff's `target-version`, and the CI `python-version` name the same version, and it is `python3.12`. The infra area was picked too. |

## Evidence commands
Run from `$PY`, the directory holding the backend's `template.yaml` (the repo root or e.g. `backend/`). Nothing is written inside the worktree: the virtualenv, coverage data and build output live in `$T`, so `git status --porcelain` stays empty.

**Setup**
```bash
T=$(mktemp -d); export COVERAGE_FILE="$T/.coverage" PYTHONDONTWRITEBYTECODE=1
python3.12 -m venv "$T/venv"; . "$T/venv/bin/activate"
# Install exactly what the repo's CI installs; if it has no CI:
pip install -r requirements-dev.txt; find src -name requirements.txt -exec pip install -r {} \;
SRC=src          # the dir passed to --cov: the repo's CI value, else src
TESTS=tests/unit # the repo's CI test path; else tests/unit if it exists, else tests
SUB=.            # $PY relative to the repo root (e.g. backend)
CHECK=$(command -v blairacuda-changed-coverage)
```

**Lint**: `ruff format --check src tests` and `ruff check src tests` (or the repo's CI paths).

**Tests and coverage**
```bash
pytest -p no:cacheprovider --cov="$SRC" --cov-report=term-missing --cov-report=json:"$T/head.json" "$TESTS"
jq .totals.percent_covered "$T/head.json"
# Changed lines are all covered (exits 1 and lists path:line otherwise):
git diff --relative -U0 "$BASE"...HEAD -- '*.py' | "$CHECK" "$T/head.json" "$SRC"
# Base total (not needed for enforced repos):
mkdir "$T/base"; git archive "$BASE" | tar -x -C "$T/base"
( cd "$T/base/$SUB" && pytest -p no:cacheprovider --cov="$SRC" --cov-report=json:"$T/base.json" -q "$TESTS" ); jq .totals.percent_covered "$T/base.json"
```

**Build**
```bash
sam validate --lint
sam build --build-dir "$T/build"
# Compiled extensions must match the functions' Architectures (arm64 → "ARM aarch64", x86_64 → "x86-64"):
find "$T/build" -name '*.so*' -type f -exec file {} + | grep -v 'ARM aarch64'   # prints nothing for arm64
```
If `sam build` needs a container because the local Python isn't 3.12, use `--use-container` and say so in Evidence.

**Integration tests** (`tests/integration/`) hit a deployed stage. Agents don't run them; the packet lists them under Untested unless the repo's PR CI runs them.
