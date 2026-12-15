#!/usr/bin/env bash
set -euo pipefail

# Build all StitchFlow targets supported on macOS or Linux.
# Usage:
#   ./scripts/build_all.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

flutter pub get
flutter gen-l10n
flutter analyze --fatal-infos

OS="$(uname -s)"
TARGET_FILE="lib/main.dart"
CONFIG_FILE="config/prod.local.json"

# Android APK (any OS with Android SDK)
flutter build apk --release -t "$TARGET_FILE" --dart-define-from-file="$CONFIG_FILE"
"$SCRIPT_DIR/build_web.sh"

if [[ "$OS" == "Darwin" ]]; then
  "$SCRIPT_DIR/build_macos.sh"
  "$SCRIPT_DIR/build_ios.sh" nocodesign
elif [[ "$OS" == "Linux" ]]; then
  "$SCRIPT_DIR/build_linux.sh"
fi

echo "[OK] Completed supported builds on $OS under build/releases/prod/"
