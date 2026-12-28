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
probe_bundle_id=
probe_ignore_state=
cleanup() {
  if [[ -n "$probe_bundle_id" ]]; then
    if [[ -z "$probe_ignore_state" ]]; then
      defaults delete "$probe_bundle_id" ApplePersistenceIgnoreState >/dev/null 2>&1 || true
    elif [[ "$probe_ignore_state" == '0' || "$probe_ignore_state" == '1' ]]; then
      defaults write "$probe_bundle_id" ApplePersistenceIgnoreState -bool "$probe_ignore_state" >/dev/null 2>&1 || true
    else
      defaults write "$probe_bundle_id" ApplePersistenceIgnoreState "$probe_ignore_state" >/dev/null 2>&1 || true
    fi
  fi
  rm -rf "$tmp"
}
trap cleanup EXIT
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
  # Lot 594: App Sandbox implies library validation, and the debug build is
  # ad-hoc signed, so the pinned pdfium library cannot share a Team ID with
  # the helper yet. The debug helper carries the audited library-validation
  # exception; a distribution build signs the library with the same Team ID
  # and drops this key.
  assert_contains "$tmp/Helper.entitlements" 'com.apple.security.cs.disable-library-validation'
  assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.network.client'
  assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.network.server'
  assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.files.user-selected.read-write'
  assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.files.user-selected.read-only'
  assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.get-task-allow'
  assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.cs.allow-jit'
  assert_not_contains "$tmp/Helper.entitlements" 'com.apple.security.files.bookmarks.document-scope'
  helper_keys="$(grep -o '<key>com\.apple\.security\.[^<]*' "$tmp/Helper.entitlements" | grep -v 'temporary-exception' | awk 'END { print NR }' || true)"
  if [[ "$helper_keys" != '3' ]]; then
    echo "::error::Helper must keep exactly app-sandbox, inherit and the debug library-validation exception (found $helper_keys)" >&2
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
  # Audit pin: network.server remains debug-only for the Flutter VM service.
  # The production Runner and both XPC services must never inherit it.
  assert_contains macos/Runner/DebugProfile.entitlements 'com.apple.security.network.server'
  assert_not_contains macos/Runner/DebugProfile.entitlements 'com.apple.security.network.client'
  assert_not_contains macos/Runner/Release.entitlements 'com.apple.security.network.client'
)
if ! validate_package "$app" "$tmp/prebuilt-package.log"; then
  cp "$tmp/prebuilt-package.log" tools/ci/.xpc-prebuilt-entitlements.log || true
  exit 1
fi

