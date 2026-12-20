---
name: marketing
description: Front door for any marketing question or task for WiggleWing, GloveLens, GlutenScan or LostPuzzles. Loads the studio's marketing standards (channels, voice, imagery, logos, research, approval, secrets) and the brand profile, answers or does the work, and saves the result in the right repo. Use when the user types /blairacuda:marketing <question>, or asks about positioning, copy, taglines, social media, App Store listings, launch plans, logos or brand voice for any of these brands, from any repo.
argument-hint: "<question or task> [--brand glovelens|glutenscan|lostpuzzles|wigglewing]"
---

# /marketing: start here, save there

`MK_HOME` = `$MARKETING_HOME`, or `~/projects/marketing` if that is unset. Paths below are relative to `MK_HOME`.

## 1. Load the standards
Always read `MK_HOME/CLAUDE.md`, `standards/README.md` and `inventory/brands.yaml`. Then read only the standards the task needs:
| Task | Read |
|---|---|
| Any copy (captions, taglines, listing text, site copy) | `standards/voice.md`, `brands/<id>.md` |
| Images, screenshots, ad creative | `standards/imagery.md`, `standards/channels.md` |
| Logos, icons, profile pictures | `standards/logos.md` |
| Social accounts, which platform, specs | `standards/channels.md` |
| Research, competitors, market | `standards/research.md` and route to the `blairacuda:competitive-research` skill |
| Posting anything | `standards/approval.md` and route to the `blairacuda:social-post` skill |
| Tokens, API keys | `standards/secrets.md` |

## 2. Work out the brand
Use `--brand` if given. Otherwise, if the current directory is inside a brand's `local_path` in `inventory/brands.yaml`, use that brand. Otherwise infer it from the request. If it is still ambiguous, ask one question. Studio-wide questions use `wigglewing`.

## 3. Do the work
- Visual work (colors, fonts, templates, logos) uses the `wigglewing-design-system` skill and the design-system repo. Don't invent visual rules here.
- Research and competitor questions: use the `blairacuda:competitive-research` skill.
- Posts: use the `blairacuda:social-post` skill.
- Website changes: page content, copy, images and SEO go to the `blairacuda:marketing-site` skill; how the site runs (config, headers, DNS, CI) goes to `blairacuda:cloud-engineer`.
- If a standard doesn't cover the question, say so, give a recommendation, and offer to add it to the standard. Don't quietly invent policy.

## 4. Save the result where it belongs
Follow `standards/where-work-lives.md`:
- Brand work products go to `<brand local_path>/marketing/…` on a branch named `marketing/<slug>`. Commit there, and tell the user the path and branch. Push or open a PR only if the user asks.
- Changes to positioning or messaging also update `MK_HOME/brands/<id>.md`, plus a line in `MK_HOME/CHANGELOG.md`.
- Standards changes are edits in `MK_HOME/standards/` and a CHANGELOG line, and need the owner's OK first.

## Never
- Publish, schedule or send anything without approval (`standards/approval.md`).
- Use or suggest AI-generated imagery.
- Read, write or print secrets outside the process in `standards/secrets.md`.
