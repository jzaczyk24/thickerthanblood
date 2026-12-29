#!/bin/bash
# Export the macOS build, sign it with Developer ID, notarize and staple it.
#
#   tools/macos/release.sh                 full release
#   tools/macos/release.sh --dev LABEL     the same for the development build (slice selector
#                                          and dev tools, ADR 0047), written to
#                                          build/macos/ThickerThanBlood-DEV-LABEL-<commit>-signed.zip
#   tools/macos/release.sh --export-only   ad-hoc signed export, no Apple account needed
#   tools/macos/release.sh --sign FILE     sign and notarize a build made elsewhere (a .zip
#                                          or .app, e.g. from a cloud session); writes
#                                          NAME-signed.zip next to it. Only sign builds you trust.
#
# A full release builds the committed HEAD (uncommitted changes are left out) into build/macos/.
# Credentials stay in the login keychain; this script only refers to them by name.
#
# Optional environment:
#   GODOT           Godot 4.8 editor binary
#   SIGN_IDENTITY   certificate hash, if you have several Developer ID Application ones
#   NOTARY_PROFILE  notarytool keychain profile (default: ttb-notary)
#   GODOT_TEMPLATE  macos.zip export template, instead of the installed one
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }
step() { printf '\n==> %s\n' "$*"; }

EXPORT_ONLY=0
INPUT=""
PRESET="macOS"
DEV_LABEL=""
case "${1:-}" in
  "") [ $# -eq 0 ] || die "unknown argument: $1" ;;
  --dev) [ $# -eq 2 ] || die "usage: release.sh --dev LABEL"; PRESET="macOS Dev"; DEV_LABEL="$2" ;;
  --export-only) [ $# -eq 1 ] || die "--export-only takes no arguments"; EXPORT_ONLY=1 ;;
  --sign) [ $# -eq 2 ] || die "usage: release.sh --sign FILE.zip|FILE.app"; INPUT="${2%/}" ;;
  *) die "unknown argument: $1" ;;
esac

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
NOTARY_PROFILE="${NOTARY_PROFILE:-ttb-notary}"
NAME="Thicker Than Blood"
REPO="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
OUT="$REPO/build/macos"

step "Checking requirements"
if [ -z "$INPUT" ]; then
  [ -x "$GODOT" ] || die "Godot not found at $GODOT (set GODOT)"
  VERSION="$("$GODOT" --version)"
  case "$VERSION" in 4.8.*) ;; *) die "need Godot 4.8, found $VERSION" ;; esac

  TEMPLATE="${GODOT_TEMPLATE:-}"
  if [ -z "$TEMPLATE" ]; then
    TEMPLATE_DIR="$(echo "$VERSION" | sed -E 's/^([0-9.]+\.[a-z0-9]+)\..*/\1/')"
    TEMPLATE="$HOME/Library/Application Support/Godot/export_templates/$TEMPLATE_DIR/macos.zip"
  fi
  [ -f "$TEMPLATE" ] || die "no macOS export template at $TEMPLATE
In Godot: Editor > Manage Export Templates > Download and Install."
else
  [ -e "$INPUT" ] || die "no such file: $INPUT"
  case "$INPUT" in *.zip|*.app) ;; *) die "expected a .zip or .app: $INPUT" ;; esac
  SIGNED="${INPUT%.*}-signed.zip"
  [ ! -e "$SIGNED" ] || die "$SIGNED already exists"
fi

if [ "$EXPORT_ONLY" = 0 ]; then
  if [ -z "${SIGN_IDENTITY:-}" ]; then
    FOUND="$(security find-identity -v -p codesigning | awk '/"Developer ID Application:/ {print $2}')"
    [ -n "$FOUND" ] || die "no Developer ID Application certificate with its private key in the keychain.
In Xcode: Settings > Accounts > Manage Certificates > + > Developer ID Application."
    [ "$(echo "$FOUND" | wc -l)" -eq 1 ] || die "several Developer ID Application certificates; set SIGN_IDENTITY"
    SIGN_IDENTITY="$FOUND"
  fi
  xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" >/dev/null \
    || die "notarytool cannot use the keychain profile '$NOTARY_PROFILE'"
fi

WORK="$(mktemp -d "${TMPDIR:-/tmp}/ttb-release.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
SRC="$WORK/src"
APP="$WORK/$NAME.app"

