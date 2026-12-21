# AGENTS.md: Switch

Switch makes EVs the easy choice for Grab drivers in Cambodia. This is the real MVP for the ACLEDA pilot
(Phnom Penh, Mar–May 2027). The product background (pitch deck, Figma) is in `../AGENTS.md`.
The master plan and phase status are in `docs/designs/switch-plan.md`. Read it before starting a phase, and update it after.

## Layout
| Path | What |
|---|---|
| `api/` | Hono on Cloudflare Workers, using the `cf` CLI + Vite (not wrangler), with D1 (`DB`) and R2 (`DOCS`). See `api/AGENTS.md` for the cf and Hono CLI rules. |
| `api/migrations/` | D1 SQL migrations. Never edit an applied one; add `0002_*.sql`. |
| `web/` | Next.js 16 portal (App Router, `src/`, Tailwind). Two roles: `admin` (Switch team) → `/admin`, `lender` (bank partner, e.g. ACLEDA) → `/lender`. Read `web/AGENTS.md` first: Next 16 differs from older versions (`proxy.ts` replaces middleware, and Cache Components is on). |
| `mobile/` | Flutter driver app: 4 tabs (Tasks · Charge · Loan · Me), Khmer by default, plus English. |
| `docs/designs/` | Plan and specs (the EGM artifact directory). |

## Commands
```sh
# api
cd api && bun install
bun run typecheck            # regenerates Env types, then tsc
bun run db:migrate           # local D1
bunx hono request /health    # expect {"ok":true,"tables":17}
# web
cd web && bun install
bun run lint && bun run build
# mobile
cd mobile && flutter pub get
flutter analyze && flutter test
flutter run --dart-define=API_URL=http://10.0.2.2:8787   # Android emulator
```

## Rules
- **Money:** integer cents everywhere (DB, API, app). Never use floats for money.
- **Loan math:** 20% deposit + $150 admin fee upfront, 9.5%/yr fixed, 48 months,
  monthly = L·r / (1 − (1+r)^−48), r = 0.095/12. The server computes every figure, in one module, and the app never
  recomputes. Check: $24,900 → $500.45/mo, $25,550 → $513.52/mo.
- **Documents:** private. A lender sees a document only through a `document_shares` row. Serve R2 through
  the Worker after an ACL check; never use public URLs.
- **Input:** validate every request body with `zod` + `@hono/zod-validator`.
- **Bindings:** declare them in `api/cloudflare.config.ts`, then run `bun run typecheck`. Never write the `Env` type by hand.
  The D1 ID there is a local placeholder. Don't create Cloudflare resources unless asked.
- **Secrets:** keep them in `api/.dev.vars` (gitignored) and declare them as `bindings.secret()`.
- **Flutter:** this SDK splits Material into `package:material_ui/material_ui.dart`. Use
  `GlobalMaterialLocalizations.delegates` from it, not `flutter_localizations` (which doesn't support Khmer).
  New UI text goes in both `lib/l10n/app_km.arb` and `app_en.arb`.
- **State:** `ChangeNotifier` + `setState`. No ORM and no state library unless the plan says so.
- **Gates:** report each check as PASS / FAIL / NOT VERIFIED with the command behind it. Never commit without approval.
