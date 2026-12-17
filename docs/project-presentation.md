# Smart Hostel Management — Project Demonstration

## 1. Real-world problem

Manual accommodation processes make it difficult for students to discover
available rooms, submit complete applications, know who is reviewing a request,
and keep booking and payment records together. Hostel staff also need a
consistent place to manage capacity and communicate decisions.

## 2. Objectives

- Show students real hostel and room availability, room capacity, and prices.
- Let students submit applications and track status online.
- Create confirmed bookings when administrators approve applications.
- Keep room occupancy consistent with booking status.
- Give administrators operational statistics and management controls.
- Restrict hostel managers to their assigned locations.
- Record payments and accommodation support requests.

## 3. Intended users

- **Students:** discover rooms, apply, track bookings, update profiles, record
  payments, and report maintenance issues.
- **Administrators:** manage hostels, rooms, student accounts, applications,
  bookings, payments, and manager assignments.
- **Hostel managers:** see assigned hostels, adjust room details, and view
  applications, bookings, maintenance issues, and vacate requests for those
  hostels.

## 4. Functional requirements

The system has account registration and login, three roles, profile editing,
room search and filters, accommodation applications, approval/rejection,
bookings, payment verification, dashboards, notifications, complaints, and
vacate requests. The React-free interface is built with HTML, CSS, JavaScript,
and Bootstrap 5 and calls the JSON API for real database-backed records.

## 5. Database design

MySQL database: `smart_hostel_db`. Core entities are `users`, `hostels`, `rooms`,
`applications`, `bookings`, and `payments`. Supporting tables provide manager
assignments, Sanctum access tokens, notifications, complaints, and vacate
requests. Read [erd.md](./erd.md) for the full ERD, keys, and relationship
explanations.

## 6. API architecture

Laravel 12 API routes use the `/api/v1` prefix. Public routes support sign-up,
sign-in, and room browsing; Sanctum bearer tokens protect personal and staff
operations. Successful responses use `{ "success": true, "message": "...",
"data": ... }`; validation errors return HTTP 422 with field details.

## 7. CRUD operations

Demonstrate the hostel and room create/read/update/delete requests, an application
submission and decision, a resulting booking, and a recorded payment. See
[openapi.yaml](./openapi.yaml) and the Postman collection for request bodies,
authorization, sample responses, and expected status codes.

## 8. Security

Passwords use Laravel's adaptive password hashing. API tokens are issued and
revoked by Sanctum. Role/ownership checks run server-side; validation and
parameterized Eloquent queries protect data integrity. MySQL credentials and
application secrets are supplied via `.env`, which must never be committed.
Room availability is checked again inside transactions at booking time.

## 9. Documentation

OpenAPI: `docs/openapi.yaml`. Importable Postman collection:
`docs/smart-hostel.postman_collection.json`. Database ERD:
`docs/erd.md`.

## 10. Testing

Focused Laravel feature tests cover account registration, role denial, and the
transactional application-approval-to-booking flow. Run `composer test`.
Import the Postman collection and run public, student, administrator, and
invalid-request scenarios using the environment variables described in the
README.

## 11. Deployment

Deploy to a PHP 8.2+ host with MySQL 8+, Composer, HTTPS, and a document root
pointing to the Laravel `public/` folder. Configure production environment
variables, run database migrations, and use the host's supported release
process. Do not expose `.env`, source folders, or database files. A live public
deployment must be completed in the owner's hosting account.

## 12. Demonstration sequence

1. Browse available rooms without signing in.
2. Register and sign in as a student.
3. Filter rooms, submit an application, then show its pending status.
4. Sign in as an administrator and approve the application into an available
   room.
5. Return to the student dashboard to show the booking and notifications.
6. Submit a payment record and verify it as an administrator.
7. Create a manager, assign a hostel, and show that the manager's room and
   student views are restricted to that assignment.
