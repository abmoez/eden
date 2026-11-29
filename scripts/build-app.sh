#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."

echo "Building Project Eden (release)..."
swift build -c release --product ProjectEden

APP="build/ProjectEden.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp ".build/release/ProjectEden" "$APP/Contents/MacOS/ProjectEden"
cp "Resources/Info.plist" "$APP/Contents/Info.plist"
if [[ -f "Resources/AppIcon.icns" ]]; then
  cp "Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi
chmod +x "$APP/Contents/MacOS/ProjectEden"
codesign --force --sign - "$APP"
echo "Built $APP"
