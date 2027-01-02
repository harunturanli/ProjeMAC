#!/usr/bin/env bash
# Builds the app, the update image and the installer image. Publishes nothing.
#
#   Tools/installer/build_installer.sh
#
# Result, in OUT_DIR (default .build/installer, so that an app running from dist/ is left alone):
#   ProjeMAC_aarch64.dmg            the bare app, also for Intel; the updater of installed versions expects this name
#   ProjeMAC_aarch64.dmg.sig        its signature, once there is an update key (see update_key.swift); publish both
#   ProjeMAC_Installer_universal.dmg  the installer package for new users
#
# Optional environment:
#   ARCHS               "arm64 x86_64" (default) for Apple silicon and Intel, which needs Xcode; or "arm64" alone
#   SIGN_IDENTITY       "Developer ID Application: Name (TEAMID)"; without it the app is signed ad hoc
#   INSTALLER_IDENTITY  "Developer ID Installer: Name (TEAMID)"; without it the package is unsigned
#   NOTARY_PROFILE      keychain profile from `xcrun notarytool store-credentials`; needs both identities
#   RELEASE=1           for a version that is published: stops unless everything is signed and notarized
set -euo pipefail

cd "$(dirname "$0")/../.."
here="Tools/installer"

ARCHS="${ARCHS:-arm64 x86_64}"
SIGN_IDENTITY="${SIGN_IDENTITY:-}"
INSTALLER_IDENTITY="${INSTALLER_IDENTITY:-}"
NOTARY_PROFILE="${NOTARY_PROFILE:-}"
OUT_DIR="${OUT_DIR:-.build/installer}"

if [ -n "$NOTARY_PROFILE" ] && { [ -z "$SIGN_IDENTITY" ] || [ -z "$INSTALLER_IDENTITY" ]; }; then
  echo "NOTARY_PROFILE needs SIGN_IDENTITY and INSTALLER_IDENTITY." >&2
  exit 1
fi
public_key="$here/update_public_key.txt"
if [ "${RELEASE:-0}" = 1 ] && { [ -z "$NOTARY_PROFILE" ] || [ ! -s "$public_key" ]; }; then
  echo "RELEASE=1 needs NOTARY_PROFILE, both identities and an update key (swift $here/update_key.swift create)." >&2
  exit 1
fi
case "$ARCHS" in
  arm64) suffix="aarch64" ;;
  "arm64 x86_64"|"x86_64 arm64") suffix="universal" ;;
  *) echo "Unknown ARCHS: $ARCHS" >&2; exit 1 ;;
esac

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Waits for Apple's answer and attaches the ticket, so that the file also opens without a connection.
notarize() {
  [ -n "$NOTARY_PROFILE" ] || return 0
  local file="$1" upload="$1"
  if [ -d "$file" ]; then
    upload="$work/upload.zip"
    ditto -c -k --keepParent "$file" "$upload"
  fi
  xcrun notarytool submit "$upload" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$file"
}

# make_image <folder> <volume name> <file>
make_image() {
  hdiutil create -volname "$2" -srcfolder "$1" -ov -format ULMO "$3" >/dev/null
  if [ -n "$SIGN_IDENTITY" ]; then codesign --force --sign "$SIGN_IDENTITY" --timestamp "$3"; fi
  notarize "$3"
}

# 1. The app
ARCHS="$ARCHS" SIGN_IDENTITY="$SIGN_IDENTITY" DIST_DIR="$OUT_DIR" MAKE_DMG=0 ./build_app.sh
app="$OUT_DIR/ProjeMAC.app"
version=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$app/Contents/Info.plist")
notarize "$app"

# 2. The image for the updater
mkdir "$work/update"
ditto "$app" "$work/update/ProjeMAC.app"
make_image "$work/update" "ProjeMAC" "$OUT_DIR/ProjeMAC_aarch64.dmg"
if [ -s "$public_key" ]; then swift "$here/update_key.swift" sign "$OUT_DIR/ProjeMAC_aarch64.dmg"; fi

# 3. The package
mkdir "$work/root" "$work/packages"
ditto "$app" "$work/root/ProjeMAC.app"
pkgbuild --analyze --root "$work/root" "$work/component.plist"
# Newer versions of pkgbuild leave out keys that have their usual value
set_flag() {
  /usr/libexec/PlistBuddy -c "Set :0:$1 $2" "$work/component.plist" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Add :0:$1 bool $2" "$work/component.plist"
}
# Always to Applications, also when another copy of the app lies elsewhere
set_flag BundleIsRelocatable false
# The chosen version is installed, also over a newer one
set_flag BundleIsVersionChecked false
pkgbuild --root "$work/root" --component-plist "$work/component.plist" --scripts "$here/scripts" \
  --install-location /Applications --compression latest --min-os-version 14.0 --identifier com.projemac.app.pkg --version "$version" \
  "$work/packages/component.pkg"

cp -R "$here/resources" "$work/resources"
# As HTML, because the installer guesses the encoding of plain text
{
  echo '<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><style>:root { color-scheme: light dark; }'
  echo 'pre { font: 12px -apple-system, sans-serif; white-space: pre-wrap; }</style></head><body><pre>'
  cat NOTICE <(echo; echo) LICENSE | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
  echo '</pre></body></html>'
} > "$work/resources/license.html"
sips -z 110 110 docs/assets/logo.png --out "$work/resources/background.png" >/dev/null
sed -e "s/@VERSION@/$version/" -e "s/@ARCHS@/${ARCHS// /,}/" "$here/distribution.xml" > "$work/distribution.xml"

mkdir "$work/installer"
package="$work/installer/ProjeMAC.pkg"
build=(productbuild --distribution "$work/distribution.xml" --resources "$work/resources" --package-path "$work/packages")
if [ -n "$INSTALLER_IDENTITY" ]; then build+=(--sign "$INSTALLER_IDENTITY" --timestamp); fi
"${build[@]}" "$package"
notarize "$package"

# 4. The image for new users
make_image "$work/installer" "ProjeMAC $version" "$OUT_DIR/ProjeMAC_Installer_$suffix.dmg"

ls -lh "$OUT_DIR"
if [ -z "$NOTARY_PROFILE" ]; then
  echo "Not notarized: macOS will warn people who download these files." >&2
fi
