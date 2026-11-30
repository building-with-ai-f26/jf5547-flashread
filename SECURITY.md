# SECURITY.md — FlashRead Build 3 audit

**Date:** November 23, 2026  
**Lane:** Beginner  
**App type:** No AI and no database on the public site. Speed reading is static HTML/JavaScript on GitHub Pages. Optional AI summary, quiz, and podcast run only on the local Windows server (`app/serve.ps1`) with `OPENROUTER_API_KEY` in a gitignored `.env`. There is no sign-in and no product database.

**Public URLs**

- Product Page: https://building-with-ai-f26.github.io/jf5547-flashread/
- Speed-reading demo: https://building-with-ai-f26.github.io/jf5547-flashread/demo/

---

## What we checked

1. **Access-control test for this app type**  
   Searched the repository and the live Product Page / demo HTML for secret key patterns: `sb_secret_`, `service_role`, `sk-or-`, `sk-ant-`, `sk-proj-`, `sk_live_`, and real OpenRouter keys. Confirmed `.env` is gitignored and not tracked.

2. **Secret keys on the server**  
   Confirmed the OpenRouter key is read only in `app/serve.ps1` from `.env` or the process environment, never pasted into HTML. The public demo blocks AI `fetch` calls when the hostname is `github.io`.

3. **File storage**  
   No cloud storage buckets. Local podcast WAV/MP3 files under `app/narration/` are gitignored. The local server binds to `127.0.0.1` only.

4. **Production vs agent**  
   Added a Shipping section and an Ask-me-first list in `AGENTS.md` (push/deploy, keys, spend, destructive git/data commands).

5. **Spending caps and rate limits**  
   Public GitHub Pages has no paid API routes. Local AI routes now return **429** after 10 AI POSTs in 60 seconds. John set a **$25** monthly spend cap on the OpenRouter account (provider dashboard setting; not stored as a secret in this repo).

6. **Dependency audit**  
   No `package.json` and no Python packages. There is nothing for `npm audit` or `pip-audit` to scan. PDF.js and PostHog load from CDNs in the browser.

7. **Agent security review**  
   Ran a Cursor security-review pass on the repo (local vs GitHub Pages). Findings are summarized below.

---

## What we found

| Area | Result |
| --- | --- |
| Live Product Page HTML | No `sk-or-`, `sk-ant-`, `sk-proj-`, `sk_live_`, `service_role`, or `sb_secret_`. `OPENROUTER_API_KEY` appears only as documentation text (variable name), not a key value. PostHog `phc_…` is present and is the public project token. |
| Live demo HTML | Same: no secret API keys. PostHog `phc_…` only. |
| Committed repo | Only placeholder `sk-or-v1-replace-with-your-key` in `.env.example`. Real `.env` is ignored. |
| Path traversal on local server | Requests cannot leave `app/`; repo-root `.env` is not served. |
| XSS from PDF / AI text | Reader and AI UI use `textContent`, not `innerHTML`. |
| Public AI abuse | Demo does not call `/api/*` on GitHub Pages. |
| Local AI abuse / cost | Previously unthrottled on localhost while the server runs (medium). |
| Serving `serve.ps1` as a static file | Possible before the fix (low). |

---

## What we fixed

1. **Rate limit on local AI routes** in `app/serve.ps1`: more than 10 `POST`s to `/api/summarize`, `/api/quiz`, or `/api/podcast` in 60 seconds returns **429** with a clear JSON message.
2. **Static file deny list:** `.ps1` and `.env` under `app/` return 404.
3. **Docs for agents and graders:** this file, plus Shipping / Ask-me-first / mistake-based rule in `AGENTS.md`, and PRD notes on hosting and security.

---

## Remaining issues

1. Local AI routes are still unauthenticated by design (personal laptop only). Anyone or any script on the same machine can call them while `serve.ps1` is running, subject to the new rate limit. Stop the server when not demoing.
2. PDF.js is loaded from cdnjs without Subresource Integrity.
3. Quiz answers are returned to the browser for client-side scoring (integrity, not secret leakage).
4. OpenRouter monthly spend cap is set to **$25** in the OpenRouter account UI (John reported November 23, 2026). This repo cannot re-read that dashboard setting later.
5. No classmate phone walkthrough was re-run as part of this November 23 write-up; the public demo was already serving HTTP 200 after earlier Build 3 commits.

---

## Manual actions for John (outside the repo)

- [x] OpenRouter monthly spending cap set to $25.
- [ ] Do not commit `.env`.
- [ ] After pushing, open the live Product Page and demo on a phone and walk through Speed Read once.

---

## Build 4 addition (November 30, 2026)

Uploaded text is now wrapped as untrusted source data on the summary, quiz, and podcast routes, and the model is told not to follow instructions inside it. A nine-word fixture that previously became an invented earnings note now stays a fragment. This does not change the public site: GitHub Pages still has no AI route and no key. The OpenRouter response is decoded as UTF-8 so punctuation is not corrupted in transit. No new secret was added. The November 30 eval estimate is under $0.05 and was not checked against the provider invoice. The $25 monthly cap reported on November 23 was not re-opened.
