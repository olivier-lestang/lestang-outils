# Lot 613 diagnostic grouped DML validation.
# Run from the repository root on the Windows machine that owns the GPU:
#
#   .\tools\ocr_bench\validate_shape_squeeze_dml.ps1
#   .\tools\ocr_bench\validate_shape_squeeze_dml.ps1 -GpuDevice 1 -Widths 320,640
#
# This script runs only synthetic FP16 diagnostic models. It does not process
# real documents, modify production assets, or pin a model.
#
# The original model is reported without a fallback assertion. Squeeze cases
# fail if any CPU EP assignment is reported or if Squeeze.diagnostic is not on
# DML. stdout, stderr, JSON and Markdown are written under OutDir.

param(
  [string]$Probe = "build/winml-probe/Release/pdf_ocr_winml_probe.exe",
  [string]$OriginalModel = "tools/ocr_bench/reports/shape-squeeze-probe/ppocrv6_small_rec_fp16_diagnostic.onnx",
  [string]$SqueezeModel = "tools/ocr_bench/reports/shape-squeeze-probe/ppocrv6_small_rec_squeeze_fp16_diagnostic.onnx",
  [string]$OutDir = "tools/ocr_bench/reports/shape-squeeze-probe/grouped-dml",
  [int]$GpuDevice = 1,
  [int]$InputHeight = 48,
  [int[]]$Widths = @(320, 640),
  [string]$OriginalModelSha256 = "3d994c22285b8dba95d3e92add80191640054e92c316bb04b6b303a562947743",
  [string]$SqueezeModelSha256 = "817de73338c6ac01ec8e6731863969a16f42fdbdb4eeb77417afa6f8d4e8f5d7"
)

$ErrorActionPreference = "Stop"
# Keep native exit codes available when the script runs in PowerShell 7.
if ($null -ne (Get-Variable -Name PSNativeCommandUseErrorActionPreference -ErrorAction SilentlyContinue)) {
  $PSNativeCommandUseErrorActionPreference = $false
}

if (-not (Test-Path "pubspec.yaml")) {
  throw "run from the root of the repo (pubspec.yaml not found)"
}
if ($InputHeight -le 0 -or $GpuDevice -lt 0 -or $Widths.Count -eq 0) {
  throw "InputHeight must be positive, GpuDevice must be nonnegative, and Widths must not be empty"
}
foreach ($width in $Widths) {
  if ($width -le 0) { throw "input widths must be positive" }
}

$root = (Get-Location).Path

function Resolve-RepoPath {
  param([string]$Path)
  if ([System.IO.Path]::IsPathRooted($Path)) { return $Path }
  return (Join-Path $root $Path)
}

$probePath = Resolve-RepoPath $Probe
$originalPath = Resolve-RepoPath $OriginalModel
$squeezePath = Resolve-RepoPath $SqueezeModel
$outDirPath = Resolve-RepoPath $OutDir

foreach ($path in @($probePath, $originalPath, $squeezePath)) {
  if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
    throw "required file not found: $path"
  }
}
New-Item -ItemType Directory -Force -Path $outDirPath | Out-Null

$originalHash = (Get-FileHash -LiteralPath $originalPath -Algorithm SHA256).Hash.ToLowerInvariant()
$squeezeHash = (Get-FileHash -LiteralPath $squeezePath -Algorithm SHA256).Hash.ToLowerInvariant()
if ($originalHash -ne $OriginalModelSha256.ToLowerInvariant()) {
  throw "SHA-256 mismatch for the original diagnostic model: $originalPath"
}
if ($squeezeHash -ne $SqueezeModelSha256.ToLowerInvariant()) {
  throw "SHA-256 mismatch for the Squeeze diagnostic model: $squeezePath"
}

function Get-LogValue {
  param([string[]]$Lines, [string]$Key)
  $prefix = $Key + "="
  foreach ($line in $Lines) {
    if ($line.StartsWith($prefix, [System.StringComparison]::Ordinal)) {
      return $line.Substring($prefix.Length)
    }
  }
  return $null
}

