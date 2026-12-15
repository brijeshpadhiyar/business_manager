-- ============================================================================
-- Wipe workshop data for ONE specific business (safe for shared single DB)
-- ============================================================================
-- Use this script when you want to reset your manual test account's data in
-- the single Production Supabase project WITHOUT affecting any other users.
--
-- KEPT:
--   - All other businesses and users in this Supabase project
--   - Your test user's auth.users, businesses, business_members,
--     user_profiles, user_devices, and sync_notifications rows
--
-- HOW TO RUN
--   1. Find your test account's business_id in Supabase SQL Editor:
--        SELECT b.id AS business_id, u.email, u.phone
--        FROM public.businesses b
--        JOIN auth.users u ON u.id = b.owner_id
--        ORDER BY b.created_at DESC;
--   2. Replace 'REPLACE_WITH_TEST_BUSINESS_ID' below with that business_id.
--   3. Uninstall or clear app data on your test device (so old local SQLite
--      rows don't re-upload).
--   4. Run this script in Supabase Dashboard -> SQL Editor.
--   5. Optional: remove your test business's folder under Storage ->
--      bucket "stitchflow-media" -> <business_id>/.
-- ============================================================================

DO $$
DECLARE
  v_business_id TEXT := 'REPLACE_WITH_TEST_BUSINESS_ID';
  v_exists BOOLEAN;
BEGIN
  IF v_business_id = 'REPLACE_WITH_TEST_BUSINESS_ID' OR btrim(v_business_id) = '' THEN
    RAISE EXCEPTION 'Set v_business_id to your test business_id before running.';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.businesses WHERE id = v_business_id
  ) INTO v_exists;

  IF NOT v_exists THEN
    RAISE EXCEPTION 'Business "%" not found in public.businesses.', v_business_id;
  END IF;

  -- 1. Leaf production & ledger tables
  DELETE FROM public.rejection_repairs WHERE business_id = v_business_id;
  DELETE FROM public.rejection_records WHERE business_id = v_business_id;
  DELETE FROM public.production_inspections WHERE business_id = v_business_id;
  DELETE FROM public.production_returns WHERE business_id = v_business_id;
  DELETE FROM public.process_additional_charges WHERE business_id = v_business_id;
  DELETE FROM public.process_handovers WHERE business_id = v_business_id;
  DELETE FROM public.process_rate_history WHERE business_id = v_business_id;
  DELETE FROM public.labour_entries WHERE business_id = v_business_id;
  DELETE FROM public.worker_ledger_adjustments WHERE business_id = v_business_id;
  DELETE FROM public.payments WHERE business_id = v_business_id;
  DELETE FROM public.audit_logs WHERE business_id = v_business_id;
  DELETE FROM public.business_invites WHERE business_id = v_business_id;

  -- 2. Cashbook & workshop expenses (delete reversal rows before originals)
  DELETE FROM public.cashbook_entries
   WHERE business_id = v_business_id AND reverses_entry_id IS NOT NULL;
  DELETE FROM public.cashbook_entries WHERE business_id = v_business_id;

  DELETE FROM public.workshop_expenses
   WHERE business_id = v_business_id AND reverses_expense_id IS NOT NULL;
  DELETE FROM public.workshop_expenses WHERE business_id = v_business_id;

  -- 3. Parties, dispatch, buyer returns, party payments, direct lot costs
  DELETE FROM public.buyer_return_items WHERE business_id = v_business_id;
  DELETE FROM public.buyer_returns
   WHERE business_id = v_business_id AND reverses_return_id IS NOT NULL;
  DELETE FROM public.buyer_returns WHERE business_id = v_business_id;

  DELETE FROM public.party_payments
   WHERE business_id = v_business_id AND reverses_payment_id IS NOT NULL;
  DELETE FROM public.party_payments WHERE business_id = v_business_id;

  DELETE FROM public.dispatch_items WHERE business_id = v_business_id;
  DELETE FROM public.dispatch_challans
   WHERE business_id = v_business_id AND reverses_challan_id IS NOT NULL;
  DELETE FROM public.dispatch_challans WHERE business_id = v_business_id;

  DELETE FROM public.parties WHERE business_id = v_business_id;

  DELETE FROM public.lot_direct_costs
   WHERE business_id = v_business_id AND reverses_cost_id IS NOT NULL;
  DELETE FROM public.lot_direct_costs WHERE business_id = v_business_id;

  -- 4. Job processes (may chain via source_job_process_id) & stock movements
  LOOP
    DELETE FROM public.job_processes jp
     WHERE jp.business_id = v_business_id
       AND NOT EXISTS (
         SELECT 1 FROM public.job_processes child
          WHERE child.business_id = v_business_id
            AND child.source_job_process_id = jp.id
       );
    EXIT WHEN NOT FOUND;
  END LOOP;

  DELETE FROM public.stock_movements
   WHERE business_id = v_business_id
     AND (parent_issue_id IS NOT NULL OR reverses_movement_id IS NOT NULL);
  DELETE FROM public.stock_movements WHERE business_id = v_business_id;

  -- 5. Lots, designs, colours, workers, processes, profile, attachments
  DELETE FROM public.design_colours WHERE business_id = v_business_id;
  DELETE FROM public.lot_designs WHERE business_id = v_business_id;
  DELETE FROM public.lots WHERE business_id = v_business_id;

  DELETE FROM public.member_process_rates WHERE business_id = v_business_id;
  DELETE FROM public.member_processes WHERE business_id = v_business_id;
  DELETE FROM public.members WHERE business_id = v_business_id;
  DELETE FROM public.processes WHERE business_id = v_business_id;
  DELETE FROM public.colour_master WHERE business_id = v_business_id;

  DELETE FROM public.business_profile WHERE business_id = v_business_id;
  DELETE FROM public.attachments WHERE business_id = v_business_id;

  UPDATE public.sync_notifications
     SET last_change_at = now()
   WHERE business_id = v_business_id;

  RAISE NOTICE 'Wiped workshop data for business_id=%', v_business_id;
END $$;
