-- ============================================================
-- HOSTEL MANAGEMENT SYSTEM - COMPLETE DATABASE SETUP
-- ============================================================

DROP DATABASE IF EXISTS hostel_db;
CREATE DATABASE hostel_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE hostel_db;

-- ============================================================
-- USERS TABLE
-- ============================================================
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    phone VARCHAR(30),
    gender VARCHAR(20) NOT NULL,
    course VARCHAR(150),
    department VARCHAR(150),
    year_of_study INT DEFAULT 0,
    reg_number VARCHAR(80) UNIQUE,
    date_of_birth DATE NULL,
    nationality VARCHAR(100),
    profile_pic VARCHAR(255) DEFAULT 'default-avatar.png',
    status VARCHAR(20) NOT NULL DEFAULT 'active',
    last_login TIMESTAMP NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_users_email (email),
    INDEX idx_users_reg_number (reg_number)
);

-- ============================================================
-- ADMINS TABLE
-- ============================================================
CREATE TABLE admins (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(50) DEFAULT 'admin',
    status VARCHAR(20) NOT NULL DEFAULT 'active',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================
-- HOSTELS TABLE
-- ============================================================
CREATE TABLE hostels (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    type VARCHAR(20) NOT NULL,
    location VARCHAR(200),
    description TEXT,
    warden_name VARCHAR(150),
    warden_phone VARCHAR(50),
    total_capacity INT NOT NULL DEFAULT 0,
    amenities TEXT,
    status VARCHAR(20) NOT NULL DEFAULT 'active',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- ============================================================
-- ROOMS TABLE
-- ============================================================
CREATE TABLE rooms (
    id INT AUTO_INCREMENT PRIMARY KEY,
    hostel_id INT NOT NULL,
    room_number VARCHAR(50) NOT NULL,
    floor VARCHAR(20),
    type VARCHAR(20) NOT NULL,
    capacity INT NOT NULL DEFAULT 1,
    current_occupancy INT NOT NULL DEFAULT 0,
    price_per_semester DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    status VARCHAR(20) NOT NULL DEFAULT 'available',
    amenities TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_rooms_hostel FOREIGN KEY (hostel_id) REFERENCES hostels(id) ON DELETE CASCADE,
    INDEX idx_rooms_hostel_status (hostel_id, status)
);

-- ============================================================
-- APPLICATIONS TABLE
-- ============================================================
CREATE TABLE applications (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    hostel_id INT NOT NULL,
    room_id INT NULL,
    academic_year VARCHAR(20) NOT NULL,
    semester VARCHAR(20) NOT NULL DEFAULT '1',
    reason TEXT,
    special_needs TEXT,
    emergency_contact VARCHAR(150),
    emergency_phone VARCHAR(50),
    status VARCHAR(20) NOT NULL DEFAULT 'pending',
    reviewed_by INT NULL,
    reviewed_at TIMESTAMP NULL,
    admin_comments TEXT NULL,
    applied_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT fk_applications_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_applications_hostel FOREIGN KEY (hostel_id) REFERENCES hostels(id) ON DELETE CASCADE,
    CONSTRAINT fk_applications_room FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE SET NULL,
    CONSTRAINT fk_applications_reviewer FOREIGN KEY (reviewed_by) REFERENCES admins(id) ON DELETE SET NULL,
    INDEX idx_applications_user_status (user_id, status)
);

-- ============================================================
-- ROOM ASSIGNMENTS TABLE
-- ============================================================
CREATE TABLE room_assignments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    hostel_id INT NOT NULL,
    room_id INT NOT NULL,
    application_id INT NULL,
    academic_year VARCHAR(20) NULL,
    semester VARCHAR(20) DEFAULT '1',
    check_in_date DATE DEFAULT (CURRENT_DATE),
    status VARCHAR(20) NOT NULL DEFAULT 'active',
    assigned_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    vacated_at TIMESTAMP NULL,
    CONSTRAINT fk_assignments_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_assignments_hostel FOREIGN KEY (hostel_id) REFERENCES hostels(id) ON DELETE CASCADE,
    CONSTRAINT fk_assignments_room FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE CASCADE,
    CONSTRAINT fk_assignments_application FOREIGN KEY (application_id) REFERENCES applications(id) ON DELETE SET NULL
);

-- ============================================================
-- NOTIFICATIONS TABLE
-- ============================================================
CREATE TABLE notifications (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NULL,
    admin_id INT NULL,
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    type VARCHAR(20) NOT NULL DEFAULT 'info',
    is_read TINYINT(1) NOT NULL DEFAULT 0,
    is_broadcast TINYINT(1) NOT NULL DEFAULT 0,
    action_url VARCHAR(255),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    read_at TIMESTAMP NULL,
    CONSTRAINT fk_notifications_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_notifications_admin FOREIGN KEY (admin_id) REFERENCES admins(id) ON DELETE SET NULL,
    INDEX idx_notifications_user_read (user_id, is_read)
);

-- ============================================================
-- NOTIFICATION READS (FOR BROADCASTS)
-- ============================================================
CREATE TABLE notification_reads (
    id INT AUTO_INCREMENT PRIMARY KEY,
    notification_id INT NOT NULL,
    user_id INT NOT NULL,
    read_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_notif_reads_notif FOREIGN KEY (notification_id) REFERENCES notifications(id) ON DELETE CASCADE,
    CONSTRAINT fk_notif_reads_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    UNIQUE KEY uq_notif_user (notification_id, user_id)
);

-- ============================================================
-- COMPLAINTS & MAINTENANCE REQUESTS TABLE
-- ============================================================
CREATE TABLE complaints (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    hostel_id INT NOT NULL,
    room_id INT NULL,
    category VARCHAR(50) NOT NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT NOT NULL,
    priority VARCHAR(20) NOT NULL DEFAULT 'medium',
    status VARCHAR(20) NOT NULL DEFAULT 'pending',
    admin_remarks TEXT NULL,
    resolved_by INT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    resolved_at TIMESTAMP NULL,
    CONSTRAINT fk_complaints_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_complaints_hostel FOREIGN KEY (hostel_id) REFERENCES hostels(id) ON DELETE CASCADE,
    CONSTRAINT fk_complaints_room FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE SET NULL,
    CONSTRAINT fk_complaints_admin FOREIGN KEY (resolved_by) REFERENCES admins(id) ON DELETE SET NULL,
    INDEX idx_complaints_user (user_id),
    INDEX idx_complaints_status (status)
);

-- ============================================================
-- PAYMENTS TABLE
-- ============================================================
CREATE TABLE payments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    hostel_id INT NOT NULL,
    room_id INT NULL,
    amount DECIMAL(10,2) NOT NULL,
    payment_method VARCHAR(50) NOT NULL,
    transaction_ref VARCHAR(100) NOT NULL UNIQUE,
    academic_year VARCHAR(20) NOT NULL,
    semester VARCHAR(20) NOT NULL DEFAULT '1',
    status VARCHAR(20) NOT NULL DEFAULT 'pending',
    notes TEXT NULL,
    verified_by INT NULL,
    payment_date DATE NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    verified_at TIMESTAMP NULL,
    CONSTRAINT fk_payments_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_payments_hostel FOREIGN KEY (hostel_id) REFERENCES hostels(id) ON DELETE CASCADE,
    CONSTRAINT fk_payments_room FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE SET NULL,
    CONSTRAINT fk_payments_admin FOREIGN KEY (verified_by) REFERENCES admins(id) ON DELETE SET NULL,
    INDEX idx_payments_user (user_id),
    INDEX idx_payments_status (status)
);

