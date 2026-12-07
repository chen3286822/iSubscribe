#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: ./deploy/build-ios.sh [MODE]

Modes:
  --no-codesign   (default) Build unsigned Release Runner.app and package Payload into
                  app/build/ios/iphoneos/iSubscribe-unsigned.ipa (for AltStore/SideStore/manual signing)
  --ipa           Build signed Release .ipa using Xcode signing configuration (requires Apple Team)
  --run           Build and run Release directly on a connected iPhone
  --open-xcode    Run codegen/l10n and open app/ios/Runner.xcworkspace in Xcode
  -h, --help      Show this help message
EOF
}

MODE="${1:---no-codesign}"
case "$MODE" in
  -h|--help)
    usage
    exit 0
    ;;
  --no-codesign|--ipa|--run|--open-xcode)
    ;;
  *)
    echo "[ERROR] Unknown mode: $MODE" >&2
    usage
    exit 1
    ;;
esac

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "[ERROR] iOS builds require macOS with Xcode installed." >&2
  exit 1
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
    open ios/Runner.xcworkspace
    ;;
  --run)
    echo "[4/4] Building & installing Release onto connected iPhone..."
    flutter run --release --no-pub
    ;;
  --ipa)
    echo "[4/4] Building signed Release IPA..."
    flutter build ipa --release --no-pub
    echo ""
    echo "[SUCCESS] Signed IPA generated under:"
    echo "  $APP_DIR/build/ios/ipa/"
    ;;
  --no-codesign)
    echo "[4/4] Building unsigned Release iOS app..."
    flutter build ios --release --no-codesign --no-pub
    APP_BUNDLE="$APP_DIR/build/ios/iphoneos/Runner.app"
    OUT_IPA="$APP_DIR/build/ios/iphoneos/iSubscribe-unsigned.ipa"
    if [[ -d "$APP_BUNDLE" ]]; then
      TMP_STAGE="$(mktemp -d)"
      trap 'rm -rf "$TMP_STAGE"' EXIT
      mkdir -p "$TMP_STAGE/Payload"
      cp -R "$APP_BUNDLE" "$TMP_STAGE/Payload/Runner.app"
      rm -f "$OUT_IPA"
      (cd "$TMP_STAGE" && zip -qry "$OUT_IPA" Payload)
      echo ""
      echo "[SUCCESS] Unsigned iOS app & IPA generated:"
      echo "  App: $APP_BUNDLE"
      echo "  IPA: $OUT_IPA"
      echo "Tip: Use AltStore/SideStore to install the unsigned IPA, or re-run with '--ipa' / '--open-xcode' after setting your Team in Xcode."
    else
      echo "[ERROR] Expected app bundle not found at $APP_BUNDLE" >&2
      exit 1
    fi
    ;;
esac
