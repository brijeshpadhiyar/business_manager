/// SQL statements for all documented partial unique indexes, composite indexes,
/// reversal uniqueness guards, and labour idempotency constraints
/// (`docs/07_database_schema.md` & `docs/24_FINAL_TECHNICAL_SAFEGUARDS.md`).
abstract final class SchemaIndexes {
  static const List<String> v1IndexStatements = [
    // Lots, designs, colours
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_lots_number_active '
        'ON lots(lot_number) WHERE deleted_at IS NULL;',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_lot_designs_unique '
        'ON lot_designs(lot_id, lower(design_name)) WHERE deleted_at IS NULL;',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_design_colours_unique '
        'ON design_colours(lot_design_id, lower(colour_name)) '
        'WHERE deleted_at IS NULL;',

    // Processes, members, rates
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_processes_name_active '
        'ON processes(lower(name)) WHERE deleted_at IS NULL;',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_member_processes_pair '
        'ON member_processes(member_id, process_id);',
    'CREATE INDEX IF NOT EXISTS idx_rates_lookup '
        'ON member_process_rates(member_id, process_id, effective_from, effective_to) '
        'WHERE deleted_at IS NULL;',

    // Stock movements (lookup + single reversal + idempotency)
    'CREATE INDEX IF NOT EXISTS idx_sm_design_colour '
        'ON stock_movements(design_colour_id, movement_type);',
    'CREATE INDEX IF NOT EXISTS idx_sm_parent_issue '
        'ON stock_movements(parent_issue_id);',
    'CREATE INDEX IF NOT EXISTS idx_sm_member_tx '
        'ON stock_movements(member_id, transaction_at DESC);',
    'CREATE INDEX IF NOT EXISTS idx_sm_process_tx '
        'ON stock_movements(process_id, transaction_at DESC);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_sm_single_reversal '
        'ON stock_movements(reverses_movement_id) '
        'WHERE reverses_movement_id IS NOT NULL;',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_sm_client_request_id '
        'ON stock_movements(client_request_id) '
        'WHERE client_request_id IS NOT NULL;',

    // Labour entries (lookup + movement/basis idempotency + single reversal)
    'CREATE INDEX IF NOT EXISTS idx_labour_member_payable '
        'ON labour_entries(member_id, is_payable, transaction_at DESC);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_labour_movement_basis_unique '
        'ON labour_entries(stock_movement_id, basis_type);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_labour_single_reversal '
        'ON labour_entries(reverses_labour_entry_id) '
        'WHERE reverses_labour_entry_id IS NOT NULL;',

    // Payments (lookup + single reversal + idempotency)
    'CREATE INDEX IF NOT EXISTS idx_payments_member_tx '
        'ON payments(member_id, transaction_at DESC);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_payments_single_reversal '
        'ON payments(reverses_payment_id) '
        'WHERE reverses_payment_id IS NOT NULL;',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_payments_client_request_id '
        'ON payments(client_request_id) '
        'WHERE client_request_id IS NOT NULL;',

    // Attachments & Audit logs
    'CREATE INDEX IF NOT EXISTS idx_attachments_entity '
        'ON attachments(entity_type, entity_id) WHERE deleted_at IS NULL;',
    'CREATE INDEX IF NOT EXISTS idx_audit_entity '
        'ON audit_logs(entity_type, entity_id, recorded_at DESC);',
  ];

  /// Additive indexes introduced in schema v2 (`worker_ledger_adjustments`).
  static const List<String> v2IndexStatements = [
    'CREATE INDEX IF NOT EXISTS idx_wla_member_tx '
        'ON worker_ledger_adjustments(member_id, transaction_at DESC);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_wla_single_reversal '
        'ON worker_ledger_adjustments(reverses_adjustment_id) '
        'WHERE reverses_adjustment_id IS NOT NULL;',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_wla_client_request_id '
        'ON worker_ledger_adjustments(client_request_id) '
        'WHERE client_request_id IS NOT NULL;',
  ];

