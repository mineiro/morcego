#!/bin/sh
# Builds Morcego.app here, with all it needs inside. Needs Xcode, for the icon.
set -eu
cd "$(dirname "$0")"
blood build --release
tools/libs.sh

app=Morcego.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$app/Contents/Library/LaunchAgents" "$app/Contents/Frameworks" "$app/Contents/Resources/Licences"
cp morcego "$app/Contents/MacOS/morcego"
cp build/libs/*.dylib "$app/Contents/Frameworks/"
homebrew=$(otool -L morcego | awk '/librtlsdr/ { print $1 }')
install_name_tool -change "$homebrew" @executable_path/../Frameworks/librtlsdr.0.dylib "$app/Contents/MacOS/morcego" 2> /dev/null
if otool -L "$app/Contents/MacOS/morcego" "$app"/Contents/Frameworks/* | grep -E "^\s" | grep -vE "^\s+(@executable_path|/usr/lib|/System)/"; then
    echo "the app still needs these from this Mac" >&2
    exit 1
fi
licences=$app/Contents/Resources/Licences
blood_home=$HOME/.blood/toolchains/v$(blood --version | awk '{ print $2 }')
cp LICENSE "$licences/Morcego.txt"
cp build/libs/rtlsdr-COPYING "$licences/librtlsdr.txt"
cp build/libs/libusb-COPYING "$licences/libusb.txt"
cat "$blood_home/LICENSE" "$blood_home/THIRD-PARTY-NOTICES.md" "$blood_home/UNICODE-LICENSE.txt" > "$licences/Blood.txt"
xcrun actool assets/Morcego.icon --compile "$app/Contents/Resources" --app-icon Morcego --platform macosx \
    --minimum-deployment-target 15.0 --output-partial-info-plist /dev/null > /dev/null
for art in awake awake-dim; do
    sips -Z 256 "assets/dock/$art.png" --out "$app/Contents/Resources/$art.png" > /dev/null
done
version=$(sed -n 's/^ *version: "\(.*\)"$/\1/p' package.blood)
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Morcego</string>
    <key>CFBundleIdentifier</key><string>app.morcego</string>
    <key>CFBundleExecutable</key><string>morcego</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$version</string>
    <key>CFBundleVersion</key><string>$version</string>
    <key>CFBundleIconFile</key><string>Morcego</string>
    <key>CFBundleIconName</key><string>Morcego</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.music</string>
    <key>LSMinimumSystemVersion</key><string>15.0</string>
    <key>NSHumanReadableCopyright</key><string>© 2026 José Tiburcio Ribeiro Netto. Free software under the GNU GPL, version 3 or later.</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
# What the Mac runs at login, if the user wants it to.
cat > "$app/Contents/Library/LaunchAgents/app.morcego.login.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key><string>app.morcego.login</string>
    <key>BundleProgram</key><string>Contents/MacOS/morcego</string>
    <key>ProgramArguments</key><array><string>morcego</string><string>login</string><string>now</string></array>
    <key>AssociatedBundleIdentifiers</key><array><string>app.morcego</string></array>
    <key>LimitLoadToSessionType</key><string>Aqua</string>
    <key>RunAtLoad</key><true/>
    <key>AbandonProcessGroup</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$app"/Contents/Frameworks/*
codesign --force --sign - "$app"
echo "built $app"
