# StitchFlow Testing & Verification Report

**Version:** 2.0.0+6  
**Final Verification Run:** 2026-12-11  

---

## 1. Static Analysis, Localization & Code Generation

| Check | Command | Result | Notes |
| :--- | :--- | :--- | :--- |
| **Localization Gen** | `flutter --no-version-check --suppress-analytics gen-l10n` | Passed (Exit 0) | `l10n_untranslated.txt` = `{}` across EN & GU |
| **Code Generation** | `dart run --offline build_runner build --delete-conflicting-outputs` | Passed (Exit 0) | Regenerated Drift DB (`v15`), Freezed & Injectable outputs |
| **Static Analysis** | `dart analyze` | Passed (`No issues found!`) | Executed after all code & test edits (0 errors, 0 warnings) |

---

## 2. Full Automated Test Suite Execution

**Command Executed (after all final edits):**
```powershell
$env:HTTP_PROXY=''; $env:HTTPS_PROXY=''; $env:NO_PROXY='127.0.0.1,localhost'
flutter --no-version-check --suppress-analytics test --no-pub
```

**Observed Outcome:**
- **Exit Code:** `0`
- **Duration:** `3m45s`
- **Summary:** `492` tests passed, `0` failed, `0` skipped.

### Key Verified Test Suites
1. **Branding, Identity, Contrast & Guards (`test/unit/`):**
   - `app_identity_branding_test.dart`: Verified `#142D4E` (Navy), `#159B91` (Teal), flavor separation, and master SVG/PNG/icon asset existence.
   - `theme_contrast_test.dart`: Verified all 36 WCAG 2.2 AA contrast assertions across Light & Dark `navyTeal` themes.
   - `theme_cubit_test.dart`: Verified `navyTeal` default & legacy preference migration persistence.
   - `clean_architecture_guard_test.dart`, `design_tokens_guard_test.dart`, `hardcoded_ui_strings_guard_test.dart`, `raw_widgets_guard_test.dart`, `app_icons_usage_test.dart`: Verified zero layer violations, zero hardcoded UI strings outside ARB, and design-token/icon compliance.
2. **Trial, Entitlements & Secret-Key Extension (`test/features/licensing/`):**
   - `entitlement_policy_test.dart`: Verified 30-day trial activation on first install, reopening without trial reset, backward clock-tamper detection (`> 15 min`), read-only expiry behavior, SQLite data preservation across expiry/extension, plan quotas & cloud sync gating, constant-time `SecretKeyVerifier` salted SHA-256 verification, invalid vs valid secret-key extension (`extendTrialWithSecretKey`), and `audit_logs` recording.
3. **Subscriptions & Payment Flow (`test/features/subscriptions/`):**
   - `subscription_cubit_test.dart`: Verified configurable Starter/Professional/Business plans, Monthly/Yearly billing toggle, server-verified Business plan activation + Cloud Sync consent prompt, and safe failure/cancellation handling.
4. **Local Database Schema & Migrations (`test/database/`):**
   - `schema_v15_entitlement_migration_test.dart`: Verified additive `v14 -> v15` migration preserves seeded lots/workers while adding `local_entitlement`, `subscription_plans_cache`, and `payment_transactions`.
   - `app_database_integrity_test.dart`, `schema_v11_and_conflict_restore_test.dart`, `schema_v12_party_dispatch_test.dart`, `schema_v13_cashbook_test.dart`, `schema_v14_business_profile_test.dart`, `data_health_service_test.dart`: Verified all 40 tables, FK pragmas, WAL backup/restore, and LWW conflict inspector.
5. **Workshop Business Logic & Accounting (`test/features/`):**
   - Verified `LabourCalculator`, `LedgerCalculator`, `CashbookCalculator`, `LotProfitLossCalculator`, `ReportsAnalyticsCalculator`, `SlipHtmlBuilder` (Navy `#142D4E` + Teal `#159B91` + XSS escaping), and `ReportHtmlBuilder`.
6. **Responsive UI, Forms, Security & Localization (`test/widget/`):**
   - `trial_and_subscription_ui_test.dart`: Verified `TrialWelcomePage` on mobile (`360x760`), `TrialStatusBanner` expired Read-Only banner in dark mode, `TrialExtensionSheet` key rejection -> unlock -> 45-day extension flow, and `SubscriptionPlansPage` desktop/mobile rendering.
   - `design_system_widgets_test.dart`, `responsive_matrix_test.dart`, `compact_matrix_test.dart`, `security_ui_test.dart`, `validation_forms_ui_test.dart`, `v1_1_ux_settings_stock_workflows_test.dart`, `workshop_ux_v1_2_test.dart`.

---

## 3. Release Build Verification

| Artifact | Command | Result | Output |
| :--- | :--- | :--- | :--- |
| **Android `dev` Release APK** | `flutter --no-version-check --suppress-analytics build apk --release --flavor dev -t lib/main_dev.dart --dart-define-from-file=config/dev.local.json` | Passed (Exit 0, `194.2s`) | `build/app/outputs/flutter-apk/app-dev-release.apk` (`92.3 MB` / `96,753,090` bytes) |
| **Android `prod` Release APK** | Not built (blocked intentionally by missing `android/key.properties` upload keystore) | Documented | See `docs/release/APK_RELEASE_GUIDE.md` |
