# StitchFlow UI/UX & Branding Implementation Report

**Version:** 2.0.0+6  
**Scope:** Phases 6, 7, 8 & 9 — Visual Identity, Centralized Design System, Trial/Subscription UX, Responsive Flows

---

## 1. Unified Brand Identity & Color System

StitchFlow now enforces a consistent, minimal **two-color brand identity** with neutral surfaces and semantic status tokens across Light Mode, Dark Mode, splash screens, launcher icons, logos, HTML slips, and printable reports:

- **Primary Navy:** `#142D4E` (`AppColors.brandNavy`, `navy700`) — primary buttons, brand banners, navigation highlights, needle stroke.
- **Secondary Teal:** `#159B91` (`AppColors.brandTeal`, `teal500`) — active accents, secondary borders, S-thread mark, hero gradient secondary stop.
- **Accessible Light Teal Text:** `#0B6B63` (`teal700`) — used on light `#F8FAFC` / `#FFFFFF` surfaces to guarantee WCAG 2.2 AA contrast.
- **Dark Surface Primary:** `#7F9CC2` (`navy300`) — primary foreground on `#09111E` / `#132238` dark canvases.
- **Removed Legacy Multi-Color Presets:** Legacy `indigoThread`, `emeraldMint`, `midnightCyan`, and `royalSaffron` presets were consolidated into `AppThemePreset.navyTeal` in `lib/core/theme/theme_state.dart` and `lib/core/design_system/app_theme_presets.dart`; `AppearanceSettingsPage` now keeps Light / Dark / System mode and surface style choices without diluting the Navy + Teal brand.

### Updated Visual Assets & Generators
- Redesigned SVG vectors under `assets/branding/logo/` (`stitchflow_symbol.svg`, `stitchflow_logo.svg`, `stitchflow_logo_horizontal.svg`, `stitchflow_logo_dark.svg`, `stitchflow_logo_monochrome.svg`) and `assets/branding/icons/stitchflow_linux.svg`.
- Regenerated platform PNG/ICO/Android adaptive foreground/splash assets (`android/app/src/main/res/values/colors.xml`, `web/index.html`, `web/manifest.json`) to use Navy `#142D4E` and Teal `#159B91`.
- Updated `SlipHtmlBuilder` (`lib/features/slips/domain/services/slip_html_builder.dart`) and `ReportHtmlBuilder` (`lib/features/reports/data/services/report_html_builder.dart`) so exported/printed slips and reports render in `#142D4E` + `#159B91`.

---

## 2. Centralized Design System Modules (`lib/core/design_system/`)

In addition to `AppColors`, `AppTheme`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppSizing`, and `AppIcons`:
- Added `app_dimensions.dart` (`AppDimensions`)
- Added `app_button_styles.dart` (`AppButtonStyles`)
- Added `app_input_styles.dart` (`AppInputStyles`)
- Added `app_card_styles.dart` (`AppCardStyles`)
- Added `app_navigation_styles.dart` (`AppNavigationStyles`)

All UI strings added for onboarding, trial status, secret-key extension, plans, checkout, and cloud sync consent are bilingual across `lib/l10n/app_en.arb` and `lib/l10n/app_gu.arb` (`l10n_untranslated.txt` = `{}`).

---

## 3. Trial, Subscription & Read-Only UX Implementation

1. **First-Install Trial Onboarding (`TrialWelcomePage` — `lib/features/licensing/presentation/pages/trial_welcome_page.dart`):**
   - Displays StitchFlow Navy + Teal identity, welcome copy, Trial Start Date, Trial Expiry Date, Remaining Days (`30`), and `Start Using StitchFlow` CTA (plus quick EN/GU switch) without requiring login or internet.
2. **Non-Intrusive Trial Countdown & Expired Banner (`TrialStatusBanner`):**
   - Surfaces concise countdown reminders on Dashboard (`30 days remaining`, `15 days remaining`, `7 days remaining`, `3 days remaining`, `Trial expires today`) without blocking popups.
   - When expired, transitions to an informational **Read-Only Mode** banner with direct **Upgrade Plan** and **Extend Trial Key** actions while keeping all viewing and backup/report export flows accessible.
3. **Secret-Key Trial Extension (`TrialExtensionSheet` — `lib/features/licensing/presentation/widgets/trial_extension_sheet.dart`):**
   - Step 1: Enters Secret Key and verifies against build-time salted SHA-256 (`TRIAL_EXTEND_KEY_SALT` / `TRIAL_EXTEND_KEY_HASH`).
   - Step 2: Upon verification, reveals *"How many days would you like to extend?"* with quick chips (`7`, `15`, `30`, `60`) or custom `1–365` days input and applies atomically.
4. **Centralized Mutation Guards (`EntitlementGuard`):**
   - Wired across mutating actions in `LotListPage`, `LotCreatePage`, `LotDetailPage`, `WorkerListPage`, `ProcessListPage`, `StockMovementsPage`, `StockIssuePage`, `AccountingOverviewPage`, `CashbookPage`, `PartiesListPage`, and `QuickActions`.
   - When blocked (expired or plan quota reached), presents a single clear dialog offering **View Plans** or **Extend Trial Key**.
5. **Subscription Plans & Consent (`SubscriptionPlansPage`, `CloudSyncConsentDialog`):**
   - Responsive plan comparison grid across Starter, Professional, and Business with Monthly / Yearly toggle, INR pricing from `PlanCatalogRepository`, current entitlement status, transaction history, and explicit opt-in consent before enabling Cloud Sync on Business plans.

---

## 4. Responsiveness & Layout Verification

Verified cleanly via automated widget & matrix tests across narrow mobile (`320x640`, `360x760`, `360x800`), tablet (`800dp`), and desktop (`1280x800`, `1440dp`), in English and Gujarati, across Light and Dark modes, with zero render overflows and WCAG 2.2 AA contrast verification (`theme_contrast_test.dart`).
