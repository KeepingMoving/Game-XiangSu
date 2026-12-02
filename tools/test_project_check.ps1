#requires -Version 7.0
[CmdletBinding()]
param([string] $Godot = $env:GODOT_BIN)

$ErrorActionPreference = 'Stop'
$check = Join-Path $PSScriptRoot 'check_project.ps1'
$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$fixture = (New-Item -ItemType Directory -Path (Join-Path $tempRoot ('xiangsu-gate-' + [guid]::NewGuid().ToString('N')))).FullName
$projectFile = Join-Path $fixture 'project.godot'
$checkArgs = @{ ProjectPath = $fixture }
if ($Godot) { $checkArgs.Godot = $Godot }

function Expect-Failure([scriptblock] $Action, [string] $Reason) {
    try { & $Action | Out-Null }
    catch {
        if ($_.Exception.Message -notmatch [regex]::Escape($Reason)) { throw }
        Write-Host "PASS expected failure ($Reason)"
        return
    }
    throw "Expected a failure containing '$Reason'."
}

try {
    $config = @(
        'config_version=5', '[application]', 'config/name="Validation fixture"',
        'config/icon="res://icon.svg"', '[rendering]', 'renderer/rendering_method="gl_compatibility"'
    )
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot '../像素/icon.svg') -Destination $fixture
    Set-Content -LiteralPath $projectFile -Value $config

    Expect-Failure { & $check @checkArgs } 'MISSING_MAIN_SCENE'
    $result = & $check @checkArgs -AllowEmptyProject
    if ($result -notmatch 'SMOKE BLOCKED') { throw 'Missing explicit empty-project result.' }

    $scene = Join-Path $fixture 'launch.tscn'
    Set-Content -LiteralPath $scene -Value '[gd_scene format=3]', '[node name="Launch" type="Node"]'
    Expect-Failure { & $check @checkArgs -AllowEmptyProject } 'MISSING_MAIN_SCENE'
    $withMain = $config -replace '^\[application\]$', "[application]`nrun/main_scene=`"res://launch.tscn`""
    Set-Content -LiteralPath $projectFile -Value $withMain
    $result = & $check @checkArgs
    if ($result -notmatch 'SMOKE PASSED') { throw 'Valid main scene did not start.' }

    $probe = Join-Path $fixture 'probe.gd'
    Set-Content -LiteralPath $probe -Value 'extends Node', 'func invalid(:'
    Expect-Failure { & $check @checkArgs } 'probe.gd'
    Set-Content -LiteralPath $probe -Value 'extends Node', 'func _ready() -> void:', '    push_error("fixture-runtime-error")'
    Set-Content -LiteralPath $scene -Value '[gd_scene format=3]',
        '[ext_resource type="Script" path="res://probe.gd" id="1"]',
        '[node name="Launch" type="Node"]', 'script = ExtResource("1")'
    Expect-Failure { & $check @checkArgs } 'fixture-runtime-error'
    Set-Content -LiteralPath $projectFile -Value ($withMain -replace 'res://icon\.svg','res://missing.svg')
    Expect-Failure { & $check @checkArgs } 'missing.svg'
    Write-Output 'PASS 7 project validation cases'
}
finally {
    $resolved = (Resolve-Path -LiteralPath $fixture).Path
    $parent = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetDirectoryName($resolved))
    if ($parent -ne [IO.Path]::TrimEndingDirectorySeparator($tempRoot) -or
        [IO.Path]::GetFileName($resolved) -notlike 'xiangsu-gate-*') {
        throw "Unexpected fixture path: $resolved"
    }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
