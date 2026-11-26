#Requires -Version 7.0
[CmdletBinding()]
param([Parameter(Mandatory, Position = 0)][string]$Name)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/common.ps1"

Assert-AddonName $Name
$null = Get-PlainItem $AddonsRoot -Directory
$target = Join-Path $AddonsRoot $Name
if (Get-ChildItem -LiteralPath $AddonsRoot -Force | Where-Object Name -EQ $Name) {
    throw "An addon or file named '$Name' already exists."
}

$templateRoot = Join-Path $RepoRoot 'templates'
$null = Get-PlainItem $templateRoot -Directory
$template = Get-PlainItem (Join-Path $templateRoot 'addon') -Directory
$stage = Join-Path $AddonsRoot ".scaffold-$([guid]::NewGuid().ToString('N'))"
$null = [IO.Directory]::CreateDirectory($stage)
try {
    foreach ($entry in (Get-ChildItem -LiteralPath $template.FullName -Force)) {
        $source = Get-PlainItem $entry.FullName
        $content = (Get-Content -LiteralPath $source.FullName -Raw -Encoding utf8).Replace('__ADDON__', $Name)
        $destination = Join-Path $stage ($source.Name.Replace('__ADDON__', $Name))
        [IO.File]::WriteAllText($destination, $content)
    }
    [IO.Directory]::Move($stage, $target)
} finally {
    if ([IO.Directory]::Exists($stage)) {
        $null = Get-PlainItem $stage -Directory
        [IO.Directory]::Delete($stage, $true)
    }
}
Write-Output "Created addons/$Name."
