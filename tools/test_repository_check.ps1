#requires -Version 7.0
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
$name = 'xiangsu-links-' + [guid]::NewGuid().ToString('N')
$fixture = New-Item -ItemType Directory -Path (Join-Path $tempRoot $name)
try {
    git -C $fixture.FullName init --quiet
    if ($LASTEXITCODE -ne 0) { throw 'Fixture Git initialization failed.' }
    git -C $fixture.FullName config core.autocrlf false
    if ($LASTEXITCODE -ne 0) { throw 'Fixture Git configuration failed.' }
    $null = New-Item -ItemType Directory -Path (Join-Path $fixture.FullName 'doc')
    $tools = New-Item -ItemType Directory -Path (Join-Path $fixture.FullName 'tools')
    $check = Join-Path $tools.FullName 'check_repository.ps1'
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'check_repository.ps1') -Destination $check
    [IO.File]::WriteAllText((Join-Path $fixture.FullName '.gitattributes'), "* text=auto eol=lf`n")
    foreach ($file in 'AGENTS.md','CHANGELOG.md','doc/Good file.md') {
        [IO.File]::WriteAllText((Join-Path $fixture.FullName $file), "# Fixture`n")
    }
    git -C $fixture.FullName add -- .gitattributes AGENTS.md CHANGELOG.md 'doc/Good file.md' tools/check_repository.ps1
    if ($LASTEXITCODE -ne 0) { throw 'Fixture staging failed.' }
    $cases = @(
        @{ Text = '[guide](<doc/Good file.md> "guide")'; Links = 1 },
        @{ Text = "See [guide][g].`n`n[g]: doc/Good%20file.md#title"; Links = 1 },
        @{ Text = '`[example](missing.md)`'; Links = 0 },
        @{ Text = ('~~~markdown', '[example](missing.md)', '~~~' -join "`n"); Links = 0 },
        @{ Text = '[plain](missing.md)'; Broken = 'missing.md' },
        @{ Text = '[guide](doc/missing.md "title")'; Broken = 'missing.md' },
        @{ Text = '[guide](<doc/missing file.md>)'; Broken = 'missing file.md' },
        @{ Text = '[guide](doc/good%20file.md)'; Broken = 'good%20file.md' }
    )
    foreach ($case in $cases) {
        [IO.File]::WriteAllText((Join-Path $fixture.FullName 'README.md'), $case.Text + "`n")
        git -C $fixture.FullName add -- README.md
        if ($LASTEXITCODE -ne 0) { throw 'Fixture README staging failed.' }
        $failure = $null
        try { $result = & $check } catch { $failure = $_.Exception.Message }
        if ($case.ContainsKey('Broken')) {
            if (-not $failure -or -not $failure.Contains('Broken link') -or -not $failure.Contains($case.Broken)) {
                throw "Expected a broken link for '$($case.Text)', got '$failure'."
            }
        }
        elseif ($failure -or $result -notmatch "and $($case.Links) local document links$") {
            throw "Expected $($case.Links) valid links for '$($case.Text)', got '$result' / '$failure'."
        }
    }
    Write-Output "PASS $($cases.Count) repository link cases"
}
finally {
    $resolved = (Resolve-Path -LiteralPath $fixture.FullName).Path
    if ([IO.Path]::GetDirectoryName($resolved) -ne [IO.Path]::TrimEndingDirectorySeparator($tempRoot) -or
        [IO.Path]::GetFileName($resolved) -ne $name) { throw "Unexpected fixture directory: $resolved" }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
