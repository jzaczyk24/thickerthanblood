#!/bin/bash
# Run from a disposable, clean checkout of the review branch.
set -eu
cd "$(dirname "$0")/../.."
git diff --quiet && git diff --cached --quiet || { echo 'Use a clean checkout'; exit 1; }
test ! -e assets/pt07
git apply --check docs/pt07/placement.patch
cp -R docs/pt07/art/native assets/pt07
git apply docs/pt07/placement.patch
