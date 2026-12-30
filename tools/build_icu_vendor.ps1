<#
  Lot 637 : builds the vendored ICU of the i18n core.

  The runner formats every number, date, time and currency through ICU
  ( native/i18n/icu_wrapper.cpp ). The clone carries no ICU of its own :
  this script fetches the pinned release once, builds the data with the
  filter of native/i18n/icu-data-filter.json, and assembles the tree
  that windows/runner/CMakeLists.txt looks for :

      native/i18n/vendor/icu/include/unicode   the headers
      native/i18n/vendor/icu/lib/*.lib         the import libraries
      native/i18n/vendor/icu/bin/icuuc79.dll   the libraries
      native/i18n/vendor/icu/bin/icuin79.dll
      native/i18n/vendor/icu/bin/icudt79.dll   the filtered data

  Run it once from the clone, then commit the vendor folder :

      powershell -ExecutionPolicy Bypass -File tools/build_icu_vendor.ps1
      git add native/i18n/vendor
      git commit -m "Lot 637 : vendore ICU 79.1 filtre"
      git push

  Prerequisites : the Build Tools of Visual Studio ( the build of the
  app already needs them ) and a Python 3 on the PATH, which the ICU
  data build tool runs on :

      winget install Python.Python.3.13

  The downloads and the intermediate files stay in
  %LOCALAPPDATA%\lestang-outils\icu-cache ( about 1 Go, reused by the
  next run, dropped by -CleanCache ).
#>

[CmdletBinding()]
param(
  [string] $IcuVersion = '79.1',
  [switch] $CleanCache,
  [switch] $RebuildData
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

# a native tool that writes on stderr ( pkgdata does when a mode is
# unavailable ) must not stop the script before it tries the next one
if (Get-Variable PSNativeCommandUseErrorActionPreference -ErrorAction SilentlyContinue) {
  $PSNativeCommandUseErrorActionPreference = $false
}

$release = 'release-' + $IcuVersion
$baseUrl = 'https://github.com/unicode-org/icu/releases/download/' + $release

$repoRoot = Split-Path -Parent $PSScriptRoot
$vendor = Join-Path $repoRoot 'native/i18n/vendor/icu'
$filter = Join-Path $repoRoot 'native/i18n/icu-data-filter.json'
$cache = Join-Path $env:LOCALAPPDATA 'lestang-outils/icu-cache'

function Write-Step([string] $message) {
  Write-Host ''
  Write-Host ('== ' + $message) -ForegroundColor Cyan
}

function Write-Note([string] $message) {
  Write-Host ('   ' + $message)
}

function Find-FirstDirectory([string] $root, [string] $leaf) {
  $hit = Get-ChildItem -Path $root -Directory -Recurse -Filter $leaf -ErrorAction SilentlyContinue |
    Sort-Object { $_.FullName.Length } -Descending |
    Select-Object -First 1
  if (-not $hit) { throw ('the tree under ' + $root + ' carries no ' + $leaf + ' folder') }
  return $hit.FullName
}

function Find-FirstFile([string] $root, [string] $leaf) {
  $hit = Get-ChildItem -Path $root -File -Recurse -Filter $leaf -ErrorAction SilentlyContinue |
    Sort-Object { $_.FullName.Length } -Descending |
    Select-Object -First 1
  if (-not $hit) { throw ('the tree under ' + $root + ' carries no ' + $leaf) }
  return $hit.FullName
}

# a hard link costs no space when the volume allows it, a plain copy
# answers otherwise
function Link-Or-Copy([string] $source, [string] $target) {
  if (Test-Path $target) { return }
  try {
    New-Item -ItemType HardLink -Path $target -Target $source -ErrorAction Stop | Out-Null
  } catch {
    Copy-Item $source $target -Force
  }
}

# --- the guards ----------------------------------------------------

if (-not (Test-Path $filter)) {
  throw ('the filter of the data is missing : ' + $filter)
}

$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) {
  throw 'no python on the PATH : winget install Python.Python.3.13'
}

if ($CleanCache -and (Test-Path $cache)) {
  Remove-Item $cache -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $cache | Out-Null

# --- 1. the three archives of the pinned release -------------------

Write-Step ('fetching ICU ' + $IcuVersion)

$assets = [ordered]@{
  sources = 'icu4c-' + $IcuVersion + '-sources.zip'
  data = 'icu4c-' + $IcuVersion + '-data.zip'
  binaries = 'icu4c-' + $IcuVersion + '-Win64-MSVC2026.zip'
}

$zips = @{}
foreach ($key in $assets.Keys) {
  $name = $assets[$key]
  $zip = Join-Path $cache $name
  $zips[$key] = $zip
  if (Test-Path $zip) {
    Write-Note ('cached   ' + $name)
    continue
  }
  Write-Note ('download ' + $name)
  Invoke-WebRequest -Uri ($baseUrl + '/' + $name) -OutFile $zip -UseBasicParsing
}

# --- 2. unpack, merge and build the data ---------------------------

$srcDir = Join-Path $cache 'sources'
$dataDir = Join-Path $cache 'data'
$binDir = Join-Path $cache 'binaries'
$workDir = Join-Path $cache 'build'
$outDir = Join-Path $workDir 'out'
$tmpDir = Join-Path $workDir 'tmp'

Write-Step 'unpacking'

$pairs = @(
  @($zips['sources'], $srcDir),
  @($zips['data'], $dataDir),
  @($zips['binaries'], $binDir)
)
foreach ($pair in $pairs) {
  $zipPath = $pair[0]
  $destPath = $pair[1]
  if (Test-Path $destPath) { continue }
  New-Item -ItemType Directory -Force -Path $destPath | Out-Null
  Write-Note ('extract  ' + (Split-Path -Leaf $zipPath))
  Expand-Archive -Path $zipPath -DestinationPath $destPath -Force
}

# the root of the sources is the one that holds common/unicode/utypes.h :
# the tree carries other folders named common, deep in the CLDR dtd
# payload, and the deepest match is the wrong one
$utypes = Find-FirstFile $srcDir 'utypes.h'
$sourceCommon = Split-Path -Parent (Split-Path -Parent $utypes)
if ((Split-Path -Leaf $sourceCommon) -ne 'common') {
  throw ('the sources carry no common/unicode/utypes.h, the probe stopped on ' + $utypes)
}
$icuSource = Split-Path -Parent $sourceCommon
$dataTarget = Join-Path $icuSource 'data'

# a data root that walks into the dtd payload of the CLDR is the mark of
# a source root read from the wrong folder : refuse it instead of
# copying the release data inside the dtd tree once more
if ($dataTarget -match 'dtd') {
  throw ('the source root stepped into the dtd payload : ' + $dataTarget)
}
Write-Note ('source  ' + $icuSource)

$genrb = Find-FirstFile $binDir 'genrb.exe'
$toolDir = Split-Path -Parent $genrb
$pkgdata = Find-FirstFile $toolDir 'pkgdata.exe'

# the filter and the release stamp the compiled data : an unchanged pair
# reuses it, so a packaging fix costs seconds instead of the nine hundred
# genrb of the locales
$stamp = $IcuVersion + ' ' + (Get-FileHash $filter -Algorithm SHA256).Hash
$marker = Join-Path $workDir 'built.txt'
$reuse = (-not $RebuildData) -and
  (Test-Path $marker) -and
  ((Get-Content -Raw $marker).Trim() -eq $stamp) -and
  (Test-Path $outDir) -and
  (Get-ChildItem -Path $tmpDir -Recurse -Filter 'icudata.lst' -ErrorAction SilentlyContinue)

if ($reuse) {
  Write-Step 'reusing the compiled data of the cache'
  Write-Note 'the filter and the release did not move, -RebuildData forces a build'
} else {
  Write-Step 'merging the data sources'

  # the root of the data archive is the folder that holds misc/supplementalData.txt
  $supplemental = Find-FirstFile $dataDir 'supplementalData.txt'
  $dataPacked = Split-Path -Parent (Split-Path -Parent $supplemental)

  if (-not (Test-Path $dataTarget)) {
    New-Item -ItemType Directory -Force -Path $dataTarget | Out-Null
  }
  if ($dataPacked -ne $dataTarget) {
    Write-Note ($dataPacked + '  ->  ' + $dataTarget)
    Copy-Item (Join-Path $dataPacked '*') $dataTarget -Recurse -Force
  }
  foreach ($needed in @('locales', 'misc')) {
    if (-not (Test-Path (Join-Path $dataTarget $needed))) {
      throw ('the merged data carries no ' + $needed + ' folder under ' + $dataTarget)
    }
  }

  Write-Step 'building the filtered data'

  $pythonRoot = Split-Path -Parent (Find-FirstDirectory $srcDir 'icutools')

  # windows-exec builds every command line as
  # <tool_dir>/<tool>/<tool_cfg>/<tool>.exe, the shape an ICU build of
  # Visual Studio leaves behind. The release ships its tools flat in
  # bin64, so the cache stages that shape once, hard linked ( a copy when
  # the volume refuses the link ), and tool_cfg names it.
  $toolCfg = 'x64/Release'
  $stageDir = Join-Path $cache 'tools'
  Remove-Item $stageDir -Recurse -Force -ErrorAction SilentlyContinue
  $toolExes = Get-ChildItem -Path $toolDir -File -Filter '*.exe'
  $toolDlls = Get-ChildItem -Path $toolDir -File -Filter '*.dll'
  foreach ($toolExe in $toolExes) {
    $toolHome = Join-Path $stageDir ($toolExe.BaseName + '/' + $toolCfg)
    New-Item -ItemType Directory -Force -Path $toolHome | Out-Null
    Link-Or-Copy $toolExe.FullName (Join-Path $toolHome $toolExe.Name)
    foreach ($toolDll in $toolDlls) {
      Link-Or-Copy $toolDll.FullName (Join-Path $toolHome $toolDll.Name)
    }
  }
  Write-Note ('staged  ' + $toolExes.Length + ' tools under ' + $toolCfg)

  Remove-Item $workDir -Recurse -Force -ErrorAction SilentlyContinue
  New-Item -ItemType Directory -Force -Path $outDir | Out-Null
  New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null

  Write-Note ('tools   ' + $toolDir)
  Write-Note ('sources ' + $dataTarget)

  $env:PYTHONPATH = $pythonRoot
  & python -m icutools.databuilder --mode windows-exec --src_dir $dataTarget --filter_file $filter --out_dir $outDir --tmp_dir $tmpDir --tool_dir $stageDir --tool_cfg $toolCfg --verbose
  if ($LASTEXITCODE -ne 0) {
    throw 'the ICU data build tool failed, see the output above'
  }
  Set-Content -Path $marker -Value $stamp -NoNewline
}


# --- 4. package the data -------------------------------------------

Write-Step 'packaging the icudt'

$list = Get-ChildItem -Path $tmpDir, $outDir -File -Recurse -Filter 'icudata.lst' -ErrorAction SilentlyContinue |
  Sort-Object LastWriteTime -Descending |
  Select-Object -First 1
if (-not $list) {
  throw 'the data build left no icudata.lst, pkgdata cannot pack it'
}

$packDir = Join-Path $workDir 'pack'
Remove-Item $packDir -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $packDir | Out-Null

# pkgdata knows the modes files, dll, common and static. The dll mode
# is the one the shipped library needs: the released icuuc79.dll
# imports its common data from icudt79.dll ( the icudt79_dat entry of
# its import table ), so a bundle that carries the library without
# that DLL never reaches main, whatever u_setDataDirectory is told.
# A plain .dat only serves an icuuc built with the file packaging,
# which the release does not ship. The dll built below carries the
# filtered tree: the filter keeps its size and the loader finds its
# import.
$dataDll = 'icudt79.dll'
$package = 'icudt79'
$comment = 'Lestang Outils i18n core, ICU ' + $IcuVersion + ', filtered'

# pkgdata runs the linker of the Visual Studio toolset to build the
# data DLL, and this shell carries neither its PATH nor its INCLUDE
# and LIB. vcvarsall of the latest install with the C++ tools sets
# the three, the glob of the two Program Files roots answers when
# the installer of vswhere is missing.
function Find-VcVars {
  $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
  if (Test-Path $vswhere) {
    $hit = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -find 'VC/Auxiliary/Build/vcvarsall.bat' |
      Select-Object -First 1
    if ($hit -and (Test-Path $hit)) { return $hit }
  }
  foreach ($root in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
    if (-not $root) { continue }
    $pattern = Join-Path $root 'Microsoft Visual Studio/*/*/VC/Auxiliary/Build/vcvarsall.bat'
    $hit = Get-ChildItem -Path $pattern -File -ErrorAction SilentlyContinue |
      Sort-Object FullName -Descending |
      Select-Object -First 1
    if ($hit) { return $hit.FullName }
  }
  return $null
}

