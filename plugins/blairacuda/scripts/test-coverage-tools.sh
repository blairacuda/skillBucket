#!/usr/bin/env bash
# Regression tests for bin/blairacuda-coverage-config and bin/blairacuda-changed-coverage.
# Builds tiny fixture repos in a temp dir; no network, no installs. Run after every edit to either.
set -u
BIN="$(cd "$(dirname "$0")/../bin" && pwd)"; GEN="$BIN/blairacuda-coverage-config"; CHG="$BIN/blairacuda-changed-coverage"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT; fail=0
# x <expected exit> <name> <command...>: run, compare the exit code, keep output in $T/out
x(){ exp=$1; name=$2; shift 2; "$@" >"$T/out" 2>&1; rc=$?
  [ "$rc" = "$exp" ] || { echo "FAIL $name: exit $rc, expected $exp"; sed 's/^/    /' "$T/out"; fail=1; }; }
has(){ grep -qF -- "$2" "$T/out" || { echo "FAIL $1: output lacks '$2'"; sed 's/^/    /' "$T/out"; fail=1; }; }
g(){ git -C "$1" -c user.name=t -c user.email=t@t "${@:2}" >/dev/null; }

# ---------- generator ----------
R="$T/gen"; mkdir -p "$R/backend/src/fn" "$R/app/src/native" "$R/worker/src/vendor" "$R/web/src"
printf '[project]\nname = "b"\n\n[tool.pytest.ini_options]\ntimeout = 5\n' >"$R/backend/pyproject.toml"
printf '{\n  "name": "app",\n  "jest": {\n    "preset": "jest-expo"\n  }\n}\n' >"$R/app/package.json"
printf '{\n  "name": "w",\n  "devDependencies": {\n    "vitest": "^3.2.0"\n  }\n}\n' >"$R/worker/package.json"
cat >"$R/worker/vitest.config.ts" <<'EOF'
import { defineWorkersConfig } from "@cloudflare/vitest-pool-workers/config";
import coverageFiles from "./coverage-exemptions.vitest.json";
export default defineWorkersConfig({ test: { coverage: { provider: "istanbul", include: coverageFiles.include, exclude: coverageFiles.exclude } } });
EOF
printf '{\n  "name": "web",\n  "devDependencies": {\n    "vite": "^7.0.0",\n    "vitest": "^3.2.0"\n  }\n}\n' >"$R/web/package.json"
cat >"$R/web/vite.config.ts" <<'EOF'
import cov from './coverage-exemptions.vitest.json'
export default { test: { coverage: { provider: 'istanbul', include: cov.include, exclude: cov.exclude } } }
EOF
cat >"$R/coverage-exemptions.yaml" <<'EOF'
- path: backend/src/fn/legacy.py
  reason: retired path
  approved: 2026-12-20
