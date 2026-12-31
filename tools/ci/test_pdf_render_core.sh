#!/usr/bin/env bash
# Build and run the same portable core and real PDFium parity smoke on Linux
# and macOS. Every archive is content-pinned; no system PDFium is accepted.
set -euo pipefail

os="${1:-$(uname -s)}"
bundle_root="${2:-}"
case "$os" in
  Linux)
    asset='pdfium-linux-x64.tgz'
    sha256='ad5d71bf468039425f6022ddcb1e4e30059dba4f5b72c65a22cd1f9b4d9aff44'
    library='libpdfium.so'
    compiler="${CXX:-g++}"
    platform_libs='-ldl'
    ;;
  Darwin)
    asset='pdfium-mac-arm64.tgz'
    sha256='507d694c4da611fd9209459644ec85742db0f134baed0fd547f349fa55b334e7'
    library='libpdfium.dylib'
    compiler="${CXX:-clang++}"
    platform_libs=''
    ;;
  *)
    echo "unsupported OS: $os" >&2
    exit 2
    ;;
esac

root="$(pwd)"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/lestang-pdf-render-XXXXXX")"
bundle_smoke=''
trap 'if [[ -n "$bundle_smoke" ]]; then rm -f "$bundle_smoke"; fi; rm -rf "$tmp"' EXIT
url="https://github.com/bblanchon/pdfium-binaries/releases/download/chromium%2F8244/$asset"
archive="$tmp/$asset"
echo "PDFium archive: $url"
echo "Pinned SHA-256: $sha256"
curl -fsSL --retry 3 "$url" -o "$archive"
if [[ "$os" == 'Darwin' ]]; then
  computed="$(shasum -a 256 "$archive" | awk '{print $1}')"
else
  computed="$(sha256sum "$archive" | awk '{print $1}')"
fi
echo "Computed SHA-256: $computed"
[[ "$computed" == "$sha256" ]]
tar -xzf "$archive" -C "$tmp"
[[ -f "$tmp/lib/$library" ]]

"$compiler" -std=c++17 -O1 -Wall -Wextra -Werror \
  "$root/native/common/pdf_render_core_smoke.cpp" \
  "$root/native/common/pdf_render_c_api.cpp" \
  -o "$tmp/pdf_render_core_smoke" $platform_libs
"$tmp/pdf_render_core_smoke"

"$compiler" -std=c++17 -O1 -Wall -Wextra -Werror \
  "$root/native/common/pdf_render_pdfium_smoke.cpp" \
  "$root/native/common/pdf_render_c_api.cpp" \
  -o "$tmp/pdf_render_pdfium_smoke" $platform_libs
"$tmp/pdf_render_pdfium_smoke" "$tmp/lib/$library" \
  "$root/test/corpus/pdf-render-quadrants.pdf" "$tmp/out"

if [[ -n "$bundle_root" ]]; then
  [[ "$os" == 'Linux' ]] || {
    echo "bundle probing is only implemented for Linux in this script" >&2
    exit 2
  }
  bundle_root="$(cd "$bundle_root" && pwd)"
  [[ -x "$bundle_root/LestangPdfEditor" ]] || {
    echo "the Flutter bundle has no executable LestangPdfEditor" >&2
    exit 1
  }
  bundled="$bundle_root/lib/$library"
  [[ -f "$bundled" ]] || {
    echo "the Flutter bundle has no lib/$library" >&2
    exit 1
  }
  pinned_hash="$(sha256sum "$tmp/lib/$library" | awk '{print $1}')"
  bundle_hash="$(sha256sum "$bundled" | awk '{print $1}')"
  echo "Pinned library SHA-256: $pinned_hash"
  echo "Bundle library SHA-256: $bundle_hash"
  [[ "$bundle_hash" == "$pinned_hash" ]] || {
    echo "the bundled PDFium differs from the pinned chromium/8244 library" >&2
    exit 1
  }

  # The smoke must live beside the main executable, which also carries
  # --pdf-worker: /proc/self/exe then resolves lib/libpdfium.so exactly as the
  # production Dart render worker does.
  bundle_smoke="$bundle_root/pdf_render_pdfium_bundle_smoke"
  "$compiler" -std=c++17 -O1 -Wall -Wextra -Werror \
    "$root/native/common/pdf_render_pdfium_smoke.cpp" \
    "$root/native/common/pdf_render_c_api.cpp" \
    -o "$bundle_smoke" $platform_libs
  (
    cd "$bundle_root"
    ./pdf_render_pdfium_bundle_smoke --default \
      "$root/test/corpus/pdf-render-quadrants.pdf" "$tmp/bundle-out"
  )
fi
