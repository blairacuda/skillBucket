#!/usr/bin/env python3
"""Scan one project's tests for the smells in checklist.md (Q8).

Usage: python3 smell-scan.py <project-dir>

A project is a folder with pyproject.toml/requirements-dev.txt and tests/ (Python)
or a package.json (Jest or Vitest: test files *.test.* or *.spec.* with a
.ts/.tsx/.js/.jsx/.mts/.mjs extension, anywhere outside node_modules).
Prints one line per finding, sorted:  <smell>\t<path:line>\t<detail>
then a last line:  smell-scan: <n> findings in <m> test files
Paths are relative to <project-dir>. Always exits 0 unless the folder is missing (2).
Static and conservative: it flags; a human or the judge reads the flagged line.
"""

import ast
import os
import re
import sys

SKIP_DIRS = {".git", "node_modules", ".venv", "venv", "dist", "build", "coverage",
             "ios", "android", ".expo", "__pycache__", ".aws-sam", ".wrangler"}
PY_SKIP = re.compile(r"@pytest\.mark\.(skip|skipif)\b|pytest\.skip\(|@unittest\.skip")
PY_SLEEP = re.compile(r"\btime\.sleep\(|\basyncio\.sleep\((?!0\b|0\.0\b)")
PY_PATCH = re.compile(r"patch\(\s*['\"][\w.]+\.(\w+)['\"]|patch\.object\(\s*\w+\s*,\s*['\"](\w+)['\"]")
PY_ASSERTISH = re.compile(r"pytest\.raises|pytest\.warns|\.assert_\w*\(|\bassert_\w*\(|\bcheck_\w*\(|\bexpect_\w*\(")
JS_SKIP = re.compile(r"\b(?:it|test|describe)\.(?:skip|only|todo)\(|\bx(?:it|test|describe)\(|\bf(?:it|describe)\(")
JS_SLEEP = re.compile(r"\bsetTimeout\(|\bwaitForTimeout\(")
JS_TEST = re.compile(r"(?m)^\s*(?:it|test)(?:\.each\([^)]*\))?\(\s*(['\"`])(.*?)\1")
JS_TEST_FILE = re.compile(r"\.(?:test|spec)\.[cm]?[jt]sx?$")
PRAGMA = re.compile(r"pragma: no cover|istanbul ignore|c8 ignore|v8 ignore")


def walk(root, keep):
    for d, dirs, files in os.walk(root):
        dirs[:] = sorted(x for x in dirs if x not in SKIP_DIRS)
        for f in sorted(files):
            if keep(f):
                yield os.path.join(d, f)


def subject_defs(root, test_path):
    """Top-level function names of the module a test_<name>.py file is named after."""
    name = os.path.basename(test_path)[len("test_"):]
    names = set()
    for p in walk(root, lambda f: f == name):
        if "/tests/" in p.replace(os.sep, "/"):
            continue
        try:
            tree = ast.parse(open(p, encoding="utf-8", errors="replace").read())
        except SyntaxError:
            continue
        names |= {n.name for n in tree.body if isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef))}
    return names


def scan_py_file(root, path, rel, out):
    text = open(path, encoding="utf-8", errors="replace").read()
    lines = text.splitlines()
    integration = "/integration/" in "/" + rel.replace(os.sep, "/")
    for n, line in enumerate(lines, 1):
        if PY_SKIP.search(line) and not (integration and "skipif" in line or integration and "pytest.skip(" in line):
            out.append(("skipped", f"{rel}:{n}", line.strip()))
        if PY_SLEEP.search(line):
            out.append(("sleep", f"{rel}:{n}", line.strip()))
    try:
        tree = ast.parse(text)
    except SyntaxError as ex:
        out.append(("unparsable", f"{rel}:{ex.lineno}", str(ex.msg)))
        return
    defs = subject_defs(root, path) if os.path.basename(path).startswith("test_") else set()
    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)) and node.name.startswith("test"):
            body = "\n".join(lines[node.lineno - 1:(node.end_lineno or node.lineno)])
            has_assert = any(isinstance(x, ast.Assert) for x in ast.walk(node))
            if not has_assert and not PY_ASSERTISH.search(body):
                out.append(("no-assertion", f"{rel}:{node.lineno}", node.name))
            # Mocking the unit under test: the test patches a function of the module it is named
            # after (test_<module>.py) and also calls that same function.
            called = {c.func.attr if isinstance(c.func, ast.Attribute) else getattr(c.func, "id", None)
                      for c in ast.walk(node) if isinstance(c, ast.Call)}
            src = "\n".join(lines[min([d.lineno for d in node.decorator_list] + [node.lineno]) - 1:(node.end_lineno or node.lineno)])
            for m in PY_PATCH.finditer(src):
                target = m.group(1) or m.group(2)
                if target in called and target in defs:
                    out.append(("mocks-subject", f"{rel}:{node.lineno}", f"{node.name} patches and calls {target}"))


