CREATE DATABASE IF NOT EXISTS intelligent_financial_copilot CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE intelligent_financial_copilot;

CREATE TABLE IF NOT EXISTS users (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 full_name VARCHAR(100) NOT NULL,
 email VARCHAR(254) NOT NULL UNIQUE,
 password_hash VARCHAR(255) NULL,
 google_sub VARCHAR(255) CHARACTER SET ascii COLLATE ascii_bin NULL UNIQUE,
 email_verified TINYINT(1) NOT NULL DEFAULT 1,
 currency_code VARCHAR(3) NOT NULL DEFAULT 'PKR',
 country_code VARCHAR(2) NULL DEFAULT 'PK',
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS categories (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 name VARCHAR(50) NOT NULL,
 type ENUM('income','expense') NOT NULL,
 icon VARCHAR(50) NOT NULL,
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 UNIQUE KEY category_name_type (name,type),
 UNIQUE KEY category_id_type (id,type)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS transactions (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 user_id INT UNSIGNED NOT NULL,
 category_id INT UNSIGNED NOT NULL,
 type ENUM('income','expense') NOT NULL,
 amount DECIMAL(13,2) NOT NULL CHECK (amount > 0),
 description VARCHAR(255) NOT NULL,
 transaction_date DATE NOT NULL,
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY (category_id,type) REFERENCES categories(id,type) ON DELETE RESTRICT,
 INDEX user_date (user_id,transaction_date),
 INDEX transaction_date_idx (transaction_date),
 INDEX category_idx (category_id),
 INDEX type_idx (type)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS budgets (
 id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 user_id INT UNSIGNED NOT NULL,
 category_id INT UNSIGNED NULL,
 category_key INT UNSIGNED GENERATED ALWAYS AS (IFNULL(category_id,0)) STORED,
 amount DECIMAL(13,2) NOT NULL CHECK (amount > 0),
 month TINYINT UNSIGNED NOT NULL CHECK (month BETWEEN 1 AND 12),
 year SMALLINT UNSIGNED NOT NULL CHECK (year BETWEEN 2000 AND 2100),
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT,
 UNIQUE KEY monthly_budget (user_id,year,month,category_key)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS user_sessions (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
 user_id INT UNSIGNED NOT NULL,
 token_hash CHAR(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL UNIQUE,
 expires_at DATETIME NOT NULL,
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
 INDEX session_expiry (expires_at)
) ENGINE=InnoDB;

INSERT INTO categories (name,type,icon) VALUES
 ('Food','expense','restaurant'),('Transport','expense','directions_car'),
 ('Shopping','expense','shopping_bag'),('Bills','expense','receipt'),
 ('Entertainment','expense','headphones'),('Health','expense','favorite'),
 ('Education','expense','school'),('Travel','expense','flight'),('Other','expense','category'),
 ('Salary','income','payments'),('Freelance','income','work'),('Business','income','business'),
 ('Gift','income','redeem'),('Other Income','income','payments')
ON DUPLICATE KEY UPDATE icon=VALUES(icon);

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