$vcvars = Find-VcVars
if (-not $vcvars) {
  throw 'no Visual Studio C++ toolset: the dll mode of pkgdata needs the linker of the Build Tools'
}
Write-Note ('vcvars   ' + $vcvars)
foreach ($line in (& cmd /c ('"' + $vcvars + '" x64 >nul && set'))) {
  if ($line -match '^([^=]+)=(.*)

Write-Note ('pkgdata -m dll -p ' + $package)
& $pkgdata -m dll -C $comment -p $package -s $outDir -d $packDir $list.FullName
$dataPath = Join-Path $packDir $dataDll

if ($LASTEXITCODE -ne 0 -or -not (Test-Path $dataPath)) {
  # the release carries its own icudt79.dll: the application then
  # starts with the full data of the release, 30 Mo instead of the
  # filtered tree. A loud warning, never a silent fallback.
  $release = Find-FirstFile $binDir $dataDll
  Copy-Item $release $dataPath -Force
  Write-Warning ('the filtered dll failed, the vendor carries the data of the release : ' + [math]::Round((Get-Item $dataPath).Length / 1MB, 1) + ' Mo')
}
Write-Note ('packaged ' + $dataDll + '  (' + [math]::Round((Get-Item $dataPath).Length / 1MB, 1) + ' Mo)')

# --- 5. the vendor tree of the runner ------------------------------

Write-Step 'assembling the vendor tree'

Remove-Item $vendor -Recurse -Force -ErrorAction SilentlyContinue
$vInclude = Join-Path $vendor 'include'
$vLib = Join-Path $vendor 'lib'
$vBin = Join-Path $vendor 'bin'
New-Item -ItemType Directory -Force -Path $vInclude | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $vInclude 'unicode') | Out-Null
New-Item -ItemType Directory -Force -Path $vLib | Out-Null
New-Item -ItemType Directory -Force -Path $vBin | Out-Null

Copy-Item (Join-Path $icuSource 'common/unicode/*') (Join-Path $vInclude 'unicode') -Recurse -Force
Copy-Item (Join-Path $icuSource 'i18n/unicode/*') (Join-Path $vInclude 'unicode') -Recurse -Force

$libFile = Find-FirstFile $binDir 'icuuc*.lib'
Copy-Item (Join-Path (Split-Path -Parent $libFile) '*.lib') $vLib -Force

# FindICU of CMake looks for icuuc.lib and icuin.lib without the
# version digits, while the release names its import libraries
# icuuc79.lib and icuin79.lib: the vendor keeps both spellings, the
# import library stays bound to the icuuc79.dll it describes.
Get-ChildItem -Path $vLib -File -Filter 'icu*.lib' | ForEach-Object {
  $alias = $_.Name -replace '^(icu[a-z]+)\d+(d?)\.lib$', '$1$2.lib'
  if ($alias -ne $_.Name) {
    $target = Join-Path $vLib $alias
    if (-not (Test-Path $target)) {
      Copy-Item $_.FullName $target -Force
    }
  }
}
if (-not (Test-Path (Join-Path $vLib 'icuuc.lib'))) {
  throw 'the vendor holds no icuuc.lib, FindICU of CMake cannot bind the release import library'
}

# the two libraries the runner links and the data DLL they import
# ride beside the exe ; the other DLLs of the release ( icuio, icutu,
# icuinfo ) have no caller here
$dlls = Get-ChildItem -Path $binDir -File -Recurse -Filter 'icu*79.dll' |
  Where-Object { $_.Name -match '^(icuuc|icuin)79\.dll$' }
if (-not $dlls) {
  throw 'the release carries neither icuuc79.dll nor icuin79.dll'
}
Copy-Item $dlls.FullName $vBin -Force
Copy-Item $dataPath (Join-Path $vBin $dataDll) -Force

foreach ($shipped in @('icuuc79.dll', 'icuin79.dll', $dataDll)) {
  if (-not (Test-Path (Join-Path $vBin $shipped))) {
    throw ('the vendor tree misses ' + $shipped)
  }
}


# --- 6. report -----------------------------------------------------

$total = (Get-ChildItem $vendor -Recurse -File | Measure-Object -Property Length -Sum).Sum
Write-Step ('done : ' + [math]::Round($total / 1MB, 1) + ' Mo under native/i18n/vendor/icu')
Get-ChildItem $vBin -File | Select-Object Name, @{ n = 'Mo'; e = { [math]::Round($_.Length / 1MB, 2) } } | Format-Table -AutoSize

Write-Host ''
Write-Host 'next :'
Write-Host '   git add native/i18n/vendor'
Write-Host '   git commit -m "Lot 637 : vendore ICU 79.1 filtre"'
Write-Host '   git push'
) {
    Set-Item -Path ('env:' + $matches[1]) -Value $matches[2] -ErrorAction SilentlyContinue
  }
}