# Lot 594: the pinned precompiled pdfium of the render handler. The archive
# is content-pinned by sha256: a different archive fails the run instead of
# riding silently. The digest is pinned from the physical runner evidence;
# the first wired run prints the computed digest in its install log.
pdfium_archive_url='https://github.com/bblanchon/pdfium-binaries/releases/download/chromium%2F8230/pdfium-mac-arm64.tgz'
pdfium_archive_sha256='ff40366e606f1e8fc60a1bc263794f386ec6ce0c891f714d87f2e7c38e324110'
install_pdfium() {
  local app="$1" log="$2"
  local service="$app/Contents/XPCServices/DocumentsXPC.xpc"
  local frameworks="$service/Contents/Frameworks"
  local archive="$tmp/pdfium-mac-arm64.tgz"
  : > "$log"
  {
    echo "url: $pdfium_archive_url"
    echo "pinned sha256: $pdfium_archive_sha256"
  } >> "$log"
  if ! curl -fsSL --retry 3 "$pdfium_archive_url" -o "$archive" >> "$log" 2>&1; then
    echo "::error::the pinned pdfium archive could not be downloaded" >&2
    return 1
  fi
  local computed
  computed="$(shasum -a 256 "$archive" | awk '{print $1}')"
  echo "computed sha256: $computed" >> "$log"
  if [[ "$computed" != "$pdfium_archive_sha256" ]]; then
    echo "::error::pdfium sha256 mismatch: computed $computed, pinned $pdfium_archive_sha256" >&2
    return 1
  fi
  if ! tar -xzf "$archive" -C "$tmp" >> "$log" 2>&1; then
    echo "::error::the pinned pdfium archive could not be extracted" >&2
    return 1
  fi
  if [[ ! -f "$tmp/lib/libpdfium.dylib" ]]; then
    echo "::error::libpdfium.dylib was not inside the pinned archive" >&2
    return 1
  fi
  mkdir -p "$frameworks"
  cp "$tmp/lib/libpdfium.dylib" "$frameworks/libpdfium.dylib"
  {
    echo '== embedded library =='
    otool -D "$frameworks/libpdfium.dylib" 2>&1 || true
    otool -l "$frameworks/libpdfium.dylib" 2>/dev/null | grep -A2 LC_BUILD_VERSION || true
  } >> "$log"
  if ! codesign --force --sign - "$frameworks/libpdfium.dylib" >> "$log" 2>&1; then
    echo "::error::the embedded pdfium library could not be signed" >&2
    return 1
  fi
  if ! codesign --force --sign - --preserve-metadata=entitlements "$service" >> "$log" 2>&1; then
    echo "::error::DocumentsXPC could not be re-signed after embedding pdfium" >&2
    return 1
  fi
  if ! codesign --force --sign - --preserve-metadata=entitlements "$app" >> "$log" 2>&1; then
    echo "::error::the app could not be re-signed after embedding pdfium" >&2
    return 1
  fi
  if ! codesign --verify --verbose=4 "$frameworks/libpdfium.dylib" >> "$log" 2>&1; then
    echo "::error::the embedded pdfium library failed code signature verification" >&2
    return 1
  fi
  if ! codesign --verify --verbose=4 "$service" >> "$log" 2>&1; then
    echo "::error::DocumentsXPC failed code signature verification after the pdfium embedding" >&2
    return 1
  fi
  if ! codesign --verify --verbose=4 "$app" >> "$log" 2>&1; then
    echo "::error::the app failed code signature verification after the pdfium embedding" >&2
    return 1
  fi
  echo 'install ok' >> "$log"
  return 0
}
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
# AppKit can restore a previous window before applicationDidFinishLaunching.
# Ignore persisted state for every probe launch, then restore the runner's
# previous preference when this script exits. Existing saved state is kept.
probe_bundle_id="$(plutil -extract CFBundleIdentifier raw "$fresh_app/Contents/Info.plist")"
probe_ignore_state="$(defaults read "$probe_bundle_id" ApplePersistenceIgnoreState 2>/dev/null || true)"
defaults write "$probe_bundle_id" ApplePersistenceIgnoreState -bool true
if [[ "${RUN_XPC_PDF_RENDER:-0}" == '1' ]]; then
  # The embed happens after the fresh package validation so the baseline
  # bundle is proven first; the re-signed bundle is revalidated below.
  if ! install_pdfium "$fresh_app" "$tmp/pdfium-install.log"; then
    cp "$tmp/pdfium-install.log" tools/ci/.xpc-pdfium-install.log || true
    tail -60 "$tmp/pdfium-install.log" >&2
    exit 1
  fi
  cp "$tmp/pdfium-install.log" tools/ci/.xpc-pdfium-install.log
  # The re-signed package must keep the entitlement contract of the app and
  # both services before any probe launches it.
  if ! validate_package "$fresh_app" "$tmp/pdfium-package.log"; then
    cp "$tmp/pdfium-package.log" tools/ci/.xpc-pdfium-package.log
    echo "::error::the pdfium-embedded app fails the XPC package checks" >&2
    exit 1
  fi
  cp "$tmp/pdfium-package.log" tools/ci/.xpc-pdfium-package.log
