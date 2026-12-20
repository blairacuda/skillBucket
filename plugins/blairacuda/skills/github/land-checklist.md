# Land checklist

What the judge scores for `blairacuda:github land`: local work imported as-is, alongside `review.md`. Each is `pass`, `fail` or `n/a` (with a reason). The area checklists don't apply: the code goes in unchanged, and follow-up PRs bring it to standard.

| # | Check | Passes when |
|---|---|---|
| L1 | **exact files** | `git diff --name-status <base>...HEAD` lists exactly the paths in `FILES` (the prompt's list), no more, no fewer. |
| L2 | **unchanged content** | For every path, `cmp <SOURCE>/<path> <worktree>/<path>` is silent: byte-for-byte what was on the owner's machine. The only allowed extra change is a `.gitignore` line the packet names, under L4. |
| L3 | **no secrets** | No file named `.env*` (except `.env.example`), `*.pem`, `*.p8`, `*.p12`, `*.key`, `*.keystore`, `credentials*`, `google-services.json`, `GoogleService-Info.plist`; and `git diff <base>...HEAD` has no match for `-----BEGIN [A-Z ]*PRIVATE KEY-----`, `AKIA[0-9A-Z]{16}`, `ghp_[A-Za-z0-9]{36}`, `sk-[A-Za-z0-9-]{20,}`, `xox[bp]-`. |
| L4 | **no generated files** | Nothing under `node_modules/`, `ios/`, `android/`, `dist/`, `build/`, `.expo/`, `coverage/`, `.aws-sam/`, `__pycache__/`, `.venv/`; no file over 5 MB. Missing `.gitignore` entries that would have hidden them are added, and listed in the packet. |
| L5 | **it still runs** | The checks that exist for the imported code ran in the worktree and their real output is in the packet (`npm ci && npm test`, `pytest`, `tsc --noEmit` — whichever exist). Failures are allowed if they also fail on the owner's machine; they go under Owner actions as follow-ups, not fixes. |
| L6 | **follow-ups** | The packet lists, under Owner actions, the next PRs that bring the code to its area's standard (from `areas.md`), each with the skill to run. |
