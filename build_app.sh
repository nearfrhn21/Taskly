#!/bin/bash
set -e

echo "🔨 Building NotchTask with Swift..."
swift build -c release

echo "📦 Creating NotchTask.app bundle..."
mkdir -p NotchTask.app/Contents/MacOS NotchTask.app/Contents/Resources
cp .build/release/NotchTask NotchTask.app/Contents/MacOS/NotchTask
cp Resources/Info.plist NotchTask.app/Contents/Info.plist
chmod +x NotchTask.app/Contents/MacOS/NotchTask

echo "🔏 Signing application bundle..."
codesign -s - --force --deep NotchTask.app

echo "✅ NotchTask.app is ready!"
echo "   To launch: open NotchTask.app"