def scan_js_file(path, rel, out):
    text = open(path, encoding="utf-8", errors="replace").read()
    lines = text.splitlines()
    fake_timers = "useFakeTimers" in text
    for n, line in enumerate(lines, 1):
        if JS_SKIP.search(line):
            out.append(("skipped", f"{rel}:{n}", line.strip()))
        if JS_SLEEP.search(line) and not fake_timers:
            out.append(("sleep", f"{rel}:{n}", line.strip()))
        if re.search(r"jest\.setTimeout\(\s*(\d+)|testTimeout\s*:\s*(\d+)", line):
            ms = int(next(g for g in re.search(r"jest\.setTimeout\(\s*(\d+)|testTimeout\s*:\s*(\d+)", line).groups() if g))
            if ms > 5000:
                out.append(("slow-timeout", f"{rel}:{n}", line.strip()))
    subject = JS_TEST_FILE.sub("", os.path.basename(path))
    mock_self = re.compile(r"(?:jest|vi)\.mock\(\s*['\"](?:[^'\"]*/)?" + re.escape(subject) + r"['\"]")
    for n, line in enumerate(lines, 1):
        if mock_self.search(line):
            out.append(("mocks-subject", f"{rel}:{n}", line.strip()))
    starts = [m for m in JS_TEST.finditer(text)]
    for i, m in enumerate(starts):
        seg = text[m.start():starts[i + 1].start() if i + 1 < len(starts) else len(text)]
        n = text.count("\n", 0, m.start()) + 1
        expects = re.findall(r"expect\([^)]*\)[\s\S]*?\.(\w+)\(", seg)
        if not re.search(r"\bexpect\w*\(|\bassert\w*\(", seg):
            out.append(("no-assertion", f"{rel}:{n}", m.group(2)))
        elif expects and all(e in ("toMatchSnapshot", "toMatchInlineSnapshot") for e in expects):
            out.append(("snapshot-only", f"{rel}:{n}", m.group(2)))


def main(argv):
    if len(argv) != 1 or not os.path.isdir(argv[0]):
        print(__doc__.strip().splitlines()[2])
        sys.exit(2)
    root = os.path.abspath(argv[0])
    out, files = [], 0
    for path in walk(root, lambda f: (f.startswith("test_") and f.endswith(".py")) or f == "conftest.py"):
        files += os.path.basename(path).startswith("test_")
        scan_py_file(root, path, os.path.relpath(path, root), out)
    for path in walk(root, lambda f: JS_TEST_FILE.search(f) is not None):
        files += 1
        scan_js_file(path, os.path.relpath(path, root), out)
    src = os.path.join(root, "src")
    if os.path.isdir(src):
        for path in walk(src, lambda f: f.endswith((".py", ".ts", ".tsx", ".js", ".jsx", ".mts", ".mjs")) and not JS_TEST_FILE.search(f)):
            for n, line in enumerate(open(path, encoding="utf-8", errors="replace"), 1):
                if PRAGMA.search(line):
                    out.append(("coverage-pragma", f"{os.path.relpath(path, root)}:{n}", line.strip()))
    pp = os.path.join(root, "pyproject.toml")
    if os.path.exists(os.path.join(root, "tests")) and (os.path.exists(pp) or os.path.exists(os.path.join(root, "requirements-dev.txt"))):
        cfg = open(pp, encoding="utf-8").read() if os.path.exists(pp) else ""
        ini = re.search(r"(?ms)^\[tool\.pytest\.ini_options\](.*?)(?=^\[|\Z)", cfg)
        if not ini or not re.search(r"(?m)^\s*timeout\s*=\s*([1-9]|[12]\d|30)\s*$", ini.group(1)):
            out.append(("no-timeout", "pyproject.toml:1", "[tool.pytest.ini_options] timeout (1-30) missing"))
    for smell, where, detail in sorted(out, key=lambda r: (r[0], r[1])):
        print(f"{smell}\t{where}\t{detail}")
    print(f"smell-scan: {len(out)} findings in {files} test files")


if __name__ == "__main__":
    main(sys.argv[1:])
