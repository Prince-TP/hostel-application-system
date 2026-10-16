use hostel_db;
UPDATE admins SET password_hash='240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a' WHERE email='admin@hostel.com';
COMMIT;
SELECT id, name, email, role, status FROM admins;