fi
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
  external_network_arg=
  if [[ "${RUN_XPC_EXTERNAL_NETWORK:-0}" == '1' ]]; then
    external_network_arg='--xpc-external-network'
  fi
  set +e
  # The external network probe is opt-in because it depends on outbound DNS
  # and HTTP access from the physical runner.
  open -n -a "$fresh_app" "$fixture" --args --xpc-integration-probe --xpc-document "$fixture" $external_network_arg > "$open_log" 2>&1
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
    # LaunchServices does not forward a GUI app's stdout to `open`. Preserve
    # the launch and system evidence when the app dies before its probe starts.
    {
      echo '===== open log ====='
      cat "$open_log"
      echo '===== application container ====='
      if [[ -d "$container" ]]; then
        ls -la "$container" 2>&1 || true
      else
        echo "missing: $container"
      fi
      echo '===== probe processes ====='
      ps -axo pid,ppid,stat,etime,command | \
        grep -E 'LestangPdfEditor|DocumentsXPC|NetworkXPC' | grep -v grep || true
      echo '===== recent crash reports ====='
      find "$HOME/Library/Logs/DiagnosticReports" -maxdepth 1 -type f \
        \( -name 'LestangPdfEditor*' -o -name 'DocumentsXPC*' \) -print \
        2>/dev/null | sort | tail -10 || true
      echo '===== recent application log ====='
      log show --last 5m --style compact \
        --predicate 'process == "LestangPdfEditor" OR process == "DocumentsXPC" OR process == "NetworkXPC"' \
        2>&1 | tail -80 || true
    } | tee tools/ci/.xpc-native-probe.log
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
  # The registered backend refuses a job outside the supervised XPC context
  # ( lot 595 ): no service context marker, no trampoline bounds. The
  # unsigned worker binary of the self-test step answers the explicit
  # supervision refusal instead of executing the job, so a bare launch can
  # never process hostile input through the registered backend. The signed
  # helper of the bundle is only ever launched by its XPC services.
  unsupervised_bin="./native_worker_self_test"
  if [[ ! -x "$unsupervised_bin" ]]; then
    echo "::error::the unsigned worker binary of the self-test step is absent" >&2
    exit 1
  fi
  production_refusal="$tmp/production-refusal.txt"
  set +e
  "$unsupervised_bin" \
    --job-id lot-595-unsupervised --role render \
    --input "$fixture" --output "$tmp/production-output.bin" \
    --result-json "$tmp/production-result.json" > "$production_refusal" 2>&1
  unsupervised_rc=$?
  set -e
  echo "unsupervised production job exit code: $unsupervised_rc"
  cat "$production_refusal" || true
  cp "$production_refusal" tools/ci/.xpc-production-refusal.log || true
  if [[ "$unsupervised_rc" -ne 3 ]] || ! grep -qF 'sandbox_supervision_unverified' "$production_refusal"; then
    echo "::error::the unsupervised worker did not answer the supervision refusal" >&2
    exit 1
  fi
fi

