#requires -Version 7.0
<#
.SYNOPSIS
    Import and verify the independent 404 apartment with isolated application data.
.DESCRIPTION
    Writes only an engine import cache in the project and a run folder below
    Destination/work. Include -Graphics to drive both desktop and emulated touch.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Godot,
    [Parameter(Mandatory)][string]$Destination,
    [switch]$Graphics,
    [ValidateRange(1,512)][int]$Seeds = 512
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath "$PSScriptRoot/../..").Path
$project = (Resolve-Path -LiteralPath "$root/room404-zaohua").Path
$engine = (Resolve-Path -LiteralPath $Godot).Path
$expectedVersion = (Get-Content -LiteralPath "$root/tools/godot-version.txt" -Raw).Trim()
$job = [IO.Path]::GetFullPath((Join-Path $Destination ('work/verify-' + [guid]::NewGuid().ToString('N').Substring(0,10))))
if ($job.StartsWith($project + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
    throw '设置项目目录以外的工作目录。'
}
New-Item -ItemType Directory -Force -Path $job,"$job/local","$job/roaming","$job/temp","$job/shots" | Out-Null

. "$PSScriptRoot/lease_diagnostics.ps1"

function Invoke-ApartmentTest {
    param([string]$Test, [string[]]$Arguments, [string]$Marker)
    $start = [Diagnostics.ProcessStartInfo]::new($engine)
    $start.WorkingDirectory = $job
    $start.CreateNoWindow = $true
    $start.UseShellExecute = $false
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.StandardOutputEncoding = [Text.Encoding]::UTF8
    $start.StandardErrorEncoding = [Text.Encoding]::UTF8
    $start.Environment['TEMP'] = "$job/temp"
    $start.Environment['TMP'] = "$job/temp"
    $start.Environment['APPDATA'] = "$job/roaming"
    $start.Environment['LOCALAPPDATA'] = "$job/local"
    foreach ($value in $Arguments) { $start.ArgumentList.Add($value) }
    $child = [Diagnostics.Process]::Start($start)
    try {
        $outText = $child.StandardOutput.ReadToEndAsync()
        $errText = $child.StandardError.ReadToEndAsync()
        $child.WaitForExit()
        $text = $outText.Result + [Environment]::NewLine + $errText.Result
        [IO.File]::WriteAllText("$job/$Test.log", $text)
        if (Test-Room404ProcessFailure $Test $child.ExitCode $text $Marker) {
            throw "检查失败 $Test  退出码 $($child.ExitCode)  请查阅 $job/$Test.log"
        }
        if ($Test -eq 'version' -and $outText.Result.Trim() -ne $expectedVersion) {
            throw "需要 Godot $expectedVersion"
        }
        $summary = ($text -split '\r?\n' | Where-Object { $_ -match 'CHECKS|TESTS|errors=|Success =|failures|INPUT FLOW' }) -join ' '
        Write-Output "$Test  OK  $summary"
    } finally {
        $child.Dispose()
    }
}

Write-Output "Logs  $job"
Invoke-ApartmentTest 'version' @('--version') ([regex]::Escape($expectedVersion))
Invoke-ApartmentTest 'import' @('--headless','--path',$project,'--import') 'Godot Engine'
$cases = [ordered]@{
    'tests/tenant.tscn' = 'TENANT CHECKS \d+ failures=0'
    'tests/story.tscn' = 'STORY CHECKS \d+ ERRORS 0'
    'tests/story_matrix.tscn' = 'STORY MATRIX \d+ failures=0'
    'tests/story_conversation.tscn' = 'PORCH decisions=29 checks=\d+ errors=0'
    'tests/story_threads.tscn' = 'THREADS checks=\d+ failures=0'
    'tests/story_kit.tscn' = 'STORY KIT \d+ failures=0'
    'tests/end_reels.tscn' = 'END REELS \d+ checks, 0 failures'
    'tests/audio/story_score.tscn' = 'STORY SCORE checks=\d+ errors=0'
    'tests/lease_switch.tscn' = 'LEASE SWITCH \d+ failures=0'
    'tests/appliance_faces.tscn' = 'DEVICE CHECKS \d+ ERRORS 0'
    'tests/audio/contracts.tscn' = 'AUDIO CONTRACTS .+ 0 failures'
    'scripts/apartment/test_apartment.gd' = 'Success = true'
    'scripts/boss/tests/test_boss.gd' = 'BOSS ROUTE / failures = 0'
    'scripts/ui/tests/test_hud_v4.gd' = 'HUD v5 checks / failures = 0'
    'tests/watch_route.tscn' = 'WATCH CHECKS .*failures=0'
    'tests/lease.tscn' = "LEASE TESTS .+ 0 failures .+ $($Seeds*2) leases"
    'tests/recognition.tscn' = '0 failures .+ honors 20 .+ variants 48'
    'tests/targets.tscn' = 'REAL RAYS .+ 0 failures'
    'tests/captions.tscn' = 'CAPTION PROOF .+ failures=0'
    'tests/cctv.tscn' = 'CCTV RULES .+failures=0'
    'tests/cctv_layout.tscn' = 'CCTV TYPE .+failures=0'
    'tests/showdown.tscn' = 'SHOWDOWN .+ failures=0'
    'tests/integration.tscn' = 'WATCH INTEGRATION errors=0'
}
foreach ($case in $cases.Keys) {
    $name = [IO.Path]::GetFileNameWithoutExtension($case)
    $params404 = @('--headless','--fixed-fps','60','--path',$project,'--quit-after','6500')
    if ($name -eq 'test_apartment') { $params404 += '--verbose' }
    if ($case.EndsWith('.gd')) { $params404 += '--script' }
    $params404 += "res://$case"
    if ($name -eq 'lease') { $params404 += @('--',[string]$Seeds) }
    Invoke-ApartmentTest $name $params404 $cases[$case]
}
if ($Graphics) {
    if (Get-Command node -ErrorAction SilentlyContinue) {
        & node (Join-Path $PSScriptRoot 'check_boot.cjs')
        if ($LASTEXITCODE) { throw 'web boot handoff failed' }
    } else { Write-Warning 'Node.js unavailable. Web shell test not run.' }
    foreach ($layout in 'desktop','mobile') {
        $resolution = if ($layout -eq 'mobile') { '844x390' } else { '1920x1080' }
        $params404 = @('--path',$project,'--resolution',$resolution,'--disable-vsync','--fixed-fps','60',
            '--quit-after','2700','res://tests/inputs.tscn','--',"$job/shots",$layout)
        Invoke-ApartmentTest "inputs-$layout" $params404 'INPUT FLOW .+failures=0'
        foreach ($sequence in 'story_boot','story_replies','story_stage','story_walk','story_supper','story_kit_stage','calendar_ui','physical_ui','appliance_faces','story_cinema') {
            $marker = switch ($sequence) {
                'story_replies' { 'REPLIES checks=\d+ errors=0' }
                'story_boot' { 'STORY BOOT \d+ failures=0' }
                'story_kit_stage' { 'STORY KIT STAGE \d+ failures=0' }
                'calendar_ui' { 'CALENDAR UI \d+ failures=0' }
                'story_supper' { 'SUPPER checks=\d+ failures=0' }
                'story_cinema' { 'CINEMA checks=\d+ errors=0' }
                'story_stage' { 'CARBON STAGE \d+ errors=0' }
                'story_walk' { 'WALK checks=\d+ failures=0' }
                'physical_ui' { 'PHYSICAL UI \d+ failures=0\b' }
                'appliance_faces' { 'DEVICE CHECKS \d+ ERRORS 0' }
            }
            $story404 = @('--path',$project,'--resolution',$resolution,'--disable-vsync','--fixed-fps','60',
                '--quit-after','11800',"res://tests/$sequence.tscn",'--',"$job/shots/$sequence-$layout",$layout)
            if ($sequence -eq 'story_stage') { $story404 += 'warm' }
            if ($sequence -eq 'appliance_faces') { $story404 += 'screen' }
            Invoke-ApartmentTest "$sequence-$layout" $story404 $marker
        }
        $cctv404 = @('--path',$project,'--resolution',$resolution,'--disable-vsync','--fixed-fps','60',
            '--quit-after','5700','res://tests/cctv_inputs.tscn','--',"$job/shots",$layout)
        Invoke-ApartmentTest "cctv-$layout" $cctv404 'CCTV INPUT .+failures=0'
    }
}
Write-Output "Verified  $($cases.Count) suites  graphics=$($Graphics.IsPresent)"
