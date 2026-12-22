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
| `mobile/` | Flutter driver app: 4 tabs (Tasks · Charge · Loan · Me), Khmer by default, plus English. Feature-first `lib/`: `features/<auth|tasks|charge|loan|me>/{screens,widgets,data}`, with shared code in `core/` (API client, config) and `shared/widgets/`. A feature never imports another feature; move anything they share into `shared/` or `core/`. |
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

## Mobile: already built, reuse it
Check this table before writing mobile code. Don't add a second navigator, HTTP client, theme or bottom bar, and don't
add `go_router`. `http` is there only for map tiles (`TileClient`). When you add something shared, add a row here.

| Need | Use | File (`mobile/lib/`) |
|---|---|---|
| Switch tab | `AppNavigator.goTab(AppTab.charge)` | `core/navigation/app_navigator.dart` |
| Open or close a screen | `AppNavigator.push(AppRoutes.x, args: ...)`, `AppNavigator.pop()` | same |
| Add a screen | Add a name to `AppRoutes`, then register it in the `routes` map | same, and `main.dart` |
| Call the API | `api.get('/path')`, `api.post('/path', body: {...})`; catch `ApiException` (`status` is null when offline). Never create a `Dio()`; add missing verbs to `ApiClient`. | `core/api_client.dart` |
| Sign-in token | Write the JWT to `FlutterSecureStorage` under `authTokenKey`; `api` then sends it by itself | same |
| Progress or plug count | `CellBar` (battery cells, one per real unit; always show the numbers as text too) | `shared/widgets/` |
| Colours, font, theme | `AppColors` (green = energy, mango = reward or the one selected thing, forest = dark ground), `appFont`, `appTheme` | `core/theme.dart` |
| Show money | `formatCents(cents)` | `core/money.dart` |
| Change the app language | `appLocale.value = Locale('en')` (null = Khmer) | `core/app_locale.dart` |
| Bottom bar | `AppBottomNav` | `shared/widgets/` |

Status: the Tasks, Charge, Loan and Me screens are built on **sample data** (`sampleTasks`, `sampleInvite`, `sampleStations`, `sampleEvs`, `sampleBanks`,
`driverPoint`, `sampleDriver` in each feature's `data/`). The language choice on Me is not saved yet. The API has no `/tasks` or `/stations` route yet, and the map doesn't use GPS yet.
There is no station detail screen: swiping a card or tapping a pin selects it on the map.
The tab shell has no `SafeArea`, so each tab screen pads itself for the status bar. Loan covers EV → bank → papers → details → estimate → tracker → branch visit; nothing is sent. In debug builds the tracker has TEST chips to try each bank answer.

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
