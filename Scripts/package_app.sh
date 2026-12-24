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
# macOS ties the screen recording permission to the signature. Developer ID identifies the team and therefore
# survives new certificates, an Apple Development signature only matches one certificate, ad hoc only one build.
certificate() { security find-identity -v -p codesigning | awk -v kind="$1" 'index($0, kind) { print $2; exit }'; }
identity=${SIGN_IDENTITY:-$(certificate "Developer ID Application")}
identity=${identity:-$(certificate "Apple Development")}
codesign --force --options runtime --sign "${identity:--}" "$app"
codesign --verify --strict "$app"
