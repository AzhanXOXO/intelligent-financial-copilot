# HCI Audit: Intelligent Financial Copilot

Checked against the two course documents: *HCI Project Course Guideline (6 phases)* and the *CCP Assessment & Alignment Framework (CLO 2.1, 3.1, 4.1, 5.1)*.
Evidence comes from the Flutter source (`lib/`) and the running app on the Samsung S24 Ultra.

---

## 1. The most important finding: product vs. process

The framework says **"process is everything"**. The grade is split as **Design Portfolio 40%**, **Interactive Prototype 40%** and **Presentation 20%**.

The app is a strong **Phase 5 output**: a high-fidelity, fully working prototype with a consistent style. It covers most of the "Interactive Prototype 40%".
**Phases 1–4 and 6 have no evidence yet.** These phases are the research, the ideation, the low-fi prototypes and the usability testing. Because the app was built first for Mobile App Development, this documentation has to be produced now, with real users.

| Phase | Required deliverable | Status |
|---|---|---|
| 1 User Research | 5–7 interviews, contextual inquiry, survey, 1–2 personas, problem statement | ❌ Missing |
| 2 Ideation | Brainstorm, storyboard, scenarios, **3–4 distinct concept sketches** | ❌ Missing |
| 3 Low-fi prototype | Paper prototype / wireframes of core flow | ❌ Missing (can sketch the current flows on paper / Figma wireframes) |
| 4 Formative testing | Think-aloud, task-based test, Nielsen heuristic evaluation, usability report | ❌ Missing (this audit can seed the heuristic evaluation) |
| 5 Hi-fi prototype + style guide | Interactive prototype, style guide, multiple iterations | ✅ App exists · ⚠️ Style guide not written down (tokens exist in `app_theme.dart`) · ⚠️ Iterations must be shown |
| 6 Summative evaluation | Comparative test, metrics (time, errors, satisfaction), accessibility check | ❌ Missing (the Google Form below provides the satisfaction part) |

**Do not invent interview data.** Run the sessions for real, even if they are short (15 minutes each with 5–7 students). The rubric rewards research that is visibly linked to design changes.

### Suggested problem statement (validate it in interviews)
> *"A university student living on a fixed monthly allowance needs a quick way to see where their money goes and whether they will run out before month-end, because they currently track spending loosely (or not at all) and only notice overspending when the money is already gone."*

### Turning the existing build into "iteration" evidence
1. Sketch 3–4 alternative concepts: (a) the current dashboard-first app, (b) a chat/assistant-style tracker, (c) an envelope/budget-first app, (d) an SMS/receipt auto-capture idea. Explain why (a) was chosen.
2. Run formative testing on the **current version (v1)**. Record task times and errors.
3. Fix the top issues from Section 3 to make **v2**.
4. Re-test v2 with the Google Form + timed tasks. Compare v1 and v2. This gives you the "Comparative Testing" and "Metrics" for Phase 6.

---

## 2. Nielsen's 10 heuristics: what the app already does

| # | Heuristic | Evidence in app | Rating |
|---|---|---|---|
| 1 | Visibility of system status | Loading bar under app bar, "Opening your overview…" on login, error banner with **Retry**, save receipt dialog after adding a transaction | ✅ Good |
| 2 | Match with real world | Plain words (Income/Expense, Spent, Budget), currency formatting, category icons | ✅ Good |
| 3 | User control & freedom | Delete asks for confirmation **and** offers **Undo**. Edit transactions. Month back/forward. **But** "Forgot password?" is a dead end | ⚠️ Mostly |
| 4 | Consistency & standards | Material 3 components, single theme token file, consistent cards/radii | ✅ Good |
| 5 | Error prevention | Amount regex validation, future dates blocked in date picker, confirm-password live match indicator, currency change confirmation | ✅ Good |
| 6 | Recognition over recall | Bottom nav with labels, category chips, search on transactions | ✅ Good |
| 7 | Flexibility & efficiency | Swipe-to-delete, "add another" after saving, search, but no shortcuts/templates for repeated expenses | ⚠️ Partial |
| 8 | Aesthetic & minimalist | Clean layout. Some decorative items ("LIVE" badge, login carousel) add noise without meaning | ⚠️ Mostly |
| 9 | Help users recover from errors | Server errors shown with Retry. Login error messages come straight from the server text | ⚠️ Check wording during testing |
| 10 | Help & documentation | "About your account" expander only. No first-run guidance | ⚠️ Weak |

