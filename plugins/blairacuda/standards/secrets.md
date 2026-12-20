# Secrets

- **Where:** AWS Secrets Manager in the primary account and region (see the inventory). Cloudflare Worker secrets (`wrangler secret`) only for values a Worker reads at runtime. Never in repos, `.env` files committed or not, CloudFormation parameters, Lambda environment variables in plain text, PR text, logs, or chat.
- **Naming:** `<owner>/<area>/<name>`, lowercase, `/`-separated. Examples: `wigglewing/marketing/glovelens/instagram`, `blairacuda/github/wigglewingbot`. App runtime secrets keep their existing `/<app>/<env>/<name>` paths (listed in the inventory); new app secrets follow that same shape.
- **Shape:** JSON for anything with more than one field; a plain string only for a single token.
- **Tags:** every secret has `owner=<owner>` and `area=<area>`.
- **Who:** only the owner creates, updates, rotates or deletes secrets. Agents refer to secrets by name and read them only through a script that keeps the value in memory (never `echo`, never a file outside a `0600` temp file deleted on exit).
- **Code:** read secrets at runtime (Secrets Manager SDK call or a Worker secret binding), never at build time into an artifact.
- **Leak:** if a value appears anywhere it shouldn't, stop and tell the owner to rotate it. Don't try to scrub history yourself.