if [[ "${RUN_XPC_POWERBOX_PERSISTENT:-0}" == '1' ]]; then
  # Two real application launches are required: the first one stores a
  # security-scoped bookmark in the app container, the second one resolves it
  # through DocumentsXPC after the process has exited.
  fixture="$tmp/powerbox-persistent-fixture.txt"
  # The relaunch probe pins this exact 19-byte fixture content when
  # DocumentsXPC reads the document back through the fresh bookmark.
  printf 'persistent-powerbox' > "$fixture"
  bundle_id="$(plutil -extract CFBundleIdentifier raw "$fresh_app/Contents/Info.plist")"
  container="$HOME/Library/Containers/$bundle_id"
  bookmark_name='lestang-xpc-persistent.bookmark'
  if [[ -d "$container" ]]; then
    find "$container" \( -name 'lestang-xpc-probe.log' -o -name 'lestang-xpc-probe.result' -o -name "$bookmark_name" \) -delete 2>/dev/null || true
  fi

  persist_open_log="$tmp/xpc-powerbox-persist-open.log"
  set +e
  open -n -a "$fresh_app" "$fixture" --args --xpc-powerbox-persist --xpc-document "$fixture" > "$persist_open_log" 2>&1
  persist_open_rc=$?
  set -e
  if [[ "$persist_open_rc" -ne 0 ]]; then
    cat "$persist_open_log" >&2
    echo "::error::LaunchServices could not open the persistent PowerBox probe" >&2
    exit "$persist_open_rc"
  fi
  cp "$persist_open_log" tools/ci/.xpc-powerbox-persist-open.log 2>/dev/null || true
  persist_result=
  for _ in {1..60}; do
    if [[ -d "$container" ]]; then
      persist_result="$(find "$container" -name 'lestang-xpc-probe.result' -print -quit 2>/dev/null)"
    fi
    if [[ -n "$persist_result" ]]; then
      break
    fi
    sleep 1
  done
  persist_log=
  if [[ -d "$container" ]]; then
    persist_log="$(find "$container" -name 'lestang-xpc-probe.log' -print -quit 2>/dev/null)"
  fi
  if [[ -n "$persist_log" ]]; then
    cp "$persist_log" tools/ci/.xpc-powerbox-persist.log
    cat "$persist_log"
  else
    cat "$persist_open_log"
  fi
  if [[ -z "$persist_result" ]] || [[ "$(cat "$persist_result")" != '0' ]] || \
     [[ -z "$persist_log" ]] || ! grep -qF 'XPC_POWERBOX_PERSIST_OK' "$persist_log"; then
    echo "::error::the first launch did not store a persistent PowerBox bookmark" >&2
    exit 1
  fi
  bookmark_path=
  if [[ -d "$container" ]]; then
    bookmark_path="$(find "$container" -name "$bookmark_name" -print -quit 2>/dev/null)"
  fi
  if [[ -z "$bookmark_path" ]]; then
    echo "::error::the persistent bookmark file is missing from the app container" >&2
    exit 1
  fi

  # Keep the bookmark, remove only the previous probe outputs, then launch a
  # fresh process to resolve it through DocumentsXPC.
  if [[ -d "$container" ]]; then
    find "$container" \( -name 'lestang-xpc-probe.log' -o -name 'lestang-xpc-probe.result' \) -delete 2>/dev/null || true
  fi
  persistent_open_log="$tmp/xpc-powerbox-persistent-open.log"
  set +e
  open -n -a "$fresh_app" --args --xpc-powerbox-persistent > "$persistent_open_log" 2>&1
  persistent_open_rc=$?
  set -e
  if [[ "$persistent_open_rc" -ne 0 ]]; then
    cat "$persistent_open_log" >&2
    echo "::error::LaunchServices could not open the persistent PowerBox relaunch probe" >&2
    exit "$persistent_open_rc"
  fi
  cp "$persistent_open_log" tools/ci/.xpc-powerbox-persistent-open.log 2>/dev/null || true
  persistent_result=
  for _ in {1..60}; do
    if [[ -d "$container" ]]; then
      persistent_result="$(find "$container" -name 'lestang-xpc-probe.result' -print -quit 2>/dev/null)"
    fi
    if [[ -n "$persistent_result" ]]; then
      break
    fi
    sleep 1
  done
  persistent_log=
  if [[ -d "$container" ]]; then
    persistent_log="$(find "$container" -name 'lestang-xpc-probe.log' -print -quit 2>/dev/null)"
  fi
  if [[ -n "$persistent_log" ]]; then
    cp "$persistent_log" tools/ci/.xpc-powerbox-persistent.log
    cat "$persistent_log"
  else
    cat "$persistent_open_log"
  fi
  if [[ -z "$persistent_result" ]] || [[ "$(cat "$persistent_result")" != '0' ]] || \
     [[ -z "$persistent_log" ]] || ! grep -qF 'XPC_POWERBOX_PERSISTENT_PROBE_OK' "$persistent_log"; then
    echo "::error::the relaunched application could not resolve the persistent PowerBox bookmark" >&2
    exit 1
  fi
fi