## 3. Accessibility / inclusive design (CLO 3.1: age & disabilities)

**Already good**
- Respects the system **"Remove animations"** setting everywhere (`MediaQuery.disableAnimations`).
- **Semantics** labels on charts, progress rings and transaction rows. **Tooltips** on all icon buttons, so TalkBack can read them.
- Dark mode. System text scaling is not blocked.
- Balance can be hidden (privacy in public places, a "context matters" point).

**Problems found**
| Issue | Where | Why it matters |
|---|---|---|
| Very small text: **9–10 sp** | Bottom nav labels (`app_shell.dart:195`), "LIVE" badge (`app_shell.dart:75`), chart labels (`spending_chart.dart` lines 326, 415, 424, 595), dashboard labels (`dashboard_screen.dart:161,378,444`), profile (`profile_screen.dart:166,300`) | Older users / low vision. Material minimum for labels is 11–12 sp. Recommend ≥ 12 sp |
| Muted grey text `#71718A` on `#F8F8FC` ≈ **4.4 : 1** | `app_theme.dart:56` | Just below WCAG AA 4.5:1 for small text. Darken to about `#66667E` |
| Bright mint/coral used for meaning | Spent/over-budget (coral), password match (mint) | Light-on-white colour fails contrast, and colour alone signals the state (colour-blind users). Add an icon/text and use darker shades in light mode |
| Dark-mode choice not saved | `app.dart:44` always starts in light | Users who need dark mode must re-enable it every launch |
| "Forgot password?" only shows a message | `login_screen.dart:76` | Dead end. Either implement reset or rename it to "Need help signing in?" |
| No onboarding on first login (an empty-month card exists, but there is no guided first step) | Dashboard | First-time users may not know to start with "Add" |
| Dashboard is ~3.8 screens tall on S24 Ultra (384×832 dp). The charts and recent transactions sit below the fold | Dashboard | Too much scrolling. Key insight is hidden (measured in a widget test) |

## 4. Recommended changes (prioritised)

**Priority 1 (quick, high value; do these before the second test round)**
1. Raise every 9–10 sp text to at least 12 sp.
2. Darken the muted text colour to pass 4.5:1. Use darker green/red text in light mode.
3. Add an icon or word next to colour-only states (e.g. "Over budget" with a ⚠ icon).
4. Save the dark/light choice (store it with `flutter_secure_storage` or `shared_preferences`).
5. Replace the dead-end "Forgot password?" with a clear help message, or build a reset flow.

### ✅ Implemented in v2 (8 Dec 2026)
| Issue | Change | Files |
|---|---|---|
| 9–11 sp text | All raised to **12 sp** (nav labels, badges, chart labels, dates, `bodySmall`) | `app_shell.dart`, `app_theme.dart`, `auth_widgets.dart`, `dashboard_screen.dart`, `spending_chart.dart`, `profile_screen.dart`, `add_transaction_screen.dart`, `finance_widgets.dart` |
| Muted text 4.4:1 | `#71718A` → `#62627A` (≈ 5.6:1 on light background) | `app_theme.dart` |
| Income green 3.4:1 | `#229C81` → `#1A7F69` (≈ 4.9:1) | `finance_widgets.dart`, `signup_screen.dart` |
| "Near limit" gold 3.4:1 | `#BA8129` → `#8F6114` (≈ 5.4:1) | `budget_screen.dart` |
| Over-budget shown mainly by colour | Warning icon (with screen-reader label "Over budget") added next to the message | `budget_screen.dart` |
| Dark mode forgotten on restart | Choice saved in device storage and restored on launch | `app.dart` |
| "Forgot password?" dead end | Renamed **"Need help signing in?"**. Opens a help dialog with steps and buttons for **Create account** / **Try again** | `login_screen.dart` |

