#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Godot,
    [Parameter(Mandatory)][string]$Destination
)
$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path
$required = (Get-Content -Raw (Join-Path $root "tools/godot-version.txt")).Trim()
if ((& $Godot --version) -ne $required) { throw "请使用 Godot $required" }
$work = Join-Path $Destination "work"
$stage = Join-Path $work ("stage-" + [Guid]::NewGuid().ToString("N").Substring(0,8))
$out = Join-Path $Destination "outputs"
New-Item -Force -ItemType Directory $stage,"$out/windows","$out/web" | Out-Null
Copy-Item -Recurse -LiteralPath "$root/像素/room404" -Destination "$stage/room404"
Copy-Item -LiteralPath "$PSScriptRoot/project.godot.in" -Destination "$stage/project.godot"
Copy-Item -LiteralPath "$PSScriptRoot/export_presets.cfg" -Destination $stage
Copy-Item -LiteralPath "$PSScriptRoot/web_shell.html" -Destination $stage

function Invoke-Room404Build([string]$label, [string[]]$arguments) {
    $log = Join-Path $work "$label.log"
    & $Godot --headless --path $stage --log-file "$work/$label-engine.log" @arguments *> $log
    $status = $LASTEXITCODE
    $issues = Select-String -Path $log -Pattern "ERROR:|SCRIPT ERROR|Parse Error|Failed loading"
    if ($status -ne 0 -or $issues) {
        $issues | Select-Object -First 12
        throw "404 室构建失败 ($label)，请检查 $log"
    }
    Write-Output "$label OK"
}
Invoke-Room404Build "import" @("--import")
Invoke-Room404Build "web" @("--export-release","Web","$out/web/index.html")
if (Select-String -Path "$out/web/index.html" -SimpleMatch '$GODOT_') { throw "网页模板含未解析的变量。" }
Invoke-Room404Build "windows" @("--export-release","Windows","$out/windows/Room404.exe")
foreach ($pack in @("$out/windows/Room404.exe","$out/web/index.pck")) {
    $label = "readback-" + [IO.Path]::GetExtension($pack).TrimStart('.')
    Invoke-Room404Build $label @("--fixed-fps","60","--main-pack",$pack,"--script","$stage/room404/tests/test_route.gd","--quit-after","9000")
    if (-not (Select-String -Path "$work/$label.log" -SimpleMatch 'ROOM404 ROUTE PASS')) { throw "集成回读未完成 $pack" }
    Invoke-Room404Build "$label-tour" @("--fixed-fps","60","--main-pack",$pack,"--script","$stage/room404/tests/test_tour.gd","--quit-after","900")
    if (-not (Select-String -Path "$work/$label-tour.log" -SimpleMatch 'ROOM404 TOUR PASS')) { throw "交房演出回读未完成 $pack" }
    Invoke-Room404Build "$label-voices" @("--fixed-fps","60","--main-pack",$pack,"--script","$stage/room404/tests/test_voices.gd","--quit-after","1700")
    if (-not (Select-String -Path "$work/$label-voices.log" -SimpleMatch 'ROOM404 VOICES PASS')) { throw "角色拟声回读未完成 $pack" }
}
foreach ($platform in "web","windows") {
    Copy-Item "$stage/room404/assets/OFL.txt" "$out/$platform/OFL.txt"
    Copy-Item "$stage/room404/assets/Godot-*.txt" "$out/$platform/"
    if (Test-Path "$PSScriptRoot/CREDITS.txt") {
        Copy-Item "$PSScriptRoot/CREDITS.txt" "$out/$platform/CREDITS.txt"
    }
    Compress-Archive -Path "$out/$platform/*" -DestinationPath "$out/Room404-$platform.zip" -Force
}
Write-Output "Stage $stage"
Get-FileHash -Algorithm SHA256 "$out/Room404-*.zip" | Format-List Path,Hash
