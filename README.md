# Switch

An app that helps Grab drivers get an EV loan, find charging and earn discounts.

| Folder | What it is | Address |
|---|---|---|
| `backend/` | FastAPI. All data, business rules and permission checks | http://127.0.0.1:8010 |
| `portal/` | Next.js website for admin and banks | http://127.0.0.1:3010 |
| `driver_app/` | Flutter app for drivers (not created yet) | |
| PostgreSQL | Database, runs in Docker | 127.0.0.1:5440 |

## First time only

```bash
cp .env.example .env        # then change the password inside
cd backend && uv sync
cd ../portal && npm install
```

## Run it

Start the database from the project root:

```bash
docker compose up -d --wait
```

Then use one terminal for each of these:

```bash
cd backend && uv run fastapi dev app/main.py --port 8010
cd portal && npm run dev
```

Open http://127.0.0.1:3010. It should say "Connected". The API docs are at
http://127.0.0.1:8010/docs.

`docker compose down` stops the database and keeps its data. Adding `-v` deletes the data.

## Check it

```bash
cd backend && uv run pytest && uv run ruff check .
cd portal && npm run lint && npm run build
```

## Coding rules

1. Each backend feature has its own folder: `router.py` receives requests, `service.py` holds
   the business rules, `schemas.py` checks the data, `models.py` holds the database tables.
2. No database queries in `router.py`.
3. Every route needs a login unless we decide to make it public. `/health` is public.
4. Every bank query is limited to that bank's own data, with a test that proves it.
5. The portal and the driver app never connect to the database. They only call the backend.
6. Secret keys live in `.env`, never in the code, the portal pages or the driver app.
7. Money is stored as exact decimals, never as floating point numbers.
