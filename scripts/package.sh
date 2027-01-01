#!/usr/bin/env bash
#
# build the notarized downloads for a github release: a dmg to drag the app from, and a pkg installer
#
# usage: scripts/package.sh [--check]
#
#   --check  only check the certificates and notary credentials are in place
#
# TAKA_TEAM    team id, defaults to the one in the justfile
# TAKA_NOTARY  notarytool keychain profile, defaults to takathere

set -euo pipefail

team="${TAKA_TEAM:?set TAKA_TEAM to your team id}"
notary="${TAKA_NOTARY:-takathere}"

app="build/TakaThere.app"
version="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)"
dmg="build/TakaThere-$version.dmg"
pkg="build/TakaThere-$version.pkg"

# fail with a message
fail() {
  echo "package: $1" >&2
  exit 1
}

source "$(dirname "$0")/signing.sh"

# everything needed, checked before any build so a release never stops halfway
application="$(identity "Developer ID Application")"
installer="$(identity "Developer ID Installer" any)"

[[ -n "$application" ]] || fail "no Developer ID Application certificate for $team, see DEV.md"
[[ -n "$installer" ]] || fail "no Developer ID Installer certificate for $team, see DEV.md"
xcrun notarytool history --keychain-profile "$notary" >/dev/null 2>&1 \
  || fail "no notarytool credentials named $notary, see DEV.md"

[[ "${1:-}" == "--check" ]] && exit 0

# notarize a file and staple the ticket to it, so it opens offline too
#
# $1 file to notarize
# $2 file to staple, the same one by default
notarize() {
  xcrun notarytool submit "$1" --keychain-profile "$notary" --wait | grep -E "status:|id:" | tail -2
  xcrun stapler staple -q "${2:-$1}"
}

scripts/bundle.sh developer-id

# the app first, so it carries its own ticket once copied out of the dmg or installed
ditto -c -k --keepParent "$app" build/TakaThere.zip
notarize build/TakaThere.zip "$app"
rm build/TakaThere.zip

# a dmg with the app next to a shortcut to applications
rm -rf build/dmg "$dmg"
mkdir -p build/dmg
cp -R "$app" build/dmg/
ln -s /Applications build/dmg/Applications
hdiutil create -quiet -volname "TakaThere" -srcfolder build/dmg -fs HFS+ -format UDZO -ov "$dmg"
rm -rf build/dmg
codesign --force --sign "$application" --timestamp "$dmg"
notarize "$dmg"

# an installer that puts the app in applications
rm -f "$pkg"
productbuild --quiet --component "$app" /Applications --sign "$installer" --timestamp "$pkg"
notarize "$pkg"

spctl -a -t open --context context:primary-signature "$dmg"
spctl -a -t install "$pkg"

echo "packaged $dmg and $pkg"