- path: app/src/native/**
  reason: native wrapper
  approved: 2026-12-20
- path: worker/src/vendor/**
  reason: vendored lib
  approved: 2026-12-20
EOF
x 1 "gen --check before first write" "$GEN" "$R" --check; has gen-check-first "worker/coverage-exemptions.vitest.json: would change"
x 0 "gen write" "$GEN" "$R"; has gen-write "3 exemptions, 4 targets"
grep -qF '"src/fn/legacy.py",  # retired path (approved 2026-12-20)' "$R/backend/pyproject.toml" \
  || { echo "FAIL gen pytest omit"; fail=1; }
[ "$(jq -c .jest.coveragePathIgnorePatterns "$R/app/package.json")" = '["/node_modules/","^<rootDir>/src/native/.*$"]' ] \
  || { echo "FAIL gen jest ignore: $(jq -c .jest.coveragePathIgnorePatterns "$R/app/package.json")"; fail=1; }
[ "$(jq -c .exclude "$R/worker/coverage-exemptions.vitest.json")" = '["src/**/__tests__/**","src/**/*.{test,spec}.{js,jsx,ts,tsx}","src/**/*.d.ts","src/vendor/**"]' ] \
  || { echo "FAIL gen vitest exclude: $(jq -c .exclude "$R/worker/coverage-exemptions.vitest.json")"; fail=1; }
[ "$(jq -c .include "$R/web/coverage-exemptions.vitest.json")" = '["src/**/*.{js,jsx,ts,tsx}"]' ] || { echo "FAIL gen vitest include (web)"; fail=1; }
[ "$(jq -c .exemptions "$R/web/coverage-exemptions.vitest.json")" = '[]' ] || { echo "FAIL gen vitest web exemptions"; fail=1; }
cp -R "$R" "$T/gen-snap"
x 0 "gen second run" "$GEN" "$R"; has gen-idem "4 targets"
[ "$(grep -c ': up to date' "$T/out")" = 4 ] || { echo "FAIL gen second run not all up to date"; cat "$T/out"; fail=1; }
diff -r "$R" "$T/gen-snap" >/dev/null || { echo "FAIL gen second run changed files"; fail=1; }
x 0 "gen --check clean" "$GEN" "$R" --check
# --check fails on each kind of drift, and writes nothing
cp "$R/backend/pyproject.toml" "$T/py.bak"; sed -i.x 's/retired path/edited/' "$R/backend/pyproject.toml"
x 1 "gen --check pytest drift" "$GEN" "$R" --check; has gen-py-drift "backend/pyproject.toml: would change"
cp "$T/py.bak" "$R/backend/pyproject.toml"; rm -f "$R/backend/pyproject.toml.x"
jq '.jest.coveragePathIgnorePatterns=["/node_modules/"]' "$R/app/package.json" >"$T/p" && cp "$T/p" "$R/app/package.json"
x 1 "gen --check jest drift" "$GEN" "$R" --check; has gen-jest-drift "app/package.json: would change"
"$GEN" "$R" >/dev/null
jq '.exclude=[]' "$R/worker/coverage-exemptions.vitest.json" >"$T/p" && cp "$T/p" "$R/worker/coverage-exemptions.vitest.json"
cp "$R/worker/coverage-exemptions.vitest.json" "$T/drifted"
x 1 "gen --check vitest drift" "$GEN" "$R" --check; has gen-vt-drift "worker/coverage-exemptions.vitest.json: would change"
cmp -s "$R/worker/coverage-exemptions.vitest.json" "$T/drifted" || { echo "FAIL gen --check wrote a file"; fail=1; }
"$GEN" "$R" >/dev/null; x 0 "gen --check after fix" "$GEN" "$R" --check
# errors: exit 2
cp "$R/worker/vitest.config.ts" "$T/vc.bak"
sed -i.x '/coverage-exemptions.vitest.json/d' "$R/worker/vitest.config.ts"
x 2 "gen vitest config without import" "$GEN" "$R" --check; has gen-vt-noimport "does not import ./coverage-exemptions.vitest.json"
cp "$T/vc.bak" "$R/worker/vitest.config.ts"; sed -i.x 's/exclude: coverageFiles.exclude/exclude: []/' "$R/worker/vitest.config.ts"
x 2 "gen vitest config not using exclude" "$GEN" "$R"; has gen-vt-nouse "never uses coverageFiles.exclude"
cp "$T/vc.bak" "$R/worker/vitest.config.ts"; rm -f "$R/worker/vitest.config.ts.x"
mv "$R/web/vite.config.ts" "$T/vite.bak"
x 2 "gen vitest no config" "$GEN" "$R"; has gen-vt-missing "web/vitest.config.ts: missing"
mv "$T/vite.bak" "$R/web/vite.config.ts"
printf -- '- path: nowhere/x.py\n  reason: r\n  approved: 2026-12-20\n' >>"$R/coverage-exemptions.yaml"
x 2 "gen exemption outside projects" "$GEN" "$R"; has gen-orphan "is not under any Python"
printf -- '- path: ../etc\n  reason: r\n  approved: 2026-12-20\n' >"$R/coverage-exemptions.yaml"
x 2 "gen bad path" "$GEN" "$R" --check
printf -- '- path: a\n  reason: r\n  approved: 20-12-2026\n' >"$R/coverage-exemptions.yaml"
x 2 "gen bad date" "$GEN" "$R" --check
printf '[]\n' >"$R/coverage-exemptions.yaml"; echo '{}' >"$R/app/jest.config.js"
x 2 "gen jest.config file" "$GEN" "$R"; rm "$R/app/jest.config.js"
jq '.devDependencies={"vitest":"1"}' "$R/app/package.json" >"$T/p" && cp "$T/p" "$R/app/package.json"
x 2 "gen jest and vitest in one package" "$GEN" "$R"; has gen-both "both a \"jest\" key and a vitest dependency"
x 2 "gen no repo" "$GEN" "$T/does-not-exist"

