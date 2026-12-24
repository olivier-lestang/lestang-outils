set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$script_dir/../.." && pwd)"
cd "$repo_root"

app="${1:-$repo_root/build/macos/Build/Products/Debug/LestangPdfEditor.app}"
if [[ ! -d "$app" ]]; then
  echo "::error::macOS app not found: $app" >&2
  exit 1
fi

# Xcode's test action can inject BaseEntitlements.plist into every embedded
# binary. The Flutter-built app is the production package under test. The
# XCTest host is a separate artifact and must never be presented as a
# PowerBox proof. Opt in to disabling that injection for a diagnostic test
# build; the strict package checks below still have to pass.
no_base_entitlements=0
if [[ "${XPC_DIAG_NO_BASE_ENTITLEMENTS:-0}" == '1' ]]; then
  no_base_entitlements=1
fi
if [[ "${XPC_DIAG_STRIP_HELPER_TEST_EXCEPTIONS:-0}" == '1' ]]; then
  echo "::error::XPC_DIAG_STRIP_HELPER_TEST_EXCEPTIONS was removed; re-signing a test host is not a valid PowerBox proof. Use XPC_DIAG_NO_BASE_ENTITLEMENTS=1 for a diagnostic build instead." >&2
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

# validate_package <app bundle> <dump file> <allow test exceptions>
# Checks the signature and entitlements of the app, both XPC services and the
# embedded helper. Strict mode rejects every temporary exception. Test-host
# mode permits only those Xcode-injected exceptions, while retaining all the
# role and helper entitlement checks. The dump keeps the exact signature data
# of the artifact being validated.
validate_package() (
  local bundle_app="$1"
  local dump="$2"
  local allow_test_exceptions="${3:-0}"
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

  if [[ "$allow_test_exceptions" != '1' ]]; then
    local entitlement_file
    for entitlement_file in \
      "$tmp/App.entitlements" \
      "$tmp/DocumentsXPC.entitlements" \
      "$tmp/NetworkXPC.entitlements" \
      "$tmp/Helper.entitlements"; do
      assert_not_contains "$entitlement_file" 'com.apple.security.temporary-exception'
    done
  fi

  assert_contains macos/Runner/Release.entitlements 'com.apple.security.files.bookmarks.document-scope'
  assert_not_contains macos/Runner/Release.entitlements 'com.apple.security.network.server'
)

# The Flutter-built app is the only artifact eligible for strict production
# package validation. In particular, do not mistake a clean XCTest host for a
# clean application package.
if ! validate_package "$app" "$tmp/prebuilt-package.log" 0; then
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
if [[ "$no_base_entitlements" == '1' ]]; then
  xcodebuild_common+=(CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO)
fi

# Compile the application, both XPC services and the integration test bundle.
# App Sandbox integration tests only run when explicitly requested on a
# physical Mac, because a terminal or CI host does not reproduce the
# sandboxed launch of the real application.
if [[ "${SKIP_XCODE_TEST:-0}" != '1' ]]; then
  log="$tmp/xcodebuild-build-for-testing.log"
  if ! xcodebuild build-for-testing "${xcodebuild_common[@]}" > "$log" 2>&1; then
    cp "$log" tools/ci/.xcodebuild-build-for-testing.log || true
    tail -120 "$log" >&2
    exit 1
  fi
  cp "$log" tools/ci/.xcodebuild-build-for-testing.log
  tail -30 "$log"
fi

# The tests run against the freshly built app, not against $app. Validate the
# signature of that exact artifact before running anything, and keep its
# entitlements in tools/ci/.xpc-fresh-entitlements.log for diagnosis.
fresh_app="$tmp/DerivedData/Build/Products/Debug/LestangPdfEditor.app"
if [[ -d "$fresh_app" ]]; then
  # A normal build-for-testing host is allowed to contain Xcode's test
  # exceptions for compilation only. Requesting XCTest requires either a
  # clean host or the explicit NO diagnostic mode.
  fresh_allow_test_exceptions=1
  if [[ "$no_base_entitlements" == '1' ]]; then
    fresh_allow_test_exceptions=0
  fi
  if ! validate_package "$fresh_app" "$tmp/fresh-package.log" "$fresh_allow_test_exceptions"; then
    cp "$tmp/fresh-package.log" tools/ci/.xpc-fresh-entitlements.log
    echo "::error::the freshly built app fails the XPC package checks; signature dump in tools/ci/.xpc-fresh-entitlements.log" >&2
    exit 1
  fi
  cp "$tmp/fresh-package.log" tools/ci/.xpc-fresh-entitlements.log
  if grep -qF 'com.apple.security.temporary-exception' "$tmp/fresh-package.log"; then
    if [[ "${RUN_XPC_INTEGRATION:-0}" == '1' ]]; then
      echo "::error::the XCTest host contains temporary exceptions; rerun with XPC_DIAG_NO_BASE_ENTITLEMENTS=1 to request a clean diagnostic build. This host is not a PowerBox proof." >&2
      exit 1
    fi
    echo "::warning::the XCTest host contains Xcode temporary exceptions; compilation only, not a production PowerBox proof" >&2
  fi
elif [[ "${RUN_XPC_INTEGRATION:-0}" == '1' ]]; then
  echo "::error::RUN_XPC_INTEGRATION requires a freshly built app; do not skip the Xcode test build" >&2
  exit 1
fi

if [[ "${RUN_XPC_INTEGRATION:-0}" == '1' ]]; then
  log="$tmp/xcodebuild-test.log"
  # Run the exact artifact validated above. A plain test action would build
  # and sign it again, invalidating the entitlement evidence.
  if ! xcodebuild test-without-building "${xcodebuild_common[@]}" \
    -only-testing:RunnerTests/XPCWorkerIntegrationTests > "$log" 2>&1; then
    cp "$log" /tmp/lestang-xpc-test-full.log
    cp "$log" tools/ci/.xcodebuild-test-full.log
    # Preserve the test result bundle and any helper crash report next to the
    # script outputs so a failing run can be diagnosed without a new build.
    latest_crash="$(ls -t "$HOME/Library/Logs/DiagnosticReports"/LestangPdfEditorHelper-*.ips 2>/dev/null | head -1 || true)"
    if [[ -n "$latest_crash" ]]; then
      cp "$latest_crash" tools/ci/.xpc-latest-crash.ips
    fi
    xcresult="$(ls -dt "$tmp/DerivedData/Logs/Test/"*.xcresult 2>/dev/null | head -1 || true)"
    if [[ -n "$xcresult" ]]; then
      cp -R "$xcresult" tools/ci/.xpc-test.xcresult
    fi
    tail -120 "$log" >&2
    exit 1
  fi
  tail -30 "$log"
fi

echo 'macOS XPC package validation passed'
if [[ "${RUN_XPC_INTEGRATION:-0}" == '1' ]]; then
  echo 'XCTest integration passed; physical application PowerBox validation is still required'
else
  echo 'Xcode test bundle compilation passed; XCTest and physical PowerBox validation were not run'
fi
