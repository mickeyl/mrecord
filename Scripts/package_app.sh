#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode=${1:-release}
swift build -c "$mode"
bin=$(swift build -c "$mode" --show-bin-path)
app=build/Bildfang.app
mkdir -p "$app/Contents/"{MacOS,Helpers,Resources}
cp "$bin/Bildfang" "$app/Contents/MacOS/"
cp "$bin/mrecord" "$app/Contents/Helpers/"
cp -R Resources/*.lproj "$app/Contents/Resources/"
cp LICENSE "$app/Contents/Resources/"
cp Resources/Info.plist "$app/Contents/"
if build=$(git rev-list --count HEAD 2>/dev/null); then
    /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $build" "$app/Contents/Info.plist"
fi
xcrun actool AppIcon.icon --compile "$app/Contents/Resources" --platform macosx --minimum-deployment-target 15.0 --app-icon AppIcon --output-partial-info-plist build/icon.plist
# macOS ties the screen recording permission to the signature. Developer ID identifies the team and therefore
# survives new certificates, an Apple Development signature only matches one certificate, ad hoc only one build.
certificate() { security find-identity -v -p codesigning | awk -v kind="$1" 'index($0, kind) { print $2; exit }'; }
identity=${SIGN_IDENTITY:-$(certificate "Developer ID Application")}
if [[ -n ${NOTARIZABLE:-} && -z $identity ]]; then
    echo "Notarization needs a Developer ID Application certificate." >&2
    exit 1
fi
identity=${identity:-$(certificate "Apple Development")}
# Notarization requires a secure timestamp, which needs the network. Local builds do without.
timestamp=--timestamp=none
if [[ -n ${NOTARIZABLE:-} ]]; then timestamp=--timestamp; fi
for code in "$app/Contents/Helpers/mrecord" "$app"; do
    codesign --force --options runtime "$timestamp" --sign "${identity:--}" "$code"
done
codesign --verify --deep --strict "$app"