  /// Additive read-performance indexes introduced in schema v3 (V1.2).
  /// Zero tables or columns altered; speeds up date-range reports, insights,
  /// daily workshop summaries, and backup-age notification checks.
  static const List<String> v3IndexStatements = [
    'CREATE INDEX IF NOT EXISTS idx_sm_tx_type '
        'ON stock_movements(transaction_at DESC, movement_type);',
    'CREATE INDEX IF NOT EXISTS idx_labour_tx_payable '
        'ON labour_entries(transaction_at DESC, is_payable);',
    'CREATE INDEX IF NOT EXISTS idx_payments_tx '
        'ON payments(transaction_at DESC, payment_type);',
    'CREATE INDEX IF NOT EXISTS idx_wla_tx '
        'ON worker_ledger_adjustments(transaction_at DESC);',
    'CREATE INDEX IF NOT EXISTS idx_audit_action_rec '
        'ON audit_logs(action_type, recorded_at DESC);',
  ];

  /// Additive indexes introduced in schema v4 (V1.3 Multi-Process Routing &
  /// Material Handover Management).
  static const List<String> v4IndexStatements = [
    'CREATE INDEX IF NOT EXISTS idx_jp_lot_seq '
        'ON job_processes(lot_id, sequence_order) WHERE deleted_at IS NULL;',
    'CREATE INDEX IF NOT EXISTS idx_jp_design_colour '
        'ON job_processes(design_colour_id, status) WHERE deleted_at IS NULL;',
    'CREATE INDEX IF NOT EXISTS idx_jp_member_status '
        'ON job_processes(member_id, status) WHERE deleted_at IS NULL;',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_ph_transfer_ref '
        'ON process_handovers(transfer_reference);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_ph_client_request_id '
        'ON process_handovers(client_request_id) '
        'WHERE client_request_id IS NOT NULL;',
    'CREATE INDEX IF NOT EXISTS idx_ph_lot_tx '
        'ON process_handovers(lot_id, transaction_at ASC, recorded_at ASC);',
    'CREATE INDEX IF NOT EXISTS idx_ph_from_member '
        'ON process_handovers(from_member_id, transaction_at DESC);',
    'CREATE INDEX IF NOT EXISTS idx_ph_to_member '
        'ON process_handovers(to_member_id, transaction_at DESC);',
  ];

  /// Additive indexes introduced in schema v5 (V1.3 Dynamic Pricing,
  /// Additional Charges, and Immutable Rate Change History).
  static const List<String> v5IndexStatements = [
    'CREATE INDEX IF NOT EXISTS idx_pac_lot '
        'ON process_additional_charges(lot_id, transaction_at ASC);',
    'CREATE INDEX IF NOT EXISTS idx_pac_job_process '
        'ON process_additional_charges(job_process_id);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_pac_client_request_id '
        'ON process_additional_charges(client_request_id) '
        'WHERE client_request_id IS NOT NULL;',
    'CREATE INDEX IF NOT EXISTS idx_prh_process '
        'ON process_rate_history(process_id, changed_at DESC);',
    'CREATE INDEX IF NOT EXISTS idx_prh_job_process '
        'ON process_rate_history(job_process_id, changed_at DESC);',
  ];

  /// Additive indexes introduced in schema v6 (`colour_master`).
  static const List<String> v6IndexStatements = [
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_colour_master_name '
        'ON colour_master(lower(name)) WHERE deleted_at IS NULL;',
    'CREATE INDEX IF NOT EXISTS idx_colour_master_recent '
        'ON colour_master(last_used_at DESC) WHERE deleted_at IS NULL;',
  ];

  /// Additive read-performance indexes introduced in schema v7 (V1.3 DB optimization).
  /// Zero tables or columns altered; eliminates full-table scans on lot-scoped
  /// stock movement lookups, rate-lock checks, and active lot listing.
  static const List<String> v7IndexStatements = [
    'CREATE INDEX IF NOT EXISTS idx_sm_lot_tx '
        'ON stock_movements(lot_id, transaction_at ASC, recorded_at ASC);',
    'CREATE INDEX IF NOT EXISTS idx_sm_source_rate '
        'ON stock_movements(source_rate_id) '
        'WHERE source_rate_id IS NOT NULL;',
    'CREATE INDEX IF NOT EXISTS idx_lots_active_tx '
        'ON lots(transaction_at DESC) WHERE deleted_at IS NULL;',
  ];

