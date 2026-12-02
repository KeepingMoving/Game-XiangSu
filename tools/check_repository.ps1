#requires -Version 7.0
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot '..')
try {
    $ignored = git -c core.quotepath=false ls-files --cached --ignored --exclude-standard
    if ($LASTEXITCODE -ne 0 -or $ignored) { throw "Failed tracking hygiene check: $ignored" }

    # 只显示文件名，避免把疑似凭据写入日志。
    $marker = '-----BEGIN ([A-Z0-9]+ )*PRIVATE KEY-----|github_pat_[A-Za-z0-9_]{60,}|gh[pousr]_[A-Za-z0-9]{36,}|sk-proj-[A-Za-z0-9_-]{40,}'
    $suspect = git -c core.quotepath=false grep --cached -IlE -e $marker --
    if ($LASTEXITCODE -ne 1) { throw "Credential marker scan failed or found a match: $suspect" }

    $docs = @(Get-Item -LiteralPath 'README.md','AGENTS.md','CHANGELOG.md')
    $docs += Get-ChildItem -LiteralPath 'doc' -File -Recurse -Filter '*.md'
    $links = 0
    foreach ($doc in $docs) {
        $markdown = Get-Content -Raw -LiteralPath $doc.FullName -Encoding utf8
        foreach ($link in [regex]::Matches($markdown, '\[[^\]\n]*\]\(([^()\s]+)\)')) {
            $target = $link.Groups[1].Value
            if ($target -match '^([a-z][a-z0-9+.-]*:|#)') { continue }
            $path = [uri]::UnescapeDataString(($target -split '#', 2)[0])
            if (-not (Test-Path -LiteralPath (Join-Path $doc.DirectoryName $path))) {
                throw "Broken link in $($doc.Name): $target"
            }
            $links++
        }
    }
    git diff --cached --check
    if ($LASTEXITCODE -ne 0) { throw 'Invalid whitespace in the staged changes.' }
    Write-Output "PASS repository hygiene and $links local document links"
}
finally { Pop-Location }
