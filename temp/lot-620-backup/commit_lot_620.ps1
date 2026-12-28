# Lot 620: validate, commit and push the native layout work.
# Run from Windows PowerShell after reviewing the local diff:
#   powershell -ExecutionPolicy Bypass -File $HOME\Downloads\ONNX\commit_lot_620.ps1
# The script runs flutter analyze, builds the crypt test core, runs flutter test,
# compiles and runs the native layout smoke, then creates one branch and one commit.
# It never merges into main and never uses [skip ci].
# Install the corrected LOT-620-GIT.bat companion in the repository first:
# the content guard refuses the older push-before-validation launcher.

$ErrorActionPreference = 'Stop'
$root = Join-Path $HOME 'projects\lestang-outils'
Set-Location $root

function Read-RepoFile {
    param([string]$Path)
    return [System.IO.File]::ReadAllText((Join-Path $root $Path))
}

function Assert-PinnedFile {
    param(
        [string]$Path,
        [int]$ExpectedBytes,
        [string]$ExpectedSha
    )
    $full = Join-Path $root $Path
    $item = Get-Item -LiteralPath $full
    if ($item.Length -ne $ExpectedBytes) {
        throw "Asset size mismatch for ${Path}: $($item.Length) instead of $ExpectedBytes"
    }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $stream = [System.IO.File]::OpenRead($full)
        try {
            $hash = $sha.ComputeHash($stream)
        } finally {
            $stream.Dispose()
        }
    } finally {
        $sha.Dispose()
    }
    $hex = ([System.BitConverter]::ToString($hash)).Replace('-', '').ToLowerInvariant()
    if ($hex -ne $ExpectedSha) {
        throw "Asset SHA-256 mismatch for ${Path}: $hex"
    }
    Write-Host "Asset verified: $Path"
}

# 1. Start from main and refuse any implicitly staged work.
$branch = git rev-parse --abbrev-ref HEAD
if ($LASTEXITCODE -ne 0) { throw 'git rev-parse failed' }
Write-Host "Current branch: $branch"
if ($branch -ne 'main') {
    throw "Expected main, found $branch. Abort."
}
$staged = @(git diff --cached --name-only)
if ($LASTEXITCODE -ne 0) { throw 'git diff --cached failed' }
if ($staged.Count -gt 0) {
    throw 'Staged changes already exist. Review them before running this script.'
}

# 2. Allow only the files of lot 620 in the worktree status.
# Unrelated untracked files are ignored, as in the lot 619 commit script.
$expectedModified = @(
    ' M .github/workflows/ci.yml',
    ' M lib/pdf_editor/ocr/ocr_assets.dart',
    ' M lib/pdf_editor/ocr/ocr_ort.dart',
    ' M native/pdf_ocr/README.md',
    ' M pubspec.yaml',
    ' M test/ci_contract_test.dart',
    ' M test/image_convert_lots_test.dart',
    ' M test/misc_lots_test.dart',
    ' M test/pdf_crypt_lots_test.dart',
    ' M test/pdf_lots_test.dart',
    ' M test/pdf_ocr_lots_test.dart',
    ' D LOT-618-GIT.bat'
)
$expectedUntracked = @(
    '?? LOT-620-GIT.bat',
    '?? assets/ocr/ppdoclayout_s.onnx',
    '?? assets/ocr/ppdoclayout_s.yml',
    '?? native/pdf_ocr/pdf_ocr_layout.h',
    '?? native/pdf_ocr/pdf_ocr_layout.cpp',
    '?? native/pdf_ocr/pdf_ocr_layout_ex.cpp',
    '?? native/pdf_ocr/pdf_ocr_layout_smoke.cpp'
)
$requiredPaths = @(
    '.github/workflows/ci.yml',
    'lib/pdf_editor/ocr/ocr_assets.dart',
    'lib/pdf_editor/ocr/ocr_ort.dart',
    'native/pdf_ocr/README.md',
    'pubspec.yaml',
    'test/ci_contract_test.dart',
    'test/image_convert_lots_test.dart',
    'test/misc_lots_test.dart',
    'test/pdf_crypt_lots_test.dart',
    'test/pdf_lots_test.dart',
    'test/pdf_ocr_lots_test.dart',
    'LOT-618-GIT.bat',
    'LOT-620-GIT.bat',
    'assets/ocr/ppdoclayout_s.onnx',
    'assets/ocr/ppdoclayout_s.yml',
    'native/pdf_ocr/pdf_ocr_layout.h',
    'native/pdf_ocr/pdf_ocr_layout.cpp',
    'native/pdf_ocr/pdf_ocr_layout_ex.cpp',
    'native/pdf_ocr/pdf_ocr_layout_smoke.cpp'
)
$status = @(git status --porcelain)
if ($LASTEXITCODE -ne 0) { throw 'git status failed' }
$seen = @{}
foreach ($line in $status) {
    if ([string]::IsNullOrWhiteSpace($line)) { continue }
    $code = $line.Substring(0, 2)
    $path = $line.Substring(3)
    if ($code -eq '??') {
        $entry = $line
        if ($expectedUntracked -notcontains $entry) {
            Write-Host "Ignoring unrelated untracked file: $path"
            continue
        }
    } else {
        $entry = $code + ' ' + $path
        if ($expectedModified -notcontains $entry) {
            throw "Unexpected file in git status: [$line]"
        }
    }
    $seen[$path] = $true
}
foreach ($path in $requiredPaths) {
    if (-not $seen.ContainsKey($path)) {
        throw "Expected lot 620 status entry is missing: $path"
    }
}
Write-Host 'Git status contains only the expected lot 620 entries.'

