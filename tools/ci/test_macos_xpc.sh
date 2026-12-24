set -euo pipefail
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$script_dir/../.." && pwd)"
cd "$repo_root"
app="${1:-$repo_root/build/macos/Build/Products/Debug/LestangPdfEditor.app}"
if [[ ! -d "$app" ]]; then
  echo "::error::macOS app not found: $app" >&2
  exit 1
fi
if [[ "${XPC_DIAG_STRIP_HELPER_TEST_EXCEPTIONS:-0}" == '1' ]]; then
  echo "::error::re-signing a test host is not a valid PowerBox proof" >&2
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
validate_package() (
  local bundle_app="$1"
  local dump="$2"
  : > "$dump"
  {
    echo "=== App $bundle_app"
    codesign -d --entitlements :- "$bundle_app"
  } >> "$dump" 2>&1
  codesign -d --entitlements :- "$bundle_app" > "$tmp/App.entitlements"
  local service bundle executable
  for service in DocumentsXPC NetworkXPC; do
    bundle="$bundle_app/Contents/XPCServices/$service.xpc"
    executable="$bundle/Contents/MacOS/$service"
    if [[ ! -x "$executable" ]]; then
      echo "::error::$service was not embedded in Contents/XPCServices" >&2
      exit 1
    fi
    if ! codesign --verify --verbose=4 "$bundle"; then
      echo "::error::$service failed code signature verification" >&2
      exit 1
    fi
    {
      echo "=== $service"
      codesign -d --entitlements :- "$bundle"
    } >> "$dump" 2>&1
    codesign -d --entitlements :- "$bundle" > "$tmp/$service.entitlements"
    assert_contains "$tmp/$service.entitlements" 'com.apple.security.app-sandbox'
    if [[ "$(plutil -extract CFBundlePackageType raw "$bundle/Contents/Info.plist")" != 'XPC!' ]]; then
      echo "::error::$service Info.plist is not an XPC service bundle" >&2
      exit 1
    fi
  done
  assert_contains "$tmp/DocumentsXPC.entitlements" 'com.apple.security.files.bookmarks.document-scope'
  assert_not_contains "$tmp/DocumentsXPC.entitlements" 'com.apple.security.network.client'
  assert_not_contains "$tmp/DocumentsXPC.entitlements" 'com.apple.security.network.server'
  assert_contains "$tmp/NetworkXPC.entitlements" 'com.apple.security.network.client'
  assert_not_contains "$tmp/NetworkXPC.entitlements" 'com.apple.security.network.server'
  assert_not_contains "$tmp/NetworkXPC.entitlements" 'com.apple.security.files.bookmarks.document-scope'
  local helper="$bundle_app/Contents/MacOS/LestangPdfEditorHelper"
  if ! codesign --verify --verbose=4 "$helper"; then
    echo "::error::Helper failed code signature verification" >&2
    exit 1
  fi
  {
    echo "=== Helper"
    codesign -d --entitlements :- "$helper"
  } >> "$dump" 2>&1
  codesign -d --entitlements :- "$helper" > "$tmp/Helper.entitlements"
  assert_contains "$tmp/Helper.entitlements" 'com.apple.security.app-sandbox'
  assert_contains "$tmp/Helper.entitlements" 'com.apple.security.inherit'
  assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.network.client'
  assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.network.server'
  assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.files.user-selected.read-write'
  assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.files.user-selected.read-only'
  assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.get-task-allow'
  assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.cs.allow-jit'
  assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.files.bookmarks.document-scope'
  helper_keys="$(grep -o '<key>com\.apple\.security\.[^<]*' "$tmp/Helper.entitlements" | grep -v 'temporary-exception' | awk 'END { print NR }' || true)"
  if [[ "$helper_keys" != '2' ]]; then
    echo "::error::Helper must keep exactly app-sandbox and inherit entitlements (found $helper_keys)" >&2
    exit 1
  fi
  local entitlement_file
  for entitlement_file in \
    "$tmp/App.entitlements" \
    "$tmp/DocumentsXPC.entitlements" \
    "$tmp/NetworkXPC.entitlements" \
    "$tmp/Helper.entitlements"; do
    assert_not_contains "$entitlement_file" 'com.apple.security.temporary-exception'
  done
  assert_contains macos/Runner/Release.entitlements 'com.apple.security.files.bookmarks.document-scope'
  assert_not_contains macos/Runner/Release.entitlements 'com.apple.security.network.server'
)
if ! validate_package "$app" "$tmp/prebuilt-package.log"; then
  cp "$tmp/prebuilt-package.log" tools/ci/.xpc-prebuilt-entitlements.log || true
  exit 1
