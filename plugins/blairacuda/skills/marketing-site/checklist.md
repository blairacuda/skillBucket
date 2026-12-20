# Marketing site checklist

Domain checks for the **site** area (what a marketing site shows), which the worker meets and the judge scores alongside `review.md`. Each is `pass`, `fail` or `n/a` (with a reason). The commands are in **How to get the evidence** below; the worker puts their real output under `## Evidence` in the packet, and the judge re-runs them itself.

**Terms.** `SITE` = the folder holding the site's `wrangler.jsonc` (the repo root, or e.g. `landing-page/`). `ASSETS` = `SITE` joined with `assets.directory` from that file. **Changed pages** = every `.html` file under `ASSETS` that the diff adds or edits, plus every page that includes a changed CSS, JS or image file. `PREVIEW` = the preview alias URL from E1. `PROD` = `https://` + the first `custom_domain` route in `wrangler.jsonc`. **Extra inputs** = the brand profile(s), voice standard and imagery standard the skill passed in.

| # | Check | Passes when |
|---|---|---|
| S1 | **area and stack** | The diff stays on the canonical stack: static HTML/CSS plus only the JS a page needs. No framework, build step, `package.json` dependency or bundler is added. No infra-area file (`wrangler.jsonc`, `_headers`, `.assetsignore`, `worker/`, `.github/workflows/`, DNS) changes unless the infra checklist is also in this task's checklists. |
| S2 | **preview** | A preview version was uploaded (E1) from the commit under review, and the judge fetched every changed page at `PREVIEW` and found the new content in it (quote the matched text). No form was submitted and nothing was POSTed to the preview: preview versions share production's bindings (D1, email). |
| S3 | **Lighthouse** | Every changed page scores ≥ 90 in performance, accessibility, best practices and SEO on mobile at `PREVIEW` (E2). Two exceptions only, each stated in the packet: (a) SEO below 90 where `is-crawlable` is the only failing SEO audit (preview hosts send `noindex`); (b) a category that already scored below 90 on `PROD` and is at most 2 points lower at `PREVIEW`, listed under Noticed, not changed. |
| S4 | **links** | E3 reports zero broken links on `PREVIEW`, and E4 prints `OK` for the changed pages. New external links go only to studio properties or to links the task names (`sites.md`). |
| S5 | **design system** | No hard-coded colour or font in the diff outside the vendored design-system files (every E5a hit is one of the allowed kinds listed under E5a). The vendored copy is in sync (E5b clean), or it was already stale at `BASE`, the diff edits none of the files the sync script writes, and the packet says so under Owner actions. |
| S6 | **page basics** | A **new** page has every item of `sites.md` "Every page" (unique `<title>` and meta description, canonical, Open Graph and Twitter card with an image, `lang`, exactly one `<h1>`, favicon) and an entry in `sitemap.xml`. An **edited** page keeps every one of those it had at `BASE`; gaps it already had are listed under Noticed, not changed. |
| S7 | **accessibility** | In every changed page's E2 report, these audits score 1 or are not applicable: `color-contrast`, `image-alt`, `link-name`, `button-name`, `label`, `html-has-lang`, `heading-order`, `document-title`. The judge read the changed markup: decorative images have `alt=""`, meaningful ones describe what they show, landmarks (`header`, `main`, `footer`) are kept. |
| S8 | **images** | Every added or replaced image: WebP or AVIF (SVG for logos and icons), `width` and `height` set, `loading="lazy"` when below the fold, and E2's `modern-image-formats`, `uses-responsive-images` and `unsized-images` audits score 1 or are not applicable. The packet's `Images` table gives each file's source as one of the allowed sources in the imagery standard (real screenshot, design-system template, real photo with its licence, framed screenshot). No AI-generated or AI-edited image. |
| S9 | **claims** | The packet's `Copy` table lists every added or changed user-visible string (text, `alt`, `<title>`, meta and OG tags, button labels) as old → new, and for each product claim (what the app does, accuracy, privacy, pricing, platforms, availability, dates) the brand profile line it comes from (`brands/<id>.md:<line>`). The judge opened each cited line and found the claim there. A claim with no line, or a line that doesn't say it, fails, however reasonable it sounds. Unreleased apps say "coming soon"; no price unless the profile states it. |
| S10 | **voice** | Every added or changed string follows the voice standard: none of its banned words, sentence case for headlines and buttons, at most one emoji per page and never as a bullet, the brand's dial (playfulness, precision), and the brand's claims rules (e.g. GloveLens never promises score or handicap gains). |
| S11 | **app links and privacy** | Store links use the app id stated in the brand profile and the official badges; if the profile has no id, there is no store link. No analytics, tracker or other third-party script is added unless the task names it; any that is added is also listed on the site's privacy page in the same diff. |

