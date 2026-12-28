# Switch

An app that helps Grab drivers get an EV loan, find charging and earn discounts.

| Folder | What it is | Address |
|---|---|---|
| `backend/` | FastAPI. All data, business rules and permission checks | http://127.0.0.1:8010 |
| `portal/` | Next.js website for admin and banks | http://127.0.0.1:3010 |
| `driver_app/` | Flutter app for drivers. See its own [README](driver_app/README.md) | |
| PostgreSQL | Database | 127.0.0.1:5440 |

The backend, portal and database run in Docker. The driver app runs on a phone.

## First time only

```bash
cp .env.example .env        # then change the password and add the two keys inside
```

`DOCUMENTS_KEY` locks drivers' ID photos. Keep a copy somewhere safe, away from the backups:
without it, the photos can never be opened again.

`STATION_KEY` is sent by charging stations with every bill, so nobody else can make one.

## Run it

From the project root:

```bash
docker compose up -d --wait
```

There is no public sign-up. Create your own admin account once:

```bash
docker compose exec backend python -m app.auth.create_admin
```

Drivers have no sign-up either. Create a driver account the same way:

```bash
docker compose exec backend python -m app.drivers.create_driver
```

Then log in at the portal's online address. To log in at http://127.0.0.1:3010 instead, set
`COOKIE_SECURE=false` in `.env`.

## Put it online

One Cloudflare tunnel serves both addresses. In Cloudflare, create a tunnel called `switch`, put
its token in `.env` as `TUNNEL_TOKEN`, and add two public hostnames to it:

| Address | Service |
|---|---|
| `portal.<domain>` | `http://portal:3010` |
| `api.<domain>` | `http://backend:8010` |

Never add the database. To go offline, run `docker compose stop tunnel`.

## Update it

This is the production setup, so code changes only show up after a rebuild:

```bash
docker compose up -d --build --wait
```

| To do this | Run |
|---|---|
| See errors and logs | `docker compose logs -f backend portal` |
| Stop everything, keep the data | `docker compose down` |
| Stop everything and **delete the data** | `docker compose down -v` |

## Check it

With the database running:

```bash
cd backend && uv run pytest && uv run ruff check .
cd portal && npm install && npm run lint
cd driver_app && flutter analyze && flutter test
```

The tests use their own database, `switch_test`, and recreate it every time.

## Changing the database tables

Edit the feature's `models.py`, create a migration, read it, then rebuild. The backend applies
new migrations when it starts.

```bash
cd backend && uv run alembic revision --autogenerate -m "what changed"
```

## Live reload while coding (optional)

Stop the two containers but keep the database, then use one terminal for each command:

```bash
docker compose stop backend portal
cd backend && API_DOCS=true uv run fastapi dev app/main.py --port 8010
cd portal && npm install && npm run dev
```

The API docs are then at http://127.0.0.1:8010/docs.

This uses the same database as the containers. Once real users are on this computer's
database, use a separate one for coding.

## Coding rules

1. Each backend feature has its own folder: `router.py` receives requests, `service.py` holds
   the business rules, `schemas.py` checks the data, `models.py` holds the database tables.
2. No database queries in `router.py`.
3. Every route needs a login unless it is listed in `PUBLIC_ROUTES` in `backend/tests/test_auth.py`.
4. Every bank query is limited to that bank's own data, with a test that proves it.
5. The portal and the driver app never connect to the database. They only call the backend.
6. Secret keys live in `.env`, never in the code, the portal pages or the driver app.
7. Money is stored as exact decimals, never as floating point numbers.