-- ============================================================
-- VACATE REQUESTS TABLE
-- ============================================================
CREATE TABLE vacate_requests (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    assignment_id INT NOT NULL,
    vacate_date DATE NOT NULL,
    reason TEXT NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'pending',
    admin_remarks TEXT NULL,
    reviewed_by INT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reviewed_at TIMESTAMP NULL,
    CONSTRAINT fk_vacate_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    CONSTRAINT fk_vacate_assignment FOREIGN KEY (assignment_id) REFERENCES room_assignments(id) ON DELETE CASCADE,
    CONSTRAINT fk_vacate_admin FOREIGN KEY (reviewed_by) REFERENCES admins(id) ON DELETE SET NULL,
    INDEX idx_vacate_user (user_id),
    INDEX idx_vacate_status (status)
);

-- ============================================================
-- SAMPLE DATA - ADMINS
-- ============================================================
-- Admin login: email=admin@hostel.com, password=admin123
-- SHA-256('admin123') = 240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a
INSERT INTO admins (name, email, password_hash, role) VALUES
('Admin User', 'admin@hostel.com', '240be518fabd2724ddb6f04eeb1da5967448d7e831c08c8fa822809f74c720a', 'admin');

-- ============================================================
-- SAMPLE DATA - USERS
-- ============================================================
-- Student login: john@student.com / student123
-- Student login: jane@student.com / student123
-- SHA-256('student123') = 5159c50fdac00b89be4f5f0d3d88be28e89c4d82c7ab6cf89d671c25b6dfde2
INSERT INTO users (full_name, email, password_hash, phone, gender, course, department, year_of_study, reg_number, nationality) VALUES
('John Student', 'john@student.com', '5159c50fdac00b89be4f5f0d3d88be28e89c4d82c7ab6cf89d671c25b6dfde2', '254701234567', 'Male', 'Computer Science', 'IT', 2, 'CS2024001', 'Kenyan'),
('Jane Doe', 'jane@student.com', '5159c50fdac00b89be4f5f0d3d88be28e89c4d82c7ab6cf89d671c25b6dfde2', '254702234567', 'Female', 'Business Administration', 'Commerce', 1, 'BA2024001', 'Kenyan');
-- Passwords: student123 (SHA-256 hash)

