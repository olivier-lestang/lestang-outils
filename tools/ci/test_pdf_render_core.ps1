param([string]$BundleRoot = '')
# Build and run the same portable core and real PDFium parity smoke with MSVC.
# The Windows archive is content-pinned; no system PDFium is accepted.
$ErrorActionPreference = 'Stop'
$root = (Get-Location).Path
$asset = 'pdfium-win-x64.tgz'
$sha256 = '10b05c6add7e0cdc5d675321b794215356c3ec48bff410c673d62a83538b798b'
$url = "https://github.com/bblanchon/pdfium-binaries/releases/download/chromium%2F8244/$asset"
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("lestang-pdf-render-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
$pushed = $false
$bundleSmoke = $null
try {
  $archive = Join-Path $tmp $asset
  Write-Host "PDFium archive: $url"
  Write-Host "Pinned SHA-256: $sha256"
  Invoke-WebRequest -Uri $url -OutFile $archive
  $computed = (Get-FileHash -Algorithm SHA256 -Path $archive).Hash.ToLowerInvariant()
  Write-Host "Computed SHA-256: $computed"
  if ($computed -ne $sha256) { throw 'PDFium SHA-256 mismatch' }
  tar -xzf $archive -C $tmp
  if ($LASTEXITCODE -ne 0) { throw 'PDFium archive extraction failed' }
  $library = Join-Path $tmp 'bin\pdfium.dll'
  if (-not (Test-Path $library)) { throw 'bin/pdfium.dll is absent from the pinned archive' }

  Push-Location $tmp
  $pushed = $true
  & cl /nologo /std:c++17 /EHsc /W4 /WX /DNOMINMAX `
    (Join-Path $root 'native\common\pdf_render_core_smoke.cpp') `
    (Join-Path $root 'native\common\pdf_render_c_api.cpp') `
    /Fe:pdf_render_core_smoke.exe
  if ($LASTEXITCODE -ne 0) { throw 'portable core compilation failed' }
  .\pdf_render_core_smoke.exe
  if ($LASTEXITCODE -ne 0) { throw 'portable core smoke failed' }

  & cl /nologo /std:c++17 /EHsc /W4 /WX /DNOMINMAX `
    (Join-Path $root 'native\common\pdf_render_pdfium_smoke.cpp') `
    (Join-Path $root 'native\common\pdf_render_c_api.cpp') `
    /Fe:pdf_render_pdfium_smoke.exe
  if ($LASTEXITCODE -ne 0) { throw 'PDFium smoke compilation failed' }
  $fixture = Join-Path $root 'test\corpus\pdf-render-quadrants.pdf'
  $out = Join-Path $tmp 'out'
  .\pdf_render_pdfium_smoke.exe $library $fixture $out
  if ($LASTEXITCODE -ne 0) { throw 'real PDFium parity smoke failed' }

  if ($BundleRoot) {
    $bundle = (Resolve-Path $BundleRoot).Path
    $bundled = Join-Path $bundle 'pdfium.dll'
    if (-not (Test-Path $bundled)) { throw 'the Flutter bundle has no pdfium.dll' }
    $pinnedHash = (Get-FileHash -Algorithm SHA256 -Path $library).Hash.ToLowerInvariant()
    $bundleHash = (Get-FileHash -Algorithm SHA256 -Path $bundled).Hash.ToLowerInvariant()
    Write-Host "Pinned library SHA-256: $pinnedHash"
    Write-Host "Bundle library SHA-256: $bundleHash"
    if ($bundleHash -ne $pinnedHash) {
      throw 'the bundled PDFium differs from the pinned chromium/8244 library'
    }

    # GetModuleFileNameW must see the smoke beside the production executable,
    # so the null path resolves the very same bundle pdfium.dll.
    $bundleSmoke = Join-Path $bundle 'pdf_render_pdfium_bundle_smoke.exe'
    & cl /nologo /std:c++17 /EHsc /W4 /WX /DNOMINMAX `
      (Join-Path $root 'native\common\pdf_render_pdfium_smoke.cpp') `
      (Join-Path $root 'native\common\pdf_render_c_api.cpp') `
      "/Fe:$bundleSmoke"
    if ($LASTEXITCODE -ne 0) { throw 'bundle PDFium smoke compilation failed' }
    Push-Location $bundle
    try {
      .\pdf_render_pdfium_bundle_smoke.exe --default $fixture (Join-Path $tmp 'bundle-out')
      if ($LASTEXITCODE -ne 0) { throw 'bundle default PDFium discovery failed' }
    } finally {
      Pop-Location
    }
  }
} finally {
  if ($pushed) { Pop-Location }
  if ($bundleSmoke) { Remove-Item -Force -Path $bundleSmoke -ErrorAction SilentlyContinue }
  Remove-Item -Recurse -Force -Path $tmp -ErrorAction SilentlyContinue
}