if [ -z "$INPUT" ]; then
  step "Staging $(git -C "$REPO" rev-parse --short HEAD)"
  [ -z "$(git -C "$REPO" status --porcelain)" ] || echo "note: uncommitted changes are not in this build"
  mkdir "$SRC"
  git -C "$REPO" archive HEAD | tar -x -C "$SRC"
  cp "$SRC/tools/macos/export_presets.macos.cfg" "$SRC/export_presets.cfg"
  # Shown by the debug overlay (src/debug/diagnostics.gd) in test builds.
  SHORT_VERSION="$(sed -n 's/^application\/short_version="\(.*\)"$/\1/p' "$SRC/export_presets.cfg")"
  printf '{"version": "%s", "commit": "%s", "date": "%s"}\n' "$SHORT_VERSION" \
    "$(git -C "$REPO" rev-parse --short HEAD)" "$(git -C "$REPO" log -1 --format=%cs)" > "$SRC/build_info.json"
  # A universal (arm64) export requires ETC2/ASTC to be enabled.
  sed -i '' $'s|^\\[rendering\\]$|[rendering]\\\ntextures/vram_compression/import_etc2_astc=true|' "$SRC/project.godot"
  if [ -n "${GODOT_TEMPLATE:-}" ]; then
    sed -i '' "s|^custom_template/release=.*|custom_template/release=\"$GODOT_TEMPLATE\"|" "$SRC/export_presets.cfg"
  fi

  step "Exporting"
  "$GODOT" --headless --path "$SRC" --import
  "$GODOT" --headless --path "$SRC" --export-release "$PRESET" "$APP"
  [ -d "$APP" ] || die "Godot did not produce the app; see the messages above"
else
  step "Unpacking $INPUT"
  mkdir "$WORK/in"
  case "$INPUT" in
    *.zip) ditto -x -k "$INPUT" "$WORK/in" ;;
    *.app) ditto "$INPUT" "$WORK/in/$(basename "$INPUT")" ;;
  esac
  FOUND_APPS="$(find "$WORK/in" -name '*.app' -type d -prune -not -path '*/__MACOSX/*')"
  [ -n "$FOUND_APPS" ] && [ "$(echo "$FOUND_APPS" | wc -l)" -eq 1 ] || die "expected exactly one app in $INPUT"
  APP="$FOUND_APPS"
  NAME="$(basename "$APP" .app)"
  xattr -cr "$APP"
fi

mkdir -p "$OUT"
if [ "$EXPORT_ONLY" = 1 ]; then
  rm -rf "$OUT/$NAME.app"
  ditto "$APP" "$OUT/$NAME.app"
  echo "Ad-hoc signed app (not for distribution): $OUT/$NAME.app"
  exit 0
fi

step "Signing"
# Nested code first, then the bundle.
find "$APP/Contents" \( -name '*.dylib' -o -name '*.framework' \) -print0 |
  while IFS= read -r -d '' nested; do
    codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$nested"
  done
codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"

step "Notarizing (usually a few minutes)"
ditto -c -k --keepParent "$APP" "$WORK/upload.zip"
xcrun notarytool submit "$WORK/upload.zip" --keychain-profile "$NOTARY_PROFILE" \
  --wait --output-format json > "$WORK/notary.json" || true
ID="$(plutil -extract id raw "$WORK/notary.json" 2>/dev/null || true)"
STATUS="$(plutil -extract status raw "$WORK/notary.json" 2>/dev/null || true)"
if [ "$STATUS" != "Accepted" ]; then
  [ -z "$ID" ] || xcrun notarytool log "$ID" --keychain-profile "$NOTARY_PROFILE" >&2 || true
  die "notarization ${STATUS:-failed} ${ID:+(submission $ID)}"
fi

step "Stapling and checking with Gatekeeper"
xcrun stapler staple "$APP"
xcrun stapler validate "$APP"
spctl --assess --type execute --verbose=4 "$APP"

if [ -n "$INPUT" ]; then
  ditto -c -k --keepParent "$APP" "$SIGNED"
  step "Done: $SIGNED"
  exit 0
fi

ZIP="$OUT/ThickerThanBlood-macos.zip"
if [ -n "$DEV_LABEL" ]; then
  ZIP="$OUT/ThickerThanBlood-DEV-$DEV_LABEL-$(git -C "$REPO" rev-parse --short HEAD)-signed.zip"
fi
rm -rf "$OUT/$NAME.app" "$ZIP"
ditto "$APP" "$OUT/$NAME.app"
ditto -c -k --keepParent "$APP" "$ZIP"
step "Done: $ZIP"