function Parse-ProbeLog {
  param([string[]]$Lines)

  $providerNodes = @{}
  $cpuNodes = @()
  $targetCpuNodes = @()
  $squeezeDiagnosticEp = $null
  $outputShape = $null
  $targetNames = @("Shape.2", "Slice.2", "Concat.2", "Reshape.54")

  foreach ($line in $Lines) {
    if ($line -match '^ep_assignment ep=(?<ep>\S+) nodes=(?<nodes>\d+)\s*$') {
      $ep = $Matches["ep"]
      $count = [int]$Matches["nodes"]
      if (-not $providerNodes.ContainsKey($ep)) { $providerNodes[$ep] = 0 }
      $providerNodes[$ep] = $providerNodes[$ep] + $count
      continue
    }
    if ($line -match '^ep_node ep=(?<ep>\S+) name=(?<name>.*?) domain=(?<domain>.*?) op=(?<op>\S+)\s*$') {
      $ep = $Matches["ep"]
      $name = $Matches["name"]
      $op = $Matches["op"]
      if ($ep -eq "CPUExecutionProvider") {
        $cpuNodes += ("{0}({1})" -f $name, $op)
        if ($targetNames -contains $name) { $targetCpuNodes += $name }
      }
      if ($name -eq "Squeeze.diagnostic") { $squeezeDiagnosticEp = $ep }
      continue
    }
    if ($line -match '^dml_inference_output_index=0 .* shape=(?<shape>\S+)\s*$') {
      $outputShape = $Matches["shape"]
    }
  }

  $dmlText = Get-LogValue -Lines $Lines -Key "dml_assigned_nodes"
  $totalText = Get-LogValue -Lines $Lines -Key "ep_assigned_nodes_total"
  $dmlInference = Get-LogValue -Lines $Lines -Key "dml_inference"
  $adapterMatch = Get-LogValue -Lines $Lines -Key "dml_adapter_match"
  $ortVersion = Get-LogValue -Lines $Lines -Key "ort_version"
  $dmlAssigned = $null
  $totalAssigned = $null
  if ($null -ne $dmlText -and $dmlText -match '^\d+$') { $dmlAssigned = [int]$dmlText }
  if ($null -ne $totalText -and $totalText -match '^\d+$') { $totalAssigned = [int]$totalText }

  return @{
    provider_nodes = $providerNodes
    cpu_nodes = @($cpuNodes)
    target_cpu_nodes = @($targetCpuNodes)
    squeeze_diagnostic_ep = $squeezeDiagnosticEp
    output_shape = $outputShape
    dml_assigned_nodes = $dmlAssigned
    ep_assigned_nodes_total = $totalAssigned
    dml_inference = $dmlInference
    dml_adapter_match = $adapterMatch
    ort_version = $ortVersion
  }
}

function Format-MarkdownValue {
  param([object]$Value)
  if ($null -eq $Value) { return "-" }
  $text = [string]$Value
  if ($text -eq "") { return "-" }
  return $text.Replace("|", "\|")
}

$generatedUtc = [DateTime]::UtcNow.ToString("o")
$cases = @()
$allOk = $true

