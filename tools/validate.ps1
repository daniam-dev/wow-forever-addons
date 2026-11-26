#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0, ParameterSetName = 'One')][string]$Name,
    [Parameter(Mandatory, ParameterSetName = 'All')][switch]$All,
    [switch]$RequireLuaTools
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/common.ps1"

if ($All) {
    foreach ($script in (Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.ps1' -File)) {
        $tokens = $null
        $parseErrors = $null
        $null = [Management.Automation.Language.Parser]::ParseFile($script.FullName, [ref]$tokens, [ref]$parseErrors)
        if ($parseErrors) { throw "Invalid PowerShell in $($script.Name): $($parseErrors.Message -join '; ')" }
    }
    git -C $RepoRoot check-ignore --quiet --no-index -- .codex/privacy-check
    if ($LASTEXITCODE -ne 0) { throw 'Git must ignore .codex/.' }
    $trackedPrivate = git -C $RepoRoot ls-files --cached --ignored --exclude-standard
    if ($LASTEXITCODE -ne 0) { throw 'Could not inspect the Git index.' }
    if ($trackedPrivate) { throw "Remove ignored files from the Git index: $($trackedPrivate -join ', ')" }
    Write-Output 'PowerShell syntax and Git privacy checks passed.'
}

$addons = @(Get-AddonDirectories -Name $Name -All:$All | ForEach-Object { Get-AddonManifest $_ })
$luaFiles = @($addons | ForEach-Object { $_.Files.Values | Where-Object { $_.EndsWith('.lua') } })
$lint = Get-Command luacheck -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
$format = Get-Command stylua -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if ($RequireLuaTools -and (-not $lint -or -not $format)) {
    throw 'Luacheck and StyLua must be on PATH. See docs/development.md.'
}
if ($lint) {
    & $lint.Source --config (Join-Path $RepoRoot '.luacheckrc') @luaFiles
    if ($LASTEXITCODE -ne 0) { throw "Luacheck failed (exit $LASTEXITCODE)." }
} else { Write-Output 'Skipped Luacheck (unavailable on PATH).' }
if ($format) {
    & $format.Source --config-path (Join-Path $RepoRoot 'stylua.toml') --check @luaFiles
    if ($LASTEXITCODE -ne 0) { throw "StyLua failed (exit $LASTEXITCODE)." }
} else { Write-Output 'Skipped StyLua (unavailable on PATH).' }

foreach ($addon in $addons) { Write-Output "Validated $($addon.Name) $($addon.Version)." }
