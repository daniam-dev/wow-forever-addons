#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0, ParameterSetName = 'One')][string]$Name,
    [Parameter(Mandatory, ParameterSetName = 'All')][switch]$All
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/common.ps1"

$addons = @(Get-AddonDirectories -Name $Name -All:$All | ForEach-Object { Get-AddonManifest $_ })
$outputPath = Join-Path $RepoRoot 'dist'
if (-not (Test-Path -LiteralPath $outputPath)) { $null = [IO.Directory]::CreateDirectory($outputPath) }
$output = Get-PlainItem $outputPath -Directory

foreach ($addon in $addons) {
    $destination = Join-Path $output.FullName "$($addon.Name)-$($addon.Version).zip"
    $temporary = Join-Path $output.FullName "$([guid]::NewGuid().ToString('N')).tmp"
    try {
        $archive = [IO.Compression.ZipFile]::Open($temporary, [IO.Compression.ZipArchiveMode]::Create)
        try {
            foreach ($file in $addon.Files.GetEnumerator()) {
                $entryName = "$($addon.Name)/$($file.Key)"
                $null = [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.Value, $entryName)
            }
        } finally { $archive.Dispose() }
        if (Test-Path -LiteralPath $destination) { $null = Get-PlainItem $destination }
        [IO.File]::Move($temporary, $destination, $true)
    } finally { [IO.File]::Delete($temporary) }
    Write-Output $destination
}
