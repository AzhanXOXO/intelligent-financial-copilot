# Intelligent Financial Copilot

See [VERIFICATION.md](VERIFICATION.md) for the completed implementation report, physical-device results, changed files, and evidence locations.

A university Mobile Application Development project connecting the existing animated Material 3 Flutter application to a PHP API and XAMPP MariaDB. The original screens, navigation, themes, cards, donut chart, cash-flow chart, and motion widgets are retained. Production app code contains no mock financial records.

## Features (version 4)

- Income and expense tracking, monthly budgets per category, dashboard charts and a **Safe to spend today** card.
- **Four languages**: English, Arabic, Urdu and Spanish, with a full right-to-left layout for Arabic and Urdu.
- **Ask Copilot**: an AI money assistant (Google Gemini, free tier) that answers questions such as “How much can I spend each day?” from the user's own monthly totals, in the app's language.
- **Voice entry**: on Add transaction, tap the microphone and say “aaj 450 rupay ka khana khaya” or “I paid 1500 for books yesterday”. Gemini turns the sentence into amount, type, category, description and date, the form is filled, and the user reviews and saves. Works in English, Urdu (also Roman Urdu), Arabic and Spanish.
- **Continue with Google** on the sign-in and sign-up screens.
- **Email verification (OTP)**: after sign up a 6-digit code is emailed (Gmail SMTP); the account opens only after the code is entered. Codes last 10 minutes, allow 5 tries, and can be resent once a minute (5 per hour). Accounts that existed before, and Google accounts, count as verified.
- **Notification alerts**: a phone notification when a category budget or the monthly budget reaches 80% and when it is used up (once per month each), plus an optional daily reminder at a chosen time to record spending. Settings are in Profile → Notifications.
- 14 account currencies, dark mode, HCI and accessibility improvements (see `hci/HCI_Audit.md`).

Full project documentation (architecture, screenshots, HCI evaluation, style guide, testing, setup): `docs/Project_Documentation.docx`. Presentation: `docs/Project_Presentation.pptx`.

### Optional services: AI assistant, Google sign-in and email codes

Secrets stay on the server and are **not** in this repository (they are listed in `.gitignore`):

| Feature | Server file (copy from the `.example.php`) | What to put in it |
| --- | --- | --- |
| Ask Copilot | `backend/config/ai.php` | A free Gemini API key from aistudio.google.com/apikey |
| Email verification (OTP) | `backend/config/mail.php` | A Gmail address and its 16-letter **App password** (Google account → Security → 2-Step Verification → App passwords). Without this file new accounts are verified at once |
| Continue with Google | `backend/config/google.php` | The **Web application** OAuth client ID from Google Cloud. An Android OAuth client with package `com.example.intelligent_financial_copilot` and the signing key's SHA-1 must exist in the same project |

Run `backend/migrations/002_google_sign_in.sql` and `003_email_verification.sql` (or `setup.php`) on an existing database. Only monthly totals per category are sent to Gemini, never names, emails or transaction descriptions.

## Architecture

Flutter screens → constructor-injected `FinanceStore` (`ChangeNotifier`) → `FinanceRepository` / shared `ApiClient` → HTTP/JSON PHP endpoints → PDO prepared statements → MariaDB.

The store publishes server results to existing widgets. The repository centralizes authentication, transactions, categories, dashboard, and budget requests. Dashboard totals and category slices come from SQL aggregation. The weekly chart groups the actual fetched transactions for presentation. Monetary storage uses MariaDB `DECIMAL(13,2)` and Dart integer cents; writes send exact decimal strings.

| Location | Purpose |
| --- | --- |
| `C:\Users\aazha\Documents\intelligent_financial_copilot` | Main Flutter workspace |
| `D:\XAMPP\htdocs\intelligent_financial_copilot_api` | Live PHP API served by Apache |
| `backend/` in Flutter workspace | Reviewable API source and schema; deploy to the live folder |
| `lib/core/api` | API URL, timeout, JSON and HTTP error handling |
| `lib/core/services` | Finance repository and encrypted session vault |
| `lib/state` | Shared authenticated state and refresh coordination |
| `lib/features` | Existing auth, dashboard, transactions, budget and profile UI |
| `test/fixtures` | Test-only sample data; never imported by production code |
| `integration_test` | Real API/device UI scenarios |

Database: `intelligent_financial_copilot`.

Current physical-device API (verified 15 October 2026): `http://10.206.12.68/intelligent_financial_copilot_api/`.

