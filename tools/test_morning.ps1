#Requires -Version 7.0
param([string]$Godot = $env:GODOT_BIN)
$ErrorActionPreference = 'Stop'
if (!$Godot) { $Godot = 'godot' }
$expected = (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'godot-version.txt') -Raw).Trim()
$version = (& $Godot --version | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $version -cne $expected) { throw "Expected $expected, got $version" }

$project = Join-Path (Split-Path -Parent $PSScriptRoot) '像素'
$cases = [ordered]@{
    'rules/tests/test_morning' = 'morning_rules'
    'square/tests/test_bin' = 'bin'
    'world/art/test_scenery' = 'scenery'
    'actors/tests/test_actor_art' = 'morning_actor_art'
    'actors/tests/test_feedback' = 'morning_feedback'
    'world/tests/test_axis' = 'axis'
    'morning/tests/test_errand' = 'errand'
    'tests/test_replay' = 'replay'
}
foreach ($case in $cases.GetEnumerator()) {
    $scene = "res://village/$($case.Key).gd"
    $log = & $Godot --headless --path $project --script $scene --quit-after 9000 2>&1
    $result = $LASTEXITCODE
    $log | Write-Output
    # Godot can exit with code 0 after an early quit. Require the final assertion marker.
    if ($result -ne 0 -or ($log -match 'ERROR:|^FAIL') -or !($log -match "^PASS $($case.Value)( |$)")) {
        throw "Morning regression failed in $scene (exit $result)"
    }
}