| Dashboard too long (3.84 screens) | Charts collapsed behind a one-line insight ("Most spent on Food… Show charts"). Recent list 4 → 3. Decorative tagline and duplicate stat removed. Result: **2.61 screens** even with the new card | `dashboard_screen.dart` |
| Misleading "SAMPLE DATA · YOUR FINANCIAL SANDBOX" label on real data | Removed | `dashboard_screen.dart` |
| **New feature: Safe to spend today** | Top-of-dashboard card: daily amount = (budget, or income if no budget − spent) ÷ days left. It warns "At this pace, money runs out around Dec 24" (⚠ icon), shows overspending, and prompts the user to set a plan when none exists. Screen-reader summary included. Hidden for past/future months | `core/safe_to_spend.dart`, `dashboard/safe_to_spend_card.dart`, `test/safe_to_spend_test.dart` |

Suggested test task for v1 vs v2: *"How much can you spend today and still last the month?"* Measure time-to-answer and correctness. In v1 the user has to work it out; in v2 it is shown directly.

Already OK, no change needed: signup password match (icon + text + dark green), budget status (text label), transactions (+/− sign).
Verification: `flutter analyze` reports no issues. All 22 widget/unit tests pass, including "narrow layout with larger text and reduced motion".

### ✅ Implemented in v3 (9 Dec 2026): languages and remaining issues
| Issue | Change | Files |
|---|---|---|
| English only (excludes users more at ease in their own language; CLO 3.1) | App runs in **English, Arabic, Urdu and Spanish**. Language can be picked on the sign-in screen (before an account exists) and in **Profile → Language**. The choice is saved on the phone. Each option shows its own name plus the English name, so a user who lands in an unfamiliar language can still find their way back | `l10n/`, `app.dart`, `profile_screen.dart`, `auth_widgets.dart` |
| Right-to-left scripts | Arabic and Urdu mirror the whole layout: navigation bar order and slide gesture, budget swipe, back arrows, swipe-to-delete direction. Amounts, IP address and amount fields stay left-to-right so numbers read correctly. Letter spacing is turned off for joined scripts, which would otherwise pull the letters apart | `glass_nav_bar.dart`, `budget_screen.dart`, `transactions_screen.dart`, `formatters.dart`, `app_theme.dart` |
| Dates and month names | Shown in the chosen language (e.g. *9 dic 2026*, *دسمبر 2026*) | `l10n.dart` |
| Server messages and category names | Error messages from the PHP API and category names from the database are translated too | `l10n.dart`, `finance_widgets.dart` |
| Empty month was a dead end | The empty dashboard now has an **Add your first transaction** button (Priority 2, item 6) | `dashboard_screen.dart` |
| "LIVE" badge had no meaning | Tapping it, or a screen reader, explains *"Your data is synced with your server"* (Priority 2, item 7) | `app_shell.dart` |
| Swipe-to-delete was hidden | The transactions page says *"Tap a transaction to see or edit it. Swipe it to delete."* and shows a swipe icon with a screen-reader label | `transactions_screen.dart` |
| Two month arrows had the same tooltip on different screens | Tooltips name the screen (*Previous budget month* / *Next dashboard month*), so TalkBack users know which one they are on | `dashboard_screen.dart`, `budget_screen.dart` |
| Misleading "Sample data" text on the sign-in carousel | Removed | `login_screen.dart` |
| Profile text said only the theme is remembered | Now says theme **and** language are remembered on the phone | `profile_screen.dart` |

Verification: `flutter analyze` reports no issues; **44 tests pass**. New tests check that every on-screen string has an Arabic, Urdu and Spanish translation that keeps its `{placeholders}`, that a language can be chosen before signing in, and that every main screen works in Urdu right to left (including the sliding navigation bar). Screenshots of all four languages are in `docs/screenshots/` (regenerate with `flutter test --update-goldens test_screenshots`).

