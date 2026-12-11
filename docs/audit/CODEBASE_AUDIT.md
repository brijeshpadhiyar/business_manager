# StitchFlow — Phase 0 Complete Codebase Audit

**Audit Date:** 2026-12-11  
**Project Name:** `business_manager` (Brand: **StitchFlow**)  
**Current Version:** `2.0.0+6` (`pubspec.yaml`, `AppIdentity`)  
**Dart SDK:** `3.14.0` (stable)  
**Static Analysis Baseline (`dart analyze`):** `No issues found!` (0 errors, 0 warnings)

---

## 1. Folder Structure & Architecture

The project uses **Feature-First Clean Architecture** enforced automatically by `test/unit/clean_architecture_guard_test.dart`:

- `lib/main.dart`, `lib/main_dev.dart`, `lib/main_prod.dart` → entrypoints for `dev` and `prod` flavors via `AppConfig` and `bootstrap()`.
- `lib/bootstrap.dart` → configures image cache (`200` items / `64 MiB`), initializes `IstDateTimeHelper`, precaches `GlassHost`, optionally initializes Supabase if configured, configures `get_it` DI, initializes Drift DB, checks `BusinessSetupStatus`, initializes `AuthCubit`, `AppLockCubit`, `SyncCubit`, and `LocalNotificationService`.
- `lib/app.dart` → `BusinessManagerApp` hosting `MultiBlocProvider`, `MaterialApp.router`, `GlassHost`, `AppLockGate`, `GuideSpotlightHost`, and `ToastificationWrapper`.
- `lib/core/` → `config/`, `database/` (Drift DB, 14 DAOs, migrations, mappers, tables), `design_system/`, `di/`, `error/`, `localization/`, `platform/`, `router/`, `services/`, `smart/`, `theme/`, `utils/`, `validation/`, `widgets/`.
- `lib/features/` → 18 modular feature domains (`accounting`, `ai_assistant`, `auth`, `backup`, `business_profile`, `cashbook`, `dashboard`, `guidance`, `inventory`, `lots`, `notifications`, `parties`, `process_routing`, `processes`, `production_history`, `rates`, `reports`, `search`, `security`, `settings`, `slips`, `stock_movements`, `sync`, `team`, `workers`).
- `supabase/` → PostgreSQL migrations (`20261126000001` through `20261130000007`) and setup docs.
- `test/` → 89+ test files across `unit/`, `database/`, `features/`, `widget/`, and `helpers/`.

---

## 2. Dependencies & Packages (`pubspec.yaml`)

- **UI Foundation:** `material_ui: ^1.11.1`, `cupertino_ui: ^1.1.7`, `animations: 3.0.0`, `flutter_animate: 4.5.2`, `lottie: ^3.8.2`, `toastification: ^3.2.2`, `dropdown_search: ^8.1.0`, `calendar_date_picker2: ^4.0.0`, `g1455: ^0.5.0`, `mesh: ^0.5.3`, `motor: ^1.1.0`.
- **State & Navigation:** `flutter_bloc: ^9.1.1`, `go_router: ^18.1.4`, `freezed_annotation: ^3.1.0`, `json_annotation: ^4.12.0`.
- **DI:** `get_it: ^9.3.0`, `injectable: ^3.0.0`.
- **Database & Storage:** `drift: ^2.35.3`, `drift_flutter: ^0.3.1`, `sqlite3: ^3.9.1`, `shared_preferences: ^2.5.3`, `flutter_secure_storage: ^11.2.0`, `path_provider: ^2.1.6`.
- **Cloud & Platform:** `supabase_flutter: ^2.18.3`, `google_sign_in: ^7.2.0`, `connectivity_plus: ^7.3.2`, `device_info_plus: ^13.3.0`, `http: ^1.6.0`, `local_auth: ^3.0.2`, `flutter_local_notifications: ^23.0.4`, `flutter_tts: ^4.2.5` (local override in `packages/flutter_tts`).
- **Backup & Export:** `archive: ^4.6.0`, `file_picker: ^13.4.1`, `image_picker: ^1.2.4`, `share_plus: ^13.3.1`, `excel_plus: ^2.29.3`, `crypto: ^3.0.6`, `uuid: ^4.6.0`.

**Observation:** No unnecessary packages need to be added for Trial, Entitlements, or Payment Abstraction (`crypto`, `flutter_secure_storage`, `device_info_plus`, `connectivity_plus`, `http`, `supabase_flutter`, `drift` are already present).

---

## 3. State Management & Dependency Injection

- **State Management:** `flutter_bloc` (`Cubit` pattern with immutable `@freezed` or equatable states). Root singletons (`ThemeCubit`, `LocaleCubit`, `DensityCubit`, `NavigationSidebarCubit`, `AppLockCubit`, `AuthCubit`, `SyncCubit`, `GuideCubit`) are provided at app root; screen-level Cubits are scoped per route via `BlocProvider(create: (_) => getIt<...>())`.
- **DI:** `get_it` + `injectable` generated in `lib/core/di/injection.config.dart`. Flavor-isolated `AppConfig` is registered before `getIt.init()`. `AppSessionController` triggers full app rebuild + router recreation after atomic backup restore.