# 3. Content guards: the ceiling, the bridge, the pins and the native files.
$ci = Read-RepoFile '.github/workflows/ci.yml'
$pubspec = Read-RepoFile 'pubspec.yaml'
$ort = Read-RepoFile 'lib/pdf_editor/ocr/ocr_ort.dart'
$assets = Read-RepoFile 'lib/pdf_editor/ocr/ocr_assets.dart'
$contract = Read-RepoFile 'test/ci_contract_test.dart'
$launcher = Read-RepoFile 'LOT-620-GIT.bat'
if (-not $launcher.Contains('commit_lot_620.ps1') -or $launcher.Contains('git push')) {
    throw 'LOT-620-GIT.bat is not the validation-first launcher. Install the corrected companion script before committing.'
}
if (-not $ci.Contains('311-620') -or
    -not $ci.Contains('pdf_ocr_layout_smoke.cpp') -or
    -not $ci.Contains('pdfo_layout_parse_boxes')) {
    throw 'The CI ceiling or the layout smoke pins are missing.'
}
if (-not $pubspec.Contains('1.7.27+312')) {
    throw 'The pubspec is not at 1.7.27+312.'
}
if (-not $ort.Contains('class OrtModelInputBuffer') -or
    -not $ort.Contains('List<OrtTensor> runMulti(') -or
    -not $ort.Contains('nativeProduct(b.shape, kOrtMaxTensorBytes ~/ 4)')) {
    throw 'The multi-input ORT bridge or its bounded product is missing.'
}
foreach ($token in @(
    'ocrLayoutFile',
    'assets/ocr/ppdoclayout_s.onnx',
    '4917852',
    '5e1c67a1624fcb6073762f7b0f1950144e21b97e7bb74312b41849c961e8ea96',
    'ocrLayoutConfigFile',
    'assets/ocr/ppdoclayout_s.yml',
    '1579',
    '6f690098c438214c67822239a568f0bc2bbe97a8f02fba93e492d4f2c47523c3'
)) {
    if (-not $assets.Contains($token)) {
        throw "The layout asset pin is missing: $token"
    }
}
if (-not $contract.Contains('82 pins of 311-620') -or
    -not $contract.Contains('Lot 620 CI pins the native layout module and its assets')) {
    throw 'The lot 620 contract group or its ceiling header is missing.'
}
foreach ($path in @(
    'native/pdf_ocr/pdf_ocr_layout.h',
    'native/pdf_ocr/pdf_ocr_layout.cpp',
    'native/pdf_ocr/pdf_ocr_layout_ex.cpp',
    'native/pdf_ocr/pdf_ocr_layout_smoke.cpp'
)) {
    if (-not (Read-RepoFile $path).Contains('Lot 620')) {
        throw "The native layout marker is missing in $path"
    }
}
Write-Host 'Content guards passed.'

# 4. Verify the binary assets before any commit can include them.
Assert-PinnedFile 'assets/ocr/ppdoclayout_s.onnx' 4917852 '5e1c67a1624fcb6073762f7b0f1950144e21b97e7bb74312b41849c961e8ea96'
Assert-PinnedFile 'assets/ocr/ppdoclayout_s.yml' 1579 '6f690098c438214c67822239a568f0bc2bbe97a8f02fba93e492d4f2c47523c3'

