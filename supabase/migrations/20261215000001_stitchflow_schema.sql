-- ============================================================================
-- StitchFlow — Complete Unified Supabase Schema (Single-Run Script)
-- ============================================================================
-- Consolidates all schema migrations (v1.5 -> v2.3) into ONE idempotent script
-- for setting up a brand-new single Supabase project from scratch.
--
-- Includes:
--   1. Core Accounts, Workspaces, Devices, Team RBAC & Invites
--   2. 23 Core Domain Tables (Production, Stock, Labour, Payments, QC, Audit)
--   3. Parties, Dispatch Challans, Buyer Returns, Party Payments & Direct Costs
--   4. Workshop Expenses & Unified Cash/Bank Book
--   5. Commercial Licensing, Trial Extensions & Subscriptions
--   6. Sync Cursors, Partial Unique Idempotency Indexes & Triggers
--   7. Role-Aware Row-Level Security (RBAC), Realtime & Private Media Storage
--
-- HOW TO RUN ON A NEW SUPABASE PROJECT:
--   Paste this entire file into Supabase Dashboard -> SQL Editor -> Run
--   (or run `supabase db push` via Supabase CLI).
-- ============================================================================

-- ============================================================================
-- 1. Helper Trigger Functions
-- ============================================================================

CREATE OR REPLACE FUNCTION public.stitchflow_set_server_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  NEW.server_updated_at = now();
  RETURN NEW;
END;
$$;