---

## 4. Routing & Navigation

- `GoRouter` in `lib/core/router/app_router.dart` with `rootNavigatorKey`, `shellNavigatorKey`, and `StatefulShellRoute` keeping 6 primary tabs alive (`Home`, `Lots`, `Stock`, `Workers`, `Processes`, `Settings`).
- First-launch redirect uses `BusinessSetupStatus` (`ChangeNotifier`) to route unconfigured installs to `RoutePaths.businessSetup` (`/setup`), keeping `/auth/login` accessible for cloud restore.
- Responsive navigation (`StitchFlowShellScaffold` + `ResponsiveNavigation`):
  - Compact (`< 600dp`): 4 core bottom nav items + `More` modules sheet + AppBar search/guide/sync badge.
  - Medium (`600–1023dp`): Navigation rail / collapsible side nav + breadcrumbs.
  - Expanded (`>= 1024dp`): Toggleable persistent sidebar (`Ctrl+B`), keyboard shortcuts (`Ctrl+K`, `Alt+1..6`, `Ctrl+N`, `Esc`, `F1`), clickable breadcrumbs.

---

## 5. Local Database, Migrations & Data Integrity

- **Engine:** Drift SQLite (`AppDatabase`, schemaVersion `14`, minimumSupportedSchemaVersion `11`) with `PRAGMA foreign_keys = ON`, `journal_mode = WAL`, `synchronous = FULL`, `busy_timeout = 5000`.
- **Tables:** 37 tables (30 synced domain tables with SQLite `AFTER INSERT`/`AFTER UPDATE` triggers feeding `sync_outbox`, plus 7 local-only/sync metadata tables).
- **Migrations:** `DatabaseMigrationManager` handles additive upgrades `v11 -> v12 -> v13 -> v14` idempotently (checking existing columns via `PRAGMA table_info`, preserving data).
- **Financial & Stock Rules:**
  - All money stored as integer **paise** (`int`).
  - Immutable append-only `stock_movements`, `labour_entries`, `payments`, `worker_ledger_adjustments`, `cashbook_entries`; corrections via reversal rows + `audit_logs`.
  - UTC millisecond timestamps (`INTEGER`) resolved to `Asia/Kolkata` (`IstDateTimeHelper`) for date-effective `member_process_rates`.

---

## 6. Business Logic & Domain Workflows

- **Lot, Design & Colour Management:** `LotCreatePage` supports lot metadata, design reuse/creation, multiple colours (`ColourMaster` + `VisualColourPickerSheet`), quantities, design pricing, and initial process/worker assignment in one screen, plus `LotDetailPage`, `LotColourDetailPage`, `JobProcessRoutingPage`.
- **Workers & Multiple Processes:** 100% dynamic rows in `processes` (no hardcoded stages); `member_processes` assignments; `member_process_rates` effective-date lookup locked on `ISSUE` movement.
- **Production Entry & QC:** `StockIssuePage` (4-step guided flow + smart worker recommender + rate lock preview), `ReceiveReturnPickerPage`, `StockSettlementPage` (separating `RETURN_GOOD`, `RETURN_DAMAGED`, `SETTLEMENT_LOST`, `SETTLEMENT_SHORTAGE`), `DamagedRepairPage`, `InspectionQueuePage`.
- **Earnings, Accounting & Reports:** `LabourCalculator`, `LedgerCalculator`, `SmartPayrollPlanner`, `CashbookCalculator`, `LotProfitLossCalculator`, `ReportsAnalyticsCalculator`, `WorkshopDailyCalculator`, `SlipHtmlBuilder`, `ReportHtmlBuilder` (Excel/CSV/HTML-PDF/Print).
- **Backup & Restore:** `NativeBackupRestoreService` exports WAL-consistent `.sqlite` (`VACUUM INTO`) and `.zip` bundles (`manifest.json` + SHA-256 + private media) with flavor isolation and atomic rollback on restore failure.

---

## 7. Branding, Theme, Assets & Tests

- **Current Branding Gap:** `AppColors` and `AppThemePreset` use Indigo (`#4F46E5`), Emerald (`#059669`), and Saffron (`#F59E0B`) plus 3 additional selectable presets (`emeraldMint`, `midnightCyan`, `royalSaffron`) and `Liquid Aurora` glass. Existing SVG/PNG logos and HTML reports also use Indigo/Emerald/Amber.
- **Tests:** Rich coverage across domain calculators, DB migrations (`v11`–`v14`), BLoCs, responsive matrix, accessibility/contrast, clean architecture guard, hardcoded UI string guard, raw widget guard, and design token guard.
- **Signing:** `android/key.properties` is absent on disk; `android/app/build.gradle.kts` safely blocks unsigned `prod` release builds and allows `dev` release builds with debug signing.
