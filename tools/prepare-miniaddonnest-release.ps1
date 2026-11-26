#Requires -Version 7.0
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/common.ps1"

if ($env:GITHUB_REF_NAME -cnotmatch '^miniaddonnest/v((?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*))$') {
    throw 'Expected a stable MiniAddonNest tag (miniaddonnest/vX.Y.Z).'
}
$version = $Matches[1]
git -C $RepoRoot merge-base --is-ancestor HEAD refs/remotes/origin/main
if ($LASTEXITCODE -ne 0) { throw 'The release commit must be on origin/main.' }

$addon = Get-AddonDirectories -Name MiniAddonNest | ForEach-Object { Get-AddonManifest $_ }
if ($addon.Version -cne $version) { throw "The tag and TOC versions differ ($version and $($addon.Version))." }
if ($addon.Interface -notmatch '^([1-9][0-9]?)([0-9]{2})([0-9]{2})$') { throw 'Invalid TOC interface.' }
$gameVersion = '{0}.{1}.{2}' -f [int]$Matches[1], [int]$Matches[2], [int]$Matches[3]

$changelog = Join-Path $AddonsRoot 'MiniAddonNest/CHANGELOG.md'
$sections = (Get-Content -LiteralPath $changelog -Raw) -csplit '(?m)^## '
if ($sections.Count -lt 2) { throw 'The changelog needs a release entry.' }
$latest = $sections[1] -split '\r?\n', 2
if ($latest[0].Trim() -cne $version -or $latest.Count -ne 2 -or -not $latest[1].Trim()) {
    throw "The changelog must start with a nonempty entry for $version."
}

$zip = & "$PSScriptRoot/package.ps1" MiniAddonNest
$archive = [IO.Compression.ZipFile]::OpenRead($zip)
try {
    $expected = $addon.Files.Keys | ForEach-Object { "MiniAddonNest/$_" } | Sort-Object -CaseSensitive
    $actual = $archive.Entries.FullName | Sort-Object -CaseSensitive
    if (($actual -join "`n") -cne ($expected -join "`n")) { throw 'Release ZIP does not match the package manifest.' }
} finally {
    $archive.Dispose()
}
Set-Content -LiteralPath (Join-Path (Split-Path -Parent $zip) 'release-notes.md') -Value $latest[1].Trim()
$hash = (Get-FileHash -LiteralPath $zip).Hash
@("game-version=$gameVersion", "sha256=$hash") | Add-Content -LiteralPath $env:GITHUB_OUTPUT