fi
cp "$tmp/prebuilt-package.log" tools/ci/.xpc-prebuilt-entitlements.log
xcodebuild_common=(
  -workspace macos/Runner.xcworkspace
  -scheme Runner
  -configuration Debug
  -destination 'platform=macOS'
  -derivedDataPath "$tmp/DerivedData"
)
if [[ "${SKIP_XCODE_TEST:-0}" != '1' ]]; then
  log="$tmp/xcodebuild.log"
  if ! xcodebuild build "${xcodebuild_common[@]}" > "$log" 2>&1; then
    cp "$log" tools/ci/.xcodebuild.log || true
    tail -120 "$log" >&2
    exit 1
  fi
  cp "$log" tools/ci/.xcodebuild.log
  tail -30 "$log"
fi
fresh_app="$tmp/DerivedData/Build/Products/Debug/LestangPdfEditor.app"
if [[ ! -d "$fresh_app" ]]; then
  echo "::error::the normal Xcode build did not produce the application under test" >&2
  exit 1
fi
if ! validate_package "$fresh_app" "$tmp/fresh-package.log"; then
  cp "$tmp/fresh-package.log" tools/ci/.xpc-fresh-entitlements.log
  echo "::error::the freshly built app fails the XPC package checks" >&2
  exit 1
fi
cp "$tmp/fresh-package.log" tools/ci/.xpc-fresh-entitlements.log
if [[ "${RUN_XPC_INTEGRATION:-0}" == '1' ]]; then
  # LaunchServices must supply the document security scope. A file created by
  # the app in its own container is not a PowerBox proof.
  fixture="$tmp/powerbox-fixture.txt"
  printf 'powerbox' > "$fixture"
  bundle_id="$(plutil -extract CFBundleIdentifier raw "$fresh_app/Contents/Info.plist")"
  container="$HOME/Library/Containers/$bundle_id"
  if [[ -d "$container" ]]; then
    find "$container" \( -name 'lestang-xpc-probe.log' -o -name 'lestang-xpc-probe.result' \) -delete 2>/dev/null || true
  fi
  open_log="$tmp/xpc-open.log"
  set +e
  open -n -a "$fresh_app" "$fixture" --args --xpc-integration-probe --xpc-document "$fixture" > "$open_log" 2>&1
  open_rc=$?
  set -e
  if [[ "$open_rc" -ne 0 ]]; then
    cat "$open_log" >&2
    echo "::error::LaunchServices could not open the freshly built app" >&2
    exit "$open_rc"
  fi
  probe_result=
  for _ in {1..120}; do
    if [[ -d "$container" ]]; then
      probe_result="$(find "$container" -name 'lestang-xpc-probe.result' -print -quit 2>/dev/null)"
    fi
    if [[ -n "$probe_result" ]]; then
      break
    fi
    sleep 1
  done
  probe_log=
  if [[ -d "$container" ]]; then
    probe_log="$(find "$container" -name 'lestang-xpc-probe.log' -print -quit 2>/dev/null)"
  fi
  if [[ -n "$probe_log" ]]; then
    cp "$probe_log" tools/ci/.xpc-native-probe.log
    cat "$probe_log"
  else
    cat "$open_log"
  fi
  if [[ -z "$probe_result" ]]; then
    echo "::error::the native XPC application probe did not write its result" >&2
    exit 1
  fi
  probe_rc="$(cat "$probe_result")"
  if [[ "$probe_rc" != '0' ]]; then
    echo "::error::the native XPC application probe failed with exit code $probe_rc" >&2
    exit 1
  fi
  if [[ -z "$probe_log" ]] || ! grep -qF 'XPC_INTEGRATION_PROBE_OK' "$probe_log"; then
    echo "::error::the native XPC application probe did not emit its success marker" >&2
    exit 1
  fi
fi
echo 'macOS XPC package validation passed'
if [[ "${RUN_XPC_INTEGRATION:-0}" == '1' ]]; then
  echo 'Native application XPC integration passed; persistent PowerBox access still requires a real relaunch proof'
else
  echo 'Xcode compilation passed; native XPC integration was not run'
fi