if [[ "${RUN_XPC_PDF_RENDER:-0}" == '1' ]]; then
  # The last gate of ADR 0013: a real PDF through the production render
  # path. LaunchServices supplies the PowerBox claim on the fixture, the
  # app hands a transient bookmark to DocumentsXPC, and the supervised
  # helper renders page one with the pinned pdfium beneath the job limits.
  # Lot 596: the same probe also proves the production runJob protocol
  # renders the document through the activated render role handler.
  # Lot 597: the same probe also walks the native macos_worker channel
  # entry, so the bookmark, the job and the bitmap bytes answer the exact
  # route the Flutter door of the application registers.
  # Lot 600: the same probe walks the read entry of the channel too, the
  # outline and the links of the fixture answer the supervised read job.
  # Lot 601: the page text of the fixture walks the same door with its
  # page, the text string and its character rects answer the probe.
  # Lot 602: the search of the fixture walks the same door with its
  # query, the hits with their code unit ranges and merged rects answer
  # the probe.
  # Lot 609: the crop of the visible area walks the same render door (
  # ADR 0017 ), the probe asks a 72 by 72 point rect of the letter
  # fixture at 150 dpi and the measured answer must name the 150 by
  # 150 pixel raster of the crop alone, the supervised job clips the
  # render the way the raw road of the stage asks it.
  # Lot 606: the image role handler rides the same gate. The fixture
  # PNG is generated here deterministically ( the pure stdlib walk of
  # python3, no network, no fixture binary in the corpus ), the stb
  # subset of the helper build decodes it, and the supervised job
  # answers the JPEG of the ask.
  fixture_pdf="$tmp/pdf-render-fixture.pdf"
  cp test/corpus/pdf-render-probe.pdf "$fixture_pdf"
  bundle_id="$(plutil -extract CFBundleIdentifier raw "$fresh_app/Contents/Info.plist")"
  container="$HOME/Library/Containers/$bundle_id"
  if [[ -d "$container" ]]; then
    find "$container" \( -name 'lestang-xpc-probe.log' -o -name 'lestang-xpc-probe.result' \) -delete 2>/dev/null || true
  fi
  render_open_log="$tmp/xpc-pdf-render-open.log"
  set +e
  open -n -a "$fresh_app" "$fixture_pdf" --args --xpc-pdf-render --xpc-document "$fixture_pdf" > "$render_open_log" 2>&1
  render_open_rc=$?
  set -e
  if [[ "$render_open_rc" -ne 0 ]]; then
    cat "$render_open_log" >&2
    echo "::error::LaunchServices could not open the PDF render probe" >&2
    exit "$render_open_rc"
  fi
  cp "$render_open_log" tools/ci/.xpc-pdf-render-open.log 2>/dev/null || true
  render_result=
  for _ in {1..180}; do
    if [[ -d "$container" ]]; then
      render_result="$(find "$container" -name 'lestang-xpc-probe.result' -print -quit 2>/dev/null)"
    fi
    if [[ -n "$render_result" ]]; then
      break
    fi
    sleep 1
  done
  render_log=
  if [[ -d "$container" ]]; then
    render_log="$(find "$container" -name 'lestang-xpc-probe.log' -print -quit 2>/dev/null)"
  fi
  if [[ -n "$render_log" ]]; then
    cp "$render_log" tools/ci/.xpc-pdf-render.log
    cat "$render_log"
  else
    cat "$render_open_log"
  fi
  if [[ -z "$render_result" ]] || [[ "$(cat "$render_result")" != '0' ]] || \
     [[ -z "$render_log" ]] || ! grep -qF 'XPC_PDF_RENDER_PROBE_OK' "$render_log" || \
     ! grep -qF 'XPC_PRODUCTION_RENDER_OK' "$render_log" || \
     ! grep -qF 'XPC_CHANNEL_RENDER_OK' "$render_log" || \
     ! grep -qF 'XPC_CHANNEL_CROP_RENDER_OK' "$render_log" || \
     ! grep -qF 'XPC_CHANNEL_TEXT_OK' "$render_log" || \
     ! grep -qF 'XPC_CHANNEL_SEARCH_OK' "$render_log" || \
     ! grep -qF 'XPC_CHANNEL_DOCINFO_OK' "$render_log" || \
     ! grep -qF 'XPC_CHANNEL_SIGNATURES_OK' "$render_log" || \
     ! grep -qF 'XPC_CHANNEL_PAGES_OK' "$render_log" || \
     ! grep -qF 'XPC_CHANNEL_READ_OK' "$render_log"; then
    echo "::error::the supervised pdfium render probe did not prove the real PDF, the production render job, the native channel route and the native channel reads ( structure, text, search, trust scan, signatures and the open ask )" >&2
    exit 1
  fi

  # Lot 606: the image convert probe. The same LaunchServices PowerBox
  # claim walks a generated PNG fixture, the app hands a transient
  # bookmark to DocumentsXPC and the supervised helper converts the
  # image to the JPEG of the ask beneath the same job limits.
  fixture_png="$tmp/image-convert-fixture.png"
  python3 - "$fixture_png" <<'PYIMG'
