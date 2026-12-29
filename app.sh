#!/bin/sh
# Builds Morcego.app here, with all it needs inside. Needs Xcode, for the icon. With --universal, it
# also runs on Intel Macs.
set -eu
cd "$(dirname "$0")"
targets=$(uname -m | sed s/arm64/aarch64/)
[ "${1:-}" = --universal ] && targets="aarch64 x86_64"

# Linked with our own copies of the dongle's libraries instead of Homebrew's.
tools/libs.sh
trap 'rm -rf build/link' EXIT
rm -rf build/link build/morcego-*
mkdir -p build/link
cp build/libs/librtlsdr.0.dylib build/link/librtlsdr.dylib
for t in $targets; do blood build --release --target "$t-apple-darwin" -o "build/morcego-$t"; done

app=Morcego.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$app/Contents/Library/LaunchAgents" "$app/Contents/Frameworks" "$app/Contents/Resources/Licences"
lipo -create build/morcego-* -output "$app/Contents/MacOS/morcego"
cp build/libs/*.dylib "$app/Contents/Frameworks/"
# The command for Homebrew and Nix to link to. Through a link to the program itself, macOS wouldn't
# know that it is the app.
mkdir "$app/Contents/Resources/bin"
cat > "$app/Contents/Resources/bin/morcego" <<'SH'
#!/bin/sh
exec "$(dirname "$(dirname "$(dirname "$(realpath "$0")")")")/MacOS/morcego" "$@"
SH
chmod +x "$app/Contents/Resources/bin/morcego"
if otool -L "$app/Contents/MacOS/morcego" "$app"/Contents/Frameworks/* | grep -E "^[[:space:]]" | grep -vE "^[[:space:]]+(@executable_path|/usr/lib|/System)/"; then
    echo "the app still needs these from this Mac" >&2
    exit 1
fi
licences=$app/Contents/Resources/Licences
cp LICENSE "$licences/Morcego.txt"
cp licences/Leech.txt "$licences/"
cp build/libs/rtlsdr-COPYING "$licences/librtlsdr.txt"
cp build/libs/libusb-COPYING "$licences/libusb.txt"
cat licences/blood/LICENSE licences/blood/THIRD-PARTY-NOTICES.md licences/blood/UNICODE-LICENSE.txt > "$licences/Blood.txt"
xcrun actool assets/Morcego.icon --compile "$app/Contents/Resources" --app-icon Morcego --platform macosx \
    --minimum-deployment-target 15.0 --output-partial-info-plist /dev/null > /dev/null
cp assets/dock/awake.png assets/dock/asleep.png "$app/Contents/Resources/"
mkdir "$app/Contents/Resources/alternates"
cp assets/dock/alternates/*.png "$app/Contents/Resources/alternates/"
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
    <key>CFBundleDocumentTypes</key>
    <array><dict>
        <key>CFBundleTypeName</key><string>SigMF recording</string>
        <key>CFBundleTypeRole</key><string>Viewer</string>
        <key>LSHandlerRank</key><string>Alternate</string>
        <key>LSItemContentTypes</key><array><string>org.sigmf.metadata</string><string>org.sigmf.samples</string></array>
    </dict></array>
    <key>UTImportedTypeDeclarations</key>
    <array>
        <dict>
            <key>UTTypeIdentifier</key><string>org.sigmf.metadata</string>
            <key>UTTypeDescription</key><string>SigMF metadata</string>
            <key>UTTypeConformsTo</key><array><string>public.json</string></array>
            <key>UTTypeTagSpecification</key><dict><key>public.filename-extension</key><array><string>sigmf-meta</string></array></dict>
        </dict>
        <dict>
            <key>UTTypeIdentifier</key><string>org.sigmf.samples</string>
            <key>UTTypeDescription</key><string>SigMF samples</string>
            <key>UTTypeConformsTo</key><array><string>public.data</string></array>
            <key>UTTypeTagSpecification</key><dict><key>public.filename-extension</key><array><string>sigmf-data</string></array></dict>
        </dict>
    </array>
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
