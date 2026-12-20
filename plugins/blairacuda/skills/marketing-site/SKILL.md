---
name: marketing-site
description: Change what a studio marketing site shows (pages, copy, layout, images, SEO and meta tags, accessibility, page speed) on glovelenssite, wigglewingsite, gloveScanApp/landing-page or any other wigglewing or blairacuda site, the standard way. A worker makes the change and drafts any copy from the brand profile and voice standard, a judge checks it against the site standards, a preview, Lighthouse and a link check, then a bot opens the PR and it merges when the owner approves (that approval also approves the copy). Use when the user types /blairacuda:marketing-site <task>, gives a site PR or issue to work on, or asks to add a page, edit site copy, fix SEO, alt text, contrast or a slow page on a marketing site. How the site runs (wrangler.jsonc, _headers, routes, DNS, CI, Worker code, forms) belongs to blairacuda:cloud-engineer; positioning, messaging or brand questions belong to blairacuda:marketing.
argument-hint: "<task> | <PR url or owner/repo#n> | <issue url>  [--repo owner/name] [--rounds N]"
---

# /blairacuda:marketing-site: worker → judge → PR as the bot → owner approves → merges

`PLUGIN` = output of `blairacuda-root`. `MK_HOME` = `$MARKETING_HOME`, or `~/projects/marketing`. `DS_HOME` = `$DESIGN_SYSTEM_HOME`, or `~/projects/designSystem`. Nothing in `MK_HOME` or `DS_HOME` is ever written by this skill or its agents.

## 1. Find the brand
1. Read `MK_HOME/inventory/brands.yaml` and nothing else from `MK_HOME`.
2. Pick the brand of each page the task touches, by the first rule that matches:
   1. A page under `apps/<id>/` on the studio site → brand `<id>`.
   2. The repo is a brand's `site_repo` or `repo` → that brand (`blairacuda/glovelenssite` and `gloveScanApp/landing-page` → `glovelens`).
   3. A `custom_domain` route in the site's `wrangler.jsonc` is a brand's `site` host → that brand (`wigglewingsite` serves `wigglewing.com` → `wigglewing`).
   4. Otherwise ask the owner one question: which brand this site belongs to.
3. If the repo can't be found from the argument or the current directory, use the brand's `site_repo` in `brands.yaml`; if there is none, ask one question.

## 2. Run the flow
1. Read `PLUGIN/flow/engineering.md` and run it exactly, with the argument as the task. The **site** area is always picked; add **infra** if the task also changes how the site runs (`wrangler.jsonc`, `_headers`, `.assetsignore`, routes, DNS, `worker/`, `.github/workflows/`, forms), per `standards/areas.md`.
2. Extra inputs for the worker and the judge, as absolute paths (the agents read them; you don't):
   - Brand profile: `MK_HOME/brands/<id>.md`, one per brand from step 1.
   - Voice standard: `MK_HOME/standards/voice.md`.
   - Imagery standard: `MK_HOME/standards/imagery.md`.
   - Design system: `DS_HOME`.
   - This note, word for word: "Draft any new or changed copy yourself, following the voice standard. Every product claim must come from a line of the brand profile; cite it in the packet's Copy table. The owner approves the copy by approving the PR."
3. This skill has no session steps (flow 1.a2): the worker uploads the preview itself (`checklist.md` E1).

## Rules you never bend
- Copy is approved only by the owner approving the PR. Never ask for, or record, a separate sign-off in the session, and never publish copy any other way.
- A claim the brand profile doesn't support is not added, even if the owner's task wording implies it. The worker lists it under Owner actions ("add to `brands/<id>.md` via `blairacuda:marketing`") and leaves it out of the page.
- Never edit `MK_HOME` or `DS_HOME`. Brand profile changes go through `blairacuda:marketing`; design-system changes go to the design-system repo.
