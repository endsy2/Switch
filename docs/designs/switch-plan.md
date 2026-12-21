# Switch MVP: Flutter driver app + Hono API

## THIS RUN: project setup only (P0)
No features. Steps:
1. `mkdir dichi/switch` and `git init` (no commit until approved). Add a root `.gitignore` (node_modules, .wrangler, .dev.vars, build/, .dart_tool/) and a short README with run commands.
2. API: `bun create hono@latest api --template cloudflare-workers`, then `bun add zod @hono/zod-validator`.
   Add `d1_databases` (DB, `switch-dev`) and `r2_buckets` (DOCS) to `wrangler.toml`. Create `migrations/0001_init.sql` with the tables below
   (schema only, no seed beyond EV models / lenders / branches / stations). `src/index.ts` has only `GET /health` → `{ok:true}`.
   Use local D1 only (`wrangler d1 migrations apply switch-dev --local`): no Cloudflare login or remote resources.
3. Mobile: `flutter create --org com.switchev --platforms ios,android mobile`, then add `http flutter_secure_storage
   flutter_localizations intl` (map and picker packages wait until their phase). Turn on `generate: true` and add
   `l10n.yaml` + `app_km.arb`/`app_en.arb` (tab labels only). `main.dart` gets a 4-tab shell (Tasks · Charge · Loan · Me) with empty
   placeholder screens and an `ApiClient` base URL from `--dart-define=API_URL`.
4. Copy this plan to `switch/docs/designs/switch-plan.md`.

Setup verification:
- `cd api && bun run dev`, then `curl localhost:8787/health` returns `{"ok":true}`.
- `wrangler d1 execute switch-dev --local --command "select name from sqlite_master"` lists the tables.
- `cd mobile && flutter analyze && flutter test` (update the default widget test to check that the 4 tabs exist).
- Report each check as PASS / FAIL / NOT VERIFIED.

Everything below is the **roadmap for later**. It is not built in this run.

## Context
Switch exists as a pitch deck plus Figma designs (Driver App, Lender Portal, Components). Turn it into a
**real MVP for the ACLEDA pilot** (Phnom Penh, Mar–May 2027):
- **Flutter** driver app with all 4 tabs (Tasks · Charge · Loan · Me), in Khmer (default) and English.
- **Hono** API on Cloudflare Workers, with D1 for data and R2 for documents.
- Lender side is **API only** (no lender UI yet). Rider promo codes stay out of scope: they live in Grab's rider app.

Decisions made: phone + SMS OTP sign-in · Khmer + English · monorepo at `dichi/grab pitch deck/switch/`.

## Layout
```
grab pitch deck/switch/       (own git repo, inside the pitch deck folder)
  api/                        Hono + wrangler
    src/index.ts              app + route mounting
    src/routes/{auth,loan,lender,charge,me,tasks}.ts
    src/loan-math.ts          the one place loan numbers are computed
    migrations/0001_init.sql  wrangler d1 migrations
    seed.sql                  EV models, lenders, branches, stations from Figma
    test/                     vitest (+ @cloudflare/vitest-pool-workers)
  mobile/                     flutter create
    lib/main.dart, lib/api.dart, lib/l10n/{app_km.arb,app_en.arb}
    lib/screens/{tasks,charge,loan,me}/...
  docs/designs/switch-plan.md master plan (copy of this file, updated per phase)
```
Dependencies, kept to the minimum:
- API: `hono`, `zod` + `@hono/zod-validator` (to validate input), `hono/jwt` (built in).
- Mobile: `http`, `flutter_secure_storage` (token), `flutter_localizations`/`intl`, `flutter_map` (OpenStreetMap, no API key), `image_picker`/`file_picker`.
- No ORM: plain D1 prepared statements. No state library: `ChangeNotifier` + `setState`.

