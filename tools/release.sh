#!/usr/bin/env bash
# Releases a version everywhere: release.sh 0.2.0. Checks everything here first, then pushes the tag
# that makes GitHub build, sign and publish it, waits, and points Homebrew and Nix at it.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() { echo "$1" >&2; exit 1; }

repo=mineiro/morcego
(( $# == 1 || $# == 2 )) || fail 'usage: release.sh VERSION [NAME]'
version=$1
tag="v$version"
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "$version isn't a version like 0.2.0."
title=$tag
if (( $# == 2 )); then
    [[ $2 =~ [^[:space:]] && ! $2 =~ [[:cntrl:]] ]] || fail "give the release a nonempty, single-line name."
    title="$tag — $2"
fi
[ -z "$(git status --porcelain)" ] || fail "commit or stash your changes first."
[ "$(git branch --show-current)" = main ] || fail "releases are made from main."
git fetch --quiet --tags origin main
[ -z "$(git rev-list HEAD..origin/main)" ] || fail "origin/main has commits you don't. pull first."
! git rev-parse --quiet --verify "refs/tags/$tag" >/dev/null || fail "$tag exists already."

sed -i '' "s/^    version: \".*\"$/    version: \"$version\"/" package.blood
sed -i '' "s/^priv const VERSION: str = \".*\"$/priv const VERSION: str = \"$version\"/" main.blood
tools/check.sh
tools/audit.sh
./app.sh --universal
[ "$(Morcego.app/Contents/MacOS/morcego --version)" = "$version" ] || fail "the app doesn't say it is $version."

if [ -n "$(git status --porcelain)" ]; then git commit -q -m "Release $version" package.blood main.blood; fi
git tag -a "$tag" -m "$title"
# The checks just ran on this commit.
git push --no-verify --atomic origin main "$tag"

echo "pushed $tag. GitHub builds it now, and Apple checks it, which takes a few minutes."
run=
for _ in {1..30}; do
    run=$(gh run list -R "$repo" --workflow release.yml --branch "$tag" --limit 1 --json databaseId --jq '.[0].databaseId // empty')
    [ -z "$run" ] || break
    sleep 2
done
[ -n "$run" ] || fail "GitHub didn't start. look there, and run tools/publish.sh once it is done."
gh run watch "$run" -R "$repo" --exit-status --compact || fail "it failed. see: gh run view $run --log-failed"
tools/publish.sh
