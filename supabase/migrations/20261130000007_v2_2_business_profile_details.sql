-- ============================================================================
-- StitchFlow v2.2 — Migration 7: Business profile details & first-run setup
-- (Mirror of Drift Schema v14)
-- ============================================================================

-- 1. New business_profile columns. Sync pushes every local column, so these
--    must exist before a v14 app syncs.
ALTER TABLE public.business_profile
  ADD COLUMN IF NOT EXISTS is_configured INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS business_type TEXT NULL,
  ADD COLUMN IF NOT EXISTS gstin TEXT NULL,
  ADD COLUMN IF NOT EXISTS pan TEXT NULL,
  ADD COLUMN IF NOT EXISTS udyam_no TEXT NULL,
  ADD COLUMN IF NOT EXISTS email TEXT NULL,
  ADD COLUMN IF NOT EXISTS whatsapp TEXT NULL,
  ADD COLUMN IF NOT EXISTS city TEXT NULL,
  ADD COLUMN IF NOT EXISTS state_code TEXT NULL,
  ADD COLUMN IF NOT EXISTS pin_code TEXT NULL,
  ADD COLUMN IF NOT EXISTS latitude DOUBLE PRECISION NULL,
  ADD COLUMN IF NOT EXISTS longitude DOUBLE PRECISION NULL,
  ADD COLUMN IF NOT EXISTS bank_account_name TEXT NULL,
  ADD COLUMN IF NOT EXISTS bank_account_no TEXT NULL,
  ADD COLUMN IF NOT EXISTS bank_ifsc TEXT NULL,
  ADD COLUMN IF NOT EXISTS bank_name TEXT NULL,
  ADD COLUMN IF NOT EXISTS upi_id TEXT NULL,
  ADD COLUMN IF NOT EXISTS challan_prefix TEXT NULL,
  ADD COLUMN IF NOT EXISTS slip_footer TEXT NULL;

ALTER TABLE public.business_profile
  DROP CONSTRAINT IF EXISTS business_profile_business_type_check;
ALTER TABLE public.business_profile
  ADD CONSTRAINT business_profile_business_type_check
  CHECK (business_type IS NULL OR business_type IN ('MANUFACTURER', 'JOB_WORKER', 'BOTH'));

-- 2. One business name: name_gu mirrors name_en.
UPDATE public.business_profile SET name_gu = name_en WHERE name_gu IS DISTINCT FROM name_en;

-- 3. Keep public.businesses.name_* in step with the profile, so staff who
--    join with an invite code see the real business name.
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

DROP TRIGGER IF EXISTS trg_business_profile_sync_name ON public.business_profile;
CREATE TRIGGER trg_business_profile_sync_name
  AFTER INSERT OR UPDATE OF name_en ON public.business_profile
  FOR EACH ROW EXECUTE FUNCTION public.stitchflow_sync_business_name();

-- Backfill existing workspaces.
UPDATE public.businesses b
   SET name_en = p.name_en,
       name_gu = p.name_en
  FROM public.business_profile p
 WHERE p.business_id = b.id
   AND p.id = 'default'
   AND (b.name_en IS DISTINCT FROM p.name_en OR b.name_gu IS DISTINCT FROM p.name_en);
