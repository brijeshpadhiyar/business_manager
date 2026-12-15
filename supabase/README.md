# StitchFlow — Single Supabase Setup & Fresh Database Guide

StitchFlow uses **one Supabase project** for both live usage and your personal manual test account.

## 1. Fresh Database Setup (Single SQL Script)
When creating a brand-new Supabase project (recommended region: `ap-south-1` Mumbai):
1. Open **Supabase Dashboard → SQL Editor**.
2. Paste and run the **single unified schema script**:
   - [20261215000001_stitchflow_schema.sql](file:///c:/apps/business_manager/supabase/migrations/20261215000001_stitchflow_schema.sql)
   *(Or run `supabase db push` via Supabase CLI — that is the only migration file.)*

This single script creates all tables, triggers, indexes, role-aware RLS policies, `subscription_plans` seed rows, the `supabase_realtime` publication for `sync_notifications`, and the private `stitchflow-media` storage bucket + policies.

## 2. Configure Authentication Providers

### Google Sign-In
1. In Google Cloud Console, create:
   - **Web OAuth 2.0 Client ID** (add `https://<your-new-project-ref>.supabase.co/auth/v1/callback` as Authorized Redirect URI).
   - **Android OAuth 2.0 Client ID** for `com.brijesh.stitchflow` (add both debug SHA-1 for local testing and release SHA-1 for Play Store builds).
   - **iOS OAuth 2.0 Client ID** (optional, for iOS builds).
2. In Supabase Dashboard → **Authentication → Providers → Google**:
   - Enable Google, paste Web Client ID & Client Secret.
   - Add `stitchflow://login-callback` under **Authentication → URL Configuration → Redirect URLs**.

### Phone Number (OTP) & Zero-Cost Manual Test Account
1. In Supabase Dashboard → **Authentication → Providers → Phone**, enable the Phone provider (and configure **MSG91** or **Twilio** when ready for live SMS).
2. Under **Test Phone Numbers and OTPs** on the same Phone provider settings page, add your dedicated manual test number and fixed OTP (for example, `919876543210=123456`).
   - Signing in with that test phone number never sends a real SMS and costs ₹0, while still exercising full RLS, `business_id` isolation, and cloud sync inside the single database.

### Identity Linking
- In Supabase Dashboard → **Authentication → Settings**, ensure **Enable Manual Linking** is turned **ON** so users can link both Google and Phone Number to the same StitchFlow account.

## 3. Update `config/prod.local.json` With Your New Project Keys
Update `SUPABASE_URL` and `SUPABASE_ANON_KEY` in `config/prod.local.json` (git-ignored) with the new Supabase project's **Project URL** and **anon / publishable key** from **Supabase Dashboard → Project Settings → API**:
```json
{
  "APP_FLAVOR": "prod",
  "DATABASE_NAME": "business_manager_prod.sqlite",
  "MEDIA_DIR_NAME": "media_prod",
  "SUPABASE_URL": "https://<your-new-project-ref>.supabase.co",
  "SUPABASE_ANON_KEY": "<your-new-anon-or-publishable-key>",
  "GOOGLE_WEB_CLIENT_ID": "",
  "GOOGLE_IOS_CLIENT_ID": "",
  "TRIAL_EXTEND_KEY_SALT": "<your-random-salt>",
  "TRIAL_EXTEND_KEY_HASH": "<sha256-of-salt-colon-secret-key>",
  "RAZORPAY_KEY_ID": ""
}
```
Run locally with:
```powershell
flutter run --dart-define-from-file=config/prod.local.json
```

## 4. Resetting Only Your Test Account Data (Later)
Once live users exist in this database:
- **Never** run `supabase/scripts/wipe_business_data.sql` (it wipes every business globally).
- Use [wipe_single_business_data.sql](file:///c:/apps/business_manager/supabase/scripts/wipe_single_business_data.sql) with your test account's `business_id` to reset only your test business's data.
