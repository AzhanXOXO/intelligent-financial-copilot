# Multi-currency verification — 6 October 2026

## Implementation

1. **Database migration:** Applied `backend/migrations/001_account_currency.sql` to the running XAMPP MariaDB database `intelligent_financial_copilot`, after a private database backup. Verified that a second setup run preserves an existing AED preference. No tables were dropped.
2. **Fields:** `users.currency_code VARCHAR(3) NOT NULL DEFAULT 'PKR'` and `users.country_code VARCHAR(2) NULL DEFAULT 'PK'`. All five pre-existing users initially received PKR / PK. Fresh-install `schema.sql` and CLI setup include the change.
3. **API:** Added authenticated PUT/POST `profile/update_currency.php`. Registration accepts an optional validated `currency_code`. Register/login/current-user responses include both preference fields. The existing bearer session determines the affected user. Country is derived from the supported currency, ignoring client-supplied country/user IDs. No financial endpoint or ledger amount is rewritten.
4. **Flutter:** Existing `FinanceStore` owns the selected currency. A presentation-only inherited scope above the Navigator updates all routes and dialogs. The existing Profile layout now opens a searchable selector and a no-conversion confirmation. No packages were added.
5. **Supported currencies:** PKR, USD, GBP, EUR, AED, SAR, QAR, KWD, CAD, AUD, INR, CNY, JPY, TRY.
6. **Default:** Pakistan, PKR, Pakistani Rupee, `Rs.`. Missing/legacy preferences also fall back to PKR.

## Evidence

| Check | Result |
| --- | --- |
| Live HTTP API | 216 currency checks passed, covering all 14 codes, normalization, invalid codes, unauthenticated access, user isolation, default/optional registration, session validation and logout/login |
| Migration repeatability | Passed; AED setting survived rerun |
| Numeric integrity | All 7 existing transaction rows and 3 budget rows, including exact decimal amounts and timestamps, match the pre-migration SHA-256 fingerprints |
| SQL dashboard/budget integrity | Income, expenses, balance, category aggregates, recent transactions, budget spent and remaining unchanged in every supported currency |
| PHP syntax | All 15 backend PHP files passed |
| Local and LAN health | PHP running, database connected, API online at both localhost and 172.20.10.3 |
| Flutter analysis | No issues found |
| Flutter regression tests | All 21 passed, including all 17 previous tests and 4 new currency tests |
| S24 PKR → USD | Passed: dashboard, chart category details, transaction list, add/edit form prefixes, budget values/editor, USD logout/login |
| USD after app restart; AED/GBP/PKR | Passed: USD restored without login after force-stop/relaunch; AED, GBP, and PKR immediately appeared across dashboard/chart/list/forms/budgets; PKR also survived logout/login |
| PKR after app restart | Passed: a second force-stop/relaunch restored PKR without login; all financial screens and editor prefixes remained PKR |
| Normal app installation | Passed: installed and launched `lib/main.dart` on the S24 after all integration tests; authenticated PKR dashboard restored |
| Dashboard visual review | Passed: PKR badge, Rs. balance/income/expenses, original cards, navigation and layout verified in `build/verification/s24-currency-dashboard.png` |

Device: Samsung Galaxy S24 Ultra, SM-S928U, Android 16 / API 36, wireless ADB. API base remains `http://172.20.10.3/intelligent_financial_copilot_api/`.

Validation account: `s24.validation.20261005172146@example.test`. Its password stays in the ignored local test credentials file. Expected financial values in every currency: income 100000.00, expenses 4500.75, balance 95499.25, budget 12000.00, remaining 7499.25. The currency suite does not create, edit, or delete any financial record. Two additional clearly named currency API accounts exercise default and AED registration.

The physical run exposed an existing chart-category deselection shadow assertion. Its elastic scale animation is preserved with `AnimatedScale`; shadow interpolation now uses a bounded curve. The chart regression test samples the overshoot frame and passes. No animations were removed.

## Files

Flutter source added:

- `lib/models/account_currency.dart`
- `lib/core/currency_scope.dart`
- `lib/features/profile/currency_picker.dart`

Flutter source updated:

- `lib/app/app.dart`
- `lib/core/formatters.dart`
- `lib/core/services/finance_repository.dart`
- `lib/state/finance_store.dart`
- `lib/features/profile/profile_screen.dart`
- `lib/features/dashboard/dashboard_screen.dart`
- `lib/features/dashboard/spending_chart.dart`
- `lib/features/transactions/transactions_screen.dart`
- `lib/features/transactions/add_transaction_screen.dart`
- `lib/features/budget/budget_screen.dart`
- `lib/shared/widgets/finance_widgets.dart`
- `lib/shared/widgets/motion.dart`

Backend source added/updated and deployed to `D:\XAMPP\htdocs\intelligent_financial_copilot_api`:

- `schema.sql`, `setup.php`
- `migrations/001_account_currency.sql`, `migrations/.htaccess`
- `helpers/currencies.php`, `helpers/bootstrap.php`
- `auth/register.php`, `profile/update_currency.php`

Verification/documentation: `test/currency_test.dart`, `test/chart_interaction_test.dart`, `integration_test/currency_backend_test.dart`, `tools/currency_smoke.php`, `tools/currency_snapshot.php`, `README.md`, this report. Evidence logs, private backup, and row fingerprints live in ignored `build/verification/`.

## Scope and limitations

- No FX conversion or mixed-currency transactions. Currency selection changes the account's base/display unit only.
- Existing two-decimal storage and input precision are retained. KWD displays a padded third digit; third-decimal entry is not implemented. JPY hides zero fractions but preserves nonzero historical fractions to avoid rounding values away.
- Physical app process restarts are tested; a full phone power cycle is not performed. The preference is stored in MariaDB and fetched on session restoration/login, independently of phone uptime.
- Android builds emit an existing JDK/Gradle native-access warning; it does not prevent builds or tests.
- The phone disconnected from wireless ADB after functional testing and normal-app dashboard verification. An additional Profile screenshot was not captured; the Profile selector and confirmation were already exercised successfully in the physical integration tests.

## Completion

Currency selection is deployed and persists in the real database. All three S24 integration stages passed. The normal app was installed with PKR selected, and every original financial row remained unchanged after testing. No manual migration, package installation, or setup step remains. To change currency, open **Profile → Currency** in the app.
