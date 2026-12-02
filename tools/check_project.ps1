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
        $timer = [Diagnostics.Stopwatch]::StartNew()
        $limit = $TimeoutSeconds * 1000
        if (-not $process.WaitForExit($limit)) {
            $process.Kill($true)
            throw "$Step timed out after $TimeoutSeconds seconds."
        }
        # 辅助进程可能仍持有管道。退出与读取输出共用同一时限。
        $remaining = [int][Math]::Max(0L, $limit - $timer.ElapsedMilliseconds)
        if (-not [Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($stdout, $stderr), $remaining)) {
            throw "$Step timed out after $TimeoutSeconds seconds while reading engine output."
        }
        $normal = $stdout.GetAwaiter().GetResult()
        $diagnostics = $stderr.GetAwaiter().GetResult()
        $output = ($normal + "`n" + $diagnostics).Trim()
        Write-Host "[$Step] $output"
        if ($process.ExitCode -ne 0 -or $diagnostics -match '(?im)^\s*(?:SCRIPT ERROR|ERROR|FATAL(?: ERROR)?|USER ERROR):') {
            throw "$Step failed (exit $($process.ExitCode)).`n$output"
        }
        return $normal.Trim()
    }
    finally { $process.Dispose() }
}

$expected = (Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'godot-version.txt')).Trim()
$actual = Invoke-Engine 'version' @('--version')
if ($actual -ne $expected) { throw "Expected Godot $expected, got $actual" }

function Read-ProjectResources([string] $Path, [string[]] $ProbeArguments) {
    $common = @('--headless', '--path', $Path)
    $null = Invoke-Engine 'import' ($common + '--import')
    $probe = Join-Path $PSScriptRoot 'check_resources.gd'
    return Invoke-Engine 'resources' ($common + @('--script', $probe) + $ProbeArguments)
}

$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$copyName = 'xiangsu-diagnostic-' + [guid]::NewGuid().ToString('N')
$copy = New-Item -ItemType Directory -Path (Join-Path $tempRoot $copyName) -ErrorAction Stop
try {
    $runPath = $project
    $config = Join-Path $copy.FullName 'project.godot'
    $report = Read-ProjectResources $project @('--', $config)
    if ($report -match '(?m)^PROJECT_CHECK NEEDS_DIAGNOSTIC_COPY\s*$') {
        if (-not [IO.File]::Exists($config)) { throw 'Missing settings for diagnostic copy.' }
        $relative = [IO.Path]::GetRelativePath($project, $copy.FullName)
        if (-not [IO.Path]::IsPathRooted($relative) -and ($relative -split '[/\\]', 2)[0] -ne '..') {
            throw 'The diagnostic copy requires a temporary directory outside the project.'
        }
        # 原工程静音时才复制源文件。原有设置已由 Godot 合并进副本的 project.godot。
        foreach ($item in Get-ChildItem -LiteralPath $project -Force) {
            if ($item.Name -in @('project.godot', 'override.cfg', '.git', '.godot')) { continue }
            Copy-Item -LiteralPath $item.FullName -Destination $copy.FullName -Recurse -Force -ErrorAction Stop
        }
        $runPath = $copy.FullName
        $report = Read-ProjectResources $runPath @()
    }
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
    $null = Invoke-Engine 'main scene' @('--headless', '--path', $runPath, '--quit-after', '10')
    Write-Output 'IMPORT PASSED / SMOKE PASSED'
}
finally {
    $resolved = (Resolve-Path -LiteralPath $copy.FullName).Path
    if ([IO.Path]::GetDirectoryName($resolved) -ne [IO.Path]::TrimEndingDirectorySeparator($tempRoot) -or
        [IO.Path]::GetFileName($resolved) -ne $copyName) { throw "Unexpected diagnostic directory: $resolved" }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