### ✅ Implemented in v4 (9 Dec 2026): AI money assistant and Google sign-in
| Issue | Change | Files |
|---|---|---|
| Users think in questions (*"How much can I spend daily?"*, *"How do I save?"*), but the app only shows numbers | **Ask Copilot**: a chat opened from a dashboard card. Four suggested questions (recognition rather than recall), or the user types their own. Answers use the user's own monthly totals and show the arithmetic | `features/assistant/assistant_screen.dart`, `dashboard_screen.dart`, API `assistant/`, `helpers/assistant.php` |
| Advice could mislead or overreach | The intro says *"General tips only, not professional financial advice"*. The model is told to use only the given figures, keep to about 120 words, and refer investment, loan and gambling questions to a licensed adviser | `assistant_screen.dart`, `helpers/assistant.php` |
| Privacy of financial data | Only monthly totals per category go to Gemini; no name, email or transaction descriptions. The API key stays on the server (`config/ai.php`, blocked from the web). The screen says the name and email are never shared | `helpers/assistant.php`, `config/ai.example.php` |
| Language of answers | The app sends its language; answers come in English, Arabic, Urdu or Spanish even when the question is typed in Roman Urdu | `helpers/assistant.php` |
| System status and errors (H1, H9) | *"Copilot is thinking…"* while waiting; screen readers announce the reply; busy, offline and not-set-up cases each have a plain message and a **Try again** button | `assistant_screen.dart`, `l10n.dart` |
| One more password to remember | **Continue with Google** on sign-in and sign-up. First use creates the account; an existing account with the same email is linked, so no data is lost. A Google-only account that tries a password is told to use the Google button | `auth_widgets.dart`, `core/services/google_auth.dart`, API `auth/google.php`, `helpers/google.php`, `migrations/002_google_sign_in.sql` |
| Security of Google sign-in | The server checks each Google ID token itself (signature against Google's keys, issuer, audience, expiry, verified email); the app never sees a Google password | `helpers/google.php` |

Verification: `flutter analyze` reports no issues; **50 tests pass** (new: assistant chat and retry, Google sign-in success, cancel and not-set-up). On a real phone the assistant answered, and a new account was created with Continue with Google. Screenshots: `docs/screenshots/en_08_assistant.png`, `en_09_assistant_chat.png`, `ur_08_assistant.png`, `ur_09_assistant_chat.png`, and the Google button on `*_00_login.png`.

**Priority 2 (supports the HCI story)**
6. ✅ (v3) First-run empty state on the dashboard with an "Add your first transaction" button.
7. ✅ (v3) "LIVE" badge explained.
8. ⚠️ Partly there: the add screen has quick amounts (Rs. 10/25/50/100) and one-tap category tiles. Saved templates for repeated expenses are still open.
9. ✅ Style Guide written: see `docs/Project_Documentation.docx`, section "Style guide". It is a required Phase 5 deliverable.

## 5. Test tasks for think-aloud / timed testing (Phase 4 & 6)

Use the same tasks on v1 and v2. Record **time**, **errors**, **success (Y/N)** and quotes.
1. Create an account and log in.
2. Add an expense of 450 for Food, dated yesterday.
3. Find that expense with search and change the amount to 500.
4. Set a monthly budget for Food.
5. Find which category you spent the most on this month.
6. Delete a transaction, then undo it.
7. Switch to dark mode and change the currency.
8. (v4) Sign out, then sign in again with Continue with Google.
9. (v4) Ask Copilot for three ways to save money this month. Did the answer make sense with your own numbers?

Then have each participant fill in the Google Form (below). Report the **SUS score** (0–100; above 68 counts as above average) as the satisfaction metric.

---

## 6. Google Form

Files: `hci/google_form_questions.md` (the questions) and `hci/create_google_form.gs` (an Apps Script that builds the form for you).