foreach ($kind in @("original", "squeeze")) {
  if ($kind -eq "original") {
    $modelPath = $originalPath
    $modelHash = $originalHash
  } else {
    $modelPath = $squeezePath
    $modelHash = $squeezeHash
  }

  foreach ($width in $Widths) {
    $caseName = "{0}_fp16_w{1}" -f $kind, $width
    $stdoutName = $caseName + ".stdout.txt"
    $stderrName = $caseName + ".stderr.txt"
    $stdoutPath = Join-Path $outDirPath $stdoutName
    $stderrPath = Join-Path $outDirPath $stderrName
    $arguments = [string[]]@(
      "--provider", "gpu",
      "--device", [string]$GpuDevice,
      "--dml-inference-check",
      "--model", $modelPath,
      "--input-width", [string]$width,
      "--input-height", [string]$InputHeight
    )

    $exitCode = -1
    $launchError = $null
    try {
      & $probePath @arguments > $stdoutPath 2> $stderrPath
      $exitCode = [int]$LASTEXITCODE
    } catch {
      $launchError = $_.Exception.Message
    }

    $lines = @()
    if (Test-Path -LiteralPath $stdoutPath) {
      $lines = @(Get-Content -LiteralPath $stdoutPath)
    }
    $parsed = Parse-ProbeLog -Lines $lines

    $stderrError = $null
    if (Test-Path -LiteralPath $stderrPath) {
      foreach ($line in @(Get-Content -LiteralPath $stderrPath)) {
        if ($line.StartsWith("winml_probe=error", [System.StringComparison]::Ordinal)) {
          $stderrError = $line
          break
        }
      }
    }

    $cpuAssigned = 0
    if ($parsed.provider_nodes.ContainsKey("CPUExecutionProvider")) {
      $cpuAssigned = [int]$parsed.provider_nodes["CPUExecutionProvider"]
    }
    $probeOk = ($exitCode -eq 0 -and
                $parsed.dml_inference -eq "ok" -and
                $parsed.dml_adapter_match -eq "1")
    $caseOk = $probeOk
    if ($kind -eq "squeeze" -and
        ($cpuAssigned -ne 0 -or
         $parsed.squeeze_diagnostic_ep -ne "DmlExecutionProvider")) {
      $caseOk = $false
    }
    if (-not $caseOk) { $allOk = $false }
    $status = "failed"
    if ($caseOk) { $status = "ok" }

    $case = [ordered]@{
      case = $caseName
      kind = $kind
      width = [int]$width
      height = [int]$InputHeight
      gpu_device = [int]$GpuDevice
      exit_code = [int]$exitCode
      status = $status
      dml_inference = $parsed.dml_inference
      dml_adapter_match = $parsed.dml_adapter_match
      dml_assigned_nodes = $parsed.dml_assigned_nodes
      ep_assigned_nodes_total = $parsed.ep_assigned_nodes_total
      cpu_assigned_nodes = [int]$cpuAssigned
      provider_nodes = $parsed.provider_nodes
      cpu_nodes = $parsed.cpu_nodes
      target_cpu_nodes = $parsed.target_cpu_nodes
      squeeze_diagnostic_ep = $parsed.squeeze_diagnostic_ep
      output_shape = $parsed.output_shape
      ort_version = $parsed.ort_version
      model_file = [System.IO.Path]::GetFileName($modelPath)
      model_sha256 = $modelHash
      stdout = $stdoutName
      stderr = $stderrName
      stderr_error = $stderrError
      launch_error = $launchError
    }
    $cases += $case
    Write-Host ("{0}: exit={1}, DML={2}, total={3}, CPU={4}, status={5}" -f `
      $caseName, $exitCode, $parsed.dml_assigned_nodes, $parsed.ep_assigned_nodes_total, $cpuAssigned, $status)
  }
}

$md = @()
$md += "# Shape/Squeeze grouped DML validation"
$md += ""
$md += "Diagnostic only. Synthetic inputs are used; no real document or OCR text is processed."
$md += ""
$md += "- Generated UTC: $generatedUtc"
$md += "- Probe: $probePath"
$md += "- GPU EP index: $GpuDevice"
$md += "- Input height: $InputHeight"
$md += "- Widths: $($Widths -join ', ')"
$md += "- Original SHA-256: $originalHash"
$md += "- Squeeze SHA-256: $squeezeHash"
$md += ""
$md += "| Case | Width | Exit | DML / total | CPU assigned | Target CPU nodes | Squeeze diagnostic EP | Output | Status |"
$md += "| --- | ---: | ---: | ---: | ---: | --- | --- | --- | --- |"
foreach ($case in $cases) {
  $dmlTotal = "-"
  if ($null -ne $case.dml_assigned_nodes -and $null -ne $case.ep_assigned_nodes_total) {
    $dmlTotal = "{0} / {1}" -f $case.dml_assigned_nodes, $case.ep_assigned_nodes_total
  }
  $target = "-"
  if ($case.target_cpu_nodes.Count -gt 0) {
    $target = $case.target_cpu_nodes -join ", "
  }
  $md += "| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} | {8} |" -f `
    (Format-MarkdownValue $case.case), $case.width, $case.exit_code, `
    (Format-MarkdownValue $dmlTotal), $case.cpu_assigned_nodes, `
    (Format-MarkdownValue $target), (Format-MarkdownValue $case.squeeze_diagnostic_ep), `
    (Format-MarkdownValue $case.output_shape), $case.status
}

$md += ""
$md += "## CPU node details"
foreach ($case in $cases) {
  $md += ""
  $md += "### $($case.case)"
  $md += ""
  if ($case.cpu_nodes.Count -eq 0) {
    $md += "- None reported."
  } else {
    foreach ($node in $case.cpu_nodes) { $md += "- $node" }
  }
}
$md += ""
$md += "Squeeze cases fail if any CPU EP assignment is reported or if Squeeze.diagnostic is not assigned to DML."

$summary = [ordered]@{
  generated_utc = $generatedUtc
  mode = "diagnostic_dml_graph_validation"
  production_modified = $false
  probe = $probePath
  gpu_device = [int]$GpuDevice
  input_height = [int]$InputHeight
  widths = @($Widths)
  original_model = $originalPath
  squeeze_model = $squeezePath
  original_sha256 = $originalHash
  squeeze_sha256 = $squeezeHash
  all_cases_ok = [bool]$allOk
  cases = @($cases)
}

$jsonPath = Join-Path $outDirPath "summary.json"
$markdownPath = Join-Path $outDirPath "summary.md"
$json = ConvertTo-Json -InputObject $summary -Depth 8
Set-Content -LiteralPath $jsonPath -Value $json -Encoding UTF8
Set-Content -LiteralPath $markdownPath -Value $md -Encoding UTF8

Write-Host ""
Write-Host "==> grouped DML reports: $outDirPath"
Write-Host "==> JSON: $jsonPath"
Write-Host "==> Markdown: $markdownPath"
if (-not $allOk) { exit 1 }
exit 0
