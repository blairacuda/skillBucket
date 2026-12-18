---
name: social-post
description: Draft a social media post for a WiggleWing brand (GloveLens, GlutenScan, LostPuzzles, WiggleWing), get the owner's explicit approval of the exact caption and images, then publish it and record the result. Instagram is supported today; Facebook, X and Reddit are planned. Use when the user types /blairacuda:social-post <brand> <channel> <idea>, or asks to post, draft a post or publish to Instagram/Facebook/X/Reddit for one of these brands.
argument-hint: "<brand> <channel> <idea>  |  publish <post-dir>  |  queue [brand]"
---

# /social-post: draft → owner approves → publish → record

`MK_HOME` = `$MARKETING_HOME`, or `~/projects/marketing`. Read first: `MK_HOME/standards/approval.md`, `channels.md`, `voice.md`, `imagery.md`, `MK_HOME/brands/<brand>.md` and `MK_HOME/inventory/brands.yaml`.

**The one rule:** you never publish without the owner choosing **Approve** in this session for this exact post. See `standards/approval.md`.

## Channel support
| Channel | Draft | Publish |
|---|---|---|
| instagram | yes | `MK_HOME/bin/instagram.mjs` (single image or carousel) |
| facebook, x, reddit | yes | not built yet: give the owner the files to post by hand, and record the permalink they send |

If `inventory/brands.yaml` shows the brand's account `status` is not `live`, still draft the post, but stop before publishing and say which open issues in `blairacuda/marketing` block it (`gh issue list -R blairacuda/marketing --label accounts`).

## 1. Draft
1. Post dir: `<brand outputs dir>/posts/<YYYY-MM-DD>-<slug>/`. The outputs dir is `<local_path>/<outputs>` from the inventory: `marketing/` in the brand repo, or `MK_HOME/studio/` for WiggleWing. In a brand repo, work on branch `marketing/post-<slug>`.
2. Copy `MK_HOME/templates/post.md` to `post.md` and fill it in. Write `caption.txt`, `alt.json` and `media/01.jpg…`.
3. Media (no AI imagery, ever):
   - **Template:** in `~/projects/designSystem`, render `web/templates/social-ad.html?brand=<ds id>&format=<square|story|landscape>&headline=…`, using `npm run render` or a headless browser screenshot at the size given in `channels.md`. Convert to JPEG: `sips -s format jpeg -s formatOptions 90 in.png --out media/01.jpg`.
   - **Screenshot:** ask the owner for real screenshots, or capture them from a simulator running the app, and say which build. Never fake a UI.
   - **Photo:** only files the owner provides; record the source and license.
   - Record every source in the post.md table.
4. Caption: follow `voice.md` and the brand's message list. For Instagram, the hook goes in the first 125 characters, then "link in bio" if there's a CTA, then 3–8 specific hashtags at the end.
5. Run `node MK_HOME/bin/instagram.mjs check <post-dir>` and fix every error.

## 2. Approval
1. Show the owner: account and channel, the full caption exactly as it will post, each image (`open <post-dir>/media/*.jpg` so the owner sees the real files in Preview), the alt text, and the media sources.
2. Ask with AskUserQuestion: **Approve** / **Request changes** / **Discard**.
   - Request changes: edit and go back to step 2.1. The earlier approval no longer counts.
   - Discard: set `status: withdrawn` and stop.
   - Approve: run `check` again, then set `status: approved`, `approved_at: <now ISO>`, `approved_hash: <hash from check>` in post.md. Commit.
3. Approving the draft is not a request to publish now. Unless the owner said "post it" (or similar) with the approval, ask "Publish now?" as a separate question.

## 3. Publish (Instagram)
1. Do a dry run first: `node MK_HOME/bin/instagram.mjs publish <post-dir> --brand <id> --bucket <studio.media_bucket> --dry-run`.
2. Then the real run, the same command without `--dry-run`. The script reads the token from Secrets Manager, refuses if the content changed since approval, and writes `published_at`, `media_id` and `permalink` into post.md.
3. On failure the script sets `status: failed`. Show the error and don't retry on your own; a partial publish may have happened, so check the account first.
4. Commit the updated post.md. Reply with the permalink.

## `/social-post queue [brand]`
List post dirs with their status (draft / approved / failed) across the brand outputs dirs in the inventory. Don't publish from this list; each post needs its own approval.
