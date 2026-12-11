# StitchFlow — Phase 0 Production Gap Analysis

## 1. Critical Commercial & Architectural Gaps

1. **Missing Central Entitlement & Access Layer (Phase 1)**
   - **Current State:** Every feature and write operation is unconditionally enabled.
   - **Required State:** A single centralized `EntitlementRepository` + `EntitlementPolicy` + `EntitlementCubit` managing `AppAccessState` (`trialActive`, `subscriptionActive`, `expired`), feature gates (`AppFeature`), worker/lot plan quotas, and read-only enforcement on expiry without scattering trial date checks across UI pages.

2. **Missing 30-Day Free Trial Lifecycle & Secret-Key Extension (Phase 2)**
   - **Current State:** First launch goes directly to `BusinessSetupPage` with no trial tracking or trial welcome screen.
   - **Required State:**
     - Automatic 30-day trial activation on first install using an installation UUID, `flutter_secure_storage`, Drift `local_entitlement`, monotonic `max_seen_utc_ms` clock-tamper detection, and optional server sync.
     - Dedicated `TrialWelcomePage` showing StitchFlow branding, start date, expiry date, remaining days, and "Start using StitchFlow" CTA.
     - Non-intrusive trial countdown strip + approaching-expiry reminders (7d, 3d, expires today) without nagging popups.
     - Offline-capable **Secret Key Trial Extension** flow: verifying a salted SHA-256 hash (`--dart-define`), prompting *"How many days to extend?"*, extending expiry atomically, and auditing in `audit_logs`.

3. **Missing Expired Read-Only Protection & Upgrade Path (Phase 3)**
   - **Current State:** No expired state exists.
   - **Required State:** On trial/subscription expiry, 100% of SQLite business records remain intact and readable; ZIP/SQLite backup and report exports stay unlocked; mutating actions (`EntitlementActionGate`) block cleanly with direct navigation to Upgrade Plans or Extend Trial Key.

4. **Missing Subscription Catalog, Checkout & Server-Verified Payment Layer (Phase 4)**
   - **Current State:** No plans, pricing config, payment gateway abstraction, or Supabase subscription schema exist.
   - **Required State:**
     - Configurable `Starter`, `Professional`, and `Business` plans (Monthly & Yearly INR billing) loaded via `PlanCatalogRepository` (remote `subscription_plans` → cached Drift → fallback defaults).
     - `PaymentGateway` interface + Razorpay-first checkout adapter (`RazorpayCheckoutGateway`) + `SubscriptionRepository` enforcing server-side verification (`create-subscription-order`, `verify-razorpay-payment`, `razorpay-webhook`) and storing `payment_transactions`.
     - Zero hardcoded secret keys and zero fake client-side payment success.

5. **Ungated Cloud Sync & Missing Initial Upload Consent (Phase 5)**
   - **Current State:** `AuthCubit`, `SyncCubit`, and `TeamManagementPage` work freely on install.
   - **Required State:** Free Trial, Starter, and Professional run 100% locally without cloud sync; `Business` plan unlocks Cloud Sync & Team RBAC and requests explicit customer consent (`cloud_sync_consented`) before uploading private workshop data.

---

## 2. Branding, Design System & UI/UX Gaps

1. **Brand Color & Logo Divergence (Phase 6)**
   - Current palette uses Indigo (`#4F46E5`), Emerald (`#059669`), and Saffron (`#F59E0B`) across 4 selectable presets, SVG/PNG logos, Android adaptive icons, splash screens, and HTML slip/report builders.
   - Must be unified to **Primary Navy (`#142D4E`)** + **Secondary Teal (`#159B91`)** with neutral surfaces and semantic-only status colors while maintaining WCAG 2.2 AA contrast (`>= 4.5:1` body text, `>= 3.0:1` hero/charts).

2. **Design System File Completeness (Phase 9)**
   - `AppTheme` currently embeds button, input, card, and navigation styles inline. Extracting `AppDimensions`, `AppButtonStyles`, `AppInputStyles`, `AppCardStyles`, and `AppNavigationStyles` improves modularity and reuse.

3. **Dashboard & Operational Screen Polish (Phase 7–8)**
   - Dashboard hero and sections should highlight active trial/plan status cleanly alongside Active Lots, Pending/Completed Production, Worker Overview, Earnings Summary, Quick Actions, and Recent Activity, with consistent write-guarding and zero horizontal overflow on 360dp mobile, 768dp tablet, and 1280dp+ desktop/web.
