#requires -Version 7.0
<#
.SYNOPSIS
    Build and inspect an isolated arm64 debug APK. No device access or downloads.
.DESCRIPTION
    Destination follows build.ps1. Supply the local SDK root and the pinned
    android_debug.apk template. Godot owns a separate debug identity under
    work/android. Neither the staging editor nor its signing tools read the
    normal user's Godot or Android configuration.
    Pass -LeaseProject for the independent 0.6 project or omit it for 0.3.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Godot,
    [Parameter(Mandatory)][string]$Destination,
    [Parameter(Mandatory)][string]$AndroidSdk,
    [Parameter(Mandatory)][string]$Template,
    [string]$PreviousPreview,
    [string]$LeaseProject,
    [string]$Jdk = $env:JAVA_HOME
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/lease_diagnostics.ps1"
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
        throw "$Name 失败，进程退出码为 $($child.ExitCode)，请检查 $log"
    }
    Write-Host "$Name OK"
    return $stdout.Result
}

$version = Invoke-RoomAndroidTool 'version' $Godot @('--version')
if ($version.Trim() -ne $required) { throw "请使用 Godot $required" }
$versionCode = 4
$include = 'room404/rules/*.json,room404/assets/*.txt'
$exclude = 'room404/tests/*,room404/*/test_*.gd'
if ($LeaseProject) {
    $lease = (Resolve-Path -LiteralPath $LeaseProject).Path
    if (-not (Test-Path "$lease/scripts/lease/inventory.gd")) { throw '请选择 404 室独立工程。' }
    foreach ($d in 'data','scripts','scenes','addons','room404','autoload','tests') {
        Copy-Item -LiteralPath "$lease/$d" -Destination "$stage/$d" -Recurse
    }
    Copy-Item -LiteralPath "$lease/project.godot" -Destination "$stage/project.godot"
    Copy-Item -LiteralPath "$lease/CREDITS.txt" -Destination "$stage/room404/assets/CREDITS.txt"
    $presets = Get-Content -Raw -LiteralPath "$lease/export_presets.cfg" -Encoding utf8
    $include = [regex]::Match($presets, '(?m)^include_filter="([^"]+)"').Groups[1].Value
    $exclude = [regex]::Match($presets, '(?m)^exclude_filter="([^"]+)"').Groups[1].Value
    if (-not ($include.Contains('data/') -and $exclude.Contains('tests/'))) { throw '缺少导出过滤规则。' }
    $versionCode = 7
} else {
    Copy-Item -Recurse -LiteralPath "$root/像素/room404" -Destination "$stage/room404"
    Copy-Item -LiteralPath "$PSScriptRoot/project.godot.in" -Destination "$stage/project.godot"
    if (Test-Path -LiteralPath "$PSScriptRoot/CREDITS.txt") {
        Copy-Item -LiteralPath "$PSScriptRoot/CREDITS.txt" -Destination "$stage/room404/assets/CREDITS.txt"
    }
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
include_filter="$include"
exclude_filter="$exclude"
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
version/code=$versionCode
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
foreach ($token in "package: name='$package'","versionCode='$versionCode'","versionName='$versionName'","native-code: 'arm64-v8a'","application-label:'月租300元凶宅合租守则'") {
    if (-not $badging.Contains($token)) { throw "APK 缺少 $token" }
}
$readback = Join-Path $stage '.godot/readback.zip'
$zip = [IO.Compression.ZipFile]::OpenRead($apk)
try {
    $paths = $zip.Entries.FullName
    $paths | Set-Content -LiteralPath "$work/contents.log"
    if ($LeaseProject) {
        foreach ($file in (Get-ChildItem "$stage/data" -Filter '*.json' -File)) {
            if ("assets/data/$($file.Name)" -notin $paths) { throw "APK 数据缺失 $($file.Name)" }
        }
        foreach ($key in 'assets/scripts/main.gdc','assets/scripts/story/story_stage.gdc','assets/scenes/Story.tscn.remap','assets/autoload/GlobalState.gdc','assets/scenes/MainMenu.tscn.remap','assets/scripts/ui/interview.gdc','assets/scripts/lease/inventory.gdc','assets/scripts/finals/ending_stage.gdc') {
            if ($key -notin $paths) { throw "APK 缺少 $key" }
        }
        foreach ($match in 'assets/room404/assets/materials/*.png.import','assets/room404/assets/album/*.webp.import','assets/room404/audio/fx/*.wav.import','assets/room404/audio/field/*.wav.import','assets/room404/audio/voices/*.wav.import','assets/room404/audio/carbon/*.wav.import','assets/room404/audio/air/*.ogg.import','assets/room404/audio/score/*.ogg.import','assets/room404/audio/location/*.ogg.import','assets/room404/assets/story/*.png.import','assets/room404/audio/*.ogg.import') {
            $files = Get-ChildItem -Path (("$stage/"+$match.Substring(7)).Replace('.import','')) -File
            $required = @($files | ForEach-Object {
                'assets/' + [IO.Path]::GetRelativePath($stage,$_.FullName).Replace('\','/') + '.import'
            })
            if (-not (Test-Room404ImportSet $paths $match $required)) { throw "资源清单不符 $match" }
        }
        if ($paths -match '/tests/|/test_[^/]+\.gd|\.game-builder|/dist/') { throw 'APK 意外包含开发内容。' }
    } else {
        foreach ($name in 'anomalies','rules','calendar','endings') {
            if ("assets/room404/rules/$name.json" -notin $paths) { throw "APK 数据缺失 $name" }
        }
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
if ($LeaseProject) {
    $read = @('--headless','--resolution','1280x720','--verbose','--fixed-fps','60','--main-pack',$readback)
    $boot = Invoke-RoomAndroidTool 'readback' $Godot ($read + @('--quit-after','30'))
    if (-not $boot.Contains("404 WATCH READY $versionName")) { throw 'APK 未能启动正确入口。' }
    # A verification-only ZIP mounts the shipped resources plus the smoke test.
    # No scripts are inserted into the APK itself.
    $projectProbe = [IO.Compression.ZipFile]::Open($readback,[IO.Compression.ZipArchiveMode]::Update)
    try {
        $probeFiles = @(
            'integration.tscn','integration.gd','story.tscn','story.gd',
            'story_matrix.tscn','story_matrix.gd','story_parcel.gd',
            'story_conversation.tscn','story_conversation.gd','scene_teardown.gd',
            'audio/contracts.gd','audio/contracts.tscn'
        )
        foreach ($file in $probeFiles) {
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($projectProbe,"$stage/tests/$file","tests/$file") | Out-Null
        }
    } finally { $projectProbe.Dispose() }
    $sound = Invoke-RoomAndroidTool 'readback-audio' $Godot ($read + @('--quit-after','900','res://tests/audio/contracts.tscn'))
    if ($sound -notmatch "AUDIO CONTRACTS .+ 0 failures") { throw 'APK 音频资源回读失败。' }
    $story = Invoke-RoomAndroidTool 'readback-story' $Godot ($read + @('--quit-after','6500','res://tests/story.tscn'))
    if ($story -notmatch 'STORY CHECKS \d+ ERRORS 0') { throw 'APK 七夜与结局回读失败。' }
    $matrix = Invoke-RoomAndroidTool 'readback-story-matrix' $Godot ($read + @('--quit-after','6500','res://tests/story_matrix.tscn'))
    if ($matrix -notmatch 'STORY MATRIX \d+ failures=0') { throw 'APK 访客树回读失败。' }
    $conversation = Invoke-RoomAndroidTool 'readback-conversation' $Godot ($read + @('--quit-after','6500','res://tests/story_conversation.tscn'))
    if ($conversation -notmatch 'PORCH decisions=29 checks=\d+ errors=0') { throw 'APK 应答后果与物证回读失败。' }
    $journey = Invoke-RoomAndroidTool 'readback-integration' $Godot ($read + @('--quit-after','2700','res://tests/integration.tscn'))
    if (-not $journey.Contains('WATCH INTEGRATION errors=0')) { throw 'APK 资源回读测试失败。' }
} else {
    $test = Join-Path $stage 'room404/tests/test_route.gd'
    $run = Invoke-RoomAndroidTool 'readback' $Godot @(
        '--headless','--fixed-fps','60','--main-pack',$readback,'--script',$test,'--quit-after','9000')
    if (-not $run.Contains('ROOM404 ROUTE PASS')) { throw 'APK 资源包未通过集成回归。' }
    $tour = Invoke-RoomAndroidTool 'readback-tour' $Godot @(
        '--headless','--fixed-fps','60','--main-pack',$readback,'--script',"$stage/room404/tests/test_tour.gd",'--quit-after','900')
    if (-not $tour.Contains('ROOM404 TOUR PASS')) { throw 'APK 资源包未通过交房演出回归。' }
    $voices = Invoke-RoomAndroidTool 'readback-voices' $Godot @(
        '--headless','--fixed-fps','60','--main-pack',$readback,'--script',"$stage/room404/tests/test_voices.gd",'--quit-after','1700')
    if (-not $voices.Contains('ROOM404 VOICES PASS')) { throw 'APK 角色对白回归失败。' }
}
Copy-Item -LiteralPath $apk -Destination "$out/Room404.apk" -Force
Get-FileHash -Algorithm SHA256 -LiteralPath "$out/Room404.apk" | Format-List Path,Hash