-- ============================================================================
-- 2. Core Account, Workspace, Team & Realtime Wake-Up Tables
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.businesses (
  id TEXT NOT NULL PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name_en TEXT NOT NULL DEFAULT 'Business Manager',
  name_gu TEXT NOT NULL DEFAULT 'બિઝનેસ મેનેજર',
  created_at BIGINT NOT NULL DEFAULT (extract(epoch FROM now()) * 1000)::BIGINT,
  updated_at BIGINT NOT NULL DEFAULT (extract(epoch FROM now()) * 1000)::BIGINT,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_businesses_owner ON public.businesses(owner_id);

DROP TRIGGER IF EXISTS trg_businesses_server_updated_at ON public.businesses;
CREATE TRIGGER trg_businesses_server_updated_at
  BEFORE INSERT OR UPDATE ON public.businesses
  FOR EACH ROW EXECUTE FUNCTION public.stitchflow_set_server_updated_at();

CREATE TABLE IF NOT EXISTS public.user_profiles (
  user_id UUID NOT NULL PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name TEXT NULL,
  email TEXT NULL,
  phone TEXT NULL,
  default_business_id TEXT NULL REFERENCES public.businesses(id) ON DELETE SET NULL,
  created_at BIGINT NOT NULL DEFAULT (extract(epoch FROM now()) * 1000)::BIGINT,
  updated_at BIGINT NOT NULL DEFAULT (extract(epoch FROM now()) * 1000)::BIGINT,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

DROP TRIGGER IF EXISTS trg_user_profiles_server_updated_at ON public.user_profiles;
CREATE TRIGGER trg_user_profiles_server_updated_at
  BEFORE INSERT OR UPDATE ON public.user_profiles
  FOR EACH ROW EXECUTE FUNCTION public.stitchflow_set_server_updated_at();

CREATE TABLE IF NOT EXISTS public.user_devices (
  id TEXT NOT NULL PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  device_name TEXT NOT NULL,
  platform TEXT NOT NULL,
  app_version TEXT NOT NULL,
  last_synced_at BIGINT NULL,
  created_at BIGINT NOT NULL DEFAULT (extract(epoch FROM now()) * 1000)::BIGINT,
  updated_at BIGINT NOT NULL DEFAULT (extract(epoch FROM now()) * 1000)::BIGINT,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_user_devices_user ON public.user_devices(user_id);

DROP TRIGGER IF EXISTS trg_user_devices_server_updated_at ON public.user_devices;
CREATE TRIGGER trg_user_devices_server_updated_at
  BEFORE INSERT OR UPDATE ON public.user_devices
  FOR EACH ROW EXECUTE FUNCTION public.stitchflow_set_server_updated_at();

CREATE TABLE IF NOT EXISTS public.sync_notifications (
  business_id TEXT NOT NULL PRIMARY KEY REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  last_device_id TEXT NULL,
  last_table TEXT NULL,
  last_change_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_sync_notifications_owner ON public.sync_notifications(owner_id);

CREATE TABLE IF NOT EXISTS public.business_members (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role TEXT NOT NULL CHECK(role IN ('OWNER', 'MANAGER', 'QC_INSPECTOR', 'ACCOUNTANT')),
  status TEXT NOT NULL DEFAULT 'ACTIVE' CHECK(status IN ('ACTIVE', 'REVOKED')),
  display_name TEXT NULL,
  email TEXT NULL,
  phone TEXT NULL,
  invited_by UUID NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  joined_at BIGINT NOT NULL DEFAULT (extract(epoch FROM now()) * 1000)::BIGINT,
  updated_at BIGINT NOT NULL DEFAULT (extract(epoch FROM now()) * 1000)::BIGINT,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_business_members_user
  ON public.business_members(user_id, status);

DROP TRIGGER IF EXISTS trg_business_members_server_updated_at ON public.business_members;
CREATE TRIGGER trg_business_members_server_updated_at
  BEFORE INSERT OR UPDATE ON public.business_members
  FOR EACH ROW EXECUTE FUNCTION public.stitchflow_set_server_updated_at();

CREATE TABLE IF NOT EXISTS public.business_invites (
  id TEXT NOT NULL PRIMARY KEY,
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  code TEXT NOT NULL UNIQUE,
  role TEXT NOT NULL CHECK(role IN ('MANAGER', 'QC_INSPECTOR', 'ACCOUNTANT')),
  target_phone TEXT NULL,
  target_email TEXT NULL,
  expires_at BIGINT NOT NULL,
  created_by UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  redeemed_by UUID NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  redeemed_at BIGINT NULL,
  status TEXT NOT NULL DEFAULT 'PENDING' CHECK(status IN ('PENDING', 'REDEEMED', 'REVOKED', 'EXPIRED')),
  created_at BIGINT NOT NULL DEFAULT (extract(epoch FROM now()) * 1000)::BIGINT,
  updated_at BIGINT NOT NULL DEFAULT (extract(epoch FROM now()) * 1000)::BIGINT,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_business_invites_biz
  ON public.business_invites(business_id, status);

DROP TRIGGER IF EXISTS trg_business_invites_server_updated_at ON public.business_invites;
CREATE TRIGGER trg_business_invites_server_updated_at
  BEFORE INSERT OR UPDATE ON public.business_invites
  FOR EACH ROW EXECUTE FUNCTION public.stitchflow_set_server_updated_at();

-- Auto-provision default business, user profile, OWNER membership & sync wake-up row on signup
CREATE OR REPLACE FUNCTION public.stitchflow_handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_business_id TEXT;
  v_now_ms BIGINT;
BEGIN
  v_business_id := 'biz_' || replace(NEW.id::TEXT, '-', '');
  v_now_ms := (extract(epoch FROM now()) * 1000)::BIGINT;

  INSERT INTO public.businesses (id, owner_id, created_at, updated_at)
  VALUES (v_business_id, NEW.id, v_now_ms, v_now_ms)
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO public.user_profiles (
    user_id, display_name, email, phone, default_business_id, created_at, updated_at
  )
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'name'),
    NEW.email,
    NEW.phone,
    v_business_id,
    v_now_ms,
    v_now_ms
  )
  ON CONFLICT (user_id) DO UPDATE
    SET email = COALESCE(EXCLUDED.email, public.user_profiles.email),
        phone = COALESCE(EXCLUDED.phone, public.user_profiles.phone),
        updated_at = v_now_ms;

  INSERT INTO public.business_members (
    business_id, user_id, role, status, display_name, email, phone, joined_at, updated_at
  )
  VALUES (
    v_business_id,
    NEW.id,
    'OWNER',
    'ACTIVE',
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'name'),
    NEW.email,
    NEW.phone,
    v_now_ms,
    v_now_ms
  )
  ON CONFLICT (business_id, user_id) DO NOTHING;

  INSERT INTO public.sync_notifications (business_id, owner_id, last_change_at)
  VALUES (v_business_id, NEW.id, now())
  ON CONFLICT (business_id) DO NOTHING;

  RETURN NEW;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.stitchflow_handle_new_user() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.stitchflow_handle_new_user();

-- Role lookup & atomic invite redemption RPCs
CREATE OR REPLACE FUNCTION public.stitchflow_user_role(p_business_id TEXT)
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT role
  FROM public.business_members
  WHERE business_id = p_business_id
    AND user_id = auth.uid()
    AND status = 'ACTIVE'
  LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.stitchflow_redeem_invite(p_code TEXT)
RETURNS TABLE(business_id TEXT, role TEXT, business_name_en TEXT, business_name_gu TEXT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_invite public.business_invites%ROWTYPE;
  v_user_email TEXT;
  v_user_phone TEXT;
  v_user_name TEXT;
  v_now_ms BIGINT;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;

  v_now_ms := (extract(epoch FROM now()) * 1000)::BIGINT;

  SELECT * INTO v_invite
  FROM public.business_invites
  WHERE upper(trim(code)) = upper(trim(p_code))
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'invite_not_found';
  END IF;

  IF v_invite.status <> 'PENDING' THEN
    RAISE EXCEPTION 'invite_already_used';
  END IF;

  IF v_invite.expires_at < v_now_ms THEN
    UPDATE public.business_invites
      SET status = 'EXPIRED', updated_at = v_now_ms
      WHERE id = v_invite.id;
    RAISE EXCEPTION 'invite_expired';
  END IF;

  SELECT email, phone, display_name
    INTO v_user_email, v_user_phone, v_user_name
  FROM public.user_profiles
  WHERE user_id = auth.uid();

  IF v_invite.target_email IS NOT NULL AND trim(v_invite.target_email) <> '' THEN
    IF lower(COALESCE(v_user_email, '')) <> lower(trim(v_invite.target_email)) THEN
      RAISE EXCEPTION 'invite_email_mismatch';
    END IF;
  END IF;

  IF v_invite.target_phone IS NOT NULL AND trim(v_invite.target_phone) <> '' THEN
    IF regexp_replace(COALESCE(v_user_phone, ''), '[^0-9]', '', 'g')
       <> regexp_replace(v_invite.target_phone, '[^0-9]', '', 'g') THEN
      RAISE EXCEPTION 'invite_phone_mismatch';
    END IF;
  END IF;

  INSERT INTO public.business_members (
    business_id, user_id, role, status, display_name, email, phone, invited_by, joined_at, updated_at
  )
  VALUES (
    v_invite.business_id,
    auth.uid(),
    v_invite.role,
    'ACTIVE',
    v_user_name,
    v_user_email,
    v_user_phone,
    v_invite.created_by,
    v_now_ms,
    v_now_ms
  )
  ON CONFLICT (business_id, user_id) DO UPDATE
    SET role = EXCLUDED.role,
        status = 'ACTIVE',
        updated_at = v_now_ms;

  UPDATE public.business_invites
    SET status = 'REDEEMED',
        redeemed_by = auth.uid(),
        redeemed_at = v_now_ms,
        updated_at = v_now_ms
    WHERE id = v_invite.id;

  UPDATE public.user_profiles
    SET default_business_id = v_invite.business_id,
        updated_at = v_now_ms
    WHERE user_id = auth.uid();

  RETURN QUERY
  SELECT b.id, v_invite.role, b.name_en, b.name_gu
  FROM public.businesses b
  WHERE b.id = v_invite.business_id;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.stitchflow_user_role(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.stitchflow_user_role(TEXT) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.stitchflow_redeem_invite(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.stitchflow_redeem_invite(TEXT) TO authenticated;

-- ============================================================================
-- 3. Core 23 Domain Tables
-- ============================================================================

-- 1. attachments
CREATE TABLE IF NOT EXISTS public.attachments (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  entity_type TEXT NOT NULL CHECK(entity_type IN ('LOT', 'STOCK_MOVEMENT', 'PAYMENT', 'BUSINESS_PROFILE', 'WORKSHOP_EXPENSE')),
  entity_id TEXT NOT NULL,
  relative_path TEXT NOT NULL,
  mime_type TEXT NOT NULL,
  file_size_bytes BIGINT NOT NULL,
  sha256 TEXT NOT NULL,
  caption TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id)
);

-- 2. business_profile
CREATE TABLE IF NOT EXISTS public.business_profile (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  name_en TEXT NOT NULL DEFAULT 'Business Manager',
  name_gu TEXT NOT NULL DEFAULT 'બિઝનેસ મેનેજર',
  owner_name TEXT NULL,
  phone TEXT NULL,
  address TEXT NULL,
  logo_attachment_id TEXT NULL,
  default_billing_mode TEXT NOT NULL DEFAULT 'RECEIVED_QTY'
    CHECK(default_billing_mode IN ('RECEIVED_QTY', 'GIVEN_QTY')),
  is_configured INTEGER NOT NULL DEFAULT 0,
  business_type TEXT NULL
    CHECK(business_type IS NULL OR business_type IN ('MANUFACTURER', 'JOB_WORKER', 'BOTH')),
  gstin TEXT NULL,
  pan TEXT NULL,
  udyam_no TEXT NULL,
  email TEXT NULL,
  whatsapp TEXT NULL,
  city TEXT NULL,
  state_code TEXT NULL,
  pin_code TEXT NULL,
  latitude DOUBLE PRECISION NULL,
  longitude DOUBLE PRECISION NULL,
  bank_account_name TEXT NULL,
  bank_account_no TEXT NULL,
  bank_ifsc TEXT NULL,
  bank_name TEXT NULL,
  upi_id TEXT NULL,
  challan_prefix TEXT NULL,
  slip_footer TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, logo_attachment_id)
    REFERENCES public.attachments(business_id, id) ON DELETE RESTRICT
);

CREATE OR REPLACE FUNCTION public.stitchflow_sync_business_name()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE public.businesses
     SET name_en = NEW.name_en,
         name_gu = NEW.name_en,
         updated_at = (extract(epoch FROM now()) * 1000)::BIGINT
   WHERE id = NEW.business_id
     AND (name_en IS DISTINCT FROM NEW.name_en OR name_gu IS DISTINCT FROM NEW.name_en);
  RETURN NEW;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.stitchflow_sync_business_name() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_business_profile_sync_name ON public.business_profile;
CREATE TRIGGER trg_business_profile_sync_name
  AFTER INSERT OR UPDATE OF name_en ON public.business_profile
  FOR EACH ROW EXECUTE FUNCTION public.stitchflow_sync_business_name();

-- 3. colour_master
CREATE TABLE IF NOT EXISTS public.colour_master (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  name TEXT NOT NULL CHECK(length(trim(name)) > 0),
  hex_code TEXT NOT NULL CHECK(length(trim(hex_code)) = 7),
  is_custom INTEGER NOT NULL DEFAULT 0 CHECK(is_custom IN (0, 1)),
  last_used_at BIGINT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id)
);

-- 4. processes
CREATE TABLE IF NOT EXISTS public.processes (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  name TEXT NOT NULL,
  description TEXT NULL,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
  billing_mode_override TEXT NULL
    CHECK(billing_mode_override IS NULL OR billing_mode_override IN ('RECEIVED_QTY', 'GIVEN_QTY')),
  include_damaged_in_labour INTEGER NOT NULL DEFAULT 0 CHECK(include_damaged_in_labour IN (0, 1)),
  default_rate_paise BIGINT NOT NULL DEFAULT 0,
  default_pricing_unit TEXT NOT NULL DEFAULT 'PER_PIECE',
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id)
);

-- 5. members
CREATE TABLE IF NOT EXISTS public.members (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  name TEXT NOT NULL,
  phone TEXT NULL,
  address TEXT NULL,
  notes TEXT NULL,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id)
);

-- 6. member_processes
CREATE TABLE IF NOT EXISTS public.member_processes (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  member_id TEXT NOT NULL,
  process_id TEXT NOT NULL,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, process_id) REFERENCES public.processes(business_id, id) ON DELETE RESTRICT
);

-- 7. member_process_rates
CREATE TABLE IF NOT EXISTS public.member_process_rates (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  member_id TEXT NOT NULL,
  process_id TEXT NOT NULL,
  rate_paise BIGINT NOT NULL CHECK(rate_paise >= 0),
  effective_from TEXT NOT NULL,
  effective_to TEXT NULL,
  notes TEXT NULL,
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  CHECK(effective_to IS NULL OR effective_to >= effective_from),
  FOREIGN KEY (business_id, member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, process_id) REFERENCES public.processes(business_id, id) ON DELETE RESTRICT
);

-- 8. lots
CREATE TABLE IF NOT EXISTS public.lots (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  lot_number TEXT NOT NULL,
  title TEXT NULL,
  notes TEXT NULL,
  status TEXT NOT NULL DEFAULT 'ACTIVE' CHECK(status IN ('ACTIVE', 'COMPLETED', 'ARCHIVED')),
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id)
);

