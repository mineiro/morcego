#!/usr/bin/env bash
# Tries a release as someone new to it would, on a Mac with no dongle and none of our tools:
# try.sh DIR VERSION, with the disk image and the zip in DIR.
set -euo pipefail
dir=$(cd "${1:?usage: try.sh DIR VERSION}" && pwd)
version=${2:?usage: try.sh DIR VERSION}
cd "$dir"
for f in "Morcego-$version.dmg" "Morcego-$version.zip"; do shasum -a 256 -c "$f.sha256"; done

work=$(mktemp -d)
trap 'hdiutil detach -quiet "$work/disk" || true; rm -rf "$work"' EXIT
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$work/disk" "Morcego-$version.dmg"
[ "$(readlink "$work/disk/Applications")" = /Applications ]
ditto -x -k "Morcego-$version.zip" "$work/zip"

for app in "$work/disk/Morcego.app" "$work/zip/Morcego.app"; do
    codesign --verify --deep --strict "$app"
    # As if a browser had just downloaded it.
    spctl --assess --type execute --verbose "$app"
    xcrun stapler validate -q "$app"
    for icon in awake asleep alternates/{twilight,grape,echo,fuzz,blood}{,-asleep}; do
        [ -s "$app/Contents/Resources/$icon.png" ] || { echo "missing Dock icon: $icon" >&2; exit 1; }
    done
    said=$("$app/Contents/MacOS/morcego" --version)
    [ "$said" = "$version" ] || { echo "it says it is $said" >&2; exit 1; }
    ln -sf "$app/Contents/Resources/bin/morcego" "$work/morcego"
    [ "$("$work/morcego" --version)" = "$version" ] || { echo "the command doesn't work through a link" >&2; exit 1; }
    # Loads the dongle's libraries, and finds nothing.
    said=$("$app/Contents/MacOS/morcego" devices 2>&1 || true)
    case $said in *"no RTL-SDR dongle found"*) ;; *) echo "unexpected: $said" >&2; exit 1 ;; esac
done
echo "ok: Morcego $version runs on macOS $(sw_vers -productVersion), $(uname -m)"
