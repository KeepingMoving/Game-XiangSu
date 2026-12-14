#requires -Version 7.0
<#
.SYNOPSIS
   Record a real, visible apartment on Windows. No microphone or desktop loopback.
.DESCRIPTION
   First import the project. Each invocation creates an isolated work directory
   and a fresh take directory. One second of multi-bus evidence is about 5 MB.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Godot,
    [Parameter(Mandatory)][string]$Destination,
    [string[]]$Scenario = @('first','control','inspection','skip'),
    [switch]$Touch,
    [switch]$Video
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath "$PSScriptRoot/../../..").Path
$project = Join-Path $root 'room404-zaohua'
$engine = (Resolve-Path -LiteralPath $Godot).Path
$expected = (Get-Content "$root/tools/godot-version.txt" -Raw -Encoding utf8).Trim()
$path = [IO.Path]::GetFullPath($Destination)
if (($path -eq $root) -or $path.StartsWith($root + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Choose a recording directory outside the repository.'
}
if ($Scenario.Count -ne @($Scenario | Sort-Object -Unique).Count -or !$Scenario.Count) { throw 'Use distinct takes.' }
foreach ($id in $Scenario) {
    if ($id -cnotmatch '^[a-z][a-z0-9_]{0,34}$') { throw 'Invalid scenario name.' }
}
$label = 'capture-' + [guid]::NewGuid().ToString('N').Substring(0,10)
$session = Join-Path $path "work/$label"
$takes = Join-Path $path "outputs/$label"
$settings = @{APPDATA='appdata'; LOCALAPPDATA='local'; TEMP='temp'; TMP='temp'}
foreach ($part in $settings.Values) {
    [IO.Directory]::CreateDirectory((Join-Path $session $part)) | Out-Null
}

function Invoke-RoomAudioProcess {
    param([string[]]$Flags, [string]$Filename)
    $info = [Diagnostics.ProcessStartInfo]::new($engine)
    $info.UseShellExecute = $false
    $info.WorkingDirectory = $project
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.StandardOutputEncoding = [Text.Encoding]::UTF8
    $info.StandardErrorEncoding = [Text.Encoding]::UTF8
    foreach ($k in $settings.Keys) {
        $info.Environment[$k] = Join-Path $session $settings[$k]
    }
    foreach ($arg in $Flags) { $info.ArgumentList.Add($arg) }
    $child = [Diagnostics.Process]::Start($info)
    try {
        $stdout = $child.StandardOutput.ReadToEndAsync()
        $stderr = $child.StandardError.ReadToEndAsync()
        $child.WaitForExit()
        $summary = $stdout.Result + $stderr.Result
        [IO.File]::WriteAllText($Filename,$summary)
        if ($child.ExitCode -ne 0 -or $summary -match 'ERROR:|WARNING:|LEAK|unclaimed string names') {
            throw "Failed. See $Filename"
        }
        return $summary
    } finally {
        $child.Dispose()
    }
}

$version = Invoke-RoomAudioProcess @('--version') "$session/version.log"
if ($version.Trim() -ne $expected) { throw "Expected $expected" }
Write-Output $takes
foreach ($id in $Scenario) {
    $capture = Join-Path $takes $id
    [IO.Directory]::CreateDirectory($capture) | Out-Null
    $options = @('--path',$project,'--audio-driver','WASAPI','--max-fps','75','--resolution','1152x648',
        '--quit-after','19000','--log-file',"$session/$id.engine.log")
    if ($id.StartsWith('rapid')) { $options += '--verbose' }
    $options += @('res://tests/audio/coverage.tscn','--',$capture,$id)
    if ($Touch) { $options += 'touch' }
    if ($Video) { $options += 'video' }
    $result = Invoke-RoomAudioProcess $options "$session/$id.log"
    $line = $result -split '\r?\n' | Where-Object { $_ -match "^MIX PROOF $id errors=0 checks=\d+ device=WASAPI" }
    if (!$line -or !(Test-Path -LiteralPath "$capture/Master.f32")) { throw "Incomplete take $id" }
    Write-Output $line
}