-- 9. lot_designs
CREATE TABLE IF NOT EXISTS public.lot_designs (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  lot_id TEXT NOT NULL,
  design_name TEXT NOT NULL,
  notes TEXT NULL,
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, lot_id) REFERENCES public.lots(business_id, id) ON DELETE RESTRICT
);

-- 10. design_colours
CREATE TABLE IF NOT EXISTS public.design_colours (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  lot_design_id TEXT NOT NULL,
  colour_name TEXT NOT NULL,
  colour_hex TEXT NULL,
  initial_quantity INTEGER NOT NULL CHECK(initial_quantity > 0),
  unit_price_paise BIGINT NOT NULL DEFAULT 0 CHECK(unit_price_paise >= 0),
  notes TEXT NULL,
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, lot_design_id) REFERENCES public.lot_designs(business_id, id) ON DELETE RESTRICT
);

-- 11. stock_movements (append-only)
CREATE TABLE IF NOT EXISTS public.stock_movements (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  lot_id TEXT NOT NULL,
  lot_design_id TEXT NOT NULL,
  design_colour_id TEXT NOT NULL,
  process_id TEXT NULL,
  member_id TEXT NULL,
  parent_issue_id TEXT NULL,
  job_process_id TEXT NULL,
  reverses_movement_id TEXT NULL,
  client_request_id TEXT NULL,
  movement_type TEXT NOT NULL CHECK(movement_type IN (
    'ISSUE', 'RETURN_GOOD', 'RETURN_DAMAGED', 'SETTLEMENT_LOST',
    'SETTLEMENT_SHORTAGE', 'ADJUSTMENT_DAMAGED_TO_GOOD', 'REVERSAL'
  )),
  quantity INTEGER NOT NULL CHECK(quantity > 0),
  source_rate_id TEXT NULL,
  applied_rate_paise BIGINT NOT NULL DEFAULT 0 CHECK(applied_rate_paise >= 0),
  is_rate_overridden INTEGER NOT NULL DEFAULT 0 CHECK(is_rate_overridden IN (0, 1)),
  override_reason TEXT NULL,
  locked_billing_mode TEXT NULL
    CHECK(locked_billing_mode IS NULL OR locked_billing_mode IN ('RECEIVED_QTY', 'GIVEN_QTY')),
  locked_include_damaged INTEGER NOT NULL DEFAULT 0 CHECK(locked_include_damaged IN (0, 1)),
  reason TEXT NULL,
  notes TEXT NULL,
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, lot_id) REFERENCES public.lots(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_design_id) REFERENCES public.lot_designs(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, design_colour_id) REFERENCES public.design_colours(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, process_id) REFERENCES public.processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, parent_issue_id) REFERENCES public.stock_movements(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, reverses_movement_id) REFERENCES public.stock_movements(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, source_rate_id) REFERENCES public.member_process_rates(business_id, id) ON DELETE RESTRICT
);

-- 12. job_processes
CREATE TABLE IF NOT EXISTS public.job_processes (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  lot_id TEXT NOT NULL,
  lot_design_id TEXT NOT NULL,
  design_colour_id TEXT NOT NULL,
  process_id TEXT NOT NULL,
  member_id TEXT NULL,
  sequence_order INTEGER NOT NULL DEFAULT 1,
  planned_quantity INTEGER NOT NULL CHECK(planned_quantity > 0),
  dispatched_quantity INTEGER NOT NULL DEFAULT 0 CHECK(dispatched_quantity >= 0),
  received_quantity INTEGER NOT NULL DEFAULT 0 CHECK(received_quantity >= 0),
  returned_to_factory_quantity INTEGER NOT NULL DEFAULT 0 CHECK(returned_to_factory_quantity >= 0),
  transferred_out_quantity INTEGER NOT NULL DEFAULT 0 CHECK(transferred_out_quantity >= 0),
  damaged_quantity INTEGER NOT NULL DEFAULT 0 CHECK(damaged_quantity >= 0),
  status TEXT NOT NULL DEFAULT 'DRAFT' CHECK(status IN (
    'DRAFT', 'PENDING', 'DISPATCHED', 'IN_PROGRESS', 'PARTIALLY_COMPLETED',
    'COMPLETED', 'PARTIALLY_RETURNED', 'RETURNED', 'TRANSFERRED', 'CANCELLED'
  )),
  source_job_process_id TEXT NULL,
  linked_issue_movement_id TEXT NULL,
  default_rate_paise BIGINT NOT NULL DEFAULT 0 CHECK(default_rate_paise >= 0),
  agreed_rate_paise BIGINT NOT NULL DEFAULT 0 CHECK(agreed_rate_paise >= 0),
  pricing_unit TEXT NOT NULL DEFAULT 'PER_PIECE',
  rate_override_reason TEXT NULL,
  payable_amount_paise BIGINT NOT NULL DEFAULT 0 CHECK(payable_amount_paise >= 0),
  paid_amount_paise BIGINT NOT NULL DEFAULT 0 CHECK(paid_amount_paise >= 0),
  payment_status TEXT NOT NULL DEFAULT 'PENDING'
    CHECK(payment_status IN ('PENDING', 'PARTIALLY_PAID', 'PAID')),
  notes TEXT NULL,
  transaction_at BIGINT NOT NULL,
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, lot_id) REFERENCES public.lots(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_design_id) REFERENCES public.lot_designs(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, design_colour_id) REFERENCES public.design_colours(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, process_id) REFERENCES public.processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, source_job_process_id) REFERENCES public.job_processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, linked_issue_movement_id) REFERENCES public.stock_movements(business_id, id) ON DELETE RESTRICT
);

-- 13. process_handovers (append-only)
CREATE TABLE IF NOT EXISTS public.process_handovers (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  transfer_reference TEXT NOT NULL,
  client_request_id TEXT NULL,
  lot_id TEXT NOT NULL,
  lot_design_id TEXT NOT NULL,
  design_colour_id TEXT NOT NULL,
  handover_type TEXT NOT NULL CHECK(handover_type IN (
    'FACTORY_DISPATCH', 'DIRECT_TRANSFER', 'FACTORY_RETURN', 'REASSIGNMENT', 'CANCELLATION'
  )),
  from_job_process_id TEXT NULL,
  to_job_process_id TEXT NULL,
  from_member_id TEXT NULL,
  to_member_id TEXT NULL,
  process_id TEXT NOT NULL,
  quantity_dispatched INTEGER NOT NULL CHECK(quantity_dispatched >= 0),
  quantity_received INTEGER NOT NULL DEFAULT 0 CHECK(quantity_received >= 0),
  status TEXT NOT NULL DEFAULT 'PENDING_RECEIPT'
    CHECK(status IN ('PENDING_RECEIPT', 'PARTIALLY_RECEIVED', 'RECEIVED', 'CANCELLED')),
  linked_stock_movement_id TEXT NULL,
  notes TEXT NULL,
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  CHECK(quantity_received <= quantity_dispatched),
  FOREIGN KEY (business_id, lot_id) REFERENCES public.lots(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_design_id) REFERENCES public.lot_designs(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, design_colour_id) REFERENCES public.design_colours(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, from_job_process_id) REFERENCES public.job_processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, to_job_process_id) REFERENCES public.job_processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, from_member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, to_member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, process_id) REFERENCES public.processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, linked_stock_movement_id) REFERENCES public.stock_movements(business_id, id) ON DELETE RESTRICT
);

-- 14. process_additional_charges
CREATE TABLE IF NOT EXISTS public.process_additional_charges (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  job_process_id TEXT NOT NULL,
  lot_id TEXT NOT NULL,
  design_colour_id TEXT NOT NULL,
  member_id TEXT NOT NULL,
  charge_type TEXT NOT NULL CHECK(charge_type IN ('EXTRA_CHARGE', 'DEDUCTION')),
  description TEXT NOT NULL CHECK(length(trim(description)) > 0),
  amount_paise BIGINT NOT NULL CHECK(amount_paise > 0),
  client_request_id TEXT NULL,
  created_by TEXT NULL,
  transaction_at BIGINT NOT NULL,
  created_at BIGINT NOT NULL,
  ledger_adjustment_id TEXT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, job_process_id) REFERENCES public.job_processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_id) REFERENCES public.lots(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, design_colour_id) REFERENCES public.design_colours(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT
);

