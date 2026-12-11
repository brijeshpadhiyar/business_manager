# StitchFlow — Phase 0 Current Feature Inventory

| Feature Area | Existing Implementation | Classification | Notes |
| :--- | :--- | :--- | :--- |
| **Offline-First Drift SQLite (v14)** | 37 tables, 14 DAOs, WAL + FK PRAGMAs, additive migrations v11→v14 | **Working correctly** | Preserve all existing tables & migrations; extend additively to v15. |
| **Lot, Design & Colour Management** | `LotCreatePage`, `LotListPage`, `LotDetailPage`, `DesignsColoursPage`, `ColourMaster`, photos | **Working correctly** | Needs entitlement write-guard wiring and Navy+Teal visual polish. |
| **Dynamic Processes & Routing** | `processes`, `job_processes`, `process_handovers`, `JobProcessRoutingPage`, smart advisor | **Working correctly** | 100% dynamic rows (no hardcoded enums); needs entitlement write-guard. |
| **Worker & Historical Rate Management** | `members`, `member_processes`, `member_process_rates`, `MemberProcessRateResolver` | **Working correctly** | Effective-date rate lock in `Asia/Kolkata` verified. Needs write-guard. |
| **Stock Movements & QC Settlements** | `StockIssuePage`, `StockSettlementPage`, `DamagedRepairPage`, `InspectionQueuePage` | **Working correctly** | Separates Good, Damaged, Lost, Shortage + audited repair. Needs write-guard. |
| **Worker Earnings, Ledger & Payments** | `LabourCalculator`, `LedgerCalculator`, `AccountingOverviewPage`, `WorkerLedgerPage`, `PaymentFormPage` | **Working correctly** | Paise integer math, advance credits, reversals intact. Needs write-guard. |
| **Parties, Dispatch & Lot P&L** | `PartiesListPage`, `DispatchChallanFormPage`, `BuyerReturnFormPage`, `LotPnlSection` | **Working correctly** | Full Khata & P&L; should be gated by eligible subscription/trial policy. |
| **Cashbook & Workshop Expenses** | `CashbookPage`, `ExpenseFormPage`, `CashbookTransferFormPage`, `CashbookCalculator` | **Working correctly** | Full cash/bank ledger; should be gated by eligible subscription/trial policy. |
| **Reports, Daily Summary & Slips** | `ReportsPage` (8 categories), `DailySummaryPage`, `ExcelCsvExportService`, `ReportHtmlBuilder`, `SlipHtmlBuilder` | **Needs improvement** | Functional & rich; HTML CSS uses Indigo/Emerald/Amber instead of Navy+Teal; export must remain open on expiry. |
| **Backup, Restore & Data Health** | `NativeBackupRestoreService`, `BackupRestorePage`, `DataHealthPage` | **Working correctly** | Atomic rollback, SHA-256 manifest; must remain unlocked even when trial expires. |
| **Authentication & Team RBAC** | `AuthCubit`, `LoginPage`, `RbacPolicy`, `TeamManagementPage`, Supabase migrations | **Needs improvement** | Currently ungated (anyone can access cloud/team without paid subscription). |
| **Cloud Sync Engine** | `SyncEngine`, `SyncCubit`, `SyncCenterPage`, `SyncConflictInspectorPage`, `sync_outbox` | **Needs improvement** | Technical sync engine is solid, but must be gated behind Business plan + explicit user upload consent. |
| **Interactive Guide, Voice & AI Copilot** | `GuideCubit`, `GuideSpotlightOverlay`, `FlutterTtsGuideVoiceService`, `AiCopilotCubit` | **Working correctly** | Needs minor branding token alignment; AI Assistant aligns with Pro/Business plan policy. |
| **App Security (PIN & Biometrics)** | `AppLockCubit`, `SecureStorageSecurityRepository`, `PinSetupPage`, `AppLockScreen` | **Working correctly** | Keystore-backed PIN/biometrics; preserve completely. |
| **Localization (EN + GU)** | `AppLocalizations` (`app_en.arb`, `app_gu.arb`), `NotoSansGujarati`, guard test | **Working correctly** | All new trial/subscription/extension strings must be added in both EN & GU. |
| **Central Entitlement & Access Layer** | None | **Not implemented** | **Critical gap** — needed for Trial / Active Sub / Expired Read-Only control. |
| **30-Day Free Trial & Onboarding** | Only `BusinessSetupPage` exists (`FirstTimeWelcomeCard` is training-only) | **Not implemented** | **Critical gap** — need automatic 30-day trial activation, `TrialWelcomePage`, status banners, clock protection. |
| **Secret-Key Trial Extension** | None | **Not implemented** | **Requested feature** — enter verified secret key → select days → extend trial & audit. |
| **Subscription Plans & Payment Flow** | None | **Not implemented** | **Critical gap** — need configurable `Starter`/`Professional`/`Business` catalog, plan UI, Razorpay abstraction, server verification spec, transaction history. |
| **Brand Identity & Logo (Navy + Teal)** | `AppColors`, `AppThemePreset` (4 presets), Indigo/Emerald/Amber logos & splash | **Needs improvement** | Must unify to Primary Navy `#142D4E` + Secondary Teal `#159B91` across theme, logos, icons, splash, and HTML exports. |
| **Design System Token Completeness** | `AppColors`, `AppTheme`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppSizing` | **Needs improvement** | Add dedicated `AppDimensions`, `AppButtonStyles`, `AppInputStyles`, `AppCardStyles`, `AppNavigationStyles` tokens. |
| **Android Prod Release Signing** | `build.gradle.kts` ready, `android/key.properties` missing | **Partially implemented** | `dev` release APK builds with debug signing; `prod` requires local keystore documented in `APK_RELEASE_GUIDE.md`. |
