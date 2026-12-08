#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: ./deploy/build-macos.sh [MODE]

Modes:
  --release       (default) Build Release isubscribe.app and zip it to
                  app/build/macos/Build/Products/Release/iSubscribe-macos.zip
  --debug         Build Debug isubscribe.app and zip it alongside the .app
  --profile       Build Profile isubscribe.app and zip it alongside the .app
  --run           Build and launch the Release app on this Mac
  --open-xcode    Run codegen/l10n and open app/macos/Runner.xcworkspace in Xcode
  -h, --help      Show this help message
EOF
}

MODE="${1:---release}"
case "$MODE" in
  -h|--help)
    usage
    exit 0
    ;;
  --release|--debug|--profile|--run|--open-xcode)
    ;;
  *)
    echo "[ERROR] Unknown mode: $MODE" >&2
    usage
    exit 1
    ;;
esac

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "[ERROR] macOS builds require macOS with Xcode installed." >&2
  exit 1
fi

if ! command -v flutter >/dev/null 2>&1; then
  for candidate in \
    "$HOME/development/flutter/bin" \
    "$HOME/flutter/bin" \
    "/opt/homebrew/share/flutter/bin" \
    "/usr/local/share/flutter/bin"
  do
    if [[ -x "$candidate/flutter" ]]; then
      export PATH="$candidate:$PATH"
      break
    fi
  done
fi

if ! command -v flutter >/dev/null 2>&1; then
  echo "[ERROR] 'flutter' command not found in PATH." >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
APP_DIR="$ROOT_DIR/app"

if [[ ! -f "$APP_DIR/pubspec.yaml" ]]; then
  echo "[ERROR] Could not find Flutter project at '$APP_DIR'." >&2
  exit 1
fi

cd "$APP_DIR"

echo "[1/4] Resolving dependencies (offline-first)..."
if ! flutter pub get --offline; then
  echo "[1/4] Offline cache miss, falling back to online flutter pub get..."
  flutter pub get
fi

echo "[2/4] Generating localizations (flutter gen-l10n)..."
flutter gen-l10n

echo "[3/4] Running Drift codegen (build_runner)..."
dart run build_runner build --delete-conflicting-outputs

case "$MODE" in
  --open-xcode)
    echo "[4/4] Opening Xcode workspace..."
    open macos/Runner.xcworkspace
    ;;
  --run)
    echo "[4/4] Building & launching Release on this Mac..."
    flutter run -d macos --release --no-pub
    ;;
  --release|--debug|--profile)
    BUILD_MODE="${MODE#--}"
    case "$BUILD_MODE" in
      release) CONFIG_DIR="Release"; ZIP_NAME="iSubscribe-macos.zip" ;;
      debug) CONFIG_DIR="Debug"; ZIP_NAME="iSubscribe-macos-debug.zip" ;;
      profile) CONFIG_DIR="Profile"; ZIP_NAME="iSubscribe-macos-profile.zip" ;;
    esac
    echo "[4/4] Building ${CONFIG_DIR} macOS app..."
    flutter build macos "--$BUILD_MODE" --no-pub
    APP_BUNDLE="$APP_DIR/build/macos/Build/Products/$CONFIG_DIR/isubscribe.app"
    OUT_ZIP="$APP_DIR/build/macos/Build/Products/$CONFIG_DIR/$ZIP_NAME"
    if [[ -d "$APP_BUNDLE" ]]; then
      rm -f "$OUT_ZIP"
      ditto -c -k --keepParent "$APP_BUNDLE" "$OUT_ZIP"
      echo ""
      echo "[SUCCESS] macOS app & zip generated:"
      echo "  App: $APP_BUNDLE"
      echo "  Zip: $OUT_ZIP"
    else
      echo "[ERROR] Expected app bundle not found at $APP_BUNDLE" >&2
      exit 1
    fi
    ;;
esac
