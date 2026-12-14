#requires -Version 7.0
<#
.SYNOPSIS
    Build and inspect an isolated arm64 debug APK. No device access or downloads.
.DESCRIPTION
    Destination follows build.ps1. Supply the local SDK root and the pinned
    android_debug.apk template. Godot owns a separate debug identity under
    work/android. Neither the staging editor nor its signing tools read the
    normal user's Godot or Android configuration.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Godot,
    [Parameter(Mandatory)][string]$Destination,
    [Parameter(Mandatory)][string]$AndroidSdk,
    [Parameter(Mandatory)][string]$Template,
    [string]$PreviousPreview,
    [string]$Jdk = $env:JAVA_HOME
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$required = (Get-Content -Raw -LiteralPath "$root/tools/godot-version.txt").Trim()
$Godot = (Resolve-Path -LiteralPath $Godot).Path
$AndroidSdk = (Resolve-Path -LiteralPath $AndroidSdk).Path
$Template = (Resolve-Path -LiteralPath $Template).Path
$Jdk = (Resolve-Path -LiteralPath $Jdk).Path
$tools = Get-ChildItem -LiteralPath "$AndroidSdk/build-tools" -Directory |
    Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } |
    Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
$signer = Join-Path $tools.FullName "lib/apksigner.jar"
$aapt = Join-Path $tools.FullName "aapt2.exe"
foreach ($file in $signer, $aapt, "$Jdk/bin/java.exe", "$Jdk/bin/keytool.exe") {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "缺少 $file" }
}
if ((Split-Path -Leaf $Template) -ne 'android_debug.apk') { throw '请使用 android_debug.apk 调试模板。' }
$work = [IO.Path]::GetFullPath((Join-Path $Destination 'work/android'))
$stage = Join-Path $work ("stage-" + [Guid]::NewGuid().ToString("N").Substring(0, 8))
$apk = Join-Path $stage '.godot/Room404.apk'
$out = Join-Path $Destination 'outputs/android'
$profileDir = Join-Path $work 'appdata/Godot'
$identity = Join-Path $profileDir 'keystores/debug.keystore'
$previousApk = Join-Path $out 'Room404.apk'
if ($PreviousPreview) {
    # Reuse only the isolated Godot debug identity from the earlier Room 404 build.
    $identity = (Resolve-Path -LiteralPath "$PreviousPreview/work/android/appdata/Godot/keystores/debug.keystore").Path
    $previousApk = (Resolve-Path -LiteralPath "$PreviousPreview/outputs/android/Room404.apk").Path
}
New-Item -ItemType Directory -Force -Path $stage,$out,"$work/local","$work/temp","$work/home","$profileDir/keystores" | Out-Null

# Each child gets only the isolated paths. Keep the caller's environment intact.
function Invoke-RoomAndroidTool([string]$Name, [string]$Program, [string[]]$Arguments) {
    $start = [Diagnostics.ProcessStartInfo]::new($Program)
    $start.WorkingDirectory = $work
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.StandardOutputEncoding = [Text.Encoding]::UTF8
    $start.StandardErrorEncoding = [Text.Encoding]::UTF8
    $start.Environment.Clear()
    foreach ($key in 'SystemRoot','WINDIR','PATH','PATHEXT','ComSpec','ProgramFiles','ProgramData','NUMBER_OF_PROCESSORS','PROCESSOR_ARCHITECTURE') {
        $start.Environment[$key] = [Environment]::GetEnvironmentVariable($key)
    }
    $start.Environment['APPDATA'] = "$work/appdata"
    $start.Environment['LOCALAPPDATA'] = "$work/local"
    $start.Environment['TEMP'] = "$work/temp"
    $start.Environment['TMP'] = "$work/temp"
    $start.Environment['HOME'] = "$work/home"
    $start.Environment['USERPROFILE'] = "$work/home"
    $start.Environment['ANDROID_USER_HOME'] = "$work/home/.android"
    $start.Environment['ANDROID_HOME'] = $AndroidSdk
    $start.Environment['ANDROID_SDK_ROOT'] = $AndroidSdk
    $start.Environment['JAVA_HOME'] = $Jdk
    $start.Environment['JAVA_TOOL_OPTIONS'] = "-Duser.home=`"$work/home`" -Djava.io.tmpdir=`"$work/temp`""
    foreach ($argument in $Arguments) { $start.ArgumentList.Add($argument) }
    $child = [Diagnostics.Process]::Start($start)
    $stdout = $child.StandardOutput.ReadToEndAsync()
    $stderr = $child.StandardError.ReadToEndAsync()
    $child.WaitForExit()
    $log = Join-Path $work "$Name.log"
    $lines = $stdout.Result + "`n" + $stderr.Result
    [IO.File]::WriteAllText($log, $lines)
    if ($child.ExitCode -ne 0 -or $lines -match 'ERROR:|SCRIPT ERROR|Parse Error|Failed loading') {
        throw "$Name 失败，请检查 $log"
    }
    Write-Host "$Name OK"
    return $stdout.Result
}

