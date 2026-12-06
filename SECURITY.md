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
- [x] After pushing, open the live Product Page and demo on a phone and walk through Speed Read once.
- [x] People outside this machine completed Speed Read on the public demo without coaching. Their notes are in the reader shipped with Build 5.

---

## Build 5 addition (December 6, 2026)

**What we checked today**

1. **Live hosting.** `GET` on the Product Page and `/demo/` both returned HTTP 200 after ship commit `3208857`. The served HTML matched that commit. After the timed rollback, the Product Page no longer contained the probe marker.
2. **Deploy log.** GitHub Actions run [47700967900](https://github.com/building-with-ai-f26/jf5547-flashread/actions/runs/47700967900) built and deployed `3208857` in 35 seconds (20:58:57Z). Environment: `github-pages`. Restore deploy: [47701603898](https://github.com/building-with-ai-f26/jf5547-flashread/actions/runs/47701603898).
3. **Secrets in Git.** Reachable commits were searched for OpenRouter (`sk-or-v1-` + hex) and private PostHog (`phx_`) signatures. No matches. Commits touching `.env` or `**/.env`: 0. Root `.env` is gitignored.
4. **Spending cap.** Still the November 23 report: $25 monthly on the OpenRouter account UI. The dashboard was not opened on December 6.
5. **Rollback.** Probe `247791a` was deployed, then reverted as `3bbf42b`. Clock start: revert push 16:04:44 New York time. Live Product Page lost the marker at 16:05:31. **47 seconds.**

**Public workflow**

Testers completed the public Speed Read without coaching. An automated Chrome session starting only from the Product Page also reached “End of the document” on desktop (998/998) and a 390×844 viewport (2,981/2,981). PostHog ingest returned HTTP 200 for reading events. Session replay stayed off.

---

## Build 4 addition (November 30, 2026)

Uploaded text is now wrapped as untrusted source data on the summary, quiz, and podcast routes, and the model is told not to follow instructions inside it. A nine-word fixture that previously became an invented earnings note now stays a fragment. This does not change the public site: GitHub Pages still has no AI route and no key. The OpenRouter response is decoded as UTF-8 so punctuation is not corrupted in transit. No new secret was added. The November 30 eval estimate is under $0.05 and was not checked against the provider invoice. The $25 monthly cap reported on November 23 was not re-opened.
