# Switch

EV switching for Grab drivers in Cambodia. Plan: `docs/designs/switch-plan.md`.

| Part | Stack |
|---|---|
| `api/` | Hono on Cloudflare Workers (`cf` CLI + Vite), D1, R2 |
| `web/` | Next.js portal for admins and bank partners |
| `mobile/` | Flutter driver app (Khmer default, English) |

## API
```sh
cd api
bun install
bun run db:migrate      # apply migrations to local D1
bun run dev             # local server
bun run typecheck       # regenerates Env types from cloudflare.config.ts
bunx hono request /health   # {"ok":true,"tables":17}
```
The D1 ID in `cloudflare.config.ts` is a local placeholder. Replace it with the real UUID when you provision for deploy.

## Mobile
```sh
cd mobile
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:8787   # Android emulator; iOS sim: http://localhost:8787
flutter analyze && flutter test
```

## Web portal
```sh
cd web
bun install
bun run dev     # http://localhost:3000
bun run lint && bun run build
```
