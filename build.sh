#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

BUILD_DIR="$ROOT/build"
APP_NAME="Cortado"
APP_BUNDLE="$BUILD_DIR/${APP_NAME}.app"
CONTENTS="$APP_BUNDLE/Contents"
MACOS="$CONTENTS/MacOS"
RESOURCES="$CONTENTS/Resources"

echo ">> swift build (release, universal)"
swift build -c release --arch arm64 --arch x86_64

BIN_PATH="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)"

echo ">> assembling $APP_BUNDLE"
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS" "$RESOURCES"

cp "$BIN_PATH/$APP_NAME" "$MACOS/$APP_NAME"
cp "$ROOT/Resources/Info.plist" "$CONTENTS/Info.plist"
cp "$ROOT/LICENSE" "$ROOT/THIRD-PARTY-NOTICES" "$RESOURCES/"

echo ">> rendering AppIcon.icns"
"$ROOT/tools/MakeIcon.swift" "$RESOURCES/AppIcon.icns"

echo ">> codesigning"
codesign --force --sign "${CODESIGN_IDENTITY:--}" "$APP_BUNDLE"

echo ""
echo "Built: $APP_BUNDLE"
echo "Install by dragging it to /Applications, then open it once from Finder."