## Diagrams

All diagrams are in [`docs/diagrams`](docs/diagrams) as PNG and SVG, and in the project report.

| Diagram | File |
| --- | --- |
| Use cases | [02_use_cases.png](docs/diagrams/02_use_cases.png) |
| System architecture | [01_architecture.png](docs/diagrams/01_architecture.png) |
| Database ERD | [03_database_erd.png](docs/diagrams/03_database_erd.png) |
| Class diagram | [11_class_diagram.png](docs/diagrams/11_class_diagram.png) |
| Screen navigation | [09_navigation.png](docs/diagrams/09_navigation.png) |
| Saving a transaction | [04_add_transaction_sequence.png](docs/diagrams/04_add_transaction_sequence.png) |
| Email verification (OTP) | [05_email_otp_sequence.png](docs/diagrams/05_email_otp_sequence.png) |
| Ask Copilot (Gemini) | [06_ai_assistant_sequence.png](docs/diagrams/06_ai_assistant_sequence.png) |
| Voice entry | [07_voice_entry_sequence.png](docs/diagrams/07_voice_entry_sequence.png) |
| Google sign-in | [08_google_sign_in_sequence.png](docs/diagrams/08_google_sign_in_sequence.png) |
| Budget alerts and reminder | [10_notification_flow.png](docs/diagrams/10_notification_flow.png) |

![Database ERD](docs/diagrams/03_database_erd.png)

```mermaid
erDiagram
  users ||--o| email_codes : "has code"
  users ||--o{ user_sessions : "signs in"
  users ||--o{ transactions : records
  users ||--o{ budgets : plans
  categories ||--o{ transactions : classifies
  categories |o--o{ budgets : limits
  users {
    int id PK
    varchar full_name
    varchar email UK
    varchar password_hash "null for Google-only"
    varchar google_sub UK
    tinyint email_verified
    varchar currency_code
  }
  email_codes {
    int user_id PK,FK
    varchar code_hash
    datetime expires_at
    tinyint attempts
  }
  user_sessions {
    bigint id PK
    int user_id FK
    char token_hash UK
    datetime expires_at
  }
  transactions {
    int id PK
    int user_id FK
    int category_id FK
    enum type
    decimal amount
    date transaction_date
  }
  budgets {
    int id PK
    int user_id FK
    int category_id FK "null = overall"
    decimal amount
    tinyint month
    smallint year
  }
  categories {
    int id PK
    varchar name
    enum type
    varchar icon
  }
```

```mermaid
sequenceDiagram
  actor U as User
  participant A as Flutter app
  participant S as PHP API
  participant D as MariaDB
  participant G as Gmail SMTP
  U->>A: Sign up
  A->>S: POST auth/register.php
  S->>D: user (email_verified = 0) + hashed 6-digit code
  S->>G: send code
  S-->>A: 202 verification_required
  G-->>U: email with code
  U->>A: type code
  A->>S: POST auth/verify_email.php
  S->>D: check hash, expiry, attempts
  S-->>A: 200 session token (or 400 / 410 / 429)
```

## Start the backend

1. Open `D:\XAMPP\xampp-control.exe`; start Apache and MySQL (MariaDB).
2. Deploy the workspace `backend` contents to `D:\XAMPP\htdocs\intelligent_financial_copilot_api`, including `.htaccess` files. Preserve the existing machine-local `config/local.php`.
3. On a new installation run the CLI setup below. It imports the complete, repeatable schema, seeds categories, creates a restricted API database account, and writes its randomly generated credential to protected `config/local.php`.

```powershell
./tools/deploy_backend.ps1 -InitializeDatabase
# Or run setup directly after copying:
& 'D:\XAMPP\php\php.exe' 'D:\XAMPP\htdocs\intelligent_financial_copilot_api\setup.php'
```

Setup defaults to XAMPP's local administrator configuration. If your database administrator has credentials, supply `IFC_ADMIN_USER` and `IFC_ADMIN_PASSWORD` privately in the process environment. Never commit them. Normal API requests use the separate account with only SELECT/INSERT/UPDATE/DELETE permissions. API connection settings can also use `IFC_DB_HOST`, `IFC_DB_USER`, and `IFC_DB_PASSWORD`.

Alternatively, import `schema.sql` in phpMyAdmin's Import tab, then run CLI setup to provision API access. The schema creates everything from an empty server and is safe to import again: it does not drop existing financial data.

