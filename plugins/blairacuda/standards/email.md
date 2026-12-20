# Email

Accepted 2026-11-09. Applies to every site and app backend. Current state and the rollout plan are in cloudEngineer (`standards/email.md`, backlog E-01…E-07).

## 1. The standard in one paragraph
**Resend sends every email we send. Fastmail receives every email sent to us.** Sites never call an email provider directly. Each site validates the form, saves the submission in its own database, and then calls one small internal service, the **mail gateway**, which owns the Resend key, the templates, contact lists, consent and unsubscribes. Klaviyo, SES and the Cloudflare `send_email` binding are retired for sending.

## 2. Architecture
```
 wigglewing.com Worker ──service binding──┐
 glovelens.com  (site)                    │
 GloveLens Lambda ──HTTPS + bearer token──┼──►  wigglewing-mail Worker  ──►  Resend API ──► recipient
 blairadventures (Netlify fn) ──HTTPS─────┘      (repo wigglewing/mail)           │
                                                   │  D1: sends, contacts,        └─ webhooks (delivered,
                                                   │      consent, suppressions        bounced, complained)
                                                   └─ templates/ (HTML + text)          ──► gateway
```

**Why a gateway rather than each site calling Resend directly:** we have three runtimes (Worker JS, Lambda Python, Netlify). Without a gateway, each would carry its own copy of the key, the templates, the consent rules and the bounce handling. With one, there's a single API key to rotate, a single place a template changes, and a single list of who opted in and out. It's about 300 lines of Worker code.
*Lighter alternative, if you'd rather not run a service:* a shared `@wigglewing/mail` package plus a Python twin, with one Resend key per site. That's less infrastructure, but the logic is duplicated and harder to keep consistent. **Decided: gateway.**

### Gateway API (v1)
All endpoints are internal. Workers use a service binding (no public route). External callers use `https://mail.wigglewing.com/v1/*` with a per-caller bearer token stored in their own secret store.

| Endpoint | Purpose | Body |
|---|---|---|
| `POST /v1/notify` | Alert **us** (contact message, new signup). Goes only to an allow-listed internal inbox for that site. | `{site, kind, replyTo, fields{}, ref}` |
| `POST /v1/send` | Email **a person**, using a named template only. Callers can't send free-form subject or body. | `{site, template, to, data{}, idempotencyKey}` |
| `POST /v1/contacts` | Add or update someone on a list, with consent recorded. Starts double opt-in if the list needs it. | `{site, list, email, consent{text, source, at}}` |
| `GET /u/:token` | One-click unsubscribe (also targeted by the `List-Unsubscribe` header). | |
| `POST /webhooks/resend` | Delivery, bounce and complaint events → `sends` table + suppression list. Signature verified. | |

## 3. Rules every site follows
1. **Save first, send second.** Write the submission to the site's own store (D1 or DynamoDB) before calling the gateway, and record the result (`emailed`, `email_error`, Resend message id). wigglewing.com already does this; it is the model to copy.
2. **Every public form has** Turnstile (server-side siteverify, failing closed, with action and hostname checked), a honeypot field, length limits, and a per-IP rate limit.
3. **Never relay user content to user-supplied addresses.** Anything we send to the address someone typed uses a fixed template that contains none of their free text. That stops our forms from being used to send spam. Send at most one automatic reply per address per 24 hours.
4. **Messages to us** come from `forms@<domain>`, with `Reply-To` set to the person, so answering is just hitting Reply in Fastmail.
5. **`hello@<domain>` is the standard address for every brand**, both inbound (Fastmail) and outbound. Existing addresses such as `info@glovelens.com` stay as Fastmail aliases.
6. **Messages to people** come from `"<Brand>" <hello@<domain>>`, never `noreply@`, so that replies reach a person. Every message has a plain-text part.
7. **Marketing needs consent.** The signup form says what the person will get. Lists use **double opt-in** (decided). Consent text, source, time and country are stored. Every marketing email has a visible unsubscribe link plus `List-Unsubscribe` and `List-Unsubscribe-Post: List-Unsubscribe=One-Click` headers, which Gmail and Yahoo require for bulk senders.
8. **Suppression wins.** Bounced, complained and unsubscribed addresses are never emailed again by any site.
9. **Idempotency:** every `/v1/send` passes an `idempotencyKey` (for example `waitlist-welcome:<email>`), which goes through to Resend's `Idempotency-Key` header.
10. **Privacy:** logs never contain message bodies, and email addresses in logs are masked (`j***@gmail.com`). Retention: **12 months** for contact messages, signups and send logs (decided). Consent and suppression records are kept for as long as the contact exists, and suppressions after that, so that an address that opted out stays opted out.
11. **Secrets:** a Resend API key has *sending access* and is limited to one domain where possible. Keys live in Worker secrets or AWS Secrets Manager, never in CloudFormation parameters, env files or repos.

## 4. Domains and DNS (all in Cloudflare)
| Purpose | Domain verified in Resend | From |
|---|---|---|
| Transactional + notifications | `wigglewing.com`, `glovelens.com`, `blairadventures.com` | `hello@` / `forms@` |
| Marketing broadcasts | `updates.<domain>` (separate reputation) | `"GloveLens" <hello@updates.glovelens.com>` |

- Resend adds DKIM at `resend._domainkey.<domain>` and its own return-path MX/SPF on the `send.<domain>` subdomain. The **apex SPF and Fastmail MX stay untouched.**
- DMARC on every domain: `v=DMARC1; p=quarantine; rua=mailto:dmarc@wigglewing.com; adkim=r; aspf=r`. Move glovelens.com from `p=none` once the Resend DKIM is verified, and add `p=reject` later once reports are clean.
- Remove the `feedback-smtp.us-west-2.amazonses.com` MX from the glovelens.com apex after SES is retired.

## 5. Templates
- They live in the gateway repo under `templates/<site>/<name>.{html,txt}` and use design-system tokens, rendered at build time. React Email is fine if we want components.
- Starter set:
  - `wigglewing/contact-received`: automatic acknowledgement to the sender (decided). Fixed text with none of their message; at most 1 per address per 24h
  - `glovelens/waitlist-confirm`: double opt-in link
  - `glovelens/waitlist-welcome`
  - `*/internal-notify`: one generic layout for alerts to us
- Every template change gets a preview render in its PR, and the reviewer checks both the HTML and the text version.

## 6. Testing and preview environments
- Preview and CI use a **separate Resend API key**, and the gateway in preview mode sends only to `*@resend.dev` test addresses (`delivered@`, `bounced@`, `complained@`). That way the reviewer can exercise the bounce and complaint paths without emailing a real person.
- Each site's smoke test submits its form in preview and checks that the D1/DynamoDB row and the gateway's `sends` row both exist with `delivered`.

## 7. Cognito auth email
Custom Email Sender Lambda trigger → gateway → Resend (decided 2026-11-12). Klaviyo, SES and the Cloudflare `send_email` binding are retired for sending.
