[CmdletBinding()]
param([switch] $NoBrowser)
$ErrorActionPreference = 'Stop'
$port = 8174
$url = "http://127.0.0.1:$port/"
$web = Join-Path $PSScriptRoot 'web'
if (!(Test-Path -LiteralPath (Join-Path $web 'index.wasm') -PathType Leaf)) {
    throw 'Keep this launcher beside the exported web folder.'
}
function Test-RemnantHost {
    try {
        $reply = Invoke-WebRequest -UseBasicParsing -TimeoutSec 2 -Uri ($url + 'remnant-build.txt')
        return ([string]$reply.Content).Trim() -eq 'civilization-pawnshop-station-polish'
    } catch { return $false }
}
if (!(Test-RemnantHost)) {
    $python = Get-Command python -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (!$python) { throw 'Python 3 is required to serve this local Web build.' }
    $server = Start-Process -FilePath $python.Source -ArgumentList '-m','http.server',"$port",'--bind','127.0.0.1' -WorkingDirectory $web -WindowStyle Hidden -PassThru
    $ready = $false
    for ($i = 0; $i -lt 30; $i++) {
        Start-Sleep -Milliseconds 200
        if (Test-RemnantHost) { $ready = $true; break }
        if ($server.HasExited) { break }
    }
    if (!$ready) { throw "Could not start the game on local port $port." }
}
if (!$NoBrowser) {
    $edge = Join-Path "${env:ProgramFiles(x86)}" 'Microsoft/Edge/Application/msedge.exe'
    if (Test-Path -LiteralPath $edge) { Start-Process -FilePath $edge -ArgumentList $url }
    else { Start-Process $url }
}
Write-Output $url
