#!/usr/bin/env bash
# Checks, tests and lints the code. Needs no dongle, but Homebrew's librtlsdr. The pre-push hook and GitHub both run this.
set -euo pipefail
cd "$(dirname "$0")/.."

blood pkg fetch
blood check
blood test
blood lint
if ! git diff --quiet -- package.lock; then
    echo "package.lock changed. commit it." >&2
    exit 1
fi