Write-Note ('pkgdata -m dll -p ' + $package)
& $pkgdata -m dll -C $comment -p $package -s $outDir -d $packDir $list.FullName
$dataPath = Join-Path $packDir $dataDll

if ($LASTEXITCODE -ne 0 -or -not (Test-Path $dataPath)) {
  # the release carries its own icudt79.dll: the application then
  # starts with the full data of the release, 30 Mo instead of the
  # filtered tree. A loud warning, never a silent fallback.
  $release = Find-FirstFile $binDir $dataDll
  Copy-Item $release $dataPath -Force
  Write-Warning ('the filtered dll failed, the vendor carries the data of the release : ' + [math]::Round((Get-Item $dataPath).Length / 1MB, 1) + ' Mo')
}
Write-Note ('packaged ' + $dataDll + '  (' + [math]::Round((Get-Item $dataPath).Length / 1MB, 1) + ' Mo)')

# --- 5. the vendor tree of the runner ------------------------------

Write-Step 'assembling the vendor tree'

Remove-Item $vendor -Recurse -Force -ErrorAction SilentlyContinue
$vInclude = Join-Path $vendor 'include'
$vLib = Join-Path $vendor 'lib'
$vBin = Join-Path $vendor 'bin'
New-Item -ItemType Directory -Force -Path $vInclude | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $vInclude 'unicode') | Out-Null
New-Item -ItemType Directory -Force -Path $vLib | Out-Null
New-Item -ItemType Directory -Force -Path $vBin | Out-Null