$version = Invoke-RoomAndroidTool 'version' $Godot @('--version')
if ($version.Trim() -ne $required) { throw "请使用 Godot $required" }
Copy-Item -Recurse -LiteralPath "$root/像素/room404" -Destination "$stage/room404"
Copy-Item -LiteralPath "$PSScriptRoot/project.godot.in" -Destination "$stage/project.godot"
if (Test-Path -LiteralPath "$PSScriptRoot/CREDITS.txt") {
    Copy-Item -LiteralPath "$PSScriptRoot/CREDITS.txt" -Destination "$stage/room404/assets/CREDITS.txt"
}
$versionName = (Select-String -LiteralPath "$stage/project.godot" -Pattern '^config/version="(.+)"').Matches.Groups[1].Value
$package = 'io.keepingmoving.room404.preview'
@"
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path="$($Jdk.Replace('\','/'))"
export/android/android_sdk_path="$($AndroidSdk.Replace('\','/'))"
export/android/debug_keystore="$($identity.Replace('\','/'))"
"@ | Set-Content -LiteralPath "$profileDir/editor_settings-4.7.tres" -Encoding utf8NoBOM
@"
[preset.0]
name="Room404 Android"
platform="Android"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="room404/rules/*.json,room404/assets/*.txt"
exclude_filter="room404/tests/*,room404/*/test_*.gd"
export_path=""
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.0.options]
custom_template/debug="$($Template.Replace('\','/'))"
gradle_build/use_gradle_build=false
gradle_build/export_format=0
architectures/armeabi-v7a=false
architectures/arm64-v8a=true
architectures/x86=false
architectures/x86_64=false
version/code=3
version/name="$versionName"
package/unique_name="$package"
package/name="月租300元凶宅合租守则"
package/signed=true
package/app_category=0
screen/immersive_mode=true
screen/support_small=true
screen/support_normal=true
screen/support_large=true
screen/support_xlarge=true
"@ | Set-Content -LiteralPath "$stage/export_presets.cfg" -Encoding utf8NoBOM

$common = @('--headless','--path',$stage)
$null = Invoke-RoomAndroidTool 'import' $Godot ($common + @('--import'))
$null = Invoke-RoomAndroidTool 'export' $Godot ($common + @('--export-debug','Room404 Android',$apk))
if (-not (Test-Path -LiteralPath $identity -PathType Leaf)) { throw '缺少隔离工作区的调试签名文件。' }
$verify = @('-jar',$signer,'verify','--verbose','--print-certs')
$signature = Invoke-RoomAndroidTool 'signature' "$Jdk/bin/java.exe" ($verify + @($apk))
if ($signature -notmatch 'Verified using v2 scheme .*: true' -or
    $signature -notmatch 'Verified using v3 scheme .*: true') {
    throw '未通过 APK v2、v3 签名检查。'
}
if (Test-Path -LiteralPath $previousApk) {
    $prior = Invoke-RoomAndroidTool 'prior-signature' "$Jdk/bin/java.exe" ($verify + @($previousApk))
    $cert = 'certificate SHA-256 digest: ([0-9a-fA-F]{64})'
    $previous = [regex]::Match($prior, $cert).Groups[1].Value
    if (-not $previous -or $previous -ne [regex]::Match($signature, $cert).Groups[1].Value) {
        throw '新调试证书与旧试玩包不一致，保留旧包。'
    }
}
$badging = Invoke-RoomAndroidTool 'badging' $aapt @('dump','badging',$apk)
foreach ($token in "package: name='$package'","versionCode='3'","versionName='$versionName'","native-code: 'arm64-v8a'","application-label:'月租300元凶宅合租守则'") {
    if (-not $badging.Contains($token)) { throw "APK 缺少 $token" }
}
$readback = Join-Path $stage '.godot/readback.zip'
$zip = [IO.Compression.ZipFile]::OpenRead($apk)
try {
    $paths = $zip.Entries.FullName
    $paths | Set-Content -LiteralPath "$work/contents.log"
    foreach ($name in 'anomalies','rules','calendar','endings') {
        if ("assets/room404/rules/$name.json" -notin $paths) { throw "APK 数据缺失 $name" }
    }
    if ($paths -match 'wu_village|room404/tests|export_credentials|\.keystore$') { throw 'APK 含无关资源。' }
    # Mount exactly the shipped game files at res://. The Android-specific
    # sparse index is replaced by the ZIP central directory on the host.
    $probe = [IO.Compression.ZipFile]::Open($readback, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($entry in $zip.Entries) {
            if (-not $entry.FullName.StartsWith('assets/') -or $entry.FullName -eq 'assets/assets.sparsepck') { continue }
            $file = $probe.CreateEntry($entry.FullName.Substring(7), [IO.Compression.CompressionLevel]::NoCompression)
            $source = $entry.Open()
            $target = $file.Open()
            try { $source.CopyTo($target) } finally { $source.Dispose(); $target.Dispose() }
        }
    } finally {
        $probe.Dispose()
    }
} finally {
    $zip.Dispose()
}
$test = Join-Path $stage 'room404/tests/test_route.gd'
$run = Invoke-RoomAndroidTool 'readback' $Godot @(
    '--headless','--fixed-fps','60','--main-pack',$readback,'--script',$test,'--quit-after','9000')
if (-not $run.Contains('ROOM404 ROUTE PASS')) { throw 'APK 资源包未通过集成回归。' }
$tour = Invoke-RoomAndroidTool 'readback-tour' $Godot @(
    '--headless','--fixed-fps','60','--main-pack',$readback,'--script',"$stage/room404/tests/test_tour.gd",'--quit-after','900')
if (-not $tour.Contains('ROOM404 TOUR PASS')) { throw 'APK 资源包未通过交房演出回归。' }
$voices = Invoke-RoomAndroidTool 'readback-voices' $Godot @(
    '--headless','--fixed-fps','60','--main-pack',$readback,'--script',"$stage/room404/tests/test_voices.gd",'--quit-after','1700')
if (-not $voices.Contains('ROOM404 VOICES PASS')) { throw 'APK 角色拟声回归失败。' }
Copy-Item -LiteralPath $apk -Destination "$out/Room404.apk" -Force
Get-FileHash -Algorithm SHA256 -LiteralPath "$out/Room404.apk" | Format-List Path,Hash