-- 15. process_rate_history (append-only)
CREATE TABLE IF NOT EXISTS public.process_rate_history (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  scope TEXT NOT NULL CHECK(scope IN ('PROCESS_DEFAULT', 'JOB_ASSIGNMENT')),
  process_id TEXT NOT NULL,
  job_process_id TEXT NULL,
  member_id TEXT NULL,
  design_colour_id TEXT NULL,
  previous_rate_paise BIGINT NOT NULL CHECK(previous_rate_paise >= 0),
  new_rate_paise BIGINT NOT NULL CHECK(new_rate_paise >= 0),
  pricing_unit TEXT NOT NULL,
  reason TEXT NOT NULL CHECK(length(trim(reason)) > 0),
  changed_by TEXT NULL,
  changed_at BIGINT NOT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, process_id) REFERENCES public.processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, job_process_id) REFERENCES public.job_processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, design_colour_id) REFERENCES public.design_colours(business_id, id) ON DELETE RESTRICT
);

-- 16. labour_entries (append-only)
CREATE TABLE IF NOT EXISTS public.labour_entries (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  stock_movement_id TEXT NOT NULL,
  reverses_labour_entry_id TEXT NULL,
  member_id TEXT NOT NULL,
  process_id TEXT NOT NULL,
  lot_id TEXT NOT NULL,
  basis_type TEXT NOT NULL CHECK(basis_type IN ('ISSUED', 'RECEIVED_GOOD', 'RECEIVED_DAMAGED', 'REVERSAL')),
  quantity INTEGER NOT NULL,
  rate_paise BIGINT NOT NULL CHECK(rate_paise >= 0),
  amount_paise BIGINT NOT NULL,
  is_payable INTEGER NOT NULL CHECK(is_payable IN (0, 1)),
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, stock_movement_id) REFERENCES public.stock_movements(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, reverses_labour_entry_id) REFERENCES public.labour_entries(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, process_id) REFERENCES public.processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_id) REFERENCES public.lots(business_id, id) ON DELETE RESTRICT
);

-- 17. payments (append-only)
CREATE TABLE IF NOT EXISTS public.payments (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  member_id TEXT NOT NULL,
  payment_type TEXT NOT NULL CHECK(payment_type IN ('REGULAR', 'ADVANCE', 'ADVANCE_REFUND', 'REVERSAL')),
  reverses_payment_id TEXT NULL,
  client_request_id TEXT NULL,
  amount_paise BIGINT NOT NULL CHECK(amount_paise > 0),
  payment_mode TEXT NOT NULL CHECK(payment_mode IN ('CASH', 'UPI', 'BANK_TRANSFER', 'CHEQUE', 'OTHER')),
  reference_no TEXT NULL,
  reason TEXT NULL,
  notes TEXT NULL,
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, reverses_payment_id) REFERENCES public.payments(business_id, id) ON DELETE RESTRICT
);

-- 18. worker_ledger_adjustments (append-only)
CREATE TABLE IF NOT EXISTS public.worker_ledger_adjustments (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  member_id TEXT NOT NULL,
  adjustment_type TEXT NOT NULL CHECK(adjustment_type IN ('CREDIT', 'DEBIT', 'REVERSAL')),
  reverses_adjustment_id TEXT NULL,
  client_request_id TEXT NULL,
  amount_paise BIGINT NOT NULL CHECK(amount_paise > 0),
  reason TEXT NOT NULL CHECK(length(trim(reason)) > 0),
  source_charge_id TEXT NULL,
  job_process_id TEXT NULL,
  notes TEXT NULL,
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, reverses_adjustment_id) REFERENCES public.worker_ledger_adjustments(business_id, id) ON DELETE RESTRICT
);

-- 19. production_returns (append-only)
CREATE TABLE IF NOT EXISTS public.production_returns (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  client_request_id TEXT NULL,
  parent_issue_id TEXT NOT NULL,
  job_process_id TEXT NULL,
  lot_id TEXT NOT NULL,
  lot_design_id TEXT NOT NULL,
  design_colour_id TEXT NOT NULL,
  process_id TEXT NOT NULL,
  member_id TEXT NOT NULL,
  returned_quantity INTEGER NOT NULL CHECK(returned_quantity > 0),
  return_mode TEXT NOT NULL DEFAULT 'PENDING_INSPECTION'
    CHECK(return_mode IN ('PENDING_INSPECTION', 'IMMEDIATE_INSPECTION')),
  notes TEXT NULL,
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, parent_issue_id) REFERENCES public.stock_movements(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, job_process_id) REFERENCES public.job_processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_id) REFERENCES public.lots(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_design_id) REFERENCES public.lot_designs(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, design_colour_id) REFERENCES public.design_colours(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, process_id) REFERENCES public.processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT
);

-- 20. production_inspections (append-only)
CREATE TABLE IF NOT EXISTS public.production_inspections (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  client_request_id TEXT NULL,
  inspection_type TEXT NOT NULL DEFAULT 'INITIAL' CHECK(inspection_type IN ('INITIAL', 'REINSPECTION')),
  production_return_id TEXT NULL,
  rejection_record_id TEXT NULL,
  rejection_repair_id TEXT NULL,
  parent_issue_id TEXT NOT NULL,
  job_process_id TEXT NULL,
  lot_id TEXT NOT NULL,
  lot_design_id TEXT NOT NULL,
  design_colour_id TEXT NOT NULL,
  process_id TEXT NOT NULL,
  member_id TEXT NOT NULL,
  accepted_quantity INTEGER NOT NULL DEFAULT 0 CHECK(accepted_quantity >= 0),
  rejected_quantity INTEGER NOT NULL DEFAULT 0 CHECK(rejected_quantity >= 0),
  locked_rate_paise BIGINT NOT NULL DEFAULT 0 CHECK(locked_rate_paise >= 0),
  earned_amount_paise BIGINT NOT NULL DEFAULT 0 CHECK(earned_amount_paise >= 0),
  credit_worker_earnings INTEGER NOT NULL DEFAULT 1 CHECK(credit_worker_earnings IN (0, 1)),
  linked_good_movement_id TEXT NULL,
  linked_damaged_movement_id TEXT NULL,
  linked_labour_entry_id TEXT NULL,
  rejection_reason TEXT NULL,
  notes TEXT NULL,
  inspected_by TEXT NULL,
  approved_by TEXT NULL,
  authorized_via_pin INTEGER NOT NULL DEFAULT 0 CHECK(authorized_via_pin IN (0, 1)),
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_at BIGINT NOT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  CHECK(accepted_quantity + rejected_quantity > 0),
  FOREIGN KEY (business_id, production_return_id) REFERENCES public.production_returns(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, parent_issue_id) REFERENCES public.stock_movements(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, job_process_id) REFERENCES public.job_processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_id) REFERENCES public.lots(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_design_id) REFERENCES public.lot_designs(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, design_colour_id) REFERENCES public.design_colours(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, process_id) REFERENCES public.processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, linked_good_movement_id) REFERENCES public.stock_movements(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, linked_damaged_movement_id) REFERENCES public.stock_movements(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, linked_labour_entry_id) REFERENCES public.labour_entries(business_id, id) ON DELETE RESTRICT
);

-- 21. rejection_records
CREATE TABLE IF NOT EXISTS public.rejection_records (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  lot_id TEXT NOT NULL,
  lot_design_id TEXT NOT NULL,
  design_colour_id TEXT NOT NULL,
  process_id TEXT NOT NULL,
  member_id TEXT NOT NULL,
  parent_issue_id TEXT NOT NULL,
  job_process_id TEXT NULL,
  production_return_id TEXT NULL,
  inspection_id TEXT NOT NULL,
  stock_movement_id TEXT NOT NULL,
  rejected_quantity INTEGER NOT NULL CHECK(rejected_quantity > 0),
  rejection_reason TEXT NOT NULL CHECK(length(trim(rejection_reason)) > 0),
  status TEXT NOT NULL DEFAULT 'OPEN' CHECK(status IN (
    'OPEN', 'PARTIALLY_REPAIRED', 'REPAIRED_PENDING_INSPECTION',
    'PARTIALLY_REAPPROVED', 'REAPPROVED', 'SCRAPPED'
  )),
  inspected_at BIGINT NOT NULL,
  recorded_by TEXT NULL,
  notes TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, lot_id) REFERENCES public.lots(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_design_id) REFERENCES public.lot_designs(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, design_colour_id) REFERENCES public.design_colours(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, process_id) REFERENCES public.processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, parent_issue_id) REFERENCES public.stock_movements(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, job_process_id) REFERENCES public.job_processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, production_return_id) REFERENCES public.production_returns(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, inspection_id) REFERENCES public.production_inspections(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, stock_movement_id) REFERENCES public.stock_movements(business_id, id) ON DELETE RESTRICT
);