  /// Additive indexes introduced in schema v8 (Production Returns, Quality
  /// Inspections, Rejection Registry, and Rejection Repairs).
  static const List<String> v8IndexStatements = [
    'CREATE INDEX IF NOT EXISTS idx_sm_job_process '
        'ON stock_movements(job_process_id) '
        'WHERE job_process_id IS NOT NULL;',
    'CREATE INDEX IF NOT EXISTS idx_pr_issue '
        'ON production_returns(parent_issue_id, transaction_at ASC);',
    'CREATE INDEX IF NOT EXISTS idx_pr_lot_tx '
        'ON production_returns(lot_id, transaction_at ASC);',
    'CREATE INDEX IF NOT EXISTS idx_pr_member_tx '
        'ON production_returns(member_id, transaction_at DESC);',
    'CREATE INDEX IF NOT EXISTS idx_pr_process_tx '
        'ON production_returns(process_id, transaction_at DESC);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_pr_client_req '
        'ON production_returns(client_request_id) '
        'WHERE client_request_id IS NOT NULL;',
    'CREATE INDEX IF NOT EXISTS idx_pi_return '
        'ON production_inspections(production_return_id, transaction_at ASC);',
    'CREATE INDEX IF NOT EXISTS idx_pi_issue '
        'ON production_inspections(parent_issue_id, transaction_at ASC);',
    'CREATE INDEX IF NOT EXISTS idx_pi_repair '
        'ON production_inspections(rejection_repair_id) '
        'WHERE rejection_repair_id IS NOT NULL;',
    'CREATE INDEX IF NOT EXISTS idx_pi_lot_tx '
        'ON production_inspections(lot_id, transaction_at ASC);',
    'CREATE INDEX IF NOT EXISTS idx_pi_member_tx '
        'ON production_inspections(member_id, transaction_at DESC);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_pi_client_req '
        'ON production_inspections(client_request_id) '
        'WHERE client_request_id IS NOT NULL;',
    'CREATE INDEX IF NOT EXISTS idx_rr_lot_status '
        'ON rejection_records(lot_id, status);',
    'CREATE INDEX IF NOT EXISTS idx_rr_member_status '
        'ON rejection_records(member_id, status);',
    'CREATE INDEX IF NOT EXISTS idx_rr_process_status '
        'ON rejection_records(process_id, status);',
    'CREATE INDEX IF NOT EXISTS idx_rr_issue '
        'ON rejection_records(parent_issue_id);',
    'CREATE INDEX IF NOT EXISTS idx_rep_rejection '
        'ON rejection_repairs(rejection_record_id, transaction_at ASC);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_rep_client_req '
        'ON rejection_repairs(client_request_id) '
        'WHERE client_request_id IS NOT NULL;',
  ];

  /// Additive indexes introduced in schema v10 (v1.5 Offline-First Cloud Sync).
  static const List<String> v10IndexStatements = [
    'CREATE INDEX IF NOT EXISTS idx_sync_outbox_due '
        'ON sync_outbox(status, next_retry_at, enqueued_at);',
    'CREATE INDEX IF NOT EXISTS idx_sync_outbox_table '
        'ON sync_outbox(table_name, enqueued_at);',
    'CREATE INDEX IF NOT EXISTS idx_sync_media_due '
        'ON sync_media_queue(status, next_retry_at, updated_at);',
  ];

  /// v11: conflict inspector lookup on audit reasons.
  static const List<String> v11IndexStatements = [
    'CREATE INDEX IF NOT EXISTS idx_audit_logs_reason_rec '
        'ON audit_logs(reason, recorded_at DESC);',
  ];

