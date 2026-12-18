# Smart Hostel API

Express 5 + Prisma 6 API for the Smart Hostel application. The Prisma schema is the PostgreSQL source of truth; `prisma/seed.js` adds only a starter hostel and rooms and never creates credentials.

## Local setup

1. Install Node.js 20+ and PostgreSQL.
2. Copy `.env.example` to `.env` and set `DATABASE_URL` to the Neon pooled connection string and `DIRECT_URL` to the unpooled connection string. Never commit `.env`.
3. Run `npm ci`.
4. Apply the checked-in Prisma migration with `npm run db:deploy`.
5. Optionally add starter catalog rows with `npm run db:seed`. A first admin is created only when `BOOTSTRAP_ADMIN_NAME`, `BOOTSTRAP_ADMIN_EMAIL`, and a 12+ character `BOOTSTRAP_ADMIN_PASSWORD` are all set; no default credentials are created.
6. Run `npm start`; the API listens on port 3001 by default.

`npm test` runs isolated service/policy tests and in-process HTTP checks. No external database is needed for those checks. `npm run build` performs JavaScript syntax validation.

## API surface

Base API: `/api`. Health check: `GET /api/health`. API information: `GET /api/v1`. Interactive Swagger UI: `/swagger`; OpenAPI specification: `/docs/openapi.yaml`.

The v1 routes cover:

- Public catalog: `GET /api/v1/hostels`, `GET /api/v1/rooms`.
- Authentication and profile: register/login/logout/me, profile read/update, dashboard.
- Hostel administration: hostel and room CRUD, managers and assignments.
- Student operations: applications and decisions, bookings, payments, students, notifications, complaints, and vacate requests.

Successful responses retain the Laravel envelope `{ success, message, data }`; validation failures return 422 with an `errors` object. Payments can be linked to a booking or recorded directly against a hostel and optional room, matching both legacy payment workflows. Bearer tokens are random, stored only as SHA-256 digests, and expire after 30 days. New account passwords use bcrypt; existing 64-character SHA-256 passwords are verified and upgraded to bcrypt at successful login.

Protected routes use the source API's role and ownership rules: students see only their own records, managers are restricted to assigned hostels, and administrative mutations require an admin. The API does not include credentials for an initial administrator; create the first admin through a separately controlled database/bootstrap procedure before deploying an administrative UI.

## Vercel deployment

Create a separate Vercel project for this directory and set its Root Directory to `backend`. Vercel detects the exported Express app in `index.js` and routes requests through it as one serverless function; `vercel.json` sets a 30-second function duration. Configure `DATABASE_URL` with the Neon pooled URL, `DIRECT_URL` with the direct (unpooled) URL, and `FRONTEND_ORIGINS` with any additional deployed frontend origins (comma-separated if multiple). The production frontend origin `https://hosteapp.vercel.app` and local development origin are allowed by default; the API does not reflect arbitrary origins.

Create a separate Vercel project for `frontend/`, set its Root Directory to `frontend`, and set `VITE_API_URL` to the backend deployment URL ending in `/api/v1`. `VITE_API_URL` is public client configuration; never put database credentials or private secrets in it.

Before the first deployment, apply migrations from a trusted local/CI environment with `npm run db:deploy`, with both database URLs configured. Do not run destructive schema resets against a production database. Vercel builds regenerate Prisma Client through `postinstall`.

## Security and parity notes

- Never put database credentials in source control, deployment artifacts, chat, or logs. A database password was exposed in prior context; **rotate that password immediately**, revoke the old credential, and review database access logs.
- This API migration is schema-only and imports no existing MySQL records.
- `RoomAssignment` remains represented for compatibility with the servlet workflow; the new API uses `Booking` as the occupancy source.
- The legacy Java admin login uses a separate `admins` table and session authentication, while this API authorizes administrative actions through `users.role = "admin"`. Legacy admin accounts are not imported; create an API admin through the optional seed bootstrap or a trusted database procedure. The servlet-only workflows still need parity review before deleting their sources.
- The OpenAPI specification documents the v1 API; end-to-end checks against a live PostgreSQL database have not been run.
