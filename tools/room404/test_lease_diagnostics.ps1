#requires -Version 7.0
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/lease_diagnostics.ps1"

$header = "Godot Engine v4.7.2"
$scan = "[  87% ] `e[90m`e[1m_update_scan_actions`e[22m | operator-dv_out_unavailable.wav`e[39m`e[0m"
$progress = '[  48% ] reimport | operator-dv_out_unavailable.wav'
$normal = "$header`r`n$scan`r`n$progress`n"
$cases = @(
    @{ Text=$normal; Failure=$false },
    @{ Text=$normal; Failure=$true; ExitCode=1 },
    @{ Text=$progress; Failure=$true },
    @{ Text=$header; Failure=$false },
    @{ Text="$header`n$progress"; Failure=$true; Phase='lease' },
    @{ Text="$normal`nERROR: operator-dv_out_unavailable.wav"; Failure=$true },
    @{ Text="$normal`n`e[31mWARNING:`e[0m bad resource"; Failure=$true },
    @{ Text="$normal`nERR_UNAVAILABLE"; Failure=$true },
    @{ Text="$normal`nUNAVAILABLE"; Failure=$true },
    @{ Text="$normal`n$progress FAILED"; Failure=$true },
    @{ Text="$header`n[  48% ] reimport | UNAVAILABLE"; Failure=$true },
    @{ Text="$normal`nLeak"; Failure=$true },
    @{ Text="$normal`nMISS marker"; Failure=$true },
    @{ Text="$normal`nunclaimed string names"; Failure=$true },
    @{ Text="$normal`nOCCLUSION"; Failure=$true }
)
$issues = @()
for ($i=0; $i -lt $cases.Count; $i++) {
    $case = $cases[$i]
    $phase = $case.Phase ?? 'import'
    $failed = Test-Room404ProcessFailure $phase ([int]$case.ExitCode) $case.Text 'Godot Engine'
    if ($case.Failure -ne $failed) { $issues += $i }
}
if ($issues.Count) { throw "Regression in lease diagnostic cases $($issues -join ', ')" }
Write-Output "PASS $($cases.Count) lease diagnostic cases"

$one = 'assets/room404/audio/main.ogg.import'
$two = 'assets/room404/audio/air/rain.ogg.import'
$pattern = 'assets/room404/audio/*.ogg.import'
$checks = @(
    (Test-Room404ImportSet @($one,$two) $pattern @($one)),
    (Test-Room404ImportSet @($one,$two) 'assets/room404/audio/air/*.ogg.import' @($two)),
    (-not (Test-Room404ImportSet @($two) $pattern @($one))),
    (-not (Test-Room404ImportSet @($one,$one) $pattern @($one))),
    (-not (Test-Room404ImportSet @($one.ToUpperInvariant()) $pattern @($one))),
    (-not (Test-Room404ImportSet @('assets/room404/audio/wrong.ogg.import') $pattern @($one))),
    (-not (Test-Room404ImportSet @($one) $pattern @()))
)
if ($false -in $checks) { throw "Android import set regression $($checks -join ',')" }
Write-Output "PASS $($checks.Count) import set cases"
