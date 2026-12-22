#!/bin/zsh
# Builds the app for Apple silicon and Intel and packs it as
# build/Recordsill.zip, with a checksum beside it. Installs nothing.
set -euo pipefail
cd "${0:A:h}/.."

# macOS remembers a widget list per build number, so each build needs a new one.
build_number=$(date -u +%Y%m%d.%H%M%S)

xcodegen generate --quiet
xcodebuild -project Recordsill.xcodeproj -scheme Recordsill -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath build/package -quiet \
  CURRENT_PROJECT_VERSION="$build_number" build

app="build/package/Build/Products/Release/Recordsill.app"
codesign --verify --deep --strict "$app"
for binary in "$app/Contents/MacOS/Recordsill" "$app"/Contents/PlugIns/*.appex/Contents/MacOS/*; do
  archs=$(lipo -archs "$binary")
  [[ $archs == *arm64* && $archs == *x86_64* ]] || { echo "$binary only has: $archs" >&2; exit 1; }
  if codesign -d --entitlements - "$binary" 2>/dev/null | grep -q get-task-allow; then
    echo "$binary allows debuggers, so it is not a release build" >&2; exit 1
  fi
done

rm -f build/Recordsill.zip
ditto -c -k --keepParent "$app" build/Recordsill.zip
(cd build && shasum -a 256 Recordsill.zip > Recordsill.zip.sha256)

echo "Packed build/Recordsill.zip, version $(defaults read "$PWD/$app/Contents/Info" CFBundleShortVersionString)"
