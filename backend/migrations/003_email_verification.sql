-- Repeatable, non-destructive migration for email verification by OTP.
-- Accounts that exist before this migration count as verified (DEFAULT 1);
-- new email/password accounts are created with email_verified = 0.
USE intelligent_financial_copilot;
ALTER TABLE users
 ADD COLUMN IF NOT EXISTS email_verified TINYINT(1) NOT NULL DEFAULT 1 AFTER google_sub;
CREATE TABLE IF NOT EXISTS email_codes (
 user_id INT UNSIGNED PRIMARY KEY,
 code_hash VARCHAR(255) NOT NULL,
 expires_at DATETIME NOT NULL,
 attempts TINYINT UNSIGNED NOT NULL DEFAULT 0,
 sent_at DATETIME NOT NULL,
 window_started_at DATETIME NOT NULL,
 sends_in_window TINYINT UNSIGNED NOT NULL DEFAULT 1,
 FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;
