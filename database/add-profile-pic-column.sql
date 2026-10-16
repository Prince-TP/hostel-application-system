-- ============================================================
-- IDEMPOTENT FIX: Add `profile_pic` column to `users` table
-- Run this against your hostel_db ONCE if profile picture uploads
-- fail with "Unknown column 'profile_pic' in 'field list'"
-- ============================================================

USE hostel_db;

-- Try standard MariaDB / MySQL 8 syntax first (does nothing if column exists)
ALTER TABLE users
    ADD COLUMN IF NOT EXISTS profile_pic VARCHAR(255) NOT NULL DEFAULT 'default-avatar.png'
    COMMENT 'Filename of the uploaded profile picture (stored in webapp/uploads/)';

-- If your older MySQL version rejected "IF NOT EXISTS", run the block below
-- instead; it skips gracefully if the column is present.
-- DELIMITER //
-- DROP PROCEDURE IF EXISTS add_profile_pic_column //
-- CREATE PROCEDURE add_profile_pic_column()
-- BEGIN
--     IF NOT EXISTS (
--         SELECT NULL FROM INFORMATION_SCHEMA.COLUMNS
--         WHERE TABLE_SCHEMA = DATABASE()
--           AND TABLE_NAME   = 'users'
--           AND COLUMN_NAME  = 'profile_pic'
--     ) THEN
--         ALTER TABLE users
--             ADD COLUMN profile_pic VARCHAR(255) NOT NULL DEFAULT 'default-avatar.png'
--             COMMENT 'Filename of the uploaded profile picture (stored in webapp/uploads/)';
--     END IF;
-- END //
-- DELIMITER ;
-- CALL add_profile_pic_column();
-- DROP PROCEDURE IF EXISTS add_profile_pic_column;
