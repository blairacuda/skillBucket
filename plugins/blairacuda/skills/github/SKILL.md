---
name: github
description: GitHub housekeeping for the studio's repos outside any single task, four modes. onboard <owner/repo> checks the blairacudabot App is installed, the branch rule is in place (applies it only on the owner's yes), labels exist and the code is on a canonical stack, and files one issue listing the gaps. status shows, read-only across blairacuda and wigglewing, the agent PRs waiting for the owner's approval, [needs owner] drafts, failing checks and open bot-filed issues. cleanup removes finished worktrees and merged agent branches and lists stale PRs. land <local path> [paths…] turns work that only exists on this machine into a judged bot PR. Use when the user types /blairacuda:github onboard|status|cleanup|land …, or asks what's waiting for them on GitHub, to set up a repo for the agents, to clean up agent branches, or to get local uncommitted work into a repo. Everyday commits, pushes and PRs happen inside the engineering skills.
argument-hint: "onboard <owner/repo> | status | cleanup [owner/repo] | land <local checkout> [path…]"
---

# /blairacuda:github: onboard · status · cleanup · land

`PLUGIN` = output of `blairacuda-root`. Owners in scope: `blairacuda`, `wigglewing`; any other owner → stop (no bot). Every GitHub **write** goes through `blairacuda-bot run <repo> -- …`; reads run as the owner. The engineering flows own day-to-day git; this skill never pushes code except in `land`, and then only through `flow/engineering.md`.

## 1. onboard <owner/repo>
Run every check, then report one table. Fix only what this section says.
1. **App:** `blairacuda-bot identity <repo>`. Fails with "not installed" → row `App: missing`, with the owner's fix: GitHub → Settings → Applications → Installed GitHub Apps → blairacudabot → Configure → Repository access → add `<repo>`. Skip steps 3 and 6 (they need the bot); still run 2, 4, 5.
2. **Branch rule:** `blairacuda-protect check <repo>`. Missing items → AskUserQuestion: "Apply the branch rule to <repo>? (1 approval, approvals dismissed on push, latest push approved, no force-push or deletion, no bypass, auto-merge on)". Yes → `blairacuda-protect apply <repo>`, then `check` again. No → row `Branch rule: missing (owner declined)`.
3. **Labels:** `gh label list --repo <repo> --limit 200 --json name --jq '.[].name'`; create the missing ones of `bug` (d73a4a), `enhancement` (a2eeef) and `area:<a>` (c5def5) for every area in `PLUGIN/standards/areas.md`, as the bot. Never change an existing label.
4. **Stack:** from `gh api "repos/<repo>/git/trees/HEAD?recursive=1" --jq '.tree[].path'`, mark each area of `areas.md` present when its paths are there, and compare with its canonical stack (runtime in `template.yaml`, `expo` in `package.json`, `vite` + `react`, `wrangler.jsonc`). Off-stack code is a gap; don't adapt.
5. **Baseline:** gaps for: no workflow that deploys on merge to the default branch (`deploy.md`); no workflow that runs tests on pull requests; coverage not enforced in CI (`coverage.md`); missing standard scripts for the area (`expo.md`, `web-app.md`); a `CLAUDE.md` or `AGENTS.md` that contradicts `areas.md` (name the line).
6. **Gaps issue:** if any gap from 4–5, search open issues titled `Onboarding gaps` (`gh issue list --repo <repo> --search "Onboarding gaps in:title" --state open`). None → as the bot, `gh issue create --title "Onboarding gaps" --label enhancement` with one checkbox per gap: `- [ ] <gap> → /blairacuda:<skill> <task>`. One exists → comment the gaps not already in it.
7. **Report:**
   ```
   | Check | Result |
   |---|---|
   | App | installed / missing (<fix>) |
   | Branch rule | ok / applied / missing (<items>) |
   | Labels | ok / created <n> |
   | Areas | <area>: on stack / off stack (<why>) … |
   | Gaps | none / <n>, issue <url> |
   ```