  /// v12: Parties, Dispatch Challans, Buyer Returns, Party Payments & Lot Direct Costs.
  static const List<String> v12IndexStatements = [
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_parties_name_active '
        'ON parties(lower(name)) WHERE deleted_at IS NULL;',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_dc_number_active '
        'ON dispatch_challans(lower(challan_number)) WHERE deleted_at IS NULL;',
    'CREATE INDEX IF NOT EXISTS idx_dc_party_tx '
        'ON dispatch_challans(party_id, transaction_at DESC);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_dc_single_reversal '
        'ON dispatch_challans(reverses_challan_id) '
        'WHERE reverses_challan_id IS NOT NULL;',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_dc_client_req '
        'ON dispatch_challans(client_request_id) '
        'WHERE client_request_id IS NOT NULL;',
    'CREATE INDEX IF NOT EXISTS idx_di_challan ON dispatch_items(challan_id);',
    'CREATE INDEX IF NOT EXISTS idx_di_colour ON dispatch_items(design_colour_id);',
    'CREATE INDEX IF NOT EXISTS idx_di_lot ON dispatch_items(lot_id);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_br_number_active '
        'ON buyer_returns(lower(return_number)) WHERE deleted_at IS NULL;',
    'CREATE INDEX IF NOT EXISTS idx_br_party_tx '
        'ON buyer_returns(party_id, transaction_at DESC);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_br_single_reversal '
        'ON buyer_returns(reverses_return_id) '
        'WHERE reverses_return_id IS NOT NULL;',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_br_client_req '
        'ON buyer_returns(client_request_id) '
        'WHERE client_request_id IS NOT NULL;',
    'CREATE INDEX IF NOT EXISTS idx_bri_return '
        'ON buyer_return_items(buyer_return_id);',
    'CREATE INDEX IF NOT EXISTS idx_bri_colour '
        'ON buyer_return_items(design_colour_id);',
    'CREATE INDEX IF NOT EXISTS idx_bri_lot ON buyer_return_items(lot_id);',
    'CREATE INDEX IF NOT EXISTS idx_pp_party_tx '
        'ON party_payments(party_id, transaction_at DESC);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_pp_single_reversal '
        'ON party_payments(reverses_payment_id) '
        'WHERE reverses_payment_id IS NOT NULL;',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_pp_client_req '
        'ON party_payments(client_request_id) '
        'WHERE client_request_id IS NOT NULL;',
    'CREATE INDEX IF NOT EXISTS idx_ldc_lot_tx '
        'ON lot_direct_costs(lot_id, transaction_at DESC);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_ldc_single_reversal '
        'ON lot_direct_costs(reverses_cost_id) '
        'WHERE reverses_cost_id IS NOT NULL;',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_ldc_client_req '
        'ON lot_direct_costs(client_request_id) '
        'WHERE client_request_id IS NOT NULL;',
  ];

  /// v13: Workshop Expenses & Cash/Bank Book entries.
  static const List<String> v13IndexStatements = [
    'CREATE INDEX IF NOT EXISTS idx_we_tx '
        'ON workshop_expenses(transaction_at DESC, category);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_we_single_reversal '
        'ON workshop_expenses(reverses_expense_id) '
        'WHERE reverses_expense_id IS NOT NULL;',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_we_client_req '
        'ON workshop_expenses(client_request_id) '
        'WHERE client_request_id IS NOT NULL;',
    'CREATE INDEX IF NOT EXISTS idx_cb_tx '
        'ON cashbook_entries(transaction_at DESC, entry_type);',
    'CREATE INDEX IF NOT EXISTS idx_cb_expense '
        'ON cashbook_entries(linked_expense_id);',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_cb_single_reversal '
        'ON cashbook_entries(reverses_entry_id) '
        'WHERE reverses_entry_id IS NOT NULL;',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_cb_client_req '
        'ON cashbook_entries(client_request_id) '
        'WHERE client_request_id IS NOT NULL;',
  ];

  /// v15: Local licensing & payment transaction indexes.
  static const List<String> v15IndexStatements = [
    'CREATE INDEX IF NOT EXISTS idx_ptx_created '
        'ON payment_transactions(created_at DESC);',
    'CREATE INDEX IF NOT EXISTS idx_ptx_status '
        'ON payment_transactions(status, created_at DESC);',
  ];

  static const List<String> allIndexStatements = [
    ...v1IndexStatements,
    ...v2IndexStatements,
    ...v3IndexStatements,
    ...v4IndexStatements,
    ...v5IndexStatements,
    ...v6IndexStatements,
    ...v7IndexStatements,
    ...v8IndexStatements,
    ...v10IndexStatements,
    ...v11IndexStatements,
    ...v12IndexStatements,
    ...v13IndexStatements,
    ...v15IndexStatements,
  ];
}
