# Prisma Express Boundaries

Use isolated Express route factories, Prisma-backed services, snake_case serialization, and digest-only bearer-token storage when implementing the Smart Hostel API.

## What Happened
For Prince-TP/hostel-application-system task `backend-api`, the Laravel API's `success/message/data` envelope and snake_case Eloquent output were retained while target models use Prisma camelCase. Auth tokens are generated randomly, stored by SHA-256 digest, and never require a JWT signing secret. Room occupancy transitions lock PostgreSQL room rows and recalculate occupancy from confirmed/checked-in bookings. `RoomAssignment` remains modeled for Java servlet compatibility, while bookings are the target API's occupancy source.

## Takeaway
- Keep Prisma model names idiomatic camelCase and map legacy column/table names with `@map`/`@@map`.
- Convert responses centrally to snake_case, omit passwords/token digests, and flatten Prisma `_count` values to Eloquent-style `*_count`.
- Keep all environment examples to placeholders; never access user `.env` secrets. Rotate any exposed database password.
- Test routes with injected Prisma fakes when no safe PostgreSQL URL is available, but report live database CRUD and seed execution as unverified.
- Avoid importing the servlet-only `admins` model into the Laravel API authorization path without an explicit cross-stack identity contract.

## History
- 2026-12-18 (Prince-TP/hostel-application-system/backend-api): initial
