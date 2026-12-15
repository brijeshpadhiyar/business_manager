# StitchFlow — Build Commands (All Platforms)

Complete run and build commands for **Android**, **Windows**, **iOS**, **macOS**, **Linux**, and **Web** using the unified single-flavor (`prod` default) configuration.

---

## Quick Script Launchers (`scripts/`)

Pre-built automation scripts live in [scripts/](file:///c:/apps/business_manager/scripts) and package timestamped outputs under `build/releases/prod/`:

| Platform | Windows (PowerShell) | macOS / Linux (Bash) |
| :--- | :--- | :--- |
| **All Supported Targets** | `.\scripts\build_all.ps1` | `./scripts/build_all.sh` |
| **Android APK** | `.\build_apk.bat` (or `.\build_apk.bat release -AllowDebugSigning` for local QA without keystore) | `flutter build apk --release -t lib/main.dart --dart-define-from-file=config/prod.local.json` |
| **Android AAB** | `.\scripts\build_aab.ps1` | — |
| **Windows (`.exe`)** | `.\scripts\build_windows.ps1` | *(Windows host only)* |
| **Web** | `.\scripts\build_web.ps1` | `./scripts/build_web.sh` |
| **iOS** | *(macOS host only)* | `./scripts/build_ios.sh` (`ipa`, `nocodesign`, or `debug`) |
| **macOS** | *(macOS host only)* | `./scripts/build_macos.sh` |
| **Linux** | *(Linux host only)* | `./scripts/build_linux.sh` |

---

## 0. One-Time Setup & Pre-Build Checks

1. Create the local config file (if not already present — `*.local.json` files are gitignored):
   ```powershell
   Copy-Item config\prod.example.json config\prod.local.json
   ```
   Fill in `SUPABASE_URL` and `SUPABASE_ANON_KEY` (and Google client IDs / Trial Extend / Razorpay keys if used).

2. Run dependencies, localization, codegen, and verification checks from the project root:
   ```powershell
   flutter pub get
   flutter gen-l10n
   dart run build_runner build --delete-conflicting-outputs
   flutter analyze --fatal-infos
   flutter test
   ```

---

## Configuration Overview (Single Default Flavor)

| Setting | Value |
| :--- | :--- |
| Entry point | `lib/main.dart` (default — `-t` optional) |
| Config file (`--dart-define-from-file`) | `config/prod.local.json` |
| Android Application ID / Apple Bundle ID | `com.brijesh.stitchflow` |
| SQLite database | `business_manager_prod.sqlite` |
| Media folder | `media_prod/` |
| `--flavor` flag | Not required (single default flavor) |

> **Debug Logs:** `AppLogger` and the Flutter debug banner are automatically enabled in `flutter run` debug mode (`kDebugMode`) and strictly disabled in `--release` builds.

---

## 1. Android (`.apk` / `.aab`)

**Prerequisites:** Android SDK. For signed release builds (`apk` / `aab`), copy `android/key.properties.example` to `android/key.properties` and configure your upload keystore.

### Shortcut Batch Script (Windows)
```powershell
# Signed Release APK (requires android/key.properties)
.\build_apk.bat

# Local QA Release APK signed with debug keystore (when android/key.properties is not ready)
.\build_apk.bat release -AllowDebugSigning

# Debug APK
.\build_apk.bat debug
```

### Direct Flutter Commands
```powershell
# Run on connected phone / emulator (debug mode)
flutter run --dart-define-from-file=config/prod.local.json

# Release APK (requires android/key.properties)
flutter build apk --release --dart-define-from-file=config/prod.local.json

# Local QA Release APK without android/key.properties
flutter build apk --release --dart-define-from-file=config/prod.local.json --dart-define=ALLOW_DEBUG_SIGNING=true

# Smaller per-ABI APKs (arm64-v8a fits most modern Android phones)
flutter build apk --release --split-per-abi --dart-define-from-file=config/prod.local.json

# Play Store App Bundle (.aab — always requires android/key.properties)
flutter build appbundle --release --dart-define-from-file=config/prod.local.json
```

- **APK output:** `build\app\outputs\flutter-apk\app-release.apk`
- **AAB output:** `build\app\outputs\bundle\release\app-release.aab`

---

## 2. Windows (`.exe`)

**Prerequisites:**
1. **Visual Studio 2022** with the **"Desktop development with C++"** workload (`flutter doctor` must pass for Visual Studio).

### Commands (PowerShell)
```powershell
# Run locally in debug mode
flutter run -d windows --dart-define-from-file=config/prod.local.json

# Build Release .exe
flutter build windows --release --dart-define-from-file=config/prod.local.json

# Optional Debug .exe build
flutter build windows --debug --dart-define-from-file=config/prod.local.json
```

- **Release output:** `build\windows\x64\runner\Release\` (`StitchFlow.exe`, required `.dll` files, and `data\` folder).
- **Distribution note:** Always copy or zip the **entire `Release\` folder**; `StitchFlow.exe` cannot run alone without its DLLs and `data\` directory.
- **App data location:** `%APPDATA%\com.brijesh\StitchFlow\`

---

## 3. Web

```bash
# Run locally in Chrome
flutter run -d chrome --dart-define-from-file=config/prod.local.json

# Build Release Web bundle
flutter build web --release --dart-define-from-file=config/prod.local.json
```

- **Output:** `build/web/` (deployable to any static host).

---

## 4. iOS (macOS host required)

```bash
# Run on Simulator / iPhone
flutter run --dart-define-from-file=config/prod.local.json

# Unsigned .app build verification
flutter build ios --release --no-codesign --dart-define-from-file=config/prod.local.json

# Signed IPA (TestFlight / App Store)
flutter build ipa --release --dart-define-from-file=config/prod.local.json
```

- **Output:** `build/ios/ipa/*.ipa` (or `build/ios/iphoneos/Runner.app` for `--no-codesign`).

---

## 5. macOS (macOS host required)

```bash
flutter run -d macos --dart-define-from-file=config/prod.local.json
flutter build macos --release --dart-define-from-file=config/prod.local.json
```

- **Output:** `build/macos/Build/Products/Release/StitchFlow.app`

---

## 6. Linux (Linux host required)

**Prerequisites:** `clang cmake ninja-build pkg-config libgtk-3-dev libsecret-1-dev`

```bash
flutter run -d linux --dart-define-from-file=config/prod.local.json
flutter build linux --release --dart-define-from-file=config/prod.local.json
```

- **Output:** `build/linux/x64/release/bundle/`

---

## 7. Overriding Version & Build Number

```powershell
flutter build windows --release --dart-define-from-file=config/prod.local.json --build-name=2.0.0 --build-number=7
```

---

## 8. Adding Another Flavor Later (e.g. `staging` or `dev`)

The codebase preserves `AppFlavor`, `AppConfig`, `AppIdentity`, backup flavor checks, and storage namespaces (`sf_<flavor>_*`), so adding a second flavor later only requires:
1. Adding the new factory/case in `lib/core/config/app_flavor.dart` and `lib/core/config/app_config.dart` (plus an optional `lib/main_<flavor>.dart` if desired).
2. Adding `config/<flavor>.example.json` and `config/<flavor>.local.json` with a distinct `APP_FLAVOR`, `DATABASE_NAME`, `MEDIA_DIR_NAME`, and `SUPABASE_URL`.
3. Adding `flavorDimensions += "environment"` and `productFlavors` in `android/app/build.gradle.kts` (and matching Xcode schemes if building iOS/macOS flavors).