## How to get the evidence
Run from `WT`. `OUT=$(mktemp -d)` holds reports (never inside `WT`). `DS_HOME` = `$DESIGN_SYSTEM_HOME`, or `~/projects/designSystem`. `CHECK_LINKS` = the `check-internal-links.sh` file next to this checklist.

**E1. Preview** (worker, once per round, after committing):
```bash
cd "$WT/<SITE>" && npx wrangler versions upload --preview-alias <slug> --message "agent/<slug> $(git rev-parse --short HEAD)"
```
`<slug>` is the branch name without `agent/`. `PREVIEW` is the `https://<slug>-<worker-name>.<subdomain>.workers.dev` URL in the output. Put the full upload output in the packet's `## Preview` with the commit it was built from. `wrangler versions deploy`, `wrangler deploy` and anything that moves production traffic are forbidden (the prod-guard blocks them).

**E2. Lighthouse**, for each changed page (`<path>` = its URL path):
```bash
npx --yes lighthouse@12 "$PREVIEW<path>" --form-factor=mobile \
  --only-categories=performance,accessibility,best-practices,seo \
  --output=json --output-path="$OUT/lh-<name>-1.json" --quiet --chrome-flags="--headless=new"
jq '{performance: (.categories.performance.score*100), accessibility: (.categories.accessibility.score*100),
     best_practices: (.categories["best-practices"].score*100), seo: (.categories.seo.score*100)}' "$OUT/lh-<name>-1.json"
# Audits that didn't pass (used by S3, S7, S8):
jq -r '.audits | to_entries[] | select(.value.score != null and .value.score < 1) | "\(.key) \(.value.score)"' "$OUT/lh-<name>-1.json"
```
If any category is below 90, run it twice more (`-2`, `-3`) and score each category by the median of the three. For exception (b) in S3, run the same command against `"$PROD<path>"`. Put a table in the packet: page, the four scores, the failing audits.

**E3. Link check over the preview:**
```bash
npx --yes linkinator@6 "$PREVIEW" --recurse --timeout 10000 --format json > "$OUT/links.json"
jq '[.links[] | select(.state == "BROKEN") | {url, status, parent}]' "$OUT/links.json"
```
Passes when the second command prints `[]`.

**E4. Internal links against the files** (a site with `"not_found_handling": "single-page-application"` returns 200 for missing pages, so E3 can't see them):
```bash
bash "$CHECK_LINKS" "$WT/<ASSETS>" <changed page files>
```
Prints `MISSING <page> -> <link>` for each missing target, then `OK: <n> internal links checked` (exit 0) or `FAIL: <n> missing` (exit 1).

**E5a. Hard-coded colours and fonts** added by the change (vendored folders excluded):
```bash
git -C "$WT" diff "$BASE"...HEAD -U0 -- '*.css' '*.html' ':!*css/ds/*' ':!*design-system/*' \
  | grep -E '^\+' | grep -E '#[0-9a-fA-F]{3,8}\b|rgba?\(|hsla?\(|font-family'
```
Each hit must be a `var(--…)` use, an in-page anchor such as `href="#cafe"`, or markup copied unchanged from a design-system asset (name the file in `DS_HOME`). Anything else is a hard-coded value.

**E5b. Design-system sync** (`SYNC` = `sync-design-system.sh` or `tools/sync-ds.mjs`, whichever is in `SITE`; neither → S5 sync part is `n/a`, and the packet asks for one under Owner actions). Run the script on a scratch copy so `WT` is never touched:
```bash
TMP=$(mktemp -d); git -C "$WT" archive HEAD | tar -x -C "$TMP"
git -C "$TMP" init -q && git -C "$TMP" add -A
(cd "$TMP/<SITE>" && DS="$DS_HOME" DS_PATH="$DS_HOME" bash ./sync-design-system.sh)   # or: node tools/sync-ds.mjs
git -C "$TMP" diff --name-only; git -C "$TMP" ls-files --others --exclude-standard
echo "design system at $(git -C "$DS_HOME" rev-parse --short HEAD)"
```
Clean = the two `git` commands print nothing. `DS_HOME` must be on its default branch with no local changes (`git -C "$DS_HOME" status -sb`); say which commit in the packet. If it isn't clean, repeat with `git -C "$WT" archive "$BASE"` to see whether it was already stale.