-- 22. rejection_repairs
CREATE TABLE IF NOT EXISTS public.rejection_repairs (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  client_request_id TEXT NULL,
  rejection_record_id TEXT NOT NULL,
  lot_id TEXT NOT NULL,
  design_colour_id TEXT NOT NULL,
  process_id TEXT NOT NULL,
  member_id TEXT NOT NULL,
  repaired_quantity INTEGER NOT NULL CHECK(repaired_quantity > 0),
  repair_source TEXT NOT NULL DEFAULT 'ORIGINAL_WORKER'
    CHECK(repair_source IN ('ORIGINAL_WORKER', 'IN_HOUSE')),
  status TEXT NOT NULL DEFAULT 'PENDING_REINSPECTION'
    CHECK(status IN ('PENDING_REINSPECTION', 'PARTIALLY_REINSPECTED', 'COMPLETED')),
  repaired_by TEXT NULL,
  notes TEXT NULL,
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, rejection_record_id) REFERENCES public.rejection_records(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_id) REFERENCES public.lots(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, design_colour_id) REFERENCES public.design_colours(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, process_id) REFERENCES public.processes(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, member_id) REFERENCES public.members(business_id, id) ON DELETE RESTRICT
);

-- 23. audit_logs (append-only)
CREATE TABLE IF NOT EXISTS public.audit_logs (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  entity_type TEXT NOT NULL,
  entity_id TEXT NOT NULL,
  action_type TEXT NOT NULL CHECK(action_type IN (
    'CREATE', 'UPDATE', 'SOFT_DELETE', 'DEACTIVATE', 'REACTIVATE',
    'RATE_OVERRIDE', 'REVERSAL', 'DAMAGED_TO_GOOD_ADJUSTMENT',
    'BACKUP_EXPORT', 'BACKUP_RESTORE'
  )),
  actor TEXT NULL,
  previous_value_json TEXT NULL,
  new_value_json TEXT NULL,
  reason TEXT NULL,
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id)
);

-- Partial unique idempotency & single-reversal indexes
CREATE UNIQUE INDEX IF NOT EXISTS idx_pg_sm_single_reversal
  ON public.stock_movements(business_id, reverses_movement_id)
  WHERE reverses_movement_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS idx_pg_sm_client_req
  ON public.stock_movements(business_id, client_request_id)
  WHERE client_request_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS idx_pg_labour_movement_basis
  ON public.labour_entries(business_id, stock_movement_id, basis_type);
CREATE UNIQUE INDEX IF NOT EXISTS idx_pg_labour_single_reversal
  ON public.labour_entries(business_id, reverses_labour_entry_id)
  WHERE reverses_labour_entry_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS idx_pg_payments_single_reversal
  ON public.payments(business_id, reverses_payment_id)
  WHERE reverses_payment_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS idx_pg_payments_client_req
  ON public.payments(business_id, client_request_id)
  WHERE client_request_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS idx_pg_wla_single_reversal
  ON public.worker_ledger_adjustments(business_id, reverses_adjustment_id)
  WHERE reverses_adjustment_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS idx_pg_wla_client_req
  ON public.worker_ledger_adjustments(business_id, client_request_id)
  WHERE client_request_id IS NOT NULL;

-- ============================================================================
-- 4. Parties, Dispatch Challans, Buyer Returns, Party Payments & Direct Costs
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.parties (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  name TEXT NOT NULL CHECK(length(trim(name)) > 0),
  phone TEXT NULL,
  address TEXT NULL,
  party_type TEXT NOT NULL DEFAULT 'BOTH' CHECK(party_type IN ('BUYER', 'JOB_CLIENT', 'BOTH')),
  gstin TEXT NULL,
  opening_balance_paise BIGINT NOT NULL DEFAULT 0,
  notes TEXT NULL,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id)
);

CREATE TABLE IF NOT EXISTS public.dispatch_challans (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  challan_number TEXT NOT NULL CHECK(length(trim(challan_number)) > 0),
  party_id TEXT NOT NULL,
  reverses_challan_id TEXT NULL,
  client_request_id TEXT NULL,
  gross_amount_paise BIGINT NOT NULL CHECK(gross_amount_paise >= 0),
  discount_paise BIGINT NOT NULL DEFAULT 0 CHECK(discount_paise >= 0),
  other_charges_paise BIGINT NOT NULL DEFAULT 0 CHECK(other_charges_paise >= 0),
  net_amount_paise BIGINT NOT NULL CHECK(net_amount_paise >= 0),
  reason TEXT NULL,
  notes TEXT NULL,
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, party_id)
    REFERENCES public.parties(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, reverses_challan_id)
    REFERENCES public.dispatch_challans(business_id, id) ON DELETE RESTRICT
);

CREATE TABLE IF NOT EXISTS public.dispatch_items (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  challan_id TEXT NOT NULL,
  lot_id TEXT NOT NULL,
  lot_design_id TEXT NOT NULL,
  design_colour_id TEXT NOT NULL,
  quantity INTEGER NOT NULL CHECK(quantity > 0),
  rate_paise BIGINT NOT NULL CHECK(rate_paise >= 0),
  line_total_paise BIGINT NOT NULL CHECK(line_total_paise >= 0),
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, challan_id)
    REFERENCES public.dispatch_challans(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_id)
    REFERENCES public.lots(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_design_id)
    REFERENCES public.lot_designs(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, design_colour_id)
    REFERENCES public.design_colours(business_id, id) ON DELETE RESTRICT
);

CREATE TABLE IF NOT EXISTS public.buyer_returns (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  return_number TEXT NOT NULL CHECK(length(trim(return_number)) > 0),
  party_id TEXT NOT NULL,
  challan_id TEXT NULL,
  reverses_return_id TEXT NULL,
  client_request_id TEXT NULL,
  credit_amount_paise BIGINT NOT NULL CHECK(credit_amount_paise >= 0),
  reason TEXT NOT NULL CHECK(length(trim(reason)) > 0),
  notes TEXT NULL,
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, party_id)
    REFERENCES public.parties(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, challan_id)
    REFERENCES public.dispatch_challans(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, reverses_return_id)
    REFERENCES public.buyer_returns(business_id, id) ON DELETE RESTRICT
);

CREATE TABLE IF NOT EXISTS public.buyer_return_items (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  buyer_return_id TEXT NOT NULL,
  dispatch_item_id TEXT NULL,
  lot_id TEXT NOT NULL,
  lot_design_id TEXT NOT NULL,
  design_colour_id TEXT NOT NULL,
  return_condition TEXT NOT NULL CHECK(return_condition IN ('GOOD', 'DAMAGED')),
  quantity INTEGER NOT NULL CHECK(quantity > 0),
  rate_paise BIGINT NOT NULL CHECK(rate_paise >= 0),
  line_credit_paise BIGINT NOT NULL CHECK(line_credit_paise >= 0),
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, buyer_return_id)
    REFERENCES public.buyer_returns(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, dispatch_item_id)
    REFERENCES public.dispatch_items(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_id)
    REFERENCES public.lots(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, lot_design_id)
    REFERENCES public.lot_designs(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, design_colour_id)
    REFERENCES public.design_colours(business_id, id) ON DELETE RESTRICT
);

CREATE TABLE IF NOT EXISTS public.party_payments (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  party_id TEXT NOT NULL,
  challan_id TEXT NULL,
  reverses_payment_id TEXT NULL,
  client_request_id TEXT NULL,
  payment_type TEXT NOT NULL CHECK(payment_type IN ('RECEIPT', 'ADVANCE', 'REFUND', 'REVERSAL')),
  payment_mode TEXT NOT NULL CHECK(payment_mode IN ('CASH', 'UPI', 'BANK_TRANSFER', 'CHEQUE', 'OTHER')),
  amount_paise BIGINT NOT NULL CHECK(amount_paise > 0),
  reference_no TEXT NULL,
  reason TEXT NULL,
  notes TEXT NULL,
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, party_id)
    REFERENCES public.parties(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, challan_id)
    REFERENCES public.dispatch_challans(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, reverses_payment_id)
    REFERENCES public.party_payments(business_id, id) ON DELETE RESTRICT
);

CREATE TABLE IF NOT EXISTS public.lot_direct_costs (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  lot_id TEXT NOT NULL,
  reverses_cost_id TEXT NULL,
  client_request_id TEXT NULL,
  category TEXT NOT NULL CHECK(category IN ('FABRIC', 'TRIMS', 'TRANSPORT', 'PACKING', 'OTHER')),
  description TEXT NOT NULL CHECK(length(trim(description)) > 0),
  amount_paise BIGINT NOT NULL CHECK(amount_paise > 0),
  reason TEXT NULL,
  notes TEXT NULL,
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, lot_id)
    REFERENCES public.lots(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, reverses_cost_id)
    REFERENCES public.lot_direct_costs(business_id, id) ON DELETE RESTRICT
);

