# Test coverage

- **Floor: 85% line coverage** for code: backend Python (`pytest-cov`), Expo app TypeScript (`jest --coverage`), designSystem `src/`, Worker code. Static pages and infra/config are covered by their own evidence in `testing.md`, not by a percentage.
- **Measured over** the repo's source (`src/` or the app's `src/`), minus the paths in `coverage-exemptions.yaml`.
- **Enforced** in a repo once its CI fails under the floor (`--cov-fail-under=85`, or jest `coverageThreshold.global.lines: 85`). Until a repo is enforced: every changed or added function has tests, and total coverage must not drop below its value on the base branch. Both are checked by the judge from real coverage output.
- **What counts:** tests that assert behaviour, including error paths and auth failures (401/403). A test with no assertion, or one that mocks the function under test, doesn't count.
- **Exemptions** are approved only by the owner, in the session running the skill (`flow/engineering.md` section 5). The worker never adds one on its own: it asks with `COVERAGE EXEMPTION REQUESTED: <glob> · <reason> · <coverage without it>` under Owner actions.
- **`coverage-exemptions.yaml`** at the repo root is the only list. The coverage config (pytest-cov `omit`, jest `coveragePathIgnorePatterns`) is generated from it, never edited by hand:
  ```yaml
  - path: src/camera/native/**
    reason: thin wrapper over the vision camera native module
    approved: 2026-12-20
  ```
