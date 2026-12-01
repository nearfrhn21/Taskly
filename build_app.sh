#!/bin/bash
set -e

echo "🔨 Building Taskly with Swift..."
swift build -c release

echo "📦 Creating Taskly.app bundle..."
mkdir -p Taskly.app/Contents/MacOS Taskly.app/Contents/Resources
cp .build/release/Taskly Taskly.app/Contents/MacOS/Taskly
cp Resources/Info.plist Taskly.app/Contents/Info.plist
chmod +x Taskly.app/Contents/MacOS/Taskly

echo "🔏 Signing application bundle..."
codesign -s - --force --deep Taskly.app

echo "✅ Taskly.app is ready!"
echo "   To launch: open Taskly.app"
