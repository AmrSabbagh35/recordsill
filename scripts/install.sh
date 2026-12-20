#!/bin/zsh
# Builds the app, installs it in /Applications and starts it.
set -euo pipefail
cd "${0:A:h}/.."

# macOS caches a widget's sizes and description per build number, so each
# install needs a new one or the widget gallery keeps showing the old list.
build_number=$(date +%Y%m%d.%H%M%S)

xcodegen generate --quiet
xcodebuild -project SpotifyWidget.xcodeproj -scheme SpotifyWidget -configuration Release \
  -derivedDataPath build -quiet CURRENT_PROJECT_VERSION="$build_number" build

built="build/Build/Products/Release/SpotifyWidget.app"
installed="/Applications/SpotifyWidget.app"
codesign --verify --deep --strict "$built"

# Stop the widget process as well as the app. macOS keeps it running across
# installs, and rejects everything it draws once the build number has changed.
# Remove the old copy first so macOS cannot start it again.
# Copy first and swap last, so macOS is without the app only for an instant.
staged="/Applications/.SpotifyWidget.new"
rm -rf "$staged"
ditto "$built" "$staged"
# KILL, because a normal quit asks macOS to redraw the widgets, and redraws
# during the swap fail. macOS can still log a few failures of its own here.
pkill -KILL -x SpotifyWidget || true
rm -rf "$installed"
widget_process="$installed/Contents/PlugIns/SpotifyWidgetExtension.appex/"
pkill -f "$widget_process" || true
while pgrep -f "$widget_process" >/dev/null; do sleep 0.1; done
mv "$staged" "$installed"

# The build registers its own copy with macOS, which would offer the widget
# twice. Forget that copy and register the installed one.
lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
"$lsregister" -u "$PWD/$built" || true
rm -rf "$built"
"$lsregister" -f "$installed"

open "$installed"
echo "Installed $installed"
