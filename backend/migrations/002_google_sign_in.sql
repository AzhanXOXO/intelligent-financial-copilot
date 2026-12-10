-- Repeatable, non-destructive migration for "Continue with Google".
-- google_sub is Google's permanent account id; accounts created with Google
-- have no password.
USE intelligent_financial_copilot;
ALTER TABLE users
 ADD COLUMN IF NOT EXISTS google_sub VARCHAR(255) CHARACTER SET ascii COLLATE ascii_bin NULL UNIQUE AFTER password_hash,
 MODIFY password_hash VARCHAR(255) NULL;
