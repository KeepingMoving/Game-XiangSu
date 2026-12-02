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

function Expect-Smoke([scriptblock] $Action) {
    $result = & $Action
    if ($result -ne 'IMPORT PASSED / SMOKE PASSED') { throw "Expected a successful smoke test, got '$result'." }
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
    Expect-Failure { & $check @checkArgs } 'MISSING_MAIN_SCENE'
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
    Set-Content -LiteralPath $projectFile -Value $withMain
    $readyScript = @('extends Node', 'func _ready() -> void:')
    Set-Content -LiteralPath $probe -Value ($readyScript + '    print("ERROR: an ordinary game message")')
    Expect-Smoke { & $check @checkArgs }

    Set-Content -LiteralPath $probe -Value ($readyScript + '    get_tree().quit(17)')
    Expect-Failure { & $check @checkArgs } 'main scene failed (exit 17)'

    Set-Content -LiteralPath $probe -Value ($readyScript + '    push_error("muted-runtime-error")')
    Set-Content -LiteralPath $projectFile -Value ($withMain -replace '^\[application\]', "[application]`nrun/disable_stderr=true")
    Expect-Failure { & $check @checkArgs } 'muted-runtime-error'

    Set-Content -LiteralPath $probe -Value ($readyScript + '    pass')
    Set-Content -LiteralPath $projectFile -Value ($withMain -replace '^\[application\]', "[application]`nrun/disable_stdout=true")
    Expect-Smoke { & $check @checkArgs }

    Set-Content -LiteralPath $projectFile -Value ($withMain -replace 'run/main_scene=', 'run/main_scene.debug=')
    Expect-Smoke { & $check @checkArgs }
    Set-Content -LiteralPath $projectFile -Value ($withMain -replace 'config/icon=', 'config/icon.debug=')
    Expect-Smoke { & $check @checkArgs }

    # 保留开发者的两层配置，包含默认值覆盖以及按平台生效的静音设置。
    $decoy = Join-Path $fixture 'decoy.tscn'
    Set-Content -LiteralPath (Join-Path $fixture 'decoy.gd') -Value ($readyScript + '    push_error("started the base scene instead of the overriding scene")')
    Set-Content -LiteralPath $decoy -Value '[gd_scene format=3]', '[ext_resource type="Script" path="res://decoy.gd" id="1"]',
        '[node name="Decoy" type="Node"]', 'script = ExtResource("1")'
    Set-Content -LiteralPath $projectFile -Value ($withMain -replace 'res://launch.tscn','res://decoy.tscn')
    $localOverride = Join-Path $fixture 'local.cfg'
    $overrideFile = Join-Path $fixture 'override.cfg'
    Set-Content -LiteralPath $overrideFile -Value '[application]', 'config/project_settings_override="res://local.cfg"', 'run/main_scene="res://launch.tscn"'
    Set-Content -LiteralPath $localOverride -Value '[application]', 'run/disable_stderr.debug=true', 'run/disable_stdout=true', '[qa]', 'marker=42'
    Set-Content -LiteralPath $probe -Value ($readyScript + '    if ProjectSettings.get_setting("qa/marker") != 42:', '        push_error("lost user overrides")')
    $configHashes = @(Get-FileHash -LiteralPath $projectFile,$overrideFile,$localOverride).Hash
    Expect-Smoke { & $check @checkArgs }
    if (Compare-Object $configHashes (@(Get-FileHash -LiteralPath $projectFile,$overrideFile,$localOverride).Hash)) {
        throw 'Validation changed the source project settings.'
    }

    $ignored = New-Item -ItemType Directory -Path (Join-Path $fixture 'Working files')
    Set-Content -LiteralPath (Join-Path $ignored.FullName '.gdignore') -Value ''
    Set-Content -LiteralPath (Join-Path $ignored.FullName 'draft.gd') -Value 'not valid GDScript'
    Expect-Smoke { & $check @checkArgs }
    Write-Output 'PASS 16 project validation cases'

    if ($IsLinux) {
        # Godot 在 Linux 启动的前台子进程可在父进程退出后继续持有两条输出管道。
        Set-Content -LiteralPath $projectFile -Value $withMain
        Set-Content -LiteralPath $overrideFile -Value '[application]'
        Set-Content -LiteralPath $probe -Value ($readyScript + '    OS.create_process("/bin/sleep", ["18"])')
        Expect-Failure { & $check @checkArgs -TimeoutSeconds 6 } 'main scene timed out after 6 seconds while reading engine output'
        Write-Output 'PASS Linux inherited output pipe deadline'
    }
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
