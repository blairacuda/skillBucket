# Cloudflare

- **Use:** DNS for every domain, static sites and edge logic as Workers (static assets + small API routes), D1 for small site data, Turnstile on every public form.
- **CLI:** `wrangler` in repos with a `wrangler.jsonc`/`wrangler.json`/`wrangler.toml`; the `cf` CLI everywhere else.
- **Config:** `wrangler.jsonc` checked in; bindings, routes and compatibility date in it, never only in the dashboard.
- **Previews:** every Worker change gets a preview version (`wrangler versions upload --preview-alias <slug>`), which takes no production traffic. Load it and show it working.
- **Security headers** on every site: HSTS, `X-Content-Type-Options: nosniff`, `Referrer-Policy`, a CSP that is at least report-only, `frame-ancestors`. Don't remove an existing header.
- **Forms:** Turnstile verified server-side (siteverify, fail closed, action and hostname checked), honeypot, length limits, per-IP rate limit. See `email.md` for what happens after.
- **DNS:** changes go through a PR that records before/after records; never delete MX, SPF, DKIM or DMARC records without the request naming them.
- **Worker code tests:** TypeScript or JS Worker code is tested with vitest and `@cloudflare/vitest-pool-workers` (tests run in the Workers runtime with local D1/KV bindings from `wrangler.jsonc`), coverage by `@vitest/coverage-istanbul`. The Worker folder has its own `package.json` with a `test` script (`vitest run --coverage`) and a `vitest.config.ts`. Tests never call production bindings, Turnstile or email: use the pool's local bindings and stub outbound `fetch`.