Copy-Item (Join-Path $icuSource 'common/unicode/*') (Join-Path $vInclude 'unicode') -Recurse -Force
Copy-Item (Join-Path $icuSource 'i18n/unicode/*') (Join-Path $vInclude 'unicode') -Recurse -Force

$libFile = Find-FirstFile $binDir 'icuuc*.lib'
Copy-Item (Join-Path (Split-Path -Parent $libFile) '*.lib') $vLib -Force

# FindICU of CMake looks for icuuc.lib and icuin.lib without the
# version digits, while the release names its import libraries
# icuuc79.lib and icuin79.lib: the vendor keeps both spellings, the
# import library stays bound to the icuuc79.dll it describes.
Get-ChildItem -Path $vLib -File -Filter 'icu*.lib' | ForEach-Object {
  $alias = $_.Name -replace '^(icu[a-z]+)\d+(d?)\.lib$', '$1$2.lib'
  if ($alias -ne $_.Name) {
    $target = Join-Path $vLib $alias
    if (-not (Test-Path $target)) {
      Copy-Item $_.FullName $target -Force
    }
  }
}
if (-not (Test-Path (Join-Path $vLib 'icuuc.lib'))) {
  throw 'the vendor holds no icuuc.lib, FindICU of CMake cannot bind the release import library'
}

