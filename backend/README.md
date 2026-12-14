# وصلني — Wasalni API

الباك اند المشترك لتطبيق الراكب وتطبيق السائق ولوحة الأسطول: حساب واحد بثلاث أدوار، خطوط ومحطات، رحلات، طلبات رحلة بنافذة ٤٥ ثانية للقبول، تتبع مباشر لموقع الأتوبيس، محادثات، إشعارات، وموافقة الأدمن على مستندات السائق.

Shared backend for the three Wasalni clients: the passenger app, the driver app and the fleet dashboard.

## Stack

| Layer | Choice |
| --- | --- |
| Runtime | Node 20+ (TypeScript, compiled to `dist/`) |
| HTTP | Express 4 |
| Database | Postgres 14+ through `pg` (Supabase, Render, Neon or local) |
| Validation | zod (strict: unknown fields are refused) |
| Auth | JWT access token (15 min) + rotating refresh token, bcrypt password hashes |
| Uploads | multer, images and PDF, `MAX_UPLOAD_MB` |
| Docs | OpenAPI 3 generated from the route table, Swagger UI at `/docs` |

## Run it

```bash
npm install
cp .env.example .env          # set DATABASE_URL and JWT_SECRET
npm run db:local              # optional: embedded Postgres on 127.0.0.1:5433
npm run migrate
npm run seed                  # demo fleet, drivers, passengers, requests
npm run build && npm start    # http://localhost:8080/docs
```

`npm run seed` prints the demo accounts:

| Role | Email | Password |
| --- | --- | --- |
| Fleet admin | `admin@wasalni.local` | `Wasalni!2026` |
| Driver (approved) | `driver1@wasalni.local` | `Wasalni!2026` |
| Driver (pending approval) | `driver3@wasalni.local` | `Wasalni!2026` |
| Passenger | `sara@wasalni.local` | `Wasalni!2026` |

## Surfaces

One account table, three roles. A token from one surface is refused on another with `403 role_forbidden`.

* **`/api/v1/auth/*`** — register (passenger or driver), verify the email, log in, refresh, logout, forgot/reset password, my profile.
* **`/api/v1/passenger/*`** — home (my live request, buses on the road), trips and trip details, live tracking with ETA, request a ride, cancel, history.
* **`/api/v1/driver/*`** — my application and documents, home (online state, current trip, incoming requests, today’s numbers), go online/offline, push the bus position, accept/decline a request, trips (start, complete, cancel), passenger manifest and boarding, past rides, my buses.
* **`/api/v1/admin/*`** — fleet overview, live map, driver applications (approve/reject with documents), drivers, passengers, suspend/activate an account, trips, requests, routes and stations, vehicles, 14-day report.
* **`/api/v1/routes`** — public route and station reference.
* **`/api/v1/uploads`** — file upload (multipart or base64) for ID documents, licence, photo.
* **`/api/v1/threads/*`** — passenger ↔ driver chat.
* **`/api/v1/notifications/*`** — feed, unread count, mark read.

Every response is wrapped: `{ "data": ..., "meta": { "request_id": "...", "api_version": "v1" } }`. Errors are `{ "error": { "code", "message", "details" }, "meta": {...} }`.

## Ride request lifecycle

1. Passenger posts a request against a trip or a pickup station. The API prices it (base + per km × passengers), estimates the ETA and sets `expires_at = now() + RIDE_REQUEST_TTL_SECONDS` (default 45).
2. Every approved driver who is online gets a `ride_request` notification with the same fields the driver app card shows.
3. A driver accepts: the request is claimed in a transaction, attached to the driver’s active trip (one is started on the request’s route if none is open), seats are taken, a chat thread is opened and the passenger is notified. Declining hands the request back to the pool.
4. Unanswered requests expire on their own; the passenger sees `expired` and a notification.
5. Completing the trip marks its accepted requests `completed`, bumps the driver’s trip counter and notifies the riders.

## Security notes

* Suspension is enforced on the server: the next request with that account’s token is refused with `403 account_suspended`, and all refresh tokens are revoked.
* Refresh tokens rotate and are stored hashed; a replayed token ends every session for that account.
* Driver endpoints require an approved application (`403 driver_not_approved` until then).
* Validation refuses unknown fields, so a body cannot set a column it should not.
* In production the server refuses to boot with a missing, short or placeholder `JWT_SECRET`.

## Deploy

Render (or any Node host) with `npm run build` and `npm start`, `DATABASE_URL` pointing at a Postgres, `JWT_SECRET` set to a long random value, `PUBLIC_BASE_URL` left to `RENDER_EXTERNAL_URL`. Migrations run at boot when `RUN_MIGRATIONS=true`.