Health checks:

- Windows local: `http://localhost/intelligent_financial_copilot_api/health.php`
- LAN/phone: `http://10.206.12.68/intelligent_financial_copilot_api/health.php`

Successful health responses report `data.php = running`, `data.database = connected`, and `data.api = online`. Apache must allow the included `.htaccess` rules. Configuration directories and SQL files are denied over HTTP; directory listings are disabled.

## Run on the Samsung S24 Ultra

The target is SM-S928U, Android 16 / API 36, using wireless ADB. Both devices must remain on the same Wi-Fi/hotspot. Keep the phone unlocked while testing. The ADB connection port changes when wireless debugging restarts; discover it again when necessary.

```powershell
flutter pub get
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" mdns services
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" connect PHONE_IP:DEBUG_PORT
flutter devices
flutter run -d PHONE_IP:DEBUG_PORT
```

Windows Developer Mode must be enabled for plugin symlinks. No emulator is required. Flutter never uses localhost, loopback, or an emulator gateway as its default API address.

**When the laptop's IP changes, no rebuild is needed.** Run `ipconfig`, then in the app open **Change server** (on the connection-error screen), **Server: … · Change** (login screen) or **Profile → Server address**. Type only the IP (for example `172.22.3.27`) and tap **Test & save**. The app checks `health.php`, adds the API folder automatically, and remembers the address on the phone. **Use default** returns to the built-in address.

The built-in default URL is defined in `lib/core/api/api_config.dart`. It can also be overridden at build time:

```powershell
flutter run -d PHONE_IP:DEBUG_PORT --dart-define=API_BASE_URL=http://NEW_LAPTOP_IP/intelligent_financial_copilot_api/
```

If startup says “Unable to verify your session,” first check the health URL above and the laptop's current Wi-Fi IPv4 address using `ipconfig`. A hotspot/network change can assign a different address. After updating the base URL, rebuild and reinstall the app; tapping Retry cannot change a URL compiled into an existing installation. Keep the backend folder in the URL. The HTTP client normalizes a missing trailing slash so endpoint resolution cannot discard that folder. Clearing app data or deleting saved sessions is not needed to fix an address problem.

HTTP cleartext is allowed only by the Android debug manifest. Release builds retain Android's HTTPS requirement and need an HTTPS API URL. This HTTP XAMPP setup is for a trusted local development network. No firewall rules are changed by setup. If LAN access fails, check Apache's port, the laptop IP, network isolation, and Windows Firewall; allow only the needed Apache/private-network access after review.

## Authentication and API contract

Passwords are hashed using PHP `password_hash()` and checked with `password_verify()`. Emails are trimmed, normalized, and unique. Login/signup issue a cryptographically random 256-bit bearer token. Only its SHA-256 hash is stored in `user_sessions`, with a 30-day expiry. Protected endpoints derive ownership from that session; client `user_id` fields cannot select an account.

The token is persisted using [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage), using Android Keystore-backed encrypted storage. Plaintext passwords are never persisted on the phone. App startup validates the saved token before opening the dashboard. Expired sessions clear identity/data and return to login. Connection failures provide retry without discarding a valid stored session. Logout revokes the server session and clears local credentials; if offline, it reports the failure so revocation can be retried.

All API responses use `{ "success": true|false, "message": "...", "data": ... }`. Errors use appropriate HTTP status codes and never return SQL details, credentials, or server stack traces. Native Android needs no CORS allowance. Browser origins can be explicitly allowed through `IFC_CORS_ORIGIN`.

| Endpoint | Method | Purpose |
| --- | --- | --- |
| `health.php` | GET | PHP/database health |
| `auth/register.php` | POST | Full name, email, password, optional currency_code (default PKR); returns user and token |
| `auth/login.php` | POST | Email/password; returns user and token |
| `auth/me.php` | GET | Validate session and fetch current user |
| `auth/logout.php` | POST | Invalidate current session |
| `profile/update_currency.php` | PUT or POST | Save authenticated user's supported currency_code; derives country_code |
| `categories/index.php` | GET | Seeded income/expense categories |
| `transactions/index.php` | GET | Own records; optional month/year, type, category_id, search |
| `transactions/index.php` | POST | Create own transaction |
| `transactions/index.php` | PUT | Update own transaction by id |
| `transactions/index.php` | DELETE | Delete own transaction by id |
| `budgets/index.php` | GET | Monthly limits, spent and remaining; month/year optional |
| `budgets/index.php` | PUT or POST | Upsert limit using month/year/category_id/amount |
| `dashboard/index.php` | GET | Total and monthly aggregates, category sums, budget and recent records |
| `auth/google.php` | GET | Google Web client ID for the app (503 when not set up) |
| `auth/google.php` | POST | `id_token` (and optional `currency_code`); verifies the Google token and returns user and token, creating or linking the account |
| `assistant/index.php` | POST | `message`, `language`, optional `history`; returns the assistant's `reply` |
| `auth/verify_email.php` | POST | `email`, `code` (6 digits); returns a session when the code matches |
| `auth/resend_code.php` | POST | `email`; emails a new code to an unverified account |
| `assistant/parse.php` | POST | `text` (spoken sentence), `today` (phone date); returns a draft `type`, `amount`, `category`, `description`, `date`. Nothing is saved |

