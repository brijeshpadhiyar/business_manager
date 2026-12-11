# Remaining Backend & Provider Deployment Requirements

StitchFlow's Flutter client architecture, Drift v15 schema, Supabase PostgreSQL schema (`supabase/migrations/20261211000008_v2_3_licensing_subscriptions.sql`), and Edge Function specifications (`supabase/edge_functions_spec.md`) are complete. To activate **live online payments, server-authoritative trial enforcement, and cloud sync** in production, complete these deployment steps:

## 1. Supabase Database & Edge Functions
1. Apply migration `supabase/migrations/20261211000008_v2_3_licensing_subscriptions.sql` to `stitchflow-dev` and `stitchflow-prod`.
2. Deploy the Supabase Edge Functions specified in `supabase/edge_functions_spec.md`:
   - `create-subscription-order`
   - `verify-razorpay-payment`
   - `razorpay-webhook`
   - `register-trial`
   - `extend-trial`
3. Set server-only secrets via `supabase secrets set`:
   - `RAZORPAY_KEY_ID`
   - `RAZORPAY_KEY_SECRET`
   - `RAZORPAY_WEBHOOK_SECRET`
   - `TRIAL_EXTEND_KEY_SALT` & `TRIAL_EXTEND_KEY_HASH`

## 2. Razorpay Merchant Account & Android SDK Bridge
1. Complete Razorpay KYC for Indian business onboarding (INR UPI, Cards, Netbanking).
2. Configure Razorpay webhook URL pointing to `https://<project-ref>.supabase.co/functions/v1/razorpay-webhook` for `payment.captured` and `payment.failed`.
3. Add the native Android Razorpay Checkout SDK handler in `MainActivity.kt` (MethodChannel `com.brijesh.stitchflow/razorpay` -> `openCheckout`) when ready for live billing.
4. Pass **only** `RAZORPAY_KEY_ID` (public key ID) into `config/prod.local.json` — **never** `RAZORPAY_KEY_SECRET`.

## 3. Production Secret Key for Offline Trial Extension
1. Choose a strong vendor secret key (never commit it to Git).
2. Compute its salted SHA-256 hex digest:
   ```powershell
   python -c "import hashlib; print(hashlib.sha256(b'<YOUR_SALT>:<YOUR_SECRET_KEY>').hexdigest())"
   ```
3. Add `TRIAL_EXTEND_KEY_SALT` and `TRIAL_EXTEND_KEY_HASH` to `config/prod.local.json`.
