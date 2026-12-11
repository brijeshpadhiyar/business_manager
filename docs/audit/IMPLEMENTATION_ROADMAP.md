# StitchFlow — Phase 0 Implementation Roadmap

Execution proceeds in controlled, verified phases preserving all existing business logic, Drift SQLite data, and guard tests:

1. **Phase A — Brand Identity, Logos & Centralized Design System (Phases 6 & 9)**
   - Refactor `AppColors`, `AppThemePreset`, `AppTheme`, and add `AppDimensions`, `AppButtonStyles`, `AppInputStyles`, `AppCardStyles`, `AppNavigationStyles`.
   - Redesign SVG/PNG brand logos, splash screens, Android adaptive icons, desktop/web icons in `#142D4E` (Navy) + `#159B91` (Teal).
   - Update `AppearanceSettingsPage`, `ReportHtmlBuilder`, `SlipHtmlBuilder`, and branding/contrast tests.

2. **Phase B — Local Database v15 & Centralized Entitlement / Trial Layer (Phases 1, 2 & 3)**
   - Add additive Drift schema v14 → v15 (`local_entitlement`, `subscription_plans_cache`, `payment_transactions`).
   - Implement pure-Dart `EntitlementPolicy`, `SecretKeyVerifier`, and `EntitlementRepositoryImpl` (Keystore-backed `flutter_secure_storage` + Drift + monotonic `max_seen_utc_ms` clock protection + `audit_logs`).
   - Implement `EntitlementCubit` initialized in `bootstrap.dart`.

3. **Phase C — Subscription Plans, Payment Gateway Abstraction & Cloud Sync Gating (Phases 4 & 5)**
   - Implement `lib/features/subscriptions/` (`PlanCatalogRepository`, `PaymentGateway`, `RazorpayCheckoutGateway`, `SupabaseSubscriptionRepository`, `SubscriptionCubit`).
   - Add Supabase migration `20261211000008_v2_3_licensing_subscriptions.sql` and Edge Functions technical spec (`supabase/edge_functions_spec.md`).
   - Gate `SyncCubit`, `SyncCenterPage`, and `TeamManagementPage` behind `Business` plan + explicit customer consent (`CloudSyncConsentDialog`).

4. **Phase D — Trial, Subscription, Extension & Core UI/UX Polish (Phases 2, 4, 7, 8 & 10)**
   - Build `TrialWelcomePage`, `SubscriptionPlansPage`, `TrialExtensionSheet` (Secret Key → Days picker → Extend), `TrialStatusBanner`, `ExpiredReadOnlyBanner`, and `EntitlementGuard`.
   - Wire `EntitlementGuard` across mutating actions in Lots, Workers, Processes, Stock Movements, Accounting, Cashbook, and Parties while keeping viewing & backup/report exports open.
   - Polish Dashboard, Forms, and responsive layouts; localize all new strings in `app_en.arb` + `app_gu.arb`.

5. **Phase E — Code Generation, Testing & Release Readiness (Phases 11 & 12)**
   - Run `flutter gen-l10n`, `dart run build_runner build --delete-conflicting-outputs`, and `dart analyze`.
   - Add comprehensive unit, DB migration, BLoC, and widget tests; run full `flutter test`.
   - Build and verify Android `dev` release APK, and author all 8 Phase 12 release documents under `docs/release/`.
