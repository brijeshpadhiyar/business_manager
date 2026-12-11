# StitchFlow — Phase 0 UI/UX Audit

## 1. Visual Identity & Theme Audit

| Component | Current State | Issues Found | Action Required |
| :--- | :--- | :--- | :--- |
| **Color Palette (`app_colors.dart`)** | Indigo `#4F46E5`, Emerald `#059669`, Saffron `#F59E0B` | Does not match requested two-color Navy `#142D4E` + Teal `#159B91` brand identity. | Replace palette ramps with Navy `#142D4E`, Teal `#159B91` (plus WCAG-AA light text-safe Teal `#0E736B`), and Slate neutrals. |
| **Theme Presets (`app_theme_presets.dart`)** | 4 user-selectable color presets | Decorative multi-color presets dilute StitchFlow brand consistency. | Unify to single Navy + Teal brand preset in Light & Dark modes; remove preset picker from `AppearanceSettingsPage`. |
| **Logo & App Icons (`assets/branding/`)** | Thread S in Emerald/Indigo/Amber | Old colors; inconsistent with Navy + Teal brand direction. | Redesign geometric S-thread symbol & wordmarks in `#142D4E` + `#159B91`; regenerate Android adaptive, splash, web, desktop assets. |
| **HTML Slips & Reports** | `SlipHtmlBuilder`, `ReportHtmlBuilder` | Print CSS uses `#4F46E5` / `#059669` / `#F59E0B`. | Update print/PDF CSS accents and headers to `#142D4E` + `#159B91`. |

---

## 2. Screen-by-Screen UX Audit

- **First Launch & Onboarding (`BusinessSetupPage`, `FirstTimeWelcomeCard`):**
  - *Strengths:* Bilingual EN/GU chip toggle on setup, dirty/validation focus helpers, restore link.
  - *Gap:* No dedicated 30-day Free Trial welcome/activation experience showing trial dates, remaining days, and StitchFlow Navy+Teal identity.
- **Dashboard (`DashboardPage`, `DashboardSections`):**
  - *Strengths:* Responsive grid, live KPIs, quick actions, week trend chart, recent activity, smart briefing.
  - *Improvements:* Re-theme hero banner to Navy→Teal gradient; surface a clean non-intrusive Trial/Subscription status card; keep cards concise and uncluttered.
- **Lot Management (`LotListPage`, `LotCreatePage`, `LotDetailPage`):**
  - *Strengths:* Single-screen lot creation with designs, colours, quantities, pricing, and initial process/worker assignment.
  - *Improvements:* Wire read-only entitlement guard on create/edit/archive; polish section headers and progressive disclosure badges.
- **Workers & Processes (`WorkerListPage`, `WorkerFormPage`, `WorkerDetailPage`, `ProcessListPage`, `RateFormPage`):**
  - *Strengths:* Master-detail split on tablet/desktop (`>= 840dp`), clear rate history timeline.
  - *Improvements:* Enforce plan worker quota & read-only guard on add/edit; verify consistent form spacing & labels.
- **Stock & Production (`StockMovementsPage`, `StockIssuePage`, `StockSettlementPage`, `DamagedRepairPage`):**
  - *Strengths:* 4-step guided issue, live pending bar on settlement, explicit Good/Damaged/Lost/Shortage separation.
  - *Improvements:* Wire read-only guard before issue/return/settlement/repair mutations while keeping history & pending queues viewable.
- **Accounting, Cashbook, Parties & Reports (`AccountingOverviewPage`, `WorkerLedgerPage`, `CashbookPage`, `PartiesListPage`, `ReportsPage`):**
  - *Strengths:* Consistent `MoneyFormatter` paise formatting, clear separation of Earned / Paid / Pending / Adjustments, print/Excel/CSV export.
  - *Improvements:* Wire read-only guard on payment/expense/challan writes while preserving read-only ledger inspection and report exports on expiry.
- **Settings & Sync (`SettingsHomePage`, `SyncCenterPage`, `AboutStitchFlowPage`):**
  - *Strengths:* Grouped cards, clear status badges, bilingual help.
  - *Improvements:* Add dedicated **Subscription & Trial** tile in Settings, gate `SyncCenterPage` & `TeamManagementPage` behind Business plan + explicit consent, remove color preset chips in `AppearanceSettingsPage`.

---

## 3. Responsiveness, Accessibility & Performance Audit

- **Breakpoints:** `AppBreakpoints` cleanly defines `compact` (`< 600dp`), `medium` (`600–1023dp`), `expanded` (`>= 1024dp`) with `AppContentWidth` tiers (`narrow: 840`, `standard: 1160`, `wide: 1480`).
- **Accessibility & Guards:** Existing `theme_contrast_test.dart`, `design_tokens_guard_test.dart`, `raw_widgets_guard_test.dart`, and `hardcoded_ui_strings_guard_test.dart` provide strong automated UX enforcement.
- **Performance:** `AppCard.listItem` avoids per-row `BackdropFilter`; `GlassHost` shaders are precached in `bootstrap.dart`; image cache is bounded to `200` / `64 MiB`. Must ensure new Trial/Subscription cards avoid heavy blur stacks inside scrollable lists.
