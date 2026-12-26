successfully downloaded text file (SHA: 818907f4ab4e2f725067d0e533f0890fb118d79c)
# Lot 613: run read-only WinML provider diagnostics and preserve their output.
# The script never runs inference and never writes recognized text.
param(
  [Parameter(Mandatory = $true)][string]$BuildDirectory,
  [Parameter(Mandatory = $true)][string]$OutputDirectory
)

$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null

$summary = [System.Collections.Generic.List[object]]::new()

function Invoke-Probe {
  param(
    [Parameter(Mandatory = $true)][string]$Name,
    [Parameter(Mandatory = $true)][string]$FilePath,
    [Parameter(Mandatory = $true)][string[]]$Arguments
  )

  $stdoutPath = Join-Path $OutputDirectory "$Name.stdout.txt"
  $stderrPath = Join-Path $OutputDirectory "$Name.stderr.txt"
  $quotedArguments = ($Arguments | ForEach-Object {
      '"' + $_.Replace('"', '\"') + '"'
    }) -join ' '
  $process = Start-Process -FilePath $FilePath -ArgumentList $quotedArguments `
    -PassThru -RedirectStandardOutput $stdoutPath `
    -RedirectStandardError $stderrPath
  # Bound every probe so a native initialization failure cannot stall CI.
  $completed = $process.WaitForExit(60000)
  if ($completed) {
    $exitCode = $process.ExitCode
  } else {
    $process.Kill()
    $process.WaitForExit()
    $exitCode = 124
  }
  $process.Dispose()
  $stdout = if (Test-Path $stdoutPath) { Get-Content $stdoutPath -Raw } else { '' }
  $stderr = if (Test-Path $stderrPath) { Get-Content $stderrPath -Raw } else { '' }
  Write-Host "--- $Name exit=$exitCode"
  if ($stdout) { Write-Host $stdout }
  if ($stderr) { Write-Host $stderr }
  $summary.Add([pscustomobject]@{
      name       = $Name
      exit_code  = $exitCode
      stdout_file = $stdoutPath
      stderr_file = $stderrPath
    })
}

$probe = Join-Path $BuildDirectory 'pdf_ocr_winml_probe.exe'
$apiProbe = Join-Path $BuildDirectory 'pdf_ocr_winml_dml_api_probe.exe'
$launcher = Join-Path $BuildDirectory 'pdf_ocr_winml_appcontainer_probe.exe'

Invoke-Probe 'outside-list-devices' $probe @('--list-devices')
Invoke-Probe 'outside-dml-api' $apiProbe @('--dml-api-check')

foreach ($mode in @('no-capability', 'packageQuery')) {
  Invoke-Probe "appcontainer-$mode-list-devices" $launcher `
    @($probe, $mode, '--list-devices')
  Invoke-Probe "appcontainer-$mode-dml-api" $launcher `
    @($apiProbe, $mode, '--dml-api-check')
}

$summaryPath = Join-Path $OutputDirectory 'summary.json'
$summary | ConvertTo-Json -Depth 3 | Set-Content -Path $summaryPath -Encoding utf8
Write-Host "diagnostic_summary=$summaryPath"
exit 0
