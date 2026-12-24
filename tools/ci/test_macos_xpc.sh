#!/bin/bash
set -euo pipefail

app="${1:-$(pwd)/build/macos/Build/Products/Debug/LestangPdfEditor.app}"
if [[ ! -d "$app" ]]; then
  echo "::error::macOS app not found: $app" >&2
  exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

assert_contains() {
  local file="$1" needle="$2"
  if ! grep -qF "$needle" "$file"; then
    echo "::error::$(basename "$file") does not contain $needle" >&2
    exit 1
  fi
}

assert_not_contains() {
  local file="$1" needle="$2"
  if grep -qF "$needle" "$file"; then
    echo "::error::$(basename "$file") unexpectedly contains $needle" >&2
    exit 1
  fi
}

for service in DocumentsXPC NetworkXPC; do
  bundle="$app/Contents/XPCServices/$service.xpc"
  executable="$bundle/Contents/MacOS/$service"
  if [[ ! -x "$executable" ]]; then
    echo "::error::$service was not embedded in Contents/XPCServices" >&2
    exit 1
  fi
  codesign --verify --verbose=4 "$bundle"
  codesign -d --entitlements :- "$bundle" > "$tmp/$service.entitlements"
  assert_contains "$tmp/$service.entitlements" 'com.apple.security.app-sandbox'
  [[ "$(plutil -extract CFBundlePackageType raw "$bundle/Contents/Info.plist")" == 'XPC!' ]]
done

assert_contains "$tmp/DocumentsXPC.entitlements" 'com.apple.security.files.bookmarks.document-scope'
assert_not_contains "$tmp/DocumentsXPC.entitlements" 'com.apple.security.network.client'
assert_not_contains "$tmp/DocumentsXPC.entitlements" 'com.apple.security.network.server'
assert_contains "$tmp/NetworkXPC.entitlements" 'com.apple.security.network.client'
assert_not_contains "$tmp/NetworkXPC.entitlements" 'com.apple.security.network.server'
assert_not_contains "$tmp/NetworkXPC.entitlements" 'com.apple.security.files.bookmarks.document-scope'

helper="$app/Contents/MacOS/LestangPdfEditorHelper"
codesign --verify --verbose=4 "$helper"
codesign -d --entitlements :- "$helper" > "$tmp/Helper.entitlements"
assert_contains "$tmp/Helper.entitlements" 'com.apple.security.app-sandbox'
assert_contains "$tmp/Helper.entitlements" 'com.apple.security.inherit'
assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.network.client'
assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.network.server'
assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.files.bookmarks.document-scope'
helper_keys="$(grep -o '<key>com.apple.security.' "$tmp/Helper.entitlements" | awk 'END { print NR }' || true)"
if [[ "$helper_keys" != '2' ]]; then
  echo "::error::Helper must keep exactly app-sandbox and inherit entitlements" >&2
  exit 1
fi

assert_contains macos/Runner/Release.entitlements 'com.apple.security.files.bookmarks.document-scope'
assert_not_contains macos/Runner/Release.entitlements 'com.apple.security.network.server'

# Compile the application, both XPC services and the integration test
# bundle. App Sandbox integration tests only run when explicitly requested
# on a physical Mac, because a terminal or CI host does not reproduce the
# sandboxed launch of the real application.
if [[ "${SKIP_XCODE_TEST:-0}" != '1' ]]; then
  log="$tmp/xcodebuild-build-for-testing.log"
  if ! xcodebuild build-for-testing \
    -workspace macos/Runner.xcworkspace \
    -scheme Runner \
    -configuration Debug \
    -destination 'platform=macOS' \
    -derivedDataPath "$tmp/DerivedData" > "$log" 2>&1; then
    tail -120 "$log" >&2
    exit 1
  fi
  tail -30 "$log"
fi

if [[ "${RUN_XPC_INTEGRATION:-0}" == '1' ]]; then
  log="$tmp/xcodebuild-test.log"
  if ! xcodebuild test \
    -workspace macos/Runner.xcworkspace \
    -scheme Runner \
    -configuration Debug \
    -destination 'platform=macOS' \
    -only-testing:RunnerTests/XPCWorkerIntegrationTests \
    -derivedDataPath "$tmp/DerivedData" > "$log" 2>&1; then
    tail -120 "$log" >&2
    exit 1
  fi
  tail -30 "$log"
fi

echo 'macOS XPC package and entitlement validation passed'