-- ============================================================
-- SAMPLE DATA - HOSTELS
-- ============================================================
INSERT INTO hostels (name, type, location, warden_name, total_capacity) VALUES
('Kenyatta Male Hostel', 'male', 'Campus East Block', 'Mr. James Kipchoge', 200),
('Jomo Female Hostel', 'female', 'Campus North Wing', 'Ms. Faith Muthoni', 180),
('United Mixed Hostel', 'mixed', 'Campus South Gate', 'Dr. Peter Omondi', 150),
('Paramount Student Quarters', 'mixed', 'Off-Campus, Kilimani', 'Mrs. Jane Kiprotich', 120);

-- ============================================================
-- SAMPLE DATA - ROOMS
-- ============================================================
INSERT INTO rooms (hostel_id, room_number, floor, type, capacity, current_occupancy, price_per_semester, status, amenities) VALUES
-- Kenyatta Male Hostel
(1, 'B101', '1', 'single', 1, 0, 70000.00, 'available', '["WiFi", "Fan", "Desk", "Locker"]'),
(1, 'B102', '1', 'double', 2, 1, 62000.00, 'available', '["WiFi", "AC", "Desk", "Wardrobe"]'),
(1, 'B201', '2', 'triple', 3, 2, 55000.00, 'available', '["WiFi", "Fan", "Desk", "Shelves"]'),
(1, 'B202', '2', 'double', 2, 2, 62000.00, 'full', '["WiFi", "AC", "Desk", "Wardrobe"]'),

-- Jomo Female Hostel
(2, 'A101', '1', 'single', 1, 0, 68000.00, 'available', '["WiFi", "AC", "Vanity", "Desk"]'),
(2, 'A102', '1', 'double', 2, 1, 65000.00, 'available', '["WiFi", "AC", "Mirror", "Wardrobe"]'),
(2, 'A201', '2', 'triple', 3, 0, 55000.00, 'available', '["WiFi", "Fan", "Desk", "Wardrobe"]'),

-- United Mixed Hostel
(3, 'C101', '1', 'double', 2, 0, 62000.00, 'available', '["WiFi", "Fan", "Desk"]'),
(3, 'C102', '1', 'quad', 4, 2, 50000.00, 'available', '["WiFi", "AC", "Bunk Beds"]'),
(3, 'C201', '2', 'triple', 3, 1, 55000.00, 'available', '["WiFi", "Fan", "Desk"]'),

-- Paramount Student Quarters
(4, 'D101', '1', 'single', 1, 0, 70000.00, 'available', '["WiFi", "AC", "Desk", "Kitchenette"]'),
(4, 'D102', '1', 'double', 2, 0, 65000.00, 'available', '["WiFi", "AC", "Desk", "Kitchenette"]'),
(4, 'D201', '2', 'triple', 3, 2, 55000.00, 'available', '["WiFi", "AC", "Desk", "Balcony"]');

-- ============================================================
-- SAMPLE DATA - NOTIFICATIONS
-- ============================================================
INSERT INTO notifications (user_id, title, message, type, is_read) VALUES
(1, 'Welcome to HostelHub', 'Your account has been created successfully. Browse available rooms and submit an application.', 'info', 0),
(1, 'Room Application Received', 'We received your application for Room B102. The admin will review it shortly.', 'success', 0),
(2, 'Welcome to HostelHub', 'Your account has been created successfully. Start your hostel journey with us!', 'info', 1);

-- ============================================================
-- VERIFICATION QUERIES
-- ============================================================
-- SELECT 'Tables created:' AS Status;
-- SHOW TABLES;
-- SELECT 'Users:' AS Status, COUNT(*) AS Count FROM users;
-- SELECT 'Hostels:' AS Status, COUNT(*) AS Count FROM hostels;
-- SELECT 'Rooms:' AS Status, COUNT(*) AS Count FROM rooms;
-- SELECT 'Admins:' AS Status, COUNT(*) AS Count FROM admins;
