# Switch

An app that helps Grab drivers get an EV loan, find charging and earn discounts.

| Folder | What it is | Address |
|---|---|---|
| `backend/` | FastAPI. All data, business rules and permission checks | http://127.0.0.1:8010 |
| `portal/` | Next.js website for admin and banks | http://127.0.0.1:3010 |
| `driver_app/` | Flutter app for drivers (not created yet) | |
| PostgreSQL | Database | 127.0.0.1:5440 |

The backend, portal and database run in Docker. The driver app runs on a phone or emulator.

## First time only

```bash
cp .env.example .env        # then change the password inside
```

## Run it

From the project root:

```bash
docker compose up -d --wait
```

Open http://127.0.0.1:3010. It should say "Connected". The API docs are at
http://127.0.0.1:8010/docs.

Changes in `backend/app`, `backend/tests` and `portal/src` show up right away. After changing
anything else, such as packages or `next.config.ts`, rebuild:

```bash
docker compose up -d --build --wait
```

| To do this | Run |
|---|---|
| See errors and logs | `docker compose logs -f backend portal` |
| Stop everything, keep the data | `docker compose down` |
| Stop everything and **delete the data** | `docker compose down -v` |

## Check it

```bash
docker compose exec backend pytest -p no:cacheprovider
docker compose exec backend ruff check --no-cache .
docker compose exec portal npm run lint
```

These containers are for development only. Going online needs a separate production setup.

## Coding rules

1. Each backend feature has its own folder: `router.py` receives requests, `service.py` holds
   the business rules, `schemas.py` checks the data, `models.py` holds the database tables.
2. No database queries in `router.py`.
3. Every route needs a login unless we decide to make it public. `/health` is public.
4. Every bank query is limited to that bank's own data, with a test that proves it.
5. The portal and the driver app never connect to the database. They only call the backend.
6. Secret keys live in `.env`, never in the code, the portal pages or the driver app.
7. Money is stored as exact decimals, never as floating point numbers.