-- ============================================================================
-- 5. Workshop Expenses & Unified Cash/Bank Book
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.workshop_expenses (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  category TEXT NOT NULL CHECK(category IN ('RENT', 'ELECTRICITY', 'MACHINE_REPAIR', 'STAFF_SALARY', 'SUPPLIES', 'REFRESHMENTS', 'TRANSPORT', 'OTHER')),
  title TEXT NOT NULL CHECK(length(trim(title)) > 0),
  payee_name TEXT NULL,
  amount_paise BIGINT NOT NULL CHECK(amount_paise > 0),
  payment_status TEXT NOT NULL CHECK(payment_status IN ('PAID', 'UNPAID')),
  payment_mode TEXT NULL CHECK(payment_mode IS NULL OR payment_mode IN ('CASH', 'UPI', 'BANK_TRANSFER', 'CHEQUE')),
  reference_no TEXT NULL,
  reverses_expense_id TEXT NULL,
  client_request_id TEXT NULL,
  reason TEXT NULL,
  notes TEXT NULL,
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, reverses_expense_id)
    REFERENCES public.workshop_expenses(business_id, id) ON DELETE RESTRICT
);

CREATE TABLE IF NOT EXISTS public.cashbook_entries (
  business_id TEXT NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_id UUID NOT NULL DEFAULT auth.uid(),
  id TEXT NOT NULL,
  entry_type TEXT NOT NULL CHECK(entry_type IN ('OPENING_CASH', 'OPENING_BANK', 'CASH_TO_BANK', 'BANK_TO_CASH', 'CAPITAL_IN', 'OWNER_DRAWING', 'EXPENSE_SETTLEMENT', 'REVERSAL')),
  account_bucket TEXT NOT NULL CHECK(account_bucket IN ('CASH', 'BANK', 'BOTH')),
  payment_mode TEXT NOT NULL CHECK(payment_mode IN ('CASH', 'UPI', 'BANK_TRANSFER', 'CHEQUE')),
  amount_paise BIGINT NOT NULL CHECK(amount_paise >= 0),
  linked_expense_id TEXT NULL,
  reverses_entry_id TEXT NULL,
  client_request_id TEXT NULL,
  reference_no TEXT NULL,
  reason TEXT NULL,
  notes TEXT NULL,
  transaction_at BIGINT NOT NULL,
  recorded_at BIGINT NOT NULL,
  created_by TEXT NULL,
  updated_by TEXT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL,
  deleted_at BIGINT NULL,
  server_updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, id),
  FOREIGN KEY (business_id, linked_expense_id)
    REFERENCES public.workshop_expenses(business_id, id) ON DELETE RESTRICT,
  FOREIGN KEY (business_id, reverses_entry_id)
    REFERENCES public.cashbook_entries(business_id, id) ON DELETE RESTRICT
);

-- ============================================================================
-- 6. Sync Cursors & server_updated_at Triggers across all 32 Synced Tables
-- ============================================================================

DO $$
DECLARE
  tbl TEXT;
  synced_tables TEXT[] := ARRAY[
    'attachments', 'business_profile', 'colour_master', 'processes', 'members',
    'member_processes', 'member_process_rates', 'lots', 'lot_designs',
    'design_colours', 'stock_movements', 'job_processes', 'process_handovers',
    'process_additional_charges', 'process_rate_history', 'labour_entries',
    'payments', 'worker_ledger_adjustments', 'production_returns',
    'production_inspections', 'rejection_records', 'rejection_repairs',
    'audit_logs',
    'parties', 'dispatch_challans', 'dispatch_items', 'buyer_returns',
    'buyer_return_items', 'party_payments', 'lot_direct_costs',
    'workshop_expenses', 'cashbook_entries'
  ];
BEGIN
  FOREACH tbl IN ARRAY synced_tables LOOP
    EXECUTE format(
      'CREATE INDEX IF NOT EXISTS idx_%I_sync_cursor ON public.%I (business_id, server_updated_at ASC);',
      tbl, tbl
    );
    EXECUTE format(
      'DROP TRIGGER IF EXISTS trg_%I_server_updated_at ON public.%I;',
      tbl, tbl
    );
    EXECUTE format(
      'CREATE TRIGGER trg_%I_server_updated_at BEFORE INSERT OR UPDATE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.stitchflow_set_server_updated_at();',
      tbl, tbl
    );
  END LOOP;
END $$;

