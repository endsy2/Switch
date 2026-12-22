# Switch

**Making electric vehicles the easy choice for Grab drivers in Cambodia.**

Switch is a project by Group 11 of the Dichi Techpreneur Bootcamp, pitched to Grab Cambodia. It helps ride-hailing
drivers move from petrol motos, tuk-tuks and cars to EVs. It finds them financing, shows them where to charge
for less, and rewards them for bringing friends along.

> **Status:** project setup. The folder structure, database schema and app shells are in place; features are built
> phase by phase (see [Roadmap](#roadmap)).

## The problem
Few Grab drivers in Cambodia drive an EV. An EV costs more upfront, loans are hard to get, and drivers aren't sure
where to charge. Riders have no reason to choose an EV ride either.

## What Switch does

### For drivers: the Switch app (Flutter, Khmer + English)
| Tab | What the driver can do |
|---|---|
| **Loan** | Apply for an EV loan once and send it to several partner banks. Choose an EV, then pick the lenders. Upload documents, each shared **only with the lender it is for**. Track every application, compare offers side by side, and book a meeting at a bank branch. |
| **Charge** | A map of partner charging stations with the Switch driver discount. |
| **Tasks** | Invite friends with a personal code and earn a referral bonus when they switch: **$15** moto · **$25** tuk-tuk · **$50** car. |
| **Me** | Profile, language (Khmer / English), and consent to share driver data. |

Drivers sign in with their phone number and a one-time SMS code. **Drivers pay nothing.**

### For banks: the bank partner portal (web)
Partner banks, starting with **ACLEDA**, get a desktop inbox of loan applications shared with them. From there they can
request a document, decline, make a conditional offer, invite the driver to a branch, and mark a loan as funded.
A bank sees only the applications and documents shared with it.

### For the Switch team: the admin portal (web)
Admins manage partner banks and their staff accounts, as well as the charging stations shown on the driver map.

### For riders (through Grab)
Two-week EV promo codes in the Grab rider app (`EVMOTO168` 20%, `EVTUK8` 15%, `EVCAR10` 10%) create demand for EV rides.
These live in Grab's own app, not in this repo.

## Loan terms (pilot)
20% deposit + $150 admin fee upfront · 9.5% per year fixed · 48 months.
The server calculates every figure, so the driver and the bank always see the same numbers.

Example: a $24,900 EV → $19,920 loan → **$500.45 / month**.

## Business model
Drivers use Switch for free. Revenue comes from partners:
| Partner | Pays |
|---|---|
| Lenders (banks) | a fee per funded loan |
| EV makers | a fee per EV sold |
| Charging stations | a share per kWh |
| Grab | a fee per driver who switches |

## Roadmap
| Stage | When | Focus |
|---|---|---|
| Prepare | Jan–Feb 2027 | Build the MVP, onboard ACLEDA |
| Pilot | Mar–May 2027 | Phnom Penh: loans, bank portal, referrals |
| Grow | Jun–Sep 2027 | Charger discounts, more lenders and EV makers |
| Scale | Q4 2027 onward | Siem Reap, Sihanoukville |

Build phases are in [`docs/designs/switch-plan.md`](docs/designs/switch-plan.md).

## Architecture
```mermaid
flowchart LR
  D[Driver app<br/>Flutter] -->|HTTPS + JWT| A
  P[Web portal<br/>Next.js<br/>admin · bank partner] -->|HTTPS| A
  A[API<br/>Hono on Cloudflare Workers] --> DB[(D1<br/>SQLite)]
  A --> R2[(R2<br/>private documents)]
  A -->|SMS sign-in codes| S[SMS provider]
```
| Folder | Stack | Purpose |
|---|---|---|
| [`api/`](api) | Hono · Cloudflare Workers (`cf` CLI + Vite) · D1 · R2 · zod | One API for the app and the portal |
| [`mobile/`](mobile) | Flutter · Khmer (default) + English | Driver app |
| [`web/`](web) | Next.js 16 · Tailwind | Portal with two roles: `admin` and `lender` (bank partner) |
| [`docs/designs/`](docs/designs) | Markdown | Master plan and design specs |

**Privacy by design:** driver documents are never public. A bank can open a document only if the driver shared it with
that bank, and the API checks this on every request.

## Getting started
Requirements: [Bun](https://bun.sh), [Flutter](https://flutter.dev) (stable), and Node 20+.

### API
```sh
cd api
bun install
bun run db:migrate      # apply migrations to local D1
bun run dev             # local server
bun run typecheck       # regenerates Env types from cloudflare.config.ts
bunx hono request /health   # {"ok":true,"tables":17}
```
The D1 ID in `cloudflare.config.ts` is a local placeholder. Replace it with the real UUID when you provision for deploy.

### Mobile
```sh
cd mobile
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:8787   # Android emulator; iOS sim: http://localhost:8787
flutter analyze && flutter test
```

### Web portal
```sh
cd web
bun install
bun run dev     # http://localhost:3000
bun run lint && bun run build
```

## Team
Dichi Techpreneur Bootcamp, Group 11.
