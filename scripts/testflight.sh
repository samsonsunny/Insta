#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

if [ -f .env ]; then
  set -a
  # shellcheck disable=SC1091
  . ./.env
  set +a
fi

CHECK_ONLY=0
if [ "${1:-}" = "--check" ]; then
  CHECK_ONLY=1
fi

fail() {
  echo "TestFlight: $*" >&2
  exit 1
}

if [ -z "${ASC_KEY_ID:-}" ]; then
  fail "Set ASC_KEY_ID (App Store Connect API key ID)."
fi
if [ -z "${ASC_ISSUER_ID:-}" ]; then
  fail "Set ASC_ISSUER_ID (App Store Connect issuer ID)."
fi

TEAM_ID="${APPLE_TEAM_ID:-63W4NX9ZR9}"
BUNDLE_ID="${BUNDLE_ID:-com.samson.insta}"
APP_VERSION="${APP_VERSION:-1.0}"
BUILD_NUMBER="${BUILD_NUMBER:-$(date -u +%Y%m%d%H%M%S)}"
KEY_PATH="${ASC_API_KEY_PATH:-$HOME/.appstoreconnect/private_keys/AuthKey_${ASC_KEY_ID}.p8}"

[ -f "$KEY_PATH" ] || fail "API key not found at $KEY_PATH. Set ASC_API_KEY_PATH or place AuthKey_${ASC_KEY_ID}.p8 in ~/.appstoreconnect/private_keys/."

echo "TestFlight preflight"
echo "  bundle: $BUNDLE_ID"
echo "  team:   $TEAM_ID"
echo "  version:$APP_VERSION ($BUILD_NUMBER)"
echo "  key:    $KEY_PATH"

LIST_OUTPUT=$(xcrun altool --list-apps \
  --api-key "$ASC_KEY_ID" \
  --api-issuer "$ASC_ISSUER_ID" \
  --p8-file-path "$KEY_PATH" \
  --filter-bundle-id "$BUNDLE_ID" \
  --output-format json 2>&1) || {
  printf '%s\n' "$LIST_OUTPUT"
  fail "Could not list App Store Connect apps with this API key."
}

if [ "$CHECK_ONLY" = "1" ]; then
  printf '%s\n' "$LIST_OUTPUT"
fi

if ! printf '%s' "$LIST_OUTPUT" | grep -q "$BUNDLE_ID"; then
  fail "No App Store Connect app record found for $BUNDLE_ID. Create it in App Store Connect > My Apps > +."
fi

if [ "$CHECK_ONLY" = "1" ]; then
  exit 0
fi

rm -rf build/Insta.xcarchive build/export
mkdir -p build

xcodebuild \
  -project Insta.xcodeproj \
  -scheme Insta \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/Insta.xcarchive \
  -allowProvisioningUpdates \
  -authenticationKeyPath "$KEY_PATH" \
  -authenticationKeyID "$ASC_KEY_ID" \
  -authenticationKeyIssuerID "$ASC_ISSUER_ID" \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  MARKETING_VERSION="$APP_VERSION" \
  archive

cat > build/TestFlightExportOptions.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key>
  <string>app-store-connect</string>
  <key>signingStyle</key>
  <string>automatic</string>
  <key>teamID</key>
  <string>$TEAM_ID</string>
  <key>uploadSymbols</key>
  <true/>
  <key>manageAppVersionAndBuildNumber</key>
  <false/>
</dict>
</plist>
PLIST

xcodebuild \
  -exportArchive \
  -archivePath build/Insta.xcarchive \
  -exportPath build/export \
  -exportOptionsPlist build/TestFlightExportOptions.plist \
  -allowProvisioningUpdates \
  -authenticationKeyPath "$KEY_PATH" \
  -authenticationKeyID "$ASC_KEY_ID" \
  -authenticationKeyIssuerID "$ASC_ISSUER_ID"

IPA=$(find build/export -maxdepth 1 -name '*.ipa' -print -quit)
[ -n "$IPA" ] || fail "export produced no IPA in build/export"

echo "Validating $IPA"
xcrun altool --validate-app -f "$IPA" \
  --api-key "$ASC_KEY_ID" \
  --api-issuer "$ASC_ISSUER_ID" \
  --p8-file-path "$KEY_PATH"

echo "Uploading $IPA"
xcrun altool --upload-app -f "$IPA" \
  --api-key "$ASC_KEY_ID" \
  --api-issuer "$ASC_ISSUER_ID" \
  --p8-file-path "$KEY_PATH" \
  --verbose

echo "Uploaded Insta $APP_VERSION ($BUILD_NUMBER) to App Store Connect."
echo "Open TestFlight after Apple finishes processing."
