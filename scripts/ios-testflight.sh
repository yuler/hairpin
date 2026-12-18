#!/usr/bin/env bash
# Archives the watchOS app, signs it for App Store Connect, and uploads it to TestFlight.
# Shared by `mise run ios:testflight` and .github/workflows/testflight.yml.
# Version: MARKETING_VERSION in ios/project.yml. Build number: Beijing time YYYYMMDDHHMM.
# Credentials come from the environment or <repo>/.env (see .env.example).
# Signing: the Apple Distribution .p12 goes into a temporary keychain; bundle ID capabilities
# are reconciled from generated entitlements; stale/invalid App Store profiles are pruned and
# active profiles are fetched (or created for the .p12 certificate); the archive is signed manually.
# Env: BUILD_NUMBER (default: TZ=Asia/Shanghai date +%Y%m%d%H%M), ENV_FILE (default <repo>/.env),
#      DESTINATION=upload|export (default upload; both leave the .ipa in ios/.build/testflight),
#      UPLOAD_ONLY=0|1 (default 0; skip build/sign and upload an existing .ipa),
#      IPA_PATH (optional .ipa override when UPLOAD_ONLY=1; default first *.ipa in ios/.build/testflight).
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
IOS_DIR=$ROOT/ios
OUT=$IOS_DIR/.build/testflight
BUNDLE_ID=dev.yuler.hairpin.ios
WATCH_BUNDLE_ID=dev.yuler.hairpin.ios.watchkitapp
ASC_CRED_VARS=(APP_STORE_CONNECT_KEY_ID APP_STORE_CONNECT_ISSUER_ID APP_STORE_CONNECT_API_KEY_BASE64)
SIGNING_CRED_VARS=(APPLE_TEAM_ID IOS_DISTRIBUTION_CERT_P12_BASE64 IOS_DISTRIBUTION_CERT_PASSWORD)