Protected requests use `Authorization: Bearer TOKEN`. Transaction create/update fields: `type`, `category_id`, `amount` (decimal string), `description`, `transaction_date` (YYYY-MM-DD); update also requires `id`. Budget amount must be positive. The UI saves category budgets; the API additionally supports an overall monthly limit with `category_id: null`. An overall limit takes precedence over the sum of category limits.

## Database tables and queries

- `users`: account identity, unique normalized email, password hash, currency_code (default PKR), country_code (default PK), timestamps.
- `categories`: name, income/expense type, icon, timestamp; nine expense and five income defaults.
- `transactions`: user/category foreign keys, matching category/type constraint, positive decimal amount, description/date, timestamps, and user/date/category/type indexes.
- `budgets`: user and optional category foreign keys, positive decimal amount, month/year, timestamps; generated category key prevents duplicate monthly limits even with a null category.
- `user_sessions`: user foreign key, unique token hash, expiry and creation timestamps.

Deleting a user cascades to their sessions, transactions, and budgets. Categories in use are restricted from deletion. All tables use InnoDB and utf8mb4.

`dashboard/index.php` executes SUM and conditional SUM for total income, total expenses, and net balance. Monthly queries use a start-inclusive/end-exclusive date range so the user/date index can be used. GROUP BY category/type supplies chart values. `helpers/analytics.php` aggregates monthly spending and budget totals, then subtracts exact cents for remaining amounts. No opening balance or hardcoded financial totals are injected into the app.

Add/edit/delete update MariaDB before refreshing the store. Delete requires confirmation; Undo inserts a new persisted record. Budget edits persist by selected month. UI lists preserve their animations and charts retain selection and cash-flow interactions.

## Verification

```powershell
flutter analyze
flutter test
& 'D:\XAMPP\php\php.exe' tools\api_smoke.php
```

The PHP test uses local XAMPP administrator access only to inspect records and force an expired test session. It creates clearly named test accounts and checks real HTTP CRUD, precision, validation, isolation, expiry, SQL aggregates, search and monthly budgets. No account credentials are printed.

Unit tests exercise malformed responses, timeouts, network failure, server-authoritative totals, failed writes, session clearing and out-of-order month responses. Existing animation, chart, form, narrow-layout, theme, delete/undo and budget UI regression tests use fixtures isolated under `test/`.

The physical test uses a private `build/verification/e2e-credentials.json` containing `TEST_EMAIL`, `TEST_PASSWORD`, and `TEST_STAGE`. Do not commit it. Run `integration_test/real_backend_test.dart` first with stage `create`, force-stop the app, then run it with stage `restore` to verify encrypted session and finance persistence across processes:

```powershell
flutter test integration_test/real_backend_test.dart -d PHONE_IP:DEBUG_PORT --no-uninstall --dart-define-from-file=build/verification/e2e-credentials.json
```

`--no-uninstall` is required: this Flutter SDK otherwise uninstalls the test app at the end of each run, which deletes its encrypted session. Stage `prime` can sign in to an existing validation account before testing `restore` again.

## Scope

Each account has one base currency. There is no currency conversion, mixed-currency ledger, or bank synchronization. Email password recovery is not implemented; the existing link explains this, and Continue with Google offers a way in without a password. Theme and language choices are remembered on the phone. Android release signing/application ID retain the original development defaults. Use the debug build for this university/XAMPP setup.

## Account currency

Pakistan / Pakistani Rupee (**PKR**, **Rs.**) is the default for new and existing accounts. Open **Profile → Currency**, search by country, name, or code, and select a currency. Confirm the notice that existing values will not be converted. The preference saves through the authenticated API, then all screens update immediately through the existing `FinanceStore`.

