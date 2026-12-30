#!/usr/bin/env bash
# Checks the packaged Dock icons in an isolated test app. Run after ./app.sh; never launches Morcego.app
# or touches app.morcego's defaults: the test uses its own unique defaults domain and deletes it.
set -euo pipefail
cd "$(dirname "$0")/.."
res=Morcego.app/Contents/Resources
for icon in awake asleep alternates/{twilight,grape,echo,fuzz,blood}{,-asleep}; do
    [ -s "$res/$icon.png" ] || { echo "missing $res/$icon.png; run ./app.sh first" >&2; exit 1; }
done
work=$(mktemp -d "${TMPDIR:-/tmp}/morcego-icons.XXXXXX")
domain="app.morcego.iconcheck.$(uuidgen | tr '[:upper:]' '[:lower:]')"
trap 'rm -rf "$work"; defaults delete "$domain" >/dev/null 2>&1 || true; rm -f "$HOME/Library/Preferences/$domain.plist"' EXIT
app=$work/IconCheck.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/alternates" "$work/tmp" "$work/modules"
cp "$res/awake.png" "$res/asleep.png" "$app/Contents/Resources/"
cp "$res"/alternates/*.png "$app/Contents/Resources/alternates/"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleIdentifier</key><string>$domain</string>
<key>CFBundleExecutable</key><string>icon-check</string><key>CFBundlePackageType</key><string>APPL</string></dict></plist>
PLIST
xcrun clang -fobjc-arc -fmodules -fmodules-cache-path="$work/modules" -mmacosx-version-min=15.0 \
    -framework AppKit -framework ServiceManagement -I native \
    tools/check-icons.m tools/check-dialogs.m native/dialogs_macos.m native/about_macos.m native/dock_macos.m native/window_log_macos.m native/gestures_macos.m native/login_macos.m \
    -o "$app/Contents/MacOS/icon-check"
env TMPDIR="$work/tmp" "$app/Contents/MacOS/icon-check"
if [ "${1:-}" = --dialogs ]; then
    env TMPDIR="$work/tmp" "$app/Contents/MacOS/icon-check" dialogs
fi
