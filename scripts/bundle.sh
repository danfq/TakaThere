#!/usr/bin/env bash
#
# build and sign TakaThere.app
#
# usage: scripts/bundle.sh [dev|developer-id|app-store]
#
#   dev           signed with Apple Development, ad hoc when there is none
#   developer-id  signed with Developer ID Application, for notarizing and direct downloads
#   app-store     signed with Apple Distribution and a provisioning profile, packaged for the mac app store
#
# TAKA_TEAM     team id, defaults to the one in the justfile
# TAKA_PROFILE  mac app store provisioning profile, defaults to TakaThere.provisionprofile

set -euo pipefail

mode="${1:-dev}"
team="${TAKA_TEAM:?set TAKA_TEAM to your team id}"
profile="${TAKA_PROFILE:-TakaThere.provisionprofile}"

app="build/TakaThere.app"
bundle_id="$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" Resources/Info.plist)"

# fail with a message
fail() {
  echo "bundle: $1" >&2
  exit 1
}

# the hash of a valid identity for a certificate kind, only from this team
# names do not always carry the team id, the certificate's organizational unit does
#
# $1 certificate kind, e.g. Apple Development
# $2 identity policy, codesigning by default, anything else lists every identity
identity() {
  local kind="$1" hashes hash

  if [[ "${2:-codesigning}" == "codesigning" ]]; then
    hashes="$(security find-identity -v -p codesigning)"
  else
    hashes="$(security find-identity -v)"
  fi

  for hash in $(awk -v kind="\"$kind: " 'index($0, kind) { print $2 }' <<< "$hashes"); do
    if security find-certificate -a -Z -p -c "$kind: " \
      | awk -v hash="$hash" '/^SHA-1 hash:/ { keep = ($3 == hash); next } keep' \
      | openssl x509 -noout -subject 2>/dev/null \
      | grep -q "OU *= *$team"; then
      echo "$hash"
      return
    fi
  done
}

# the readable name of an identity hash
#
# $1 identity hash
name() {
  security find-identity -v | awk -v hash="$1" '$2 == hash' | sed -E 's/^.*"(.*)"$/\1/' | head -1
}

# pick what to sign with before building, so a missing certificate fails fast
case "$mode" in
  dev)
    sign="$(identity "Apple Development")"
    [[ -n "$sign" ]] || { echo "bundle: no Apple Development certificate for $team, signing ad hoc"; sign="-"; }
    ;;
  developer-id)
    sign="$(identity "Developer ID Application")"
    [[ -n "$sign" ]] || fail "no Developer ID Application certificate for $team, create one in Xcode → Settings → Accounts → Manage Certificates"
    ;;
  app-store)
    sign="$(identity "Apple Distribution")"
    [[ -n "$sign" ]] || fail "no Apple Distribution certificate for $team, create one in Xcode → Settings → Accounts → Manage Certificates"
    [[ -f "$profile" ]] || fail "no provisioning profile at $profile, see the README"
    ;;
  *)
    fail "unknown mode $mode, use dev, developer-id or app-store"
    ;;
esac

swift build -c release --arch arm64 --arch x86_64
bin="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)"

rm -rf "$app" build/Assets.xcassets
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" build/Assets.xcassets/AppIcon.appiconset

cp "$bin/TakaThere" "$app/Contents/MacOS/"
cp Resources/Info.plist "$app/Contents/"
cp Resources/PrivacyInfo.xcprivacy "$app/Contents/Resources/"

# every upload needs a higher build number, the commit count always grows
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $(git rev-list --count HEAD)" "$app/Contents/Info.plist"

# the app store wants the icon in an asset catalog, rendered from the svg
icons=build/Assets.xcassets/AppIcon.appiconset
images=""

for size in 16 32 128 256 512; do
  for scale in 1 2; do
    name="icon_${size}@${scale}x.png"
    sips -s format png -z $((size * scale)) $((size * scale)) assets/icon.svg --out "$icons/$name" >/dev/null
    images+="{\"idiom\":\"mac\",\"size\":\"${size}x${size}\",\"scale\":\"${scale}x\",\"filename\":\"$name\"},"
  done
done

echo "{\"images\":[${images%,}],\"info\":{\"version\":1,\"author\":\"xcode\"}}" > "$icons/Contents.json"
echo '{"info":{"version":1,"author":"xcode"}}' > build/Assets.xcassets/Contents.json

xcrun actool build/Assets.xcassets \
  --compile "$app/Contents/Resources" \
  --platform macosx \
  --minimum-deployment-target "$(/usr/libexec/PlistBuddy -c "Print :LSMinimumSystemVersion" Resources/Info.plist)" \
  --app-icon AppIcon \
  --output-partial-info-plist build/assets.plist >/dev/null

entitlements=Resources/TakaThere.entitlements

if [[ "$mode" == "app-store" ]]; then
  cp "$profile" "$app/Contents/embedded.provisionprofile"

  # the profile only covers a signature that names the app and team
  entitlements=build/TakaThere.entitlements
  cp Resources/TakaThere.entitlements "$entitlements"
  /usr/libexec/PlistBuddy -c "Add :com.apple.application-identifier string $team.$bundle_id" "$entitlements"
  /usr/libexec/PlistBuddy -c "Add :com.apple.developer.team-identifier string $team" "$entitlements"
fi

# downloaded files like the profile carry quarantine, which the app store refuses
xattr -cr "$app" 2>/dev/null || true

if [[ -n "$(xattr -rl "$app" 2>/dev/null | grep com.apple.quarantine)" ]]; then
  fail "could not strip com.apple.quarantine from $app"
fi

if [[ "$sign" == "-" ]]; then
  codesign --force --sign - --entitlements "$entitlements" "$app"
else
  codesign --force --sign "$sign" --options runtime --timestamp --entitlements "$entitlements" "$app"
fi

codesign --verify --strict "$app"
echo "built $app, signed with $([[ "$sign" == "-" ]] && echo "ad hoc" || name "$sign")"

if [[ "$mode" == "app-store" ]]; then
  # the installer certificate kept its old name
  installer="$(identity "3rd Party Mac Developer Installer" any)"
  [[ -n "$installer" ]] || fail "no Mac Installer Distribution certificate for $team, create one in Xcode → Settings → Accounts → Manage Certificates"

  productbuild --component "$app" /Applications --sign "$installer" build/TakaThere.pkg
  echo "packaged build/TakaThere.pkg, upload it with Transporter"
fi
