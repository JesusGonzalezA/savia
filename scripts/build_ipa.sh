#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

OUTPUT_DIR="$ROOT_DIR/build"
DERIVED_DIR="$OUTPUT_DIR/DerivedData"
PAYLOAD_DIR="$OUTPUT_DIR/Payload"
IPA_PATH="$OUTPUT_DIR/Savia.ipa"

echo "1/3 Regenerando proyecto Xcode..."
if command -v xcodegen >/dev/null 2>&1; then
  xcodegen generate --quiet
fi

echo "2/3 Compilando Savia (Release, iOS sin firma para SideStore/AltStore)..."
rm -rf "$PAYLOAD_DIR" "$IPA_PATH"
mkdir -p "$PAYLOAD_DIR"

xcodebuild build \
  -project Savia.xcodeproj \
  -scheme Savia \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED_DIR" \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  -quiet

APP_PATH="$DERIVED_DIR/Build/Products/Release-iphoneos/Savia.app"
if [ ! -d "$APP_PATH" ]; then
  echo "Error: no se encontró $APP_PATH" >&2
  exit 1
fi

echo "3/3 Empaquetando Savia.ipa..."
cp -R "$APP_PATH" "$PAYLOAD_DIR/Savia.app"
(cd "$OUTPUT_DIR" && zip -qry "$IPA_PATH" Payload)
rm -rf "$PAYLOAD_DIR"

SIZE=$(du -h "$IPA_PATH" | cut -f1)
echo "Listo: $IPA_PATH ($SIZE)"
echo "Envíalo a tu iPhone por AirDrop o iCloud Drive y ábrelo con SideStore o AltStore."
