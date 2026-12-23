#!/usr/bin/env bash
# Downloads Godot (checksum verified), puts it on PATH for later workflow steps
# and imports the project once.
set -euo pipefail

version="4.8-stable"
zip="Godot_v${version}_linux.x86_64.zip"
url="https://github.com/godotengine/godot/releases/download/${version}"
dir="${RUNNER_TEMP:?}/godot"

mkdir -p "$dir"
cd "$dir"
curl -sSfL --retry 3 -O "$url/$zip"
curl -sSfL --retry 3 -O "$url/SHA512-SUMS.txt"
grep " $zip\$" SHA512-SUMS.txt | sha512sum -c -
unzip -oq "$zip"
mv "Godot_v${version}_linux.x86_64" godot
echo "$dir" >> "${GITHUB_PATH:?}"

"$dir/godot" --headless --path "${GITHUB_WORKSPACE:?}" --import
