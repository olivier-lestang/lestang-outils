# Build the native crypt core as build/libpdfc.dll so a plain
# `flutter test` resolves it without PDFC_LIB ( auto-discovery of
# crypt_primitives_native.dart : the process-linked core first, then
# this library, then an honest refusal ). Run this script again after
# any change of native/pdf_crypt/pdf_crypt_native.cpp : the loader
# refuses a library older than its source. Then `flutter test` as usual.
# Usage: powershell -ExecutionPolicy Bypass -File tools\build_pdfc_test_lib.ps1
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

if (-not (Test-Path 'build')) { New-Item -ItemType Directory -Path 'build' | Out-Null }

# Visual Studio C++ tools ( x64 )
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path $vswhere)) { Write-Host '[ERROR] vswhere not found'; exit 1 }
$vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (-not $vs) { Write-Host '[ERROR] no Visual Studio with the x64 C++ tools'; exit 1 }
$vcvars = Join-Path $vs 'VC\Auxiliary\Build\vcvars64.bat'
if (-not (Test-Path $vcvars)) { Write-Host "[ERROR] vcvars64 not found under $vs"; exit 1 }
Write-Host "Visual Studio : $vs"

Write-Host '[BUILD] libpdfc.dll'
cmd /c "`"$vcvars`" >nul && cl /nologo /O1 /LD native\pdf_crypt\pdf_crypt_native.cpp /Fe:build\libpdfc.dll"
if ($LASTEXITCODE -ne 0) { Write-Host '[ERROR] libpdfc.dll build failed'; exit 1 }

Write-Host '[OK] build\libpdfc.dll ready: a plain flutter test now resolves the native crypt core'
