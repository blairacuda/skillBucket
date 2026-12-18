---
name: competitive-research
description: Run competitive, market, audience or channel research for a WiggleWing brand (GloveLens, GlutenScan, LostPuzzles, WiggleWing) following the studio research standard, and save it as a cited HTML report in the marketing repo's research library with a rebuilt index. Use when the user types /blairacuda:competitive-research <brand> [topic], or asks to research competitors, the market, pricing, reviews or what similar apps do.
argument-hint: "<brand|studio> [topic or question] [--type competitive|market|audience|channel]"
---

# /competitive-research

`MK_HOME` = `$MARKETING_HOME`, or `~/projects/marketing`. Read `MK_HOME/standards/research.md` (the method, which you follow exactly), `MK_HOME/brands/<brand>.md` and `MK_HOME/inventory/brands.yaml`.

## 0. Frame
1. Brand: from the argument. `studio` means studio-wide or multi-brand.
2. Question and decision: from the argument. If there's no topic, use the default: "Who are <brand>'s direct and adjacent competitors, how do they position and price, and where is the gap?" with the decision "positioning and launch messaging".
3. Look for earlier reports in `MK_HOME/research/<brand>/`. If one covers the same topic, this is a re-run: read it, and compare against it.
4. Tell the user the question, decision and scope (competitor tiers) in 3 lines, then continue. Don't wait unless the scope is unclear.
5. Read the brand's own app repo (`local_path`) briefly, so you compare against what the app really does, not just the marketing copy.

## 1. Research
- Use WebSearch and WebFetch. Work through the sources in the standard, in order. Aim for 5–10 direct competitors plus the main adjacent ones and substitutes.
- **Reddit** (source 4, read-only). Search each subreddit listed under **Channels** in the brand profile ("Reddit research: r/…") for recommendations ("what app do you use for…"), complaints, and mentions of the competitors you found:
  - `node MK_HOME/bin/reddit.mjs search <sub1,sub2> "<query>" --limit 10 [--sort top --time year]`, then `node MK_HOME/bin/reddit.mjs thread <permalink> --comments 10` on the useful threads. Add `--json` for JSON output. It sends one request a second at most and backs off on 429. On stderr it says which access path it used. The access paths, in order:
    1. **App-only OAuth** with the studio's read-only Reddit app. The script reads the credentials itself from Secrets Manager (`wigglewing/marketing/reddit`, see `standards/secrets.md`) and keeps the token in memory. Never print the secret or the token, and never paste them into the chat.
    2. **Keyless public JSON**, used automatically when the secret is missing or unreadable or the token request fails.
  - Cite the thread or comment **permalink** it prints, with the post date and score as of today. Quote at most one sentence. Don't name or link individual users. Counting threads is evidence; saying what "Reddit thinks" is an **Inference:**.
  - **Exit code 2 means Reddit blocked the request** (HTTP 403 or a login redirect). If it says "keyless", the Reddit app isn't set up yet or can't be read (owner-action issue #18), so tell the user. Then:
    1. WebSearch `site:reddit.com/r/<sub> <query>`, then WebFetch the thread URLs. (As of 2026-11-12 these tools can't reach reddit.com: WebSearch rejects the domain and WebFetch refuses it. Try once, then move on.)
    2. Otherwise, write "Reddit: not reached (blocked, HTTP <status>)" under **Open questions** in the report. Never present a guess about Reddit sentiment as a finding.
  - Never log in as a user, use a password grant, disguise the client, post, comment, vote or send messages. Posting to Reddit is manual and follows `standards/channels.md`.
- For a broad market question, and only when the user asks for "deep" research, use the `deep-research` skill to fan out.
- Keep a running source list as you go: URL, title, date accessed. Every fact in the report needs a numbered source.
- Never include the owner's name, email or other private details in search queries or fetches.

## 2. Write the report
1. Copy `MK_HOME/templates/research-report.html` to `MK_HOME/research/<brand>/<YYYY-MM-DD>-<slug>.html` (today's date; the slug describes the topic, e.g. `competitors`, `pricing`, `instagram-landscape`).
2. Fill in every `{{…}}`, including all `research:*` meta tags. Set `research:supersedes` on a re-run. Delete template sections that don't apply rather than leaving them empty.
3. Apply the evidence rules: `[n]` citations, "as of" dates on ratings and prices, `class="inference"` on conclusions, "not found" when something can't be verified.
4. Recommendations must tie to the decision and respect `standards/voice.md` (for example, no claims GlutenScan can't back up).

## 3. Publish to the library
1. `node MK_HOME/bin/build-research-index.mjs`, then fix any `problem:` lines it prints.
2. Add the report to the **Research** section of `MK_HOME/brands/<brand>.md` (date, title, relative link, one-line takeaway).
3. If findings suggest changing positioning or messages in the brand profile, **propose** the edit to the user. Don't make it without their OK.
4. Commit in `MK_HOME`: `research(<brand>): <title>`. Push only if the user asks or the repo's workflow says to.
5. Reply with: the summary bullets, the recommendations, and the report's path (`file://` link). Offer to publish it as a shareable page.
