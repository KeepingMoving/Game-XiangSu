#requires -Version 7.0
[CmdletBinding()]
param(
    [string] $Godot = $env:GODOT_BIN,
    [string] $ProjectPath = (Join-Path $PSScriptRoot '../像素'),
    [switch] $AllowEmptyProject,
    [ValidateRange(1, 1800)][int] $TimeoutSeconds = 120
)

$ErrorActionPreference = 'Stop'
if (-not $Godot) {
    $command = Get-Command godot, godot4 -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if (-not $command) { throw 'Set GODOT_BIN or pass -Godot pointing to the editor executable.' }
    $Godot = $command.Source
}
$executable = (Get-Command $Godot -CommandType Application -ErrorAction Stop).Source
$project = (Resolve-Path -LiteralPath $ProjectPath).Path
if (-not (Test-Path -LiteralPath (Join-Path $project 'project.godot') -PathType Leaf)) {
    throw "Missing project.godot in $project"
}

function Invoke-Engine([string] $Step, [string[]] $Arguments) {
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $executable
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.StandardOutputEncoding = [Text.Encoding]::UTF8
    $info.StandardErrorEncoding = [Text.Encoding]::UTF8
    foreach ($argument in $Arguments) { $info.ArgumentList.Add($argument) }

    $process = [Diagnostics.Process]::Start($info)
    try {
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
            $process.Kill($true)
            throw "$Step timed out after $TimeoutSeconds seconds."
        }
        $output = ($stdout.GetAwaiter().GetResult() + "`n" + $stderr.GetAwaiter().GetResult()).Trim()
        Write-Host "[$Step] $output"
        if ($process.ExitCode -ne 0 -or $output -match '(?im)^\s*(?:SCRIPT ERROR|ERROR|FATAL(?: ERROR)?|USER ERROR):') {
            throw "$Step failed (exit $($process.ExitCode)).`n$output"
        }
        return $output
    }
    finally { $process.Dispose() }
}

$expected = (Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'godot-version.txt')).Trim()
$actual = Invoke-Engine 'version' @('--version')
if ($actual -ne $expected) { throw "Expected Godot $expected, got $actual" }

$common = @('--headless', '--path', $project)
$null = Invoke-Engine 'import' ($common + '--import')
$probe = Join-Path $PSScriptRoot 'check_resources.gd'
$report = Invoke-Engine 'resources' ($common + @('--script', $probe))
$marker = [regex]::Match($report, '(?m)^PROJECT_CHECK scenes=(\d+) resources=(\d+) main=([01])\s*$')
if (-not $marker.Success) { throw 'Resource probe did not produce a result.' }
if ($marker.Groups[3].Value -eq '0') {
    $reason = 'MISSING_MAIN_SCENE (application/run/main_scene)'
    if ($AllowEmptyProject -and $marker.Groups[1].Value -eq '0') {
        Write-Output "IMPORT PASSED / SMOKE BLOCKED: $reason"
        return
    }
    throw $reason
}

$null = Invoke-Engine 'main scene' ($common + @('--quit-after', '10'))
Write-Output 'IMPORT PASSED / SMOKE PASSED'
