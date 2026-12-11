-- ============================================================================
-- StitchFlow v2.3 — Migration 8: Commercial Licensing, Trial & Subscriptions
-- Supports configurable plans, server-verified Razorpay transactions,
-- trial tracking, and secret-key / admin trial extension audits.
-- ============================================================================

-- 1. Configurable Subscription Plans Catalog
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

-- Seed default configurable plans (Starter / Professional / Business)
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

-- 2. Authoritative Server Entitlements (keyed by installation_id / business_id)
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

-- 3. Server-Verified Payment Transactions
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

-- 4. Trial Extension Audit Ledger
CREATE TABLE IF NOT EXISTS public.trial_extensions (
  id UUID NOT NULL PRIMARY KEY DEFAULT gen_random_uuid(),
  installation_id TEXT NOT NULL,
  added_days INT NOT NULL CHECK (added_days BETWEEN 1 AND 365),
  previous_expiry TIMESTAMPTZ NOT NULL,
  new_expiry TIMESTAMPTZ NOT NULL,
  source TEXT NOT NULL DEFAULT 'SECRET_KEY',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- RLS Policies: public read for active plans; service_role manages mutations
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