-- ============================================================================
-- 7. Commercial Licensing, Trial & Subscriptions
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.subscription_plans (
  id TEXT NOT NULL PRIMARY KEY,
  tier_code TEXT NOT NULL UNIQUE,
  name_en TEXT NOT NULL,
  name_gu TEXT NOT NULL,
  subtitle_en TEXT NOT NULL DEFAULT '',
  subtitle_gu TEXT NOT NULL DEFAULT '',
  monthly_price_paise BIGINT NOT NULL CHECK (monthly_price_paise >= 0),
  yearly_price_paise BIGINT NOT NULL CHECK (yearly_price_paise >= 0),
  max_workers INT NULL,
  max_active_lots INT NULL,
  features_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  sort_order INT NOT NULL DEFAULT 0,
  is_recommended BOOLEAN NOT NULL DEFAULT FALSE,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO public.subscription_plans (
  id, tier_code, name_en, name_gu, subtitle_en, subtitle_gu,
  monthly_price_paise, yearly_price_paise, max_workers, max_active_lots,
  features_json, sort_order, is_recommended
) VALUES
  (
    'plan_starter', 'starter', 'Starter', 'સ્ટાર્ટર',
    'For small tailoring workshops starting digital tracking',
    'નાના ટેલરિંગ વર્કશોપ માટે કોર ડિજિટલ ટ્રેકિંગ',
    29900, 299000, 10, 25,
    '["viewAndExportData","createOrEditData"]'::jsonb,
    1, FALSE
  ),
  (
    'plan_professional', 'professional', 'Professional', 'પ્રોફેશનલ',
    'Full local workshop ERP, parties, cashbook & advanced reports',
    'સંપૂર્ણ લોકલ ERP, પાર્ટી ખાતા, કેશબુક અને એડવાન્સ રિપોર્ટ્સ',
    59900, 599000, NULL, NULL,
    '["viewAndExportData","createOrEditData","partiesAndPnl","cashbookAndExpenses","advancedReports","aiAssistant"]'::jsonb,
    2, TRUE
  ),
  (
    'plan_business', 'business', 'Business', 'બિઝનેસ',
    'Garment factories with Cloud Sync, multi-device & team roles',
    'ક્લાઉડ સિંક, મલ્ટી-ડિવાઇસ અને ટીમ રોલ સાથે ગારમેન્ટ ફેક્ટરી માટે',
    99900, 999000, NULL, NULL,
    '["viewAndExportData","createOrEditData","partiesAndPnl","cashbookAndExpenses","advancedReports","aiAssistant","cloudSync","teamManagement"]'::jsonb,
    3, FALSE
  )
ON CONFLICT (id) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.business_entitlements (
  installation_id TEXT NOT NULL PRIMARY KEY,
  business_id TEXT NULL REFERENCES public.businesses(id) ON DELETE SET NULL,
  user_id UUID NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  access_state TEXT NOT NULL CHECK (access_state IN ('TRIAL_ACTIVE', 'SUBSCRIPTION_ACTIVE', 'EXPIRED')),
  trial_started_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  trial_expires_at TIMESTAMPTZ NOT NULL DEFAULT (now() + interval '30 days'),
  trial_extended_days_total INT NOT NULL DEFAULT 0,
  active_plan_id TEXT NULL REFERENCES public.subscription_plans(id),
  billing_cycle TEXT NULL CHECK (billing_cycle IN ('MONTHLY', 'YEARLY')),
  subscription_started_at TIMESTAMPTZ NULL,
  subscription_expires_at TIMESTAMPTZ NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.payment_transactions (
  id TEXT NOT NULL PRIMARY KEY,
  installation_id TEXT NOT NULL,
  business_id TEXT NULL REFERENCES public.businesses(id) ON DELETE SET NULL,
  user_id UUID NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  plan_id TEXT NOT NULL REFERENCES public.subscription_plans(id),
  billing_cycle TEXT NOT NULL CHECK (billing_cycle IN ('MONTHLY', 'YEARLY')),
  amount_paise BIGINT NOT NULL CHECK (amount_paise >= 0),
  currency TEXT NOT NULL DEFAULT 'INR',
  provider TEXT NOT NULL,
  provider_order_id TEXT NULL UNIQUE,
  provider_payment_id TEXT NULL UNIQUE,
  status TEXT NOT NULL CHECK (status IN ('CREATED', 'PENDING', 'VERIFIED', 'FAILED', 'CANCELLED')),
  failure_reason TEXT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  verified_at TIMESTAMPTZ NULL
);

CREATE INDEX IF NOT EXISTS idx_payment_tx_install
  ON public.payment_transactions(installation_id, created_at DESC);

CREATE TABLE IF NOT EXISTS public.trial_extensions (
  id UUID NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  installation_id TEXT NOT NULL,
  added_days INT NOT NULL CHECK (added_days BETWEEN 1 AND 365),
  previous_expiry TIMESTAMPTZ NOT NULL,
  new_expiry TIMESTAMPTZ NOT NULL,
  source TEXT NOT NULL DEFAULT 'SECRET_KEY',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============================================================================
-- 8. Row-Level Security (Role-Aware RBAC)
-- ============================================================================

-- Core & Team Tables
ALTER TABLE public.businesses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sync_notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.business_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.business_invites ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "businesses_member_select" ON public.businesses;
CREATE POLICY "businesses_member_select" ON public.businesses
  FOR SELECT USING (public.stitchflow_user_role(id) IS NOT NULL);

DROP POLICY IF EXISTS "businesses_owner_write" ON public.businesses;
CREATE POLICY "businesses_owner_write" ON public.businesses
  FOR ALL USING (public.stitchflow_user_role(id) = 'OWNER')
  WITH CHECK (public.stitchflow_user_role(id) = 'OWNER');

DROP POLICY IF EXISTS "user_profiles_self_all" ON public.user_profiles;
CREATE POLICY "user_profiles_self_all" ON public.user_profiles
  FOR ALL USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS "user_devices_self_all" ON public.user_devices;
CREATE POLICY "user_devices_self_all" ON public.user_devices
  FOR ALL USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS "sync_notifications_member_all" ON public.sync_notifications;
CREATE POLICY "sync_notifications_member_all" ON public.sync_notifications
  FOR ALL USING (public.stitchflow_user_role(business_id) IS NOT NULL)
  WITH CHECK (public.stitchflow_user_role(business_id) IS NOT NULL);

DROP POLICY IF EXISTS "business_members_select" ON public.business_members;
CREATE POLICY "business_members_select" ON public.business_members
  FOR SELECT USING (public.stitchflow_user_role(business_id) IS NOT NULL);

DROP POLICY IF EXISTS "business_members_owner_manage" ON public.business_members;
CREATE POLICY "business_members_owner_manage" ON public.business_members
  FOR ALL USING (public.stitchflow_user_role(business_id) = 'OWNER')
  WITH CHECK (public.stitchflow_user_role(business_id) = 'OWNER');

DROP POLICY IF EXISTS "business_invites_owner_manage" ON public.business_invites;
CREATE POLICY "business_invites_owner_manage" ON public.business_invites
  FOR ALL USING (public.stitchflow_user_role(business_id) = 'OWNER')
  WITH CHECK (public.stitchflow_user_role(business_id) = 'OWNER');

-- Domain Tables RBAC
DO $$
DECLARE
  tbl TEXT;
  all_domain_tables TEXT[] := ARRAY[
    'attachments', 'business_profile', 'colour_master', 'processes', 'members',
    'member_processes', 'member_process_rates', 'lots', 'lot_designs',
    'design_colours', 'stock_movements', 'job_processes', 'process_handovers',
    'process_additional_charges', 'process_rate_history', 'labour_entries',
    'payments', 'worker_ledger_adjustments', 'production_returns',
    'production_inspections', 'rejection_records', 'rejection_repairs',
    'audit_logs',
    'parties', 'dispatch_challans', 'dispatch_items', 'buyer_returns',
    'buyer_return_items', 'party_payments', 'lot_direct_costs',
    'workshop_expenses', 'cashbook_entries'
  ];
  ops_tables TEXT[] := ARRAY[
    'attachments', 'colour_master', 'processes', 'members',
    'member_processes', 'member_process_rates', 'lots', 'lot_designs',
    'design_colours', 'job_processes', 'process_handovers',
    'process_additional_charges', 'process_rate_history',
    'parties', 'dispatch_challans', 'dispatch_items', 'buyer_returns',
    'buyer_return_items'
  ];
  qc_tables TEXT[] := ARRAY[
    'production_returns', 'production_inspections',
    'rejection_records', 'rejection_repairs', 'stock_movements'
  ];
  finance_tables TEXT[] := ARRAY[
    'payments', 'worker_ledger_adjustments', 'labour_entries'
  ];
BEGIN
  FOREACH tbl IN ARRAY all_domain_tables LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY;', tbl);
  END LOOP;

  -- Business Profile: all active members read; OWNER writes
  DROP POLICY IF EXISTS "business_profile_rbac_select" ON public.business_profile;
  DROP POLICY IF EXISTS "business_profile_rbac_write" ON public.business_profile;
  CREATE POLICY "business_profile_rbac_select" ON public.business_profile
    FOR SELECT USING (public.stitchflow_user_role(business_id) IS NOT NULL);
  CREATE POLICY "business_profile_rbac_write" ON public.business_profile
    FOR ALL USING (public.stitchflow_user_role(business_id) = 'OWNER')
    WITH CHECK (public.stitchflow_user_role(business_id) = 'OWNER');

  -- Audit Logs: all active members read & insert; never update/delete
  DROP POLICY IF EXISTS "audit_logs_rbac_select" ON public.audit_logs;
  DROP POLICY IF EXISTS "audit_logs_rbac_insert" ON public.audit_logs;
  CREATE POLICY "audit_logs_rbac_select" ON public.audit_logs
    FOR SELECT USING (public.stitchflow_user_role(business_id) IS NOT NULL);
  CREATE POLICY "audit_logs_rbac_insert" ON public.audit_logs
    FOR INSERT WITH CHECK (public.stitchflow_user_role(business_id) IS NOT NULL);

  -- Operational & Dispatch Tables: all active members read; OWNER + MANAGER write
  FOREACH tbl IN ARRAY ops_tables LOOP
    EXECUTE format('DROP POLICY IF EXISTS "%I_rbac_select" ON public.%I;', tbl, tbl);
    EXECUTE format('DROP POLICY IF EXISTS "%I_rbac_write" ON public.%I;', tbl, tbl);
    EXECUTE format(
      'CREATE POLICY "%I_rbac_select" ON public.%I FOR SELECT USING (public.stitchflow_user_role(business_id) IS NOT NULL);',
      tbl, tbl
    );
    EXECUTE format(
      'CREATE POLICY "%I_rbac_write" ON public.%I FOR ALL USING (public.stitchflow_user_role(business_id) IN (''OWNER'', ''MANAGER'')) WITH CHECK (public.stitchflow_user_role(business_id) IN (''OWNER'', ''MANAGER''));',
      tbl, tbl
    );
  END LOOP;

  -- QC & Stock Tables: all active members read; OWNER + MANAGER + QC_INSPECTOR write
  FOREACH tbl IN ARRAY qc_tables LOOP
    EXECUTE format('DROP POLICY IF EXISTS "%I_rbac_select" ON public.%I;', tbl, tbl);
    EXECUTE format('DROP POLICY IF EXISTS "%I_rbac_write" ON public.%I;', tbl, tbl);
    EXECUTE format(
      'CREATE POLICY "%I_rbac_select" ON public.%I FOR SELECT USING (public.stitchflow_user_role(business_id) IS NOT NULL);',
      tbl, tbl
    );
    EXECUTE format(
      'CREATE POLICY "%I_rbac_write" ON public.%I FOR ALL USING (public.stitchflow_user_role(business_id) IN (''OWNER'', ''MANAGER'', ''QC_INSPECTOR'')) WITH CHECK (public.stitchflow_user_role(business_id) IN (''OWNER'', ''MANAGER'', ''QC_INSPECTOR''));',
      tbl, tbl
    );
  END LOOP;

  -- Worker Finance & Labour Tables: OWNER + MANAGER + ACCOUNTANT read; append-only write (no hard DELETE)
  FOREACH tbl IN ARRAY finance_tables LOOP
    EXECUTE format('DROP POLICY IF EXISTS "%I_rbac_select" ON public.%I;', tbl, tbl);
    EXECUTE format('DROP POLICY IF EXISTS "%I_rbac_insert" ON public.%I;', tbl, tbl);
    EXECUTE format('DROP POLICY IF EXISTS "%I_rbac_update" ON public.%I;', tbl, tbl);
    EXECUTE format(
      'CREATE POLICY "%I_rbac_select" ON public.%I FOR SELECT USING (public.stitchflow_user_role(business_id) IN (''OWNER'', ''MANAGER'', ''ACCOUNTANT''));',
      tbl, tbl
    );
    IF tbl = 'labour_entries' THEN
      EXECUTE format(
        'CREATE POLICY "%I_rbac_insert" ON public.%I FOR INSERT WITH CHECK (public.stitchflow_user_role(business_id) IN (''OWNER'', ''MANAGER'', ''QC_INSPECTOR'', ''ACCOUNTANT''));',
        tbl, tbl
      );
      EXECUTE format(
        'CREATE POLICY "%I_rbac_update" ON public.%I FOR UPDATE USING (public.stitchflow_user_role(business_id) IN (''OWNER'', ''MANAGER'', ''ACCOUNTANT'')) WITH CHECK (public.stitchflow_user_role(business_id) IN (''OWNER'', ''MANAGER'', ''ACCOUNTANT''));',
        tbl, tbl
      );
    ELSE
      EXECUTE format(
        'CREATE POLICY "%I_rbac_insert" ON public.%I FOR INSERT WITH CHECK (public.stitchflow_user_role(business_id) IN (''OWNER'', ''ACCOUNTANT''));',
        tbl, tbl
      );
      EXECUTE format(
        'CREATE POLICY "%I_rbac_update" ON public.%I FOR UPDATE USING (public.stitchflow_user_role(business_id) IN (''OWNER'', ''ACCOUNTANT'')) WITH CHECK (public.stitchflow_user_role(business_id) IN (''OWNER'', ''ACCOUNTANT''));',
        tbl, tbl
      );
    END IF;
  END LOOP;
END $$;

-- Party Payments & Lot Direct Costs
DROP POLICY IF EXISTS "party_payments_rbac_select" ON public.party_payments;
DROP POLICY IF EXISTS "party_payments_rbac_insert" ON public.party_payments;
DROP POLICY IF EXISTS "party_payments_rbac_update" ON public.party_payments;
CREATE POLICY "party_payments_rbac_select" ON public.party_payments
  FOR SELECT USING (public.stitchflow_user_role(business_id) IN ('OWNER', 'MANAGER', 'ACCOUNTANT'));
CREATE POLICY "party_payments_rbac_insert" ON public.party_payments
  FOR INSERT WITH CHECK (public.stitchflow_user_role(business_id) IN ('OWNER', 'ACCOUNTANT'));
CREATE POLICY "party_payments_rbac_update" ON public.party_payments
  FOR UPDATE USING (public.stitchflow_user_role(business_id) IN ('OWNER', 'ACCOUNTANT'))
  WITH CHECK (public.stitchflow_user_role(business_id) IN ('OWNER', 'ACCOUNTANT'));

DROP POLICY IF EXISTS "lot_direct_costs_rbac_select" ON public.lot_direct_costs;
DROP POLICY IF EXISTS "lot_direct_costs_rbac_write" ON public.lot_direct_costs;
CREATE POLICY "lot_direct_costs_rbac_select" ON public.lot_direct_costs
  FOR SELECT USING (public.stitchflow_user_role(business_id) IN ('OWNER', 'MANAGER', 'ACCOUNTANT'));
CREATE POLICY "lot_direct_costs_rbac_write" ON public.lot_direct_costs
  FOR ALL USING (public.stitchflow_user_role(business_id) IN ('OWNER', 'MANAGER', 'ACCOUNTANT'))
  WITH CHECK (public.stitchflow_user_role(business_id) IN ('OWNER', 'MANAGER', 'ACCOUNTANT'));

-- Workshop Expenses & Cashbook
DROP POLICY IF EXISTS "workshop_expenses_rbac_select" ON public.workshop_expenses;
DROP POLICY IF EXISTS "workshop_expenses_rbac_insert" ON public.workshop_expenses;
DROP POLICY IF EXISTS "workshop_expenses_rbac_update" ON public.workshop_expenses;
CREATE POLICY "workshop_expenses_rbac_select" ON public.workshop_expenses
  FOR SELECT USING (public.stitchflow_user_role(business_id) IN ('OWNER', 'MANAGER', 'ACCOUNTANT'));
CREATE POLICY "workshop_expenses_rbac_insert" ON public.workshop_expenses
  FOR INSERT WITH CHECK (
    public.stitchflow_user_role(business_id) IN ('OWNER', 'ACCOUNTANT')
    OR (
      public.stitchflow_user_role(business_id) = 'MANAGER'
      AND payment_status = 'PAID'
      AND payment_mode = 'CASH'
      AND reverses_expense_id IS NULL
    )
  );
CREATE POLICY "workshop_expenses_rbac_update" ON public.workshop_expenses
  FOR UPDATE USING (public.stitchflow_user_role(business_id) IN ('OWNER', 'ACCOUNTANT'))
  WITH CHECK (public.stitchflow_user_role(business_id) IN ('OWNER', 'ACCOUNTANT'));

DROP POLICY IF EXISTS "cashbook_entries_rbac_select" ON public.cashbook_entries;
DROP POLICY IF EXISTS "cashbook_entries_rbac_insert" ON public.cashbook_entries;
DROP POLICY IF EXISTS "cashbook_entries_rbac_update" ON public.cashbook_entries;
CREATE POLICY "cashbook_entries_rbac_select" ON public.cashbook_entries
  FOR SELECT USING (public.stitchflow_user_role(business_id) IN ('OWNER', 'MANAGER', 'ACCOUNTANT'));
CREATE POLICY "cashbook_entries_rbac_insert" ON public.cashbook_entries
  FOR INSERT WITH CHECK (
    public.stitchflow_user_role(business_id) = 'OWNER'
    OR (
      public.stitchflow_user_role(business_id) = 'ACCOUNTANT'
      AND entry_type NOT IN ('OPENING_CASH', 'OPENING_BANK')
    )
  );
CREATE POLICY "cashbook_entries_rbac_update" ON public.cashbook_entries
  FOR UPDATE USING (public.stitchflow_user_role(business_id) IN ('OWNER', 'ACCOUNTANT'))
  WITH CHECK (
    public.stitchflow_user_role(business_id) = 'OWNER'
    OR (
      public.stitchflow_user_role(business_id) = 'ACCOUNTANT'
      AND entry_type NOT IN ('OPENING_CASH', 'OPENING_BANK')
    )
  );

-- Licensing & Subscriptions RLS (service_role manages mutations)
ALTER TABLE public.subscription_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.business_entitlements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trial_extensions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "plans_read_all" ON public.subscription_plans;
CREATE POLICY "plans_read_all" ON public.subscription_plans
  FOR SELECT USING (is_active = TRUE);

DROP POLICY IF EXISTS "entitlements_owner_read" ON public.business_entitlements;
CREATE POLICY "entitlements_owner_read" ON public.business_entitlements
  FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "payments_owner_read" ON public.payment_transactions;
CREATE POLICY "payments_owner_read" ON public.payment_transactions
  FOR SELECT USING (auth.uid() = user_id);

-- ============================================================================
-- 9. Supabase Realtime Publication (sync_notifications)
-- ============================================================================

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'sync_notifications'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.sync_notifications;
  END IF;
END $$;

-- ============================================================================
-- 10. Private Cloud Storage Bucket & Team-Aware Storage RLS (stitchflow-media)
-- ============================================================================

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'stitchflow-media',
  'stitchflow-media',
  FALSE,
  10485760, -- 10 MB max per image
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO NOTHING;

-- Object key format: `<owner_id>/<business_id>/<sha256>.<ext>`
DROP POLICY IF EXISTS "stitchflow_media_member_select" ON storage.objects;
CREATE POLICY "stitchflow_media_member_select" ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'stitchflow-media'
    AND (
      (storage.foldername(name))[1] = auth.uid()::TEXT
      OR public.stitchflow_user_role((storage.foldername(name))[2]) IS NOT NULL
    )
  );

DROP POLICY IF EXISTS "stitchflow_media_member_insert" ON storage.objects;
CREATE POLICY "stitchflow_media_member_insert" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'stitchflow-media'
    AND (
      (storage.foldername(name))[1] = auth.uid()::TEXT
      OR public.stitchflow_user_role((storage.foldername(name))[2]) IN ('OWNER', 'MANAGER', 'QC_INSPECTOR', 'ACCOUNTANT')
    )
  );

DROP POLICY IF EXISTS "stitchflow_media_owner_update" ON storage.objects;
CREATE POLICY "stitchflow_media_owner_update" ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'stitchflow-media'
    AND (storage.foldername(name))[1] = auth.uid()::TEXT
  );

DROP POLICY IF EXISTS "stitchflow_media_owner_delete" ON storage.objects;
CREATE POLICY "stitchflow_media_owner_delete" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'stitchflow-media'
    AND (storage.foldername(name))[1] = auth.uid()::TEXT
  );
