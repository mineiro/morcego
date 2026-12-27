#!/usr/bin/env bash
# Points Homebrew and Nix at the release of the version in package.blood. release.sh runs it; run it
# again if it stopped halfway. The release must match its checksum, attestation and signature first.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() { echo "$1" >&2; exit 1; }

repo=mineiro/morcego
tap=mineiro/homebrew-tap
team=Q6KH6YC652
version=$(sed -n 's/^ *version: "\(.*\)"$/\1/p' package.blood)
tag="v$version"
zip="Morcego-$version.zip"
[ -z "$(git status --porcelain)" ] || fail "commit or stash your changes first."
[ "$(git branch --show-current)" = main ] || fail "publish from main."
git fetch --quiet origin main
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || fail "main and origin/main differ. push or pull first."

dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
gh release download "$tag" -R "$repo" -D "$dir" -p "$zip" -p "$zip.sha256" || fail "$tag isn't published yet. follow it with: gh run watch"
(cd "$dir" && shasum -a 256 -c "$zip.sha256" >/dev/null) || fail "$zip doesn't match its checksum."
gh attestation verify "$dir/$zip" -R "$repo" --signer-workflow "$repo/.github/workflows/release.yml" >/dev/null || fail "$zip has no valid attestation."
ditto -x -k "$dir/$zip" "$dir/app"
codesign --verify --deep --strict -R="anchor apple generic and certificate leaf[subject.OU] = \"$team\"" "$dir/app/Morcego.app" || fail "$zip isn't signed by us."
spctl --assess --type execute "$dir/app/Morcego.app" || fail "macOS would refuse $zip."
sum=$(cut -d ' ' -f 1 "$dir/$zip.sha256")

mkdir -p nix
cat > nix/release.json <<EOF
{
  "version": "$version",
  "sha256": "$sum"
}
EOF
if [ -n "$(git status --porcelain nix/release.json)" ]; then
    # Nix only sees files git knows about.
    git add nix/release.json
    if command -v nix >/dev/null; then nix build --no-link --print-out-paths .#morcego; fi
    git commit -q -m "Publish $version to Nix" nix/release.json
    # Only the hash changed, and it was just checked.
    git push --no-verify origin main
fi

cat > "$dir/morcego.rb" <<EOF
cask "morcego" do
  version "$version"
  sha256 "$sum"

  url "https://github.com/$repo/releases/download/v#{version}/Morcego-#{version}.zip"
  name "Morcego"
  desc "Software-defined radio receiver"
  homepage "https://github.com/$repo"

  depends_on macos: :sequoia

  app "Morcego.app"
  binary "#{appdir}/Morcego.app/Contents/Resources/bin/morcego"

  uninstall launchctl: "app.morcego.login",
            quit:      "app.morcego"

  zap trash: "~/Library/Application Support/Morcego"
end
EOF
# The tap only takes signed commits, so this signs them as this repo does.
signing=(-c commit.gpgSign=true)
for key in gpg.format user.signingkey gpg.ssh.allowedSignersFile; do
    value=$(git config --get "$key" || true)
    if [ -n "$value" ]; then signing+=(-c "$key=$value"); fi
done
git clone -q "https://github.com/$tap.git" "$dir/tap"
mkdir -p "$dir/tap/Casks"
cp "$dir/morcego.rb" "$dir/tap/Casks/morcego.rb"
if [ -z "$(git -C "$dir/tap" status --porcelain)" ]; then
    echo "the cask is already at $version."
else
    git -C "$dir/tap" add Casks/morcego.rb
    git -C "$dir/tap" "${signing[@]}" commit -q -m "morcego $version"
    git -C "$dir/tap" push -q origin HEAD
fi
echo "Morcego $version is on GitHub, Homebrew and Nix."