log() { printf '==> %s\n' "$*" >&2; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

ENV_FILE=${ENV_FILE:-$ROOT/.env}
if [[ -f $ENV_FILE ]]; then
  log "Loading credentials from $ENV_FILE"
  set -a
  # shellcheck disable=SC1090
  source "$ENV_FILE"
  set +a
fi

UPLOAD_ONLY=${UPLOAD_ONLY:-0}
[[ $UPLOAD_ONLY == 0 || $UPLOAD_ONLY == 1 ]] || die "UPLOAD_ONLY must be 0 or 1"
DESTINATION=${DESTINATION:-upload}
[[ $DESTINATION == upload || $DESTINATION == export ]] || die "DESTINATION must be upload or export"
[[ $UPLOAD_ONLY == 0 || $DESTINATION == upload ]] || die "UPLOAD_ONLY=1 cannot be combined with DESTINATION=export"

required_vars=("${ASC_CRED_VARS[@]}")
if [[ $UPLOAD_ONLY == 0 ]]; then
  required_vars+=("${SIGNING_CRED_VARS[@]}")
fi
missing=()
for v in "${required_vars[@]}"; do [[ -n ${!v:-} ]] || missing+=("$v"); done
((${#missing[@]} == 0)) || die "missing credentials: ${missing[*]}"
command -v asc >/dev/null || die "asc not found (mise install)"

if [[ $UPLOAD_ONLY == 1 ]]; then
  if [[ -n ${IPA_PATH:-} ]]; then
    IPA=$IPA_PATH
  elif [[ -d $OUT ]]; then
    IPA=$(find "$OUT" -maxdepth 1 -name '*.ipa' | head -n 1)
  else
    IPA=""
  fi
  [[ -n $IPA && -f $IPA ]] || die "no .ipa found (${IPA_PATH:-$OUT/*.ipa}); run 'mise run ios:testflight' first or set IPA_PATH"
else
  BUILD_NUMBER=${BUILD_NUMBER:-$(TZ=Asia/Shanghai date +%Y%m%d%H%M)}
  [[ $BUILD_NUMBER =~ ^[0-9]+$ ]] || die "BUILD_NUMBER must be digits (got '$BUILD_NUMBER')"
  VERSION=$(sed -n 's/^ *MARKETING_VERSION: *"\{0,1\}\([0-9.]*\)"\{0,1\}.*/\1/p' "$IOS_DIR/project.yml" | head -n 1)
  [[ $VERSION =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "MARKETING_VERSION in ios/project.yml must be X.Y.Z (got '$VERSION')"
fi

# No "//" in the path: xcconfig files treat it as a comment.
TMP=${TMPDIR:-/tmp}
WORK=$(mktemp -d "${TMP%/}/hairpin-testflight.XXXXXX")
KEYCHAIN=$WORK/signing.keychain-db
ORIG_KEYCHAINS=()

cleanup() {
  if [[ -f $KEYCHAIN ]]; then
    security list-keychains -d user -s ${ORIG_KEYCHAINS[@]+"${ORIG_KEYCHAINS[@]}"} || true
    security delete-keychain "$KEYCHAIN" 2>/dev/null || true
  fi
  rm -rf "$WORK"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# asc reads these; stored asc credentials and profiles are ignored.
unset ASC_PROFILE
export ASC_KEY_ID=$APP_STORE_CONNECT_KEY_ID ASC_ISSUER_ID=$APP_STORE_CONNECT_ISSUER_ID \
  ASC_PRIVATE_KEY_B64=$APP_STORE_CONNECT_API_KEY_BASE64 ASC_BYPASS_KEYCHAIN=1 ASC_CONFIG_PATH=$WORK/asc.json

if [[ $UPLOAD_ONLY == 0 ]]; then
# ── Signing identity ──────────────────────────────────────────────────────────
pw=$(openssl rand -hex 24)
p12=$WORK/dist.p12
while IFS= read -r line; do
  line=${line#*\"}
  ORIG_KEYCHAINS+=("${line%\"*}")
done < <(security list-keychains -d user)
printf '%s' "$IOS_DISTRIBUTION_CERT_P12_BASE64" | base64 -D >"$p12"
security create-keychain -p "$pw" "$KEYCHAIN"
security set-keychain-settings -lut 21600 "$KEYCHAIN"
security unlock-keychain -p "$pw" "$KEYCHAIN"
security import "$p12" -k "$KEYCHAIN" -f pkcs12 -P "$IOS_DISTRIBUTION_CERT_PASSWORD" \
  -T /usr/bin/codesign -T /usr/bin/security >/dev/null
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$pw" "$KEYCHAIN" >/dev/null
security list-keychains -d user -s "$KEYCHAIN" ${ORIG_KEYCHAINS[@]+"${ORIG_KEYCHAINS[@]}"}
rm -f "$p12"
grep -q "Apple Distribution" < <(security find-identity -v -p codesigning "$KEYCHAIN") ||
  die "no 'Apple Distribution' identity in IOS_DISTRIBUTION_CERT_P12_BASE64"
cert_serial=$(security find-certificate -c "Apple Distribution" -p "$KEYCHAIN" |
  openssl x509 -noout -serial | sed 's/^serial=//; s/^0*//' | tr '[:lower:]' '[:upper:]')
certs=$(asc certificates list --serial-number "$cert_serial" --output json)
CERT_ID=$(plutil -extract data.0.id raw -o - - <<<"$certs" 2>/dev/null) ||
  die "no App Store Connect certificate matches serial $cert_serial"

# ── Project & capabilities ────────────────────────────────────────────────────
# Generate before fetching profiles so xcodegen writes any .entitlements files first.
log "Generating Xcode project"
APPLE_TEAM_ID=$APPLE_TEAM_ID "$ROOT/scripts/ios-project.sh" >/dev/null
reconcile_capabilities() {
  local bid=$1 entitlements=$2
  [[ -f $entitlements ]] || return 0
  log "Reconciling capabilities for $bid"
  asc bundle-ids capabilities reconcile apply --bundle "$bid" \
    --entitlements "$entitlements" --confirm >/dev/null
}
reconcile_capabilities "$BUNDLE_ID" "$IOS_DIR/Hairpin/Hairpin.entitlements"
reconcile_capabilities "$WATCH_BUNDLE_ID" "$IOS_DIR/HairpinWatch/HairpinWatch.entitlements"

# ── Provisioning profiles ─────────────────────────────────────────────────────
ensure_profile() {
  local bid=$1 dir=$WORK/signing/$bid existing prof_serial bid_id created prof_id
  mkdir -p "$dir"
  # Delete expired or INVALID profiles (e.g. invalidated by capability changes) and fetch active one.
  asc signing fetch --bundle-id "$bid" --profile-type IOS_APP_STORE \
    --delete-stale-profiles --confirm --output "$dir" >/dev/null 2>&1 || true

  existing=$(find "$dir" -maxdepth 1 -name '*.mobileprovision' | head -n 1)
  if [[ -n $existing ]]; then
    security cms -D -i "$existing" >"$WORK/check.plist"
    prof_serial=$(plutil -extract DeveloperCertificates.0 raw "$WORK/check.plist" | base64 -D |
      openssl x509 -inform DER -noout -serial | sed 's/^serial=//; s/^0*//' | tr '[:lower:]' '[:upper:]')
    if [[ $prof_serial == "$cert_serial" ]]; then
      return 0
    fi
    rm -f "$existing"
  fi

  log "Creating App Store profile for $bid (certificate $CERT_ID)"
  bid_id=$(asc bundle-ids list --identifier "$bid" --output json |
    python3 -c 'import json,sys; d=json.load(sys.stdin)["data"]; print(next(x["id"] for x in d if x["attributes"]["identifier"]==sys.argv[1]))' "$bid")
  created=$(asc profiles create --name "$bid App Store ($CERT_ID)" --profile-type IOS_APP_STORE \
    --bundle "$bid_id" --certificate "$CERT_ID" --output json)
  prof_id=$(plutil -extract data.id raw -o - - <<<"$created")
  asc profiles download --id "$prof_id" --output "$dir/$prof_id.mobileprovision" >/dev/null
}

log "Fetching App Store provisioning profiles"
for bid in "$BUNDLE_ID" "$WATCH_BUNDLE_ID"; do
  ensure_profile "$bid"
done
# Xcode 16+ reads UserData; older Xcode reads MobileDevice.
PROFILE_DIRS=("$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
  "$HOME/Library/MobileDevice/Provisioning Profiles")
mkdir -p "${PROFILE_DIRS[@]}"
XCCONFIG=$WORK/signing.xcconfig
EXPORT_PROFILES=""
{
  echo "CODE_SIGN_STYLE = Manual"
  echo "CODE_SIGN_IDENTITY = Apple Distribution"
  echo "DEVELOPMENT_TEAM = $APPLE_TEAM_ID"
  echo "OTHER_CODE_SIGN_FLAGS = --keychain $KEYCHAIN"
} >"$XCCONFIG"
for f in "$WORK"/signing/*/*.mobileprovision; do
  security cms -D -i "$f" >"$WORK/profile.plist"
  uuid=$(plutil -extract UUID raw "$WORK/profile.plist")
  appid=$(plutil -extract Entitlements.application-identifier raw "$WORK/profile.plist")
  bid=${appid#*.}
  for d in "${PROFILE_DIRS[@]}"; do cp "$f" "$d/$uuid.mobileprovision"; done
  # Each target looks up its profile as PROFILE_<bundle id as a C identifier>.
  echo "PROFILE_${bid//[.-]/_} = $uuid" >>"$XCCONFIG"
  EXPORT_PROFILES+="<key>$bid</key><string>$uuid</string>"
done
# shellcheck disable=SC2016 # Xcode build-setting syntax, expanded per target by xcodebuild.
echo 'PROVISIONING_PROFILE_SPECIFIER = $(PROFILE_$(PRODUCT_BUNDLE_IDENTIFIER:c99extidentifier))' >>"$XCCONFIG"

run_xcodebuild() {
  local log_file=$WORK/xcodebuild.log
  if ! xcodebuild "$@" >"$log_file" 2>&1; then
    tail -n 120 "$log_file" >&2
    return 1
  fi
}

# ── Archive ───────────────────────────────────────────────────────────────────
log "Archiving Hairpin watchOS $VERSION ($BUILD_NUMBER)"
ARCHIVE=$WORK/Hairpin.xcarchive
run_xcodebuild -project "$IOS_DIR/Hairpin.xcodeproj" -scheme Hairpin -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$ARCHIVE" -xcconfig "$XCCONFIG" \
  CURRENT_PROJECT_VERSION="$BUILD_NUMBER" archive

# ── Export ────────────────────────────────────────────────────────────────────
cat >"$WORK/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>export</string>
  <key>teamID</key><string>$APPLE_TEAM_ID</string>
  <key>signingStyle</key><string>manual</string>
  <key>signingCertificate</key><string>Apple Distribution</string>
  <key>provisioningProfiles</key><dict>$EXPORT_PROFILES</dict>
  <key>manageAppVersionAndBuildNumber</key><false/>
  <key>uploadSymbols</key><true/>
</dict>
</plist>
PLIST

log "Exporting .ipa to $OUT"
rm -rf "$OUT"
mkdir -p "$OUT"
run_xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportPath "$OUT" \
  -exportOptionsPlist "$WORK/ExportOptions.plist"
IPA=$(find "$OUT" -maxdepth 1 -name '*.ipa' | head -n 1)
[[ -n $IPA ]] || die "export produced no .ipa"
fi

# ── Upload ────────────────────────────────────────────────────────────────────
if [[ $UPLOAD_ONLY == 1 || $DESTINATION == upload ]]; then
  apps=$(asc apps list --bundle-id "$BUNDLE_ID" --output json) || die "asc apps list failed (key $ASC_KEY_ID)"
  APP_ID=$(plutil -extract data.0.id raw -o - - <<<"$apps" 2>/dev/null) ||
    die "API key $ASC_KEY_ID${APPLE_TEAM_ID:+ (team $APPLE_TEAM_ID)} sees no App Store Connect app with bundle id $BUNDLE_ID"
  # Prefer builds upload over publish testflight --upload-only (still waits for ASC discovery).
  log "Uploading $(basename "$IPA") to TestFlight (app $APP_ID)"
  asc builds upload --app "$APP_ID" --ipa "$IPA" --output json >/dev/null
fi

if [[ $UPLOAD_ONLY == 1 ]]; then
  log "Done: uploaded $(basename "$IPA")"
  printf '%s\n' "$IPA"
else
  log "Done: Hairpin watchOS $VERSION ($BUILD_NUMBER)"
  printf '%s (%s)\n' "$VERSION" "$BUILD_NUMBER"
fi
