# Marketing sites

- **Stack:** static HTML and CSS, with only the JS a page needs, served as Cloudflare Workers static assets (`cloudflare.md` covers config, headers and deploys; that's the infra area). A site framework or build step is off-standard: ask the owner.
- **Design system:** CSS tokens and assets from the design system's web output, synced by the repo's script; no hard-coded colours or fonts outside it.
- **Copy:** product claims (what the app does, accuracy, privacy, pricing, platforms) must be in the brand profile, `brands/<id>.md` in the marketing repo (`$MARKETING_HOME`, default `~/projects/marketing`). Voice follows `standards/voice.md` there; images follow `standards/imagery.md` (no AI-generated imagery). A claim not in the profile is blocking, however reasonable it sounds.
- **Every page:** unique `<title>` and meta description, canonical URL, Open Graph and Twitter card tags with an image, `lang` set, one `<h1>`, a favicon, and an entry in `sitemap.xml`.
- **App links:** App Store / Play links use the real app id from the brand profile (`brands/<id>.md`), open the store, and use the official badges. No app id in the profile means no store link: say "coming soon".
- **Accessibility:** WCAG 2.2 AA: alt text on meaningful images (empty alt on decorative ones), colour contrast ≥ 4.5:1 for text, visible focus, keyboard reachable, landmarks.
- **Performance:** images in WebP/AVIF at the size shown, with `width`/`height` and `loading="lazy"` below the fold; no render-blocking third-party scripts. Target Lighthouse performance, accessibility, best practices and SEO ≥ 90 on mobile.
- **Privacy:** no analytics or third-party trackers without the owner naming them; any that exist are listed on the privacy page.
- **Links:** no broken internal links; external links to our own properties only, or ones the task names.
