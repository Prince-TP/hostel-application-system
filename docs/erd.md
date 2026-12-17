# Smart Hostel Management System — ERD

The Laravel migration in `database/migrations/` is the authoritative schema. Run
`php artisan migrate` to create the MySQL tables.

```mermaid
erDiagram
    USERS {
        bigint id PK
        string name
        string email UK
        string password
        enum role
        enum status
        string registration_number UK
        timestamp created_at
        timestamp updated_at
    }
    HOSTELS {
        bigint id PK
        string name
        enum type
        string location
        int total_capacity
        enum status
    }
    HOSTEL_MANAGERS {
        bigint hostel_id PK, FK
        bigint user_id PK, FK
    }
    ROOMS {
        bigint id PK
        bigint hostel_id FK
        string room_number
        enum type
        int capacity
        int current_occupancy
        decimal price_per_semester
        enum status
    }
    APPLICATIONS {
        bigint id PK
        bigint user_id FK
        bigint hostel_id FK
        bigint room_id FK
        bigint reviewed_by FK
        string academic_year
        string semester
        enum status
        timestamp reviewed_at
    }
    BOOKINGS {
        bigint id PK
        bigint application_id FK, UK
        bigint user_id FK
        bigint room_id FK
        string academic_year
        string semester
        enum status
        date check_in_date
        date check_out_date
    }
    PAYMENTS {
        bigint id PK
        bigint user_id FK
        bigint booking_id FK
        decimal amount
        string transaction_ref UK
        enum status
        date payment_date
        bigint verified_by FK
    }
    NOTIFICATIONS {
        bigint id PK
        bigint user_id FK
        string title
        text message
        boolean is_read
        timestamp created_at
    }
    COMPLAINTS {
        bigint id PK
        bigint user_id FK
        bigint hostel_id FK
        bigint room_id FK
        enum status
    }
    VACATE_REQUESTS {
        bigint id PK
        bigint user_id FK
        bigint booking_id FK
        enum status
    }

    USERS ||--o{ APPLICATIONS : submits
    HOSTELS ||--o{ APPLICATIONS : receives
    ROOMS o|--o{ APPLICATIONS : preferred_room
    USERS o|--o{ APPLICATIONS : reviews
    APPLICATIONS o|--o| BOOKINGS : creates
    USERS ||--o{ BOOKINGS : owns
    ROOMS ||--o{ BOOKINGS : assigned_to
    USERS ||--o{ PAYMENTS : makes
    BOOKINGS o|--o{ PAYMENTS : paid_for
    USERS ||--o{ NOTIFICATIONS : receives
    USERS ||--o{ COMPLAINTS : reports
    HOSTELS ||--o{ COMPLAINTS : contains
    ROOMS o|--o{ COMPLAINTS : concerns
    USERS ||--o{ VACATE_REQUESTS : submits
    BOOKINGS ||--o{ VACATE_REQUESTS : refers_to
    USERS }o--o{ HOSTELS : manages
    HOSTELS ||--o{ ROOMS : contains
```

## Relationships in plain English

- One user can submit many accommodation applications. Each application belongs
  to one student and one hostel; the requested room is optional.
- An administrator reviews applications. Approval creates one booking linked to
  that application. The unique `bookings.application_id` constraint prevents
  creating a second booking from the same application.
- A hostel contains multiple rooms. Each room has a capacity, a current
  occupancy count, a semester price, and an availability/maintenance state.
- A booking connects a student to a room for an academic year and semester.
  Occupancy is recalculated from confirmed and checked-in bookings in a
  transaction whenever a booking changes.
- Payments belong to students and may refer to a booking. Transaction references
  are unique to prevent accidental duplicate records.
- `hostel_managers` is the many-to-many assignment table: a manager can oversee
  several hostels, and each hostel can have multiple managers.
- Notifications, maintenance complaints, and vacate requests preserve the
  existing application's update and support workflows.
- Foreign keys protect record integrity. Hostel/room records with booking
  history are deliberately protected from destructive deletion by the API.