# ---------- changed-coverage ----------
C="$T/chg"; mkdir -p "$C/src" "$C/src/__tests__"; g "$C" init -q -b main
printf 'def a():\n    return 1\n' >"$C/src/m.py"
printf 'export function a() {\n  return 1;\n}\n' >"$C/src/w.ts"
g "$C" add -A; g "$C" commit -qm base
printf 'def a():\n    return 1\n\n\ndef b(x):\n    if x:\n        return 2\n    return 3\n' >"$C/src/m.py"
printf 'export function a() {\n  return 1;\n}\nexport function b(x: number) {\n  if (x) {\n    return 2;\n  }\n  return 3;\n}\n' >"$C/src/w.ts"
printf 'export const t = 1;\n' >"$C/src/__tests__/w.test.ts"; printf 'export const n = 1;\n' >"$C/src/new.ts"
g "$C" add -A; g "$C" commit -qm change
py(){ printf '{"meta":{},"totals":{},"files":{"src/m.py":{"missing_lines":[%s],"executed_lines":[]}}}' "$1" >"$T/py.json"; }
ist(){ # ist <count for "return 2" line 7> <include src/new.ts: 1|0>; absolute paths as vitest writes them
  W="$(cd "$C" && pwd -P)"; jq -n --arg w "$W/src/w.ts" --arg n "$W/src/new.ts" --argjson c "$1" --argjson inc "$2" '
    {($w): {path: $w, statementMap: {"0":{start:{line:2,column:2},end:{line:2,column:11}},
       "1":{start:{line:5,column:2},end:{line:7,column:3}}, "2":{start:{line:6,column:4},end:{line:6,column:13}},
       "3":{start:{line:6,column:4},end:{line:6,column:13}}, "4":{start:{line:8,column:2},end:{line:8,column:11}}},
       s: {"0":1,"1":2,"2":$c,"3":0,"4":1}, fnMap:{}, f:{}, branchMap:{}, b:{}}}
    + (if $inc == 1 then {($n): {path: $n, statementMap: {"0":{start:{line:1,column:0},end:{line:1,column:19}}}, s: {"0":1}, fnMap:{}, f:{}, branchMap:{}, b:{}}} else {} end)' >"$T/ist.json"; }
diffpy(){ git -C "$C" diff --relative -U0 main~1...main -- '*.py'; }
diffjs(){ git -C "$C" diff --relative -U0 main~1...main -- '*.ts' '*.tsx'; }
chkpy(){ diffpy | (cd "$C" && "$CHG" "$1" src); }
chkjs(){ diffjs | (cd "$C" && "$CHG" "$1" src); }

py ""; x 0 "chg pytest all covered" chkpy "$T/py.json"; has chg-py-ok "OK: every changed line in src/ is covered"
py "7"; x 1 "chg pytest missed line" chkpy "$T/py.json"; has chg-py-miss "src/m.py:7"
py "2"; x 0 "chg pytest miss on unchanged line" chkpy "$T/py.json"
echo '{"meta":{},"totals":{},"files":{}}' >"$T/py0.json"
x 1 "chg pytest file not measured" chkpy "$T/py0.json"; has chg-py-unmeasured "src/m.py: not measured by coverage"

# line 6 (return 2) has two statements; it is covered when either ran (the first one's count is the argument)
ist 1 1; x 0 "chg istanbul all covered" chkjs "$T/ist.json"; has chg-ist-ok "OK: every changed line"
ist 0 1; x 1 "chg istanbul missed line" chkjs "$T/ist.json"; has chg-ist-miss "src/w.ts:6"
grep -q 'src/w.ts:[5789]' "$T/out" && { echo "FAIL chg istanbul reported a covered line"; cat "$T/out"; fail=1; }
grep -q '__tests__' "$T/out" && { echo "FAIL chg istanbul reported a test file"; fail=1; }
ist 1 0; x 1 "chg istanbul file not measured" chkjs "$T/ist.json"; has chg-ist-unmeasured "src/new.ts: not measured by coverage"
echo '{"x":1}' >"$T/bad.json"; x 2 "chg unknown json shape" sh -c "echo | '$CHG' '$T/bad.json' src"
x 2 "chg no args" "$CHG"

[ $fail = 0 ] && echo "test-coverage-tools: OK"; exit $fail
