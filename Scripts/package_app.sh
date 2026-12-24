#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:-release}
swift build -c "$mode"
bin=$(swift build -c "$mode" --show-bin-path)
app=build/Bildfang.app
mkdir -p "$app/Contents/"{MacOS,Resources}
cp "$bin/Bildfang" "$app/Contents/MacOS/"
cp "$bin/mrecord" build/
cp -R Resources/*.lproj "$app/Contents/Resources/"
cp Resources/Info.plist "$app/Contents/"
xcrun actool AppIcon.icon --compile "$app/Contents/Resources" --platform macosx --minimum-deployment-target 15.0 --app-icon AppIcon --output-partial-info-plist build/icon.plist
# macOS ties the screen recording permission to the signature. Ad hoc signatures change with every build.
identity=${SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk '/Apple Development/ { print $2; exit }')}
codesign --force --sign "${identity:--}" "$app"
codesign --verify --strict "$app"
