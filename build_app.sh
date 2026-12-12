#!/bin/bash
set -e

echo "🔨 Building Taskly with Swift..."
swift build -c release

echo "📦 Creating Taskly.app bundle..."
mkdir -p Taskly.app/Contents/MacOS Taskly.app/Contents/Resources
cp .build/release/Taskly Taskly.app/Contents/MacOS/Taskly
strip -x Taskly.app/Contents/MacOS/Taskly
cp Resources/Info.plist Taskly.app/Contents/Info.plist
chmod +x Taskly.app/Contents/MacOS/Taskly

# Bundle custom Icons/ folder if present
if [ -d "Icons" ]; then
    rm -rf Taskly.app/Contents/Resources/Icons
    cp -R Icons Taskly.app/Contents/Resources/Icons
    find Taskly.app/Contents/Resources/Icons \( -name ".gitkeep" -o -name "README.md" \) -delete

    # Use prebuilt AppIcon.icns or auto-compile Icons/AppIcon/AppIcon.png (1024x1024) into AppIcon.icns
    if [ -f "Icons/AppIcon/AppIcon.icns" ]; then
        echo "🎨 Bundling Icons/AppIcon/AppIcon.icns..."
        cp Icons/AppIcon/AppIcon.icns Taskly.app/Contents/Resources/AppIcon.icns
    elif [ -f "Icons/AppIcon/AppIcon.png" ]; then
        echo "🎨 Generating AppIcon.icns from Icons/AppIcon/AppIcon.png..."
        ICONSET_DIR="/tmp/Taskly.iconset"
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
        iconutil -c icns "$ICONSET_DIR" -o Taskly.app/Contents/Resources/AppIcon.icns
        rm -rf "$ICONSET_DIR"
    fi
fi

echo "🔏 Signing application bundle..."
codesign -s - --force --deep Taskly.app
touch Taskly.app

echo "✅ Taskly.app is ready!"
echo "   To launch: open Taskly.app"
