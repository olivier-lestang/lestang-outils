[CmdletBinding()]
param(
    [string]$ProbePath = '',
    [string]$OutputDirectory = '',
    [switch]$Gpu,
    [switch]$AllowFailures,
    [int[]]$Devices = @(1, 2)
)

$ErrorActionPreference = 'Stop'

# Keep native stdout/stderr out of the PowerShell pipeline. Redirecting native
# stderr into the pipeline creates ErrorRecords and can abort the collection
# before the probe output or its real exit code is captured.
function Invoke-ProbeProcess {
    param(
        [string]$FilePath,
        [string[]]$Arguments,
        [string]$LogPath
    )

    $stdoutPath = $LogPath + '.stdout.tmp'
    $stderrPath = $LogPath + '.stderr.tmp'
    $quotedArguments = @($Arguments | ForEach-Object {
        '"' + $_.Replace('"', '\"') + '"'
    })
    $null = Remove-Item -LiteralPath $stdoutPath, $stderrPath -Force -ErrorAction SilentlyContinue

    try {
        $process = Start-Process -FilePath $FilePath -ArgumentList $quotedArguments `
            -Wait -PassThru -NoNewWindow `
            -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath
        $exitCode = $process.ExitCode
        $process.Dispose()

        $stdout = if (Test-Path -LiteralPath $stdoutPath) {
            [System.IO.File]::ReadAllText($stdoutPath)
        } else { '' }
        $stderr = if (Test-Path -LiteralPath $stderrPath) {
            [System.IO.File]::ReadAllText($stderrPath)
        } else { '' }
        $log = $stdout
        if ($stderr.Length -gt 0) {
            if ($log.Length -gt 0 -and -not $log.EndsWith("`n")) { $log += "`r`n" }
            $log += "--- stderr ---`r`n" + $stderr
        }
        [System.IO.File]::WriteAllText(
            $LogPath, $log, [System.Text.UTF8Encoding]::new($false))
        return $exitCode
    } finally {
        $null = Remove-Item -LiteralPath $stdoutPath, $stderrPath -Force -ErrorAction SilentlyContinue
    }
}

$repoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../'))
if (-not $ProbePath) {
    $ProbePath = Join-Path $repoRoot 'build/winml-probe/Release/pdf_ocr_winml_probe.exe'
}
if (-not $OutputDirectory) {
    $OutputDirectory = Join-Path $repoRoot 'build/winml-probe/model-variants'
}
if (-not (Test-Path -LiteralPath $ProbePath -PathType Leaf)) {
    throw "Probe executable not found: $ProbePath. Build windows/winml_probe first."
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null

$modelDirectory = Join-Path $repoRoot 'assets/ocr'
$models = @(Get-ChildItem -LiteralPath $modelDirectory -File -Filter '*.onnx' |
    Where-Object { $_.Name -match '_(fp16|int8).onnx$' } |
    Sort-Object Name)
if ($models.Count -eq 0) {
    throw "No FP16 or INT8 ONNX models found in $modelDirectory."
}

$results = [System.Collections.Generic.List[object]]::new()
foreach ($model in $models) {
    $variant = 'int8'
    if ($model.Name -match '_fp16.onnx$') { $variant = 'fp16' }
    $hash = (Get-FileHash -LiteralPath $model.FullName -Algorithm SHA256).Hash
    $targets = [System.Collections.Generic.List[object]]::new()
    $targets.Add([pscustomobject]@{ Name = 'cpu'; Device = 0 })
    if ($Gpu) {
        foreach ($device in $Devices) {
            $targets.Add([pscustomobject]@{ Name = 'dml'; Device = $device })
        }
    }
    foreach ($target in $targets) {
        [string[]]$arguments = @()
        if ($target.Name -eq 'cpu') {
            $arguments += '--provider'
            $arguments += 'cpu'
            $arguments += '--model'
            $arguments += $model.FullName
            $logName = $model.Name + '.cpu.log'
        } else {
            $isDetection = $model.Name -match 'det'
            $width = if ($isDetection) { 64 } else { 320 }
            $height = if ($isDetection) { 64 } else { 48 }
            $arguments += '--provider'
            $arguments += 'gpu'
            $arguments += '--device'
            $arguments += [string]$target.Device
            $arguments += '--dml-inference-check'
            $arguments += '--model'
            $arguments += $model.FullName
            $arguments += '--input-width'
            $arguments += [string]$width
            $arguments += '--input-height'
            $arguments += [string]$height
            $logName = $model.Name + '.dml-' + [string]$target.Device + '.log'
        }
        $logPath = Join-Path $OutputDirectory $logName
        try {
            $exitCode = Invoke-ProbeProcess -FilePath $ProbePath -Arguments $arguments -LogPath $logPath
        } catch {
            $exitCode = 1
            [System.IO.File]::WriteAllText(
                $logPath, $_.Exception.ToString(), [System.Text.UTF8Encoding]::new($false))
        }
        $results.Add([pscustomobject]@{
            Model = $model.Name
            Variant = $variant
            Target = $target.Name
            Device = $target.Device
            ExitCode = $exitCode
            Bytes = $model.Length
            Sha256 = $hash
            Log = $logPath
        })
    }
}

$csvPath = Join-Path $OutputDirectory 'results.csv'
$results.ToArray() | Export-Csv -LiteralPath $csvPath -NoTypeInformation -Encoding utf8
$results.ToArray() | Format-Table Model, Variant, Target, Device, ExitCode -AutoSize
$failed = @($results.ToArray() | Where-Object { $_.ExitCode -ne 0 })
Write-Host "Results: $csvPath"
if ($failed.Count -gt 0 -and -not $AllowFailures) { exit 1 }
exit 0
