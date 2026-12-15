#requires -Version 7.0
# Shared by the lease verifier and the import-log regression tests.
function Test-Room404ProcessFailure {
    param([string]$Test, [int]$ExitCode, [string]$Text, [string]$Marker)
    if ($ExitCode -ne 0 -or $Text -notmatch $Marker) { return $true }
    # Godot colours each progress field separately. Preserve the original log.
    $plain = $Text -replace '\x1b\[[0-9;]*m', ''
    if ($Test -ceq 'import') {
        # A successful scan prints a bare actor-line.wav (including the
        # telephone operator's unavailable line). Exclude only these complete
        # progress records. Any added diagnostic text must remain searchable.
        $scan = '(?m)^\[[ \t]*[0-9]{1,3}%[ \t]*\][ \t]+(?:_update_scan_actions|reimport)[ \t]+\|[ \t]+[a-z][a-z0-9_]*-[a-z][a-z0-9_]*\.wav[ \t]*\r?$'
        $plain = $plain -creplace $scan, ''
    }
    return ($plain -match '(?m)(?:^|\s)(?:ERROR|WARNING):|Failed|OCCLUSION|MISS |UNAVAILABLE|LEAK|unclaimed string names')
}

# Keep resource counts and zip paths case-sensitive on every host.
function Test-Room404ImportSet {
    param([string[]]$Paths, [string]$Pattern, [string[]]$Expected)
    if (-not $Expected.Count) { return $false }
    # PowerShell -like crosses '/', while a file-system glob stays in one directory.
    $matchOneLevel = '^' + [regex]::Escape($Pattern).Replace('\*','[^/]*') + '$'
    $actual = @($Paths -cmatch $matchOneLevel)
    return ($Expected.Count -eq $actual.Count -and
        -not (Compare-Object -CaseSensitive -ReferenceObject $Expected -DifferenceObject $actual))
}
