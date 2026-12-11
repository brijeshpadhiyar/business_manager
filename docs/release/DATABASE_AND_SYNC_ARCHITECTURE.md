# StitchFlow Database & Cloud Synchronization Architecture

## 1. Local Drift SQLite Database (Schema v15)

- **Engine:** SQLite via `drift: ^2.35.3` + `sqlite3: ^3.9.1` with `PRAGMA foreign_keys = ON`, `journal_mode = WAL`, `synchronous = FULL`, `busy_timeout = 5000`.
- **Total Tables:** **40** (`30` cloud-synced domain tables + `10` local-only sync/licensing tables).
- **v14 → v15 Additive Migration (`DatabaseMigrationManager`):**
  - Adds `local_entitlement`, `subscription_plans_cache`, and `payment_transactions` (plus indexes `idx_ptx_created`, `idx_ptx_status`).
  - Zero destructive operations: all existing v11–v14 domain tables, lots, workers, processes, rates, stock movements, labour entries, payments, cashbook entries, and parties remain 100% preserved.
- **Data Protection Rules:**
  - All money in integer **paise**.
  - Append-only financial & stock transactions (`stock_movements`, `labour_entries`, `payments`, `worker_ledger_adjustments`, `cashbook_entries`) with audited reversals.
  - Trial/subscription expiry switches UI mutations to Read-Only without touching SQLite rows.

---

## 2. Subscription-Gated Cloud Synchronization

- **Paid-Only Capability:** Free Trial, Starter, and Professional plans operate 100% offline locally (`SyncCubit` keeps `SyncPhase.localOnly`).
- **Explicit Consent:** Activating the **Business** plan presents `CloudSyncConsentDialog` (and `SyncCenterPage` requires `cloudSyncConsented == true`) before uploading private workshop records to Supabase.
- **UUID & Sync Guarantees:**
  - Every entity uses client-generated UUIDs (`IdGenerator`), never auto-increment integer IDs.
  - SQLite `AFTER INSERT` / `AFTER UPDATE` triggers (`SyncSchema`) capture local edits into `sync_outbox` while skipping remote applies (`is_applying_remote = 1`).
  - `SyncEngine` runs topological FK push → incremental delta pull (`server_updated_at > cursor`) → SHA-256 media queue → Realtime wake-ups.
  - Financial & ledger rows are protected by `SyncConflictResolver` with side-by-side diffs in `SyncConflictInspectorPage` and `audit_logs` diff history.
