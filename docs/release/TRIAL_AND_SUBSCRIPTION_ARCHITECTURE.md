# StitchFlow Trial, Entitlement & Subscription Architecture

## 1. Centralized Entitlement Layer (`lib/features/licensing/`)

All feature & write-access checks flow through a single domain policy (`EntitlementPolicy`) and singleton `EntitlementCubit`:

- **Access States (`AppAccessState`):**
  1. `trialActive`: Activated automatically on first install for exactly **30 days** (`Duration(days: 30)`). Full local ERP capabilities unlocked; Cloud Sync remains locked until a paid Business subscription is activated.
  2. `subscriptionActive`: Activated **only** after server-verified payment (`verify-razorpay-payment` Edge Function / webhook). Enables features & quotas per `SubscriptionPlan`.
  3. `expired`: Entered when trial/subscription elapses or backward clock tampering is detected (`now < maxSeenUtcMs - 15m`). App switches to **Read-Only Mode**:
     - **Preserved:** All SQLite data (lots, workers, movements, earnings, ledgers, cashbook, parties, settings) remains 100% intact and viewable.
     - **Allowed:** Viewing records, searching, viewing/exporting reports, `.zip` backup export, `.sqlite` export, plan purchase, and secret-key trial extension.
     - **Blocked:** Mutating actions (`EntitlementGuard.ensureAllowed`) across Lots, Workers, Processes, Stock Movements, Payments, Expenses, Parties, and Cloud Sync.

---

## 2. 30-Day Trial Persistence & Security Honest Assessment

- **Storage:** Dual persistence in Android Keystore-backed `flutter_secure_storage` (SHA-256 sealed JSON + installation UUID + `maxSeenUtcMs`, `resetOnError: false`, flavor-isolated namespace) AND local Drift SQLite (`local_entitlement`).
- **Reopen Safety:** Reopening the app reads the earliest `trialStartedAtUtc` and never restarts the 30-day clock.
- **Limitation Disclosure (Offline APK):** A purely offline local trial cannot be 100% tamper-proof if a user uninstalls/reinstalls the APK, wipes Keystore/app data, or roots the OS to alter system clocks before first launch. When online connectivity & Supabase credentials are configured, server-authoritative `business_entitlements` + `register-trial` close these gaps.

---

## 3. Secret-Key Trial Extension Flow

- **Verification (`SecretKeyVerifier`):** Uses constant-time SHA-256 comparison against build-time `--dart-define` parameters `TRIAL_EXTEND_KEY_SALT` and `TRIAL_EXTEND_KEY_HASH` (never plaintext keys in code).
- **Workflow (`TrialExtensionSheet`):**
  1. User taps **Extend Trial Key** (on Expired Banner, Blocked Dialog, or Subscription screen).
  2. Enters Secret Key → verified offline/online.
  3. Once verified, UI prompts **"How many days would you like to extend?"** (quick chips: `7`, `15`, `30`, `60` or custom `1–365`).
  4. Extends `trialExpiresAtUtc` from `max(now, previousExpiry)`, updates `local_entitlement` + Keystore seal, writes an `audit_logs` entry (`TRIAL_EXTENDED_BY_<N>_DAYS`), and restores full local access immediately.

---

## 4. Subscription Plans & Indian Payment Architecture (`lib/features/subscriptions/`)

- **Configurable Plans (`PlanCatalogRepository`):**
  - `Starter`: Small tailoring workshops (core local tracking, configurable worker/lot quotas).
  - `Professional`: Growing workshops (unlimited workers/lots, Parties/Dispatch & Lot P&L, Cashbook & Expenses, Advanced Reports, AI Assistant).
  - `Business`: Garment factories (everything in Professional + Cloud Sync & Team RBAC).
  - Loaded from Supabase `subscription_plans` → cached in Drift `subscription_plans_cache` → local defaults if offline.
- **Payment Provider Selection for India:** **Razorpay** (supports UPI Intent / GPay / PhonePe / Paytm, Cards, and Netbanking for directly distributed Android APKs where Google Play Billing is unavailable).
- **10-Step Server-Verified Flow:**
  1. Plan & Billing Cycle (`Monthly` / `Yearly`) selection
  2. Backend order creation (`create-subscription-order` Edge Function)
  3. Local transaction log (`CREATED` → `PENDING`)
  4. `RazorpayCheckoutGateway` checkout launch
  5. Client returns `order_id`, `payment_id`, `signature`
  6. Backend HMAC verification (`verify-razorpay-payment`) + webhook (`razorpay-webhook`)
  7. Local `payment_transactions` updated (`VERIFIED` / `FAILED` / `CANCELLED`)
  8. Subscription entitlement activated with server timestamps
  9. Renewal stacks cleanly from `max(now, currentExpiry)`
  10. Explicit Cloud Sync consent prompt offered for Business plan