import struct, sys, zlib
def chunk(tag, data):
    return (struct.pack('>I', len(data)) + tag + data +
            struct.pack('>I', zlib.crc32(tag + data) & 0xffffffff))
w, h = 16, 12
rows = bytearray()
for y in range(h):
    rows.append(0)
    for x in range(w):
        rows.append((x * 16) % 256)
        rows.append((y * 21) % 256)
        rows.append(0x80)
ihdr = struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)
png = (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', ihdr) +
       chunk(b'IDAT', zlib.compress(bytes(rows), 9)) +
       chunk(b'IEND', b''))
open(sys.argv[1], 'wb').write(png)
PYIMG
  if [[ ! -s "$fixture_png" ]]; then
    echo "::error::the image convert fixture could not be generated" >&2
    exit 1
  fi
  if [[ -d "$container" ]]; then
    find "$container" \( -name 'lestang-xpc-probe.log' -o -name 'lestang-xpc-probe.result' \) -delete 2>/dev/null || true
  fi
  image_open_log="$tmp/xpc-image-convert-open.log"
  set +e
  open -n -a "$fresh_app" "$fixture_png" --args --xpc-image-convert --xpc-document "$fixture_png" > "$image_open_log" 2>&1
  image_open_rc=$?
  set -e
  if [[ "$image_open_rc" -ne 0 ]]; then
    cat "$image_open_log" >&2
    echo "::error::LaunchServices could not open the image convert probe" >&2
    exit "$image_open_rc"
  fi
  cp "$image_open_log" tools/ci/.xpc-image-convert-open.log 2>/dev/null || true
  image_result=
  for _ in {1..180}; do
    if [[ -d "$container" ]]; then
      image_result="$(find "$container" -name 'lestang-xpc-probe.result' -print -quit 2>/dev/null)"
    fi
    if [[ -n "$image_result" ]]; then
      break
    fi
    sleep 1
  done
  image_log=
  if [[ -d "$container" ]]; then
    image_log="$(find "$container" -name 'lestang-xpc-probe.log' -print -quit 2>/dev/null)"
  fi
  if [[ -n "$image_log" ]]; then
    cp "$image_log" tools/ci/.xpc-image-convert.log
    cat "$image_log"
  else
    cat "$image_open_log"
  fi
  if [[ -z "$image_result" ]] || [[ "$(cat "$image_result")" != '0' ]] || \
     [[ -z "$image_log" ]] || ! grep -qF 'XPC_IMAGE_CONVERT_OK' "$image_log"; then
    echo "::error::the supervised image convert probe did not prove the real PNG to JPEG job" >&2
    exit 1
  fi
fi

echo 'macOS XPC package validation passed'
if [[ "${RUN_XPC_INTEGRATION:-0}" == '1' ]]; then
  echo 'Native application XPC integration passed'
  if [[ "${RUN_XPC_EXTERNAL_NETWORK:-0}" == '1' ]]; then
    echo 'External network diagnostic passed'
  else
    echo 'External network diagnostic was not run; set RUN_XPC_EXTERNAL_NETWORK=1 to prove it'
  fi
else
  echo 'Xcode compilation passed; native XPC integration was not run'
fi
if [[ "${RUN_XPC_POWERBOX_PERSISTENT:-0}" == '1' ]]; then
  echo 'Persistent PowerBox relaunch probe passed'
else
  echo 'Persistent PowerBox relaunch proof was not run; set RUN_XPC_POWERBOX_PERSISTENT=1 to prove it'
fi
if [[ "${RUN_XPC_PDF_RENDER:-0}" == '1' ]]; then
  echo 'Real PDF render probe passed, including the production render job and the image convert job'
else
  echo 'Real PDF render proof was not run; set RUN_XPC_PDF_RENDER=1 to prove it'
fi
