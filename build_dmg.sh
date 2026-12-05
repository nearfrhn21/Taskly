#!/bin/bash
set -euo pipefail

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist 2>/dev/null || echo "1.0.0")
APP_NAME="Taskly"
DMG_NAME="${APP_NAME}-${VERSION}.dmg"
DIST_DIR="dist"
STAGING_DIR="/tmp/${APP_NAME}-dmg-staging"
BUNDLE_PATH="${STAGING_DIR}/${APP_NAME}.app"

# Pass --disable-sandbox when running inside restricted sandboxes
EXTRA_SWIFT_FLAGS=()
for arg in "$@"; do
    if [ "$arg" = "--disable-sandbox" ]; then
        EXTRA_SWIFT_FLAGS+=("--disable-sandbox")
    fi
done

echo "🔨 Building Universal ${APP_NAME} v${VERSION} (Apple Silicon + Intel)..."
swift build -c release --triple arm64-apple-macosx ${EXTRA_SWIFT_FLAGS[@]+"${EXTRA_SWIFT_FLAGS[@]}"}
swift build -c release --triple x86_64-apple-macosx ${EXTRA_SWIFT_FLAGS[@]+"${EXTRA_SWIFT_FLAGS[@]}"}

ARM_BIN=".build/arm64-apple-macosx/release/${APP_NAME}"
X86_BIN=".build/x86_64-apple-macosx/release/${APP_NAME}"

echo "📦 Assembling ${APP_NAME}.app bundle..."
rm -rf "$STAGING_DIR"
mkdir -p "${BUNDLE_PATH}/Contents/MacOS" "${BUNDLE_PATH}/Contents/Resources" "${DIST_DIR}"

lipo -create "$ARM_BIN" "$X86_BIN" -output "${BUNDLE_PATH}/Contents/MacOS/${APP_NAME}"
strip -x "${BUNDLE_PATH}/Contents/MacOS/${APP_NAME}"
cp Resources/Info.plist "${BUNDLE_PATH}/Contents/Info.plist"
chmod +x "${BUNDLE_PATH}/Contents/MacOS/${APP_NAME}"

if [ -d "Icons" ]; then
    cp -R Icons "${BUNDLE_PATH}/Contents/Resources/Icons"
    find "${BUNDLE_PATH}/Contents/Resources/Icons" \( -name ".gitkeep" -o -name "README.md" \) -delete

    if [ -f "Icons/AppIcon/AppIcon.png" ]; then
        ICONSET_DIR="/tmp/${APP_NAME}.iconset"
        rm -rf "$ICONSET_DIR"
        mkdir -p "$ICONSET_DIR"
        sips -z 16 16     Icons/AppIcon/AppIcon.png --out "$ICONSET_DIR/icon_16x16.png" >/dev/null
        sips -z 32 32     Icons/AppIcon/AppIcon.png --out "$ICONSET_DIR/icon_16x16@2x.png" >/dev/null
        sips -z 32 32     Icons/AppIcon/AppIcon.png --out "$ICONSET_DIR/icon_32x32.png" >/dev/null
        sips -z 64 64     Icons/AppIcon/AppIcon.png --out "$ICONSET_DIR/icon_32x32@2x.png" >/dev/null
        sips -z 128 128   Icons/AppIcon/AppIcon.png --out "$ICONSET_DIR/icon_128x128.png" >/dev/null
        sips -z 256 256   Icons/AppIcon/AppIcon.png --out "$ICONSET_DIR/icon_128x128@2x.png" >/dev/null
        sips -z 256 256   Icons/AppIcon/AppIcon.png --out "$ICONSET_DIR/icon_256x256.png" >/dev/null
        sips -z 512 512   Icons/AppIcon/AppIcon.png --out "$ICONSET_DIR/icon_256x256@2x.png" >/dev/null
        sips -z 512 512   Icons/AppIcon/AppIcon.png --out "$ICONSET_DIR/icon_512x512.png" >/dev/null
        sips -z 1024 1024 Icons/AppIcon/AppIcon.png --out "$ICONSET_DIR/icon_512x512@2x.png" >/dev/null
        iconutil -c icns "$ICONSET_DIR" -o "${BUNDLE_PATH}/Contents/Resources/AppIcon.icns"
        rm -rf "$ICONSET_DIR"
    fi
fi

echo "🔏 Signing ${APP_NAME}.app..."
codesign -s - --force --deep "${BUNDLE_PATH}"
codesign --verify --deep --strict "${BUNDLE_PATH}"
lipo -info "${BUNDLE_PATH}/Contents/MacOS/${APP_NAME}"

# Add Applications symlink so users can drag Taskly.app straight into Applications
ln -s /Applications "${STAGING_DIR}/Applications"

echo "💿 Creating ${DIST_DIR}/${DMG_NAME}..."
rm -f "${DIST_DIR}/${DMG_NAME}"
hdiutil create \
    -volname "${APP_NAME}" \
    -srcfolder "${STAGING_DIR}" \
    -ov \
    -format UDZO \
    "${DIST_DIR}/${DMG_NAME}"

rm -rf "$STAGING_DIR"

echo "✅ Ready: ${DIST_DIR}/${DMG_NAME}"
ls -lh "${DIST_DIR}/${DMG_NAME}"
