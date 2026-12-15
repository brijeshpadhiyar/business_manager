# StitchFlow Subscription, Trial & Payment Edge Functions Specification

These Supabase Edge Functions must be deployed to your single StitchFlow Supabase project before enabling live Razorpay payments and online server-authoritative trial verification. **Never store `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET`, or `TRIAL_EXTEND_ADMIN_SECRET` inside the Flutter client.**

---

## Required Supabase Secrets (`supabase secrets set`)

- `RAZORPAY_KEY_ID` (public key ID — safe to pass back in order payload)
- `RAZORPAY_KEY_SECRET` (private Razorpay secret — server-only)
- `RAZORPAY_WEBHOOK_SECRET` (webhook HMAC secret — server-only)
- `TRIAL_EXTEND_KEY_SALT` / `TRIAL_EXTEND_KEY_HASH` (server-side verification of extension requests)

---

## 1. `POST /functions/v1/create-subscription-order`

**Request JSON:**
```json
{
  "transaction_id": "uuid",
  "installation_id": "uuid",
  "plan_id": "plan_business",
  "billing_cycle": "MONTHLY"
}
```

**Server Behavior:**
1. Query `public.subscription_plans` for `plan_id` (`is_active = true`). Compute authoritative `amount_paise` from `monthly_price_paise` or `yearly_price_paise` (ignore any client-sent price).
2. Call Razorpay Orders API (`POST https://api.razorpay.com/v1/orders`) with Basic Auth (`RAZORPAY_KEY_ID:RAZORPAY_KEY_SECRET`), `amount: amount_paise`, `currency: "INR"`, `receipt: transaction_id`.
3. Insert row into `public.payment_transactions` (`status = 'CREATED'`, `provider_order_id = order.id`).
4. Return `200`:
```json
{
  "transaction_id": "uuid",
  "order_id": "order_Rzp123",
  "amount_paise": 99900,
  "currency": "INR",
  "key_id": "rzp_live_..."
}
```

---

## 2. `POST /functions/v1/verify-razorpay-payment`

**Request JSON:**
```json
{
  "transaction_id": "uuid",
  "installation_id": "uuid",
  "plan_id": "plan_business",
  "billing_cycle": "MONTHLY",
  "razorpay_order_id": "order_Rzp123",
  "razorpay_payment_id": "pay_Rzp456",
  "razorpay_signature": "hex_hmac_sha256"
}
```

**Server Behavior:**
1. Verify HMAC-SHA256(`razorpay_order_id + "|" + razorpay_payment_id`, `RAZORPAY_KEY_SECRET`) == `razorpay_signature` using constant-time comparison.
2. Optionally fetch payment from Razorpay (`GET /v1/payments/{id}`) to confirm `status === "captured"` and `amount === expected_amount_paise`.
3. Compute server-authoritative `started_at_utc = now()` and `expires_at_utc = max(now(), current_sub_expiry) + (30 or 365 days)` (supporting clean renewal stacking!).
4. Update `public.payment_transactions` (`status = 'VERIFIED'`, `provider_payment_id`, `verified_at`) and upsert `public.business_entitlements` (`access_state = 'SUBSCRIPTION_ACTIVE'`).
5. Return `200`:
```json
{
  "verified": true,
  "started_at_utc": 1797000000000,
  "expires_at_utc": 1799592000000
}
```

---

## 3. `POST /functions/v1/razorpay-webhook`

- Validates `X-Razorpay-Signature` header against `RAZORPAY_WEBHOOK_SECRET`.
- Handles `payment.captured`, `payment.failed`, `subscription.charged`, `subscription.halted` idempotently so interrupted app sessions still reconcile on next launch.

---

## 4. `POST /functions/v1/register-trial` & `POST /functions/v1/extend-trial`

- `register-trial`: Idempotently registers `installation_id` with a 30-day server timestamp (`INSERT ... ON CONFLICT DO NOTHING`) so reinstalling on the same server-linked account cannot reset the trial.
- `extend-trial`: Verifies admin key hash + `1 <= added_days <= 365`, logs into `public.trial_extensions`, and updates `public.business_entitlements.trial_expires_at`.
