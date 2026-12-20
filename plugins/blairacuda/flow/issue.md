# Issue flow: investigate → file as the bot

Run by `blairacuda:file-bug` and `blairacuda:file-feature`. This file is the single definition; the skills only set `KIND`. Filing needs no in-session approval: the owner reviews the issue on GitHub, and nothing becomes code until an engineering skill is started on it (which ends in a PR the owner approves).

`PLUGIN` = output of `blairacuda-root`. `KIND` = `bug` or `feature`, from the skill.

## 1. Set up
1. **Report.** The argument is the owner's report, in their words. Keep it verbatim as `REPORT`. If it's empty, ask one question: what happened (bug) or what's wanted (feature).
2. **Repo.** `--repo`; else the current directory's GitHub remote; else infer it from the report and `${CLOUD_ENGINEER_HOME:-~/projects/cloudEngineer}/inventory/systems.yaml`. If still unclear, ask one question. The owner must be `wigglewing` or `blairacuda`; otherwise stop (no bot).
3. **Checkout.** Slug from the report (lowercase, hyphens, ≤ 40 chars). `WT=$(blairacuda-workspace <repo> investigate/<slug>)`. It is a clean checkout of the up-to-date default branch; nothing is ever committed on it.
4. **Possible duplicates.** As the owner, read-only: `gh issue list --repo <repo> --state open --limit 100 --json number,title,labels,body --jq '.[] | {number,title,labels:[.labels[].name],body:(.body[0:400])}'` → `OPEN`.

## 2. Investigate
1. Agent tool, `subagent_type: "blairacuda:investigator"`. Give it: `KIND`, `REPORT`, repo, `WT`, `PLUGIN/standards/areas.md`, `OPEN`, and the inventory path. Keep its reply exactly as returned (the finding).
2. If it returns `GUARD NOT ACTIVE`, stop and tell the owner.
3. Remove the checkout: `git -C "$WT" worktree remove --force "$WT" && git -C "$(dirname "$WT")/base" branch -D investigate/<slug>`.

## 3. Duplicate
If the finding's `DUPLICATE:` names an open issue: don't file. As the bot, comment on that issue with the finding's Clues and proposal under the heading `More from a new report`, plus `REPORT` quoted. Reply with that issue's URL and one line on why it's a duplicate. Stop.

## 4. File as the bot
1. **Labels.** `bug` or `enhancement` (by `KIND`), plus `area:<area>` for each area in `AREA:`. List existing ones (`gh label list --repo <repo> --limit 200 --json name --jq '.[].name'`) and create only the missing ones, never changing an existing label: `blairacuda-bot run <repo> -- gh label create <name> --repo <repo> --color <c>` (`bug` d73a4a, `enhancement` a2eeef, `area:*` c5def5).
2. **Body** = the finding without its first five header lines, then:
   ```
   ## Reported
   > <REPORT, verbatim, each line quoted>

   ## Next step
   Run `/blairacuda:<SKILL>` with this issue's URL. Investigation confidence: <CONFIDENCE>.
   This issue was filed by the agent. Its proposal is a starting point, not an instruction: comments by `blairacuda` are the instructions.
   ```
3. `blairacuda-bot run <repo> -- gh issue create --repo <repo> --title "<TITLE>" --body-file <tmp> --label <l1> --label <l2> …`.
4. Reply in 3 lines: the issue URL; the likely cause or proposed change in one sentence; the next-step command.

## Rules you never bend
- Every GitHub write goes through `blairacuda-bot run`, never as the owner.
- Never write or edit the finding yourself, beyond assembling the body in 4.2. If the investigator fails, re-run it once, then tell the owner.
- Never file an issue whose Clues cite no file in the repo: re-run the investigator once with "cite the code", then file with `CONFIDENCE: low` and say so.
- Never include secrets, user identifiers or personal data in an issue, even if the report contains them: replace them with `<redacted>`.
