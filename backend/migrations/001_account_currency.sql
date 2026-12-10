-- Repeatable, non-destructive migration. Existing ledger amounts are untouched.
USE intelligent_financial_copilot;
ALTER TABLE users
 ADD COLUMN IF NOT EXISTS currency_code VARCHAR(3) NOT NULL DEFAULT 'PKR',
 ADD COLUMN IF NOT EXISTS country_code VARCHAR(2) NULL DEFAULT 'PK';
UPDATE users SET currency_code='PKR',country_code='PK'
 WHERE currency_code IS NULL OR currency_code='';
