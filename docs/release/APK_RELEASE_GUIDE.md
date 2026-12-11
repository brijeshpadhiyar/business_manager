# StitchFlow Android APK Release Guide

## 1. Flavor & Signing Configuration

- **Dev Flavor (`com.brijesh.stitchflow.dev`):** Uses debug signing automatically when `android/key.properties` is absent (for QA & internal validation only).
- **Prod Flavor (`com.brijesh.stitchflow`):** Strictly enforces release keystore signing in `android/app/build.gradle.kts`.

## 2. Creating the Production Upload Keystore (First Time Only)

```powershell
keytool -genkey -v -keystore android\stitchflow-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias stitchflow
```

Copy `android/key.properties.example` to `android/key.properties` (git-ignored) and fill in:
```properties
storePassword=<your-store-password>
keyPassword=<your-key-password>
keyAlias=stitchflow
storeFile=../stitchflow-release.jks
```

## 3. Preparing `config/prod.local.json`

Copy `config/prod.example.json` to `config/prod.local.json` (git-ignored) and set:
- `APP_FLAVOR`: `"prod"`
- `DATABASE_NAME`: `"business_manager_prod.sqlite"`
- `MEDIA_DIR_NAME`: `"media_prod"`
- `SUPABASE_URL` / `SUPABASE_ANON_KEY` (when cloud enabled)
- `TRIAL_EXTEND_KEY_SALT` / `TRIAL_EXTEND_KEY_HASH` (salted SHA-256 of your secret extension key)
- `RAZORPAY_KEY_ID` (public key ID only, never `key_secret`)

## 4. Building Release APKs

### Dev QA Release APK
```powershell
flutter build apk --release --flavor dev -t lib/main_dev.dart --dart-define-from-file=config/dev.local.json
```
Output: `build/app/outputs/flutter-apk/app-dev-release.apk`

### Production Release APK (Direct Sharing)
```powershell
flutter build apk --release --flavor prod -t lib/main_prod.dart --dart-define-from-file=config/prod.local.json
```
Output: `build/app/outputs/flutter-apk/app-prod-release.apk`

For smaller per-ABI APKs:
```powershell
flutter build apk --release --split-per-abi --flavor prod -t lib/main_prod.dart --dart-define-from-file=config/prod.local.json
```

## 5. Customer Onboarding Summary (Quick Reference)
1. Share and install `app-prod-release.apk` on Android.
2. Open **StitchFlow** → 30-day Free Trial activates automatically on the **Welcome** screen.
3. Tap **Start Using StitchFlow** → enter Workshop Name & Billing Mode.
4. Manage Lots, Designs, Colours, Workers, Stock Issue/Return, Payments, and Reports 100% offline.
5. Upgrade to Starter / Professional / Business anytime in **Settings → Subscription & Plans**, or enter a Secret Extension Key if extending a trial.