| Country / region | Code | Currency | Symbol |
| --- | --- | --- | --- |
| Pakistan | PKR | Pakistani Rupee | Rs. |
| United States | USD | US Dollar | $ |
| United Kingdom | GBP | British Pound | £ |
| European Union / Eurozone | EUR | Euro | € |
| United Arab Emirates | AED | UAE Dirham | AED |
| Saudi Arabia | SAR | Saudi Riyal | SAR |
| Qatar | QAR | Qatari Riyal | QAR |
| Kuwait | KWD | Kuwaiti Dinar | KWD |
| Canada | CAD | Canadian Dollar | C$ |
| Australia | AUD | Australian Dollar | A$ |
| India | INR | Indian Rupee | ₹ |
| China | CNY | Chinese Yuan | ¥ |
| Japan | JPY | Japanese Yen | ¥ |
| Turkey | TRY | Turkish Lira | ₺ |

The database stores `users.currency_code VARCHAR(3) NOT NULL DEFAULT 'PKR'` and nullable `users.country_code VARCHAR(2) DEFAULT 'PK'`. `auth/register.php`, `auth/login.php`, and `auth/me.php` return both fields. The server validates a fixed currency allowlist and derives the country/region; client `user_id` and `country_code` cannot choose another user's preference. Missing legacy preferences fall back to PKR. Registration optionally accepts `currency_code`; the current signup UI uses the PKR default.

The preference is authoritative in MariaDB, so logout/login and new app processes retrieve the same currency. The encrypted session token is the only persisted authentication value on the device. No plaintext password or separate competing local currency preference is stored.

`lib/models/account_currency.dart` owns display metadata; `lib/core/formatters.dart` owns formatting; `CurrencyScope` projects `FinanceStore.currency` above the Navigator so screens and dialogs react to the same setting. Dashboard, animated amounts, lists, transaction forms, budgets, chart labels and accessibility amounts share this formatter. Examples: `Rs. 12,500.00`, `$12,500.00`, `AED 12,500.00`. Chart axes use compact values such as `Rs. 12.5k`.

Amounts still use the existing exact integer cents in Dart and `DECIMAL(13,2)` storage/input. JPY hides zero fractional digits but preserves existing nonzero fractions instead of rounding them away. KWD displays three digits with a padded final zero; entering a third decimal is outside this phase. A currency change only relabels the base account unit: **10000 remains 10000**, including budgets, SQL aggregates, and all historical records. There are no exchange-rate requests or automatic FX calculations.

### Existing database migration

Back up the database before deployment. The repeatable `backend/migrations/001_account_currency.sql` only adds the two user columns and fills absent currency preferences. It never drops a table or changes financial rows. `backend/schema.sql` includes the fields for fresh installations. `setup.php` applies migrations after its idempotent schema setup:

```powershell
.\tools\deploy_backend.ps1 -InitializeDatabase
```

The deployed copy lives at `D:\XAMPP\htdocs\intelligent_financial_copilot_api`. Migration SQL is denied over HTTP. For this installed instance, the pre-migration backup and ledger fingerprints are in ignored `build/verification/` and contain private database data; do not publish them.

### Currency verification

`test/currency_test.dart` covers exact formatting, inherited UI updates, failed saves, server restoration, and searchable selection with a narrow screen/keyboard. `tools/currency_smoke.php` exercises the real API using the private existing validation-account credentials, all supported codes, invalid codes, auth isolation, registration defaults, logout/login, and unchanged SQL totals. `tools/currency_snapshot.php` compares every original transaction/budget field against the pre-migration fingerprint.

Physical integration tests use `integration_test/currency_backend_test.dart` with `CURRENCY_STAGE=change`, then a force-stop and `restore_usd`, then a force-stop and `restore_pkr`. Keep `--no-uninstall` to retain the encrypted token. The stages verify dashboard/chart/list/form/budget formatting, USD and PKR across fresh app processes and login, plus AED and GBP, without writing financial records.

```powershell
flutter test integration_test/currency_backend_test.dart -d PHONE_DEVICE_ID --no-uninstall --dart-define-from-file=build/verification/e2e-credentials.json --dart-define=CURRENCY_STAGE=change
```

See [CURRENCY_VERIFICATION.md](CURRENCY_VERIFICATION.md) for the migration results, exact file list, physical-device evidence, and remaining limitations.
