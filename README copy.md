# Inventory API

A warehouse inventory service: stock levels, stock adjustments with an audit history, and low-stock reporting.
One Node.js process serves both the JSON API and a small static page.

Dockerfiles, infrastructure-as-code and CI/CD pipelines are **intentionally absent**. The master-devops-agent skill generates them.

| | |
|---|---|
| Runtime | Node.js 20+ / TypeScript |
| Framework | Express |
| Database | PostgreSQL (`pg`), SQL migrations in `migrations/` |
| Cache / queue / workers | **none**: no Redis, no background jobs |
| Port | `PORT` (default 3000) |
| Health | `GET /healthz` (liveness), `GET /readyz` (checks the database) |

## Layout

```
inventory-api/
├── src/
│   ├── server.ts           # entry point: app.listen(PORT)
│   ├── app.ts              # Express app factory
│   ├── config.ts           # env config (zod-validated)
│   ├── routes/             # health, items
│   └── db/                 # repository interface, Postgres + in-memory implementations
├── migrations/             # 001_initial_schema.sql, 002_seed_items.sql
├── scripts/migrate.ts      # applies migrations once each
├── public/index.html       # stock table UI
└── tests/app.test.ts
```

## Run locally (no Postgres needed)

```bash
npm install
npm run dev          # http://localhost:3000
npm test
```

Without `DATABASE_URL` the app uses an in-memory store seeded with demo data.

## Production

```bash
npm ci
npm run build
npm run migrate      # needs DATABASE_URL; run once per release before rollout
npm start            # node dist/src/server.js, listens on $PORT
```

## Configuration

See `.env.example`. `ADMIN_API_TOKEN` and `DATABASE_URL` are secrets.

## API

| Method | Path | Auth |
|---|---|---|
| GET | `/api/items` | – |
| GET | `/api/items/low-stock` | – |
| GET | `/api/items/:sku` (includes adjustment history) | – |
| POST | `/api/items` | `Authorization: Bearer $ADMIN_API_TOKEN` |
| POST | `/api/items/:sku/adjust` `{ "delta": -5, "reason": "picked" }` | `Authorization: Bearer $ADMIN_API_TOKEN` |