# the two libraries the runner links and the data DLL they import
# ride beside the exe ; the other DLLs of the release ( icuio, icutu,
# icuinfo ) have no caller here
$dlls = Get-ChildItem -Path $binDir -File -Recurse -Filter 'icu*79.dll' |
  Where-Object { $_.Name -match '^(icuuc|icuin)79\.dll$' }
if (-not $dlls) {
  throw 'the release carries neither icuuc79.dll nor icuin79.dll'
}
Copy-Item $dlls.FullName $vBin -Force
Copy-Item $dataPath (Join-Path $vBin $dataDll) -Force

foreach ($shipped in @('icuuc79.dll', 'icuin79.dll', $dataDll)) {
  if (-not (Test-Path (Join-Path $vBin $shipped))) {
    throw ('the vendor tree misses ' + $shipped)
  }
}


# --- 6. report -----------------------------------------------------

$total = (Get-ChildItem $vendor -Recurse -File | Measure-Object -Property Length -Sum).Sum
Write-Step ('done : ' + [math]::Round($total / 1MB, 1) + ' Mo under native/i18n/vendor/icu')
Get-ChildItem $vBin -File | Select-Object Name, @{ n = 'Mo'; e = { [math]::Round($_.Length / 1MB, 2) } } | Format-Table -AutoSize

Write-Host ''
Write-Host 'next :'
Write-Host '   git add native/i18n/vendor'
Write-Host '   git commit -m "Lot 637 : vendore ICU 79.1 filtre"'
Write-Host '   git push'
