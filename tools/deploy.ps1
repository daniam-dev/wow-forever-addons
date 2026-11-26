#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0, ParameterSetName = 'One')][string]$Name,
    [Parameter(Mandatory, ParameterSetName = 'All')][switch]$All
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/common.ps1"

$gamePath = $env:WOW_FOREVER_ADDONS_PATH
if ([string]::IsNullOrWhiteSpace($gamePath) -or -not [IO.Path]::IsPathFullyQualified($gamePath)) {
    throw 'Set WOW_FOREVER_ADDONS_PATH to the absolute path of the existing _forever_/Interface/AddOns directory. See docs/development.md.'
}
$fullPath = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($gamePath))
if ($fullPath -notmatch '[/\\]_forever_[/\\]Interface[/\\]AddOns$') {
    throw 'WOW_FOREVER_ADDONS_PATH must end in _forever_/Interface/AddOns.'
}
$gameAddons = Get-PlainItem $fullPath -Directory
for ($parent = $gameAddons.Parent; $parent; $parent = $parent.Parent) {
    $null = Get-PlainItem $parent.FullName -Directory
}

$addons = @(Get-AddonDirectories -Name $Name -All:$All | ForEach-Object { Get-AddonManifest $_ })
$markerName = '.wow-forever-addons.deploy'
$owned = @{}
foreach ($addon in $addons) {
    $target = Join-Path $gameAddons.FullName $addon.Name
    $existing = @(Get-ChildItem -LiteralPath $gameAddons.FullName -Force | Where-Object Name -EQ $addon.Name)
    if (-not $existing) { continue }
    if ($existing.Count -ne 1 -or $existing[0].Name -cne $addon.Name) { throw "Conflicting install path: $target" }
    $null = Get-PlainItem $target -Directory
    $marker = Get-Item -LiteralPath (Join-Path $target $markerName) -Force -ErrorAction SilentlyContinue
    $owner = "wow-forever-addons/$($addon.Name)"
    if (-not $marker -or (Get-PlainItem $marker.FullName | Get-Content -Raw) -cne $owner) {
        throw "Refusing to replace an existing addon without this repository's deploy marker: $target"
    }
    $owned.Add($addon.Name, $target)
}

foreach ($addon in $addons) {
    $target = Join-Path $gameAddons.FullName $addon.Name
    $stage = Join-Path $gameAddons.FullName ".wow-forever-stage-$([guid]::NewGuid().ToString('N'))"
    $backup = "$stage.previous"
    $movedExisting = $false
    $null = [IO.Directory]::CreateDirectory($stage)
    try {
        foreach ($file in $addon.Files.GetEnumerator()) {
            $destination = Join-Path $stage $file.Key
            $null = [IO.Directory]::CreateDirectory((Split-Path -Parent $destination))
            [IO.File]::Copy($file.Value, $destination)
        }
        [IO.File]::WriteAllText((Join-Path $stage $markerName), "wow-forever-addons/$($addon.Name)")
        if ($owned.ContainsKey($addon.Name)) {
            [IO.Directory]::Move($target, $backup)
            $movedExisting = $true
        }
        try {
            [IO.Directory]::Move($stage, $target)
        } catch {
            if ($movedExisting) {
                try { [IO.Directory]::Move($backup, $target) }
                catch { throw "Could not restore the previous deployment. It is available at $backup. $($_.Exception.Message)" }
            }
            throw
        }
        if ($movedExisting) {
            $null = Get-PlainItem $backup -Directory
            [IO.Directory]::Delete($backup, $true)
        }
    } finally {
        if ([IO.Directory]::Exists($stage)) {
            $null = Get-PlainItem $stage -Directory
            [IO.Directory]::Delete($stage, $true)
        }
    }
    Write-Output "Deployed $($addon.Name) $($addon.Version) to $target."
}