## 2. status
Read-only, as the owner. Run all four, then print the four tables (omit an empty one, say "Nothing waiting" if all are empty).
1. **Waiting for your approval:** `gh search prs --owner blairacuda --owner wigglewing --author "app/blairacudabot" --state open --draft=false --json repository,number,title,url,updatedAt --limit 100`; for each, `gh pr view <url> --json reviewDecision,statusCheckRollup,autoMergeRequest` → columns: repo, PR, title, checks (pass/fail/pending), auto-merge (on/off), age.
2. **Needs owner (drafts):** the same search with `--draft=true` → repo, PR, title, age.
3. **Failing checks:** PRs from 1 whose rollup has a `FAILURE` → repo, PR, failing check names. Next step: `/blairacuda:<skill> <PR url>` (skill from the PR's `area:` label or changed files via `areas.md`).
4. **Bot issues:** `gh search issues --owner blairacuda --owner wigglewing --author "app/blairacudabot" --state open --json repository,number,title,url,labels,createdAt --limit 100` → repo, issue, title, labels, next step (the skill named in its "Next step" section).

## 3. cleanup [owner/repo]
Local first, then remote; for every repo under `${BLAIRACUDA_WORK:-~/.blairacuda/work}` (or just the one given).
1. For each worktree other than `base` (`git -C <root>/base worktree list --porcelain`), with branch `B`:
   - `investigate/*` → remove: `git -C <root>/base worktree remove --force <wt>` and `git -C <root>/base branch -D <B>`.
   - `agent/*`: `gh pr list --repo <repo> --head <B> --state all --json state,number --jq '.[0]'`. `MERGED` or `CLOSED`, and `git -C <wt> status --porcelain` empty, and no commits ahead of `origin/<B>` (or the remote branch is gone) → remove the worktree and the local branch. Otherwise keep it and say why (open PR / uncommitted work / unpushed commits).
2. Remote: `git -C <root>/base ls-remote --heads origin 'agent/*'`; for each branch whose PR is `MERGED` or `CLOSED`: `blairacuda-bot run <repo> -- git -C <root>/base push origin --delete <branch>`. Never touch a branch that isn't `agent/*`.
3. `git -C <root>/base worktree prune`.
4. Stale: open bot PRs (as in status 1) with no update for 14 days → list them with their last activity; don't close anything.
5. Report: per repo, worktrees removed / kept (reason), remote branches deleted, stale PRs.

## 4. land <local checkout> [path…]
For work that exists only on this machine (uncommitted or untracked), imported as-is through the engineering flow.
1. `SOURCE` = the local checkout. `repo` = its `origin` remote as `owner/name`. `git -C SOURCE status --porcelain` is the candidate list; `FILES` = `git -C SOURCE ls-files -mo --exclude-standard -- <paths or .>`, minus deleted files. Empty → say so and stop.
2. Pre-check `FILES` against land checklist L3 and L4 by name. Any hit → don't run; show the owner the hits and ask whether to leave them out (AskUserQuestion: leave out / stop). Secrets are never landed.
3. Tell the owner in one line: repo, file count, total size, top-level folders.
4. Read `PLUGIN/flow/engineering.md` and run it with:
   - task: "Land local work as-is: copy each path in FILES from SOURCE into the worktree unchanged (`mkdir -p` + `cp -p`), add `.gitignore` lines only for L4, run the checks that exist, commit."
   - `CHECKLISTS` = `PLUGIN/skills/github/land-checklist.md` only; `STANDARDS` = `github.md`, `testing.md`, `secrets.md`, `areas.md` (the flow skips its area step).
   - extra inputs: `SOURCE`, `FILES` (one path per line).
   - slug `land-<top folder>`.
5. After the PR opens, tell the owner: once it merges, the local copies are tracked by git; run `git -C SOURCE pull` (it will fast-forward, or report the untracked files as already present: then delete those local copies and pull again).

## Rules you never bend
- Reads as the owner; writes only through `blairacuda-bot run`. `blairacuda-protect apply` only after the owner says yes in this session.
- Never delete a branch that isn't `agent/*` or `investigate/*`, never delete a worktree with uncommitted or unpushed work, never close a PR or issue.
- Never land a secret file, even if the owner asks: it goes to Secrets Manager (`secrets.md`).