# 5. Validate Flutter before creating the branch or committing.
$flutter = Get-Command flutter -ErrorAction SilentlyContinue
if (-not $flutter) {
    throw 'flutter is required in PATH. Abort before any commit.'
}
& flutter analyze --no-pub --no-fatal-infos
if ($LASTEXITCODE -ne 0) { throw "flutter analyze failed with exit code $LASTEXITCODE" }
$buildCrypt = Join-Path $root 'tools\build_pdfc_test_lib.ps1'
if (-not (Test-Path -LiteralPath $buildCrypt)) {
    throw 'tools\build_pdfc_test_lib.ps1 is missing; the plain flutter test cannot be validated.'
}
& powershell -NoProfile -ExecutionPolicy Bypass -File $buildCrypt
if ($LASTEXITCODE -ne 0) { throw "The crypt test core build failed with exit code $LASTEXITCODE" }
& flutter test
if ($LASTEXITCODE -ne 0) { throw "flutter test failed with exit code $LASTEXITCODE" }

# 6. Compile and run the native layout smoke with the latest MSVC C++ tools.
$programFilesX86 = ${env:ProgramFiles(x86)}
if ([string]::IsNullOrWhiteSpace($programFilesX86)) {
    throw 'ProgramFiles(x86) is unavailable; MSVC cannot be located.'
}
$vswhere = Join-Path $programFilesX86 'Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path -LiteralPath $vswhere)) {
    throw 'vswhere.exe is missing; install the Visual Studio C++ tools.'
}
$installation = & $vswhere -latest -products '*' -requires 'Microsoft.VisualStudio.Component.VC.Tools.x86.x64' -property installationPath
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($installation)) {
    throw 'No Visual Studio installation with the C++ tools was found.'
}
$installation = $installation.Trim()
$vcvars = Join-Path $installation 'VC\Auxiliary\Build\vcvars64.bat'
if (-not (Test-Path -LiteralPath $vcvars)) {
    throw "vcvars64.bat is missing: $vcvars"
}
New-Item -ItemType Directory -Path (Join-Path $root 'build') -Force | Out-Null
$smokeExe = Join-Path $root 'build\pdfo_layout_smoke.exe'
$compileScript = Join-Path $root 'build\lot-620-layout-smoke.cmd'
$compileLines = @(
    '@echo off',
    'call "' + $vcvars + '" >nul',
    'if errorlevel 1 exit /b 1',
    'cl /nologo /std:c++17 /EHsc /W4 /DNOMINMAX native\pdf_ocr\pdf_ocr_layout.cpp native\pdf_ocr\pdf_ocr_layout_ex.cpp native\pdf_ocr\pdf_ocr_layout_smoke.cpp /Fe:' + $smokeExe,
    'if errorlevel 1 exit /b 1'
)
[System.IO.File]::WriteAllLines($compileScript, $compileLines, [System.Text.Encoding]::ASCII)
& cmd /d /c $compileScript
$compileExit = $LASTEXITCODE
Remove-Item -LiteralPath $compileScript -Force -ErrorAction SilentlyContinue
if ($compileExit -ne 0) { throw "The native layout smoke compilation failed with exit code $compileExit" }
& $smokeExe
if ($LASTEXITCODE -ne 0) { throw "The native layout smoke failed with exit code $LASTEXITCODE" }
Write-Host 'Flutter and native layout validations passed.'

# 7. Create one review branch and one explicit commit.
git switch -c lot-620-layout-analyse
if ($LASTEXITCODE -ne 0) { throw 'Could not create lot-620-layout-analyse' }
$lotPaths = @(
    '.github/workflows/ci.yml',
    'assets/ocr/ppdoclayout_s.onnx',
    'assets/ocr/ppdoclayout_s.yml',
    'lib/pdf_editor/ocr/ocr_assets.dart',
    'lib/pdf_editor/ocr/ocr_ort.dart',
    'native/pdf_ocr/README.md',
    'native/pdf_ocr/pdf_ocr_layout.h',
    'native/pdf_ocr/pdf_ocr_layout.cpp',
    'native/pdf_ocr/pdf_ocr_layout_ex.cpp',
    'native/pdf_ocr/pdf_ocr_layout_smoke.cpp',
    'pubspec.yaml',
    'test/ci_contract_test.dart',
    'test/image_convert_lots_test.dart',
    'test/misc_lots_test.dart',
    'test/pdf_crypt_lots_test.dart',
    'test/pdf_lots_test.dart',
    'test/pdf_ocr_lots_test.dart',
    'LOT-618-GIT.bat',
    'LOT-620-GIT.bat'
)
git add -A -- $lotPaths
if ($LASTEXITCODE -ne 0) { throw 'git add failed' }
git commit -m 'lot 620: native layout analysis and multi input ort session'
if ($LASTEXITCODE -ne 0) { throw 'git commit failed' }

# 8. Push only the review branch. The PR and its squash remain manual.
git push -u origin lot-620-layout-analyse
if ($LASTEXITCODE -ne 0) { throw 'git push failed' }
Write-Host 'Lot 620 is committed and pushed on lot-620-layout-analyse.'
Write-Host 'Open a PR toward main, review the CI, then squash without [skip ci].'