## Data model (D1)
`drivers` (phone, name, ev_status: none/applied/has_ev, locale) · `otp_codes` (hash, expires, attempts) ·
`ev_models` (Sora e-Sedan, Volta City 5, Volta Ride 7, price) · `lenders` (name, api_key_hash) · `branches`
(Toul Kork, Sen Sok) · `loan_applications` (driver, ev_model, quote_cents, status) · `application_lenders`
(per-lender status) · `documents` (r2_key) + `document_shares` (doc, lender) · `offers` · `meetings` ·
`stations` (also Siem Reap and Sihanoukville, which closes the Figma TODO) · `charging_sessions` · `wallet_tx` (ledger) ·
`referrals` · `tasks` + `task_progress`.

Store money as integer cents. Loan state per lender:
`pending → docs_requested ↔ pending → offered | declined`, then the driver accepts an offer, a meeting is scheduled, and the loan is funded.

## Phases (each ends runnable)
**P0 Scaffold.** `bun create hono` (cloudflare-workers template), D1 + R2 bindings in `wrangler.toml`, migration + seed,
`flutter create mobile`, l10n setup, and a shell with 4 bottom tabs.

**P1 Auth + Me.** `POST /auth/otp` (rate limited per phone and IP; send through Twilio via `fetch`, fixed code `000000`
only when `ENV=dev`), `POST /auth/verify` returns a JWT, and middleware guards everything else. Me tab: profile, language switch,
and consent to share driver data (the "Ask to Grab" in the pitch needs this).

**P2 Loan flow (core).**
- Driver side: start → about you → choose EV → select lenders → tracker → respond / upload document
  (shared **only** with the chosen lender: R2 streamed through the Worker after an ACL check, never public) →
  compare offers → branch meeting → next steps.
- Lender side: `x-api-key` auth, then inbox, request a document, decline, conditional offer, branch invite. Seed an ACLEDA key.
- `loan-math.ts`: 20% deposit + $150 fee upfront, 9.5%/yr, 48 months. The server computes every offer, so the
  driver and lender screens always show the same numbers. This structurally fixes the EVL-0142 mismatch.

**P3 Charge.** Map of partner stations, station detail with the partner discount, and charging sessions. Payment is debited
from the wallet ledger. *Assumption: no partner-charger API exists yet, so sessions start and stop from the app and the kWh
amount is entered or simulated.*

**P4 Tasks + invites + Me extras.** Tasks/rewards, an invite code with the referral bonus ($15 moto / $25 tuk-tuk / $50 car)
paid by a **Workers Cron Trigger** after 30 days of the referee being active, insurance info (static), and wallet top-up.
*Assumption: top-up is credited by an admin/lender endpoint for now. Real payments (ABA PayWay / KHQR) are a separate decision.*

**P5 Pilot hardening.** Staging deploy (`wrangler deploy --env staging`), audit log on loan and document actions,
document retention and delete, and a Khmer copy review.

## Open questions (defaults used until answered)
- EVL-0142 seed: use the revised $25,550 quote ($5,260 upfront, $513.52/mo).
- SMS provider: Twilio (Cambodian local providers are an alternative).
- Wallet top-up and charger billing: ledger only until a payment partner is chosen.
- Lender Portal UI: later phase, using the same API.

## Process notes
- P2 has the most complex state (loan + documents + lender ACL). Suggest running `/egm:egm-brainstorm` → `egm-draft`
  → `egm-review` on it before implementing (manual; the user starts it).
- Route per phase: developer → reviewer + qa-tester. At most 2 parallel writers (api/ and mobile/ own separate files).
- Per AGENTS.md: no init/auto-setup scripts in `dichi/`. `switch/` gets a plain `git init` only with your approval.

## Verification
- `cd api && bunx vitest`: loan math asserts $24,900 → $500.45/mo and $25,550 → $513.52/mo; route tests on
  Miniflare D1 for OTP (expiry, attempt limit), the document ACL (another lender gets a 403), and lender state transitions.
- `cd mobile && flutter analyze && flutter test`: no warnings, plus a smoke test that the 4 tabs render in km and en.
- End-to-end per phase: `wrangler dev` + iOS simulator/Android emulator. Run the Dara Sok scenario: sign in → apply →
  lender requests a doc (curl) → upload → lender offers → the driver sees the identical numbers → book a Toul Kork meeting.
- Report each check as PASS / FAIL / NOT VERIFIED with its command.
