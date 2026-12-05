# The harness of the perf campaign of the PDF scanner
# ( protocol docs/PROTOCOLE-PERF-SCANNER.md, annexe B ): chains the
# passes of one machine with the pauses of section 5, one JSON per
# ( machine, pass ) under tools/perf/results/.
#
# Run from the root of the repo, in a terminal, machine at rest
# ( power plugged, apps closed, corpus folder excluded from the
# antivirus and from every cloud sync ).
#
#   J1 on machine A:   .\tools\perf\run_passe.ps1 -Machine A-ryzen -Model "Bureau Ryzen 7 9800X3D" -RamGb 64 -Phase J1
#   J3 on machine A:   ( reboot first, the P5 run 1 must stay cold )
#                      .\tools\perf\run_passe.ps1 -Machine A-ryzen -Model "Bureau Ryzen 7 9800X3D" -RamGb 64 -Phase J3
#   one pass only:     .\tools\perf\run_passe.ps1 -Machine A-ryzen -Passe P2
#   verify the corpus: .\tools\perf\run_passe.ps1 -Verify

param(
  [string]$Machine = "A-ryzen",
  [string]$Model = "",
  [int]$RamGb = 0,
  [string]$Phase = "J1",              # J1 | J2 = P0..P4, J3 = P5
  [string]$Passe = "",                # one pass only ( P0 P1 P2 P3 P4 P2b P5 )
  [string]$Corpus = "tools/perf/corpus",
  [string]$Results = "tools/perf/results",
  [int]$Seed = 20261206,
  [int]$PauseS = 30,
  [switch]$Verify,                    # verify the corpus copy before the passes
  [string]$Vm = ""                    # consigned in the JSON when the run is a VM ( ARM64 only )
)

$ErrorActionPreference = "Stop"
if (-not (Test-Path "tools/perf/bench.dart")) {
  throw "run from the root of the repo ( tools/perf/bench.dart not found )"
}
if ($Phase -ne "J1" -and $Phase -ne "J2" -and $Phase -ne "J3") {
  throw "unknown phase $Phase ( J1 | J2 | J3 )"
}

if ($Verify) {
  Write-Host "==> verify of the corpus copy"
  & dart run tools/perf/corpus/make_manifest.dart --mode verify --corpus $Corpus --seed $Seed
  if ($LASTEXITCODE -ne 0) { throw "the corpus does not match its manifest: redo the copy" }
}

if ($Passe -ne "") {
  $passes = @($Passe)
} elseif ($Phase -eq "J3") {
  $passes = @("P5")
} else {
  $passes = @("P0", "P1", "P2", "P3", "P4")
}

New-Item -ItemType Directory -Force -Path $Results | Out-Null
Write-Host ("machine {0}, passes: {1}" -f $Machine, ($passes -join " "))
Write-Host "reminders of the protocol: machine at rest, corpus folder out of the antivirus and of every cloud sync"
if ($Phase -eq "J3") { Write-Host "P5: this machine must have been RESTARTED before this command ( the run 1 is the cold one )" }

foreach ($p in $passes) {
  $out = Join-Path $Results ("{0}_{1}.json" -f $Machine, $p)
  if (Test-Path $out) {
    Write-Host ("==> {0}: {1} ALREADY EXISTS, it is renamed {2} ( the results are never edited by hand )" -f $p, $out, "$out.old")
    Move-Item -Force $out "$out.old"
  }
  $a = @("run", "tools/perf/bench.dart", "--corpus", $Corpus, "--passe", $p, "--seed", "$Seed", "--out", $out, "--machine", $Machine)
  if ($Model -ne "") { $a += @("--model", $Model) }
  if ($RamGb -gt 0) { $a += @("--ram", "$RamGb") }
  if ($Vm -ne "") { $a += @("--vm", $Vm) }
  Write-Host ("==> {0} -> {1}" -f $p, $out)
  & dart @a
  if ($LASTEXITCODE -ne 0) { throw ("bench failed on {0}" -f $p) }
  if ($p -ne $passes[-1]) {
    Write-Host ("pause {0} s between the passes" -f $PauseS)
    Start-Sleep -Seconds $PauseS
  }
}
Write-Host "done: the JSON of the passes are in $Results, commit them"
