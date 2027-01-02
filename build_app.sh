#!/usr/bin/env bash
set -euo pipefail

APP_NAME="ProjeMAC"
APP_BUNDLE="${APP_NAME}.app"
# Tools/installer/build_installer.sh sets these
DIST_DIR="${DIST_DIR:-dist}"
ARCHS="${ARCHS:-$(uname -m)}"
SIGN_IDENTITY="${SIGN_IDENTITY:-}"
MAKE_DMG="${MAKE_DMG:-1}"

build=(swift build -c release)
for arch in $ARCHS; do build+=(--arch "$arch"); done
"${build[@]}"
BUILD_DIR="$("${build[@]}" --show-bin-path)"

rm -rf "${DIST_DIR}"
mkdir -p "${DIST_DIR}/${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${DIST_DIR}/${APP_BUNDLE}/Contents/Resources"
mkdir -p "${DIST_DIR}/${APP_BUNDLE}/Contents/Helpers"

cp "${BUILD_DIR}/${APP_NAME}" "${DIST_DIR}/${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
if [ -d "${BUILD_DIR}/ProjeMAC_ProjeMAC.bundle" ]; then
  cp -R "${BUILD_DIR}/ProjeMAC_ProjeMAC.bundle" "${DIST_DIR}/${APP_BUNDLE}/Contents/Resources/"
fi
cp "Sources/ProjeMAC/Resources/Holidays.json" "${DIST_DIR}/${APP_BUNDLE}/Contents/Resources/Holidays.json"
cp "Sources/ProjeMAC/Resources/AppIcon.icns" "${DIST_DIR}/${APP_BUNDLE}/Contents/Resources/AppIcon.icns"
cp "Sources/ProjeMAC/Resources/logo.png" "${DIST_DIR}/${APP_BUNDLE}/Contents/Resources/logo.png"
cp LICENSE NOTICE THIRD_PARTY_NOTICES.txt "${DIST_DIR}/${APP_BUNDLE}/Contents/Resources/"

cat > "${DIST_DIR}/${APP_BUNDLE}/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>ProjeMAC</string>
  <key>CFBundleIdentifier</key>
  <string>com.projemac.app</string>
  <key>CFBundleName</key>
  <string>ProjeMAC</string>
  <key>CFBundleDisplayName</key>
  <string>ProjeMAC</string>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleLocalizations</key>
  <array>
    <string>tr</string>
    <string>en</string>
    <string>de</string>
    <string>fr</string>
  </array>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>2.0.0</string>
  <key>CFBundleVersion</key>
  <string>14</string>
  <key>NSHumanReadableCopyright</key>
  <string>Copyright © 2027 Harun Turanlı / TrnL Software</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>CFBundleDocumentTypes</key>
  <array>
    <dict>
      <key>CFBundleTypeName</key>
      <string>ProjeMAC Project</string>
      <key>CFBundleTypeRole</key>
      <string>Editor</string>
      <key>LSHandlerRank</key>
      <string>Owner</string>
      <key>LSItemContentTypes</key>
      <array>
        <string>com.projemac.mproj</string>
      </array>
    </dict>
  </array>
  <key>UTExportedTypeDeclarations</key>
  <array>
    <dict>
      <key>UTTypeIdentifier</key>
      <string>com.projemac.mproj</string>
      <key>UTTypeDescription</key>
      <string>ProjeMAC Project Document</string>
      <key>UTTypeConformsTo</key>
      <array>
        <string>public.data</string>
      </array>
      <key>UTTypeTagSpecification</key>
      <dict>
        <key>public.filename-extension</key>
        <array>
          <string>mproj</string>
        </array>
      </dict>
    </dict>
  </array>
</dict>
</plist>
PLIST

# Updates must carry a signature of this key; see Tools/installer/update_key.swift
PUBLIC_KEY_FILE="Tools/installer/update_public_key.txt"
if [ -s "${PUBLIC_KEY_FILE}" ]; then
  /usr/libexec/PlistBuddy -c "Add :ProjeMACUpdateKey string $(tr -d '[:space:]' < "${PUBLIC_KEY_FILE}")" "${DIST_DIR}/${APP_BUNDLE}/Contents/Info.plist"
fi

# Libraries come from macOS alone; the build leaves the folders of Xcode in the search path
BINARY="${DIST_DIR}/${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
otool -arch all -l "${BINARY}" | awk '/LC_RPATH/ { found = 1 } found && $1 == "path" { print $2; found = 0 }' | sort -u | while read -r path; do
  if [ "${path}" != /usr/lib/swift ]; then install_name_tool -delete_rpath "${path}" "${BINARY}"; fi
done

xattr -cr "${DIST_DIR}/${APP_BUNDLE}" || true
if [ -n "${SIGN_IDENTITY}" ]; then
  # Notarization requires the hardened runtime and a secure timestamp
  codesign --force --options runtime --timestamp --sign "${SIGN_IDENTITY}" "${DIST_DIR}/${APP_BUNDLE}"
else
  codesign --force --deep --options runtime --sign - --timestamp=none "${DIST_DIR}/${APP_BUNDLE}"
fi
codesign --verify --deep --strict "${DIST_DIR}/${APP_BUNDLE}"

if [ "${MAKE_DMG}" = 1 ]; then
  hdiutil create -volname "ProjeMAC" -srcfolder "${DIST_DIR}/${APP_BUNDLE}" -ov -format UDZO "${DIST_DIR}/ProjeMAC_aarch64.dmg" >/dev/null
fi
ls -lh "${DIST_DIR}"
