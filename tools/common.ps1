Set-StrictMode -Version Latest

$RepoRoot = Split-Path -Parent $PSScriptRoot
$AddonsRoot = Join-Path $RepoRoot 'addons'

function Assert-AddonName([string]$Name) {
    if ($Name -cnotmatch '^[A-Za-z][A-Za-z0-9]{0,63}$' -or $Name -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$') {
        throw "Invalid addon name '$Name'. Use 1-64 ASCII letters and digits, starting with a letter, and avoid Windows device names."
    }
}

function Get-PlainItem([string]$Path, [switch]$Directory) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    if ($item.PSIsContainer -ne $Directory.IsPresent -or $item.LinkType -or
        ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Expected an ordinary $(if ($Directory) { 'directory' } else { 'file' }): $Path"
    }
    return $item
}

function Get-AddonDirectories([string]$Name, [switch]$All) {
    $null = Get-PlainItem $AddonsRoot -Directory
    $directories = @(Get-ChildItem -LiteralPath $AddonsRoot -Directory -Force | Where-Object { $_.Name -notlike '.*' })
    if (-not $All) {
        Assert-AddonName $Name
        $directories = @($directories | Where-Object Name -CEQ $Name)
    }
    if ($directories.Count -eq 0) {
        throw $(if ($All) { 'No addons found.' } else { "No addon directory named '$Name'. Use its exact casing." })
    }
    $names = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($directory in ($directories | Sort-Object Name)) {
        Assert-AddonName $directory.Name
        if (-not $names.Add($directory.Name)) { throw "Conflicting addon name: $($directory.Name)" }
        Get-PlainItem $directory.FullName -Directory
    }
}

function Get-AddonManifest([IO.DirectoryInfo]$Directory) {
    $name = $Directory.Name
    $tocName = "$name.toc"
    $fileList = Get-PlainItem (Join-Path $Directory.FullName 'package-files.txt')
    $files = [ordered]@{}
    foreach ($line in (Get-Content -LiteralPath $fileList.FullName -Encoding utf8)) {
        $relative = $line.Trim()
        if (-not $relative -or $relative.StartsWith('#')) { continue }
        if ($relative -cne $tocName -and $relative -cnotmatch '^(?:[A-Za-z][A-Za-z0-9_-]*\.lua|Media/[A-Za-z0-9][A-Za-z0-9_-]*\.(?:blp|tga|dds|ogg|mp3|wav|ttf))$') {
            throw "Unsupported package path in ${name}: $relative"
        }
        if ($files.Contains($relative)) { throw "Duplicate package path in ${name}: $relative" }
        $path = Join-Path $Directory.FullName $relative
        $parent = Get-PlainItem (Split-Path -Parent $path) -Directory
        $file = Get-PlainItem $path
        if ($file.Name -cne (Split-Path -Leaf $relative) -or
            ($relative.StartsWith('Media/') -and $parent.Name -cne 'Media')) {
            throw "Package path casing does not match the checkout in ${name}: $relative"
        }
        $files.Add($relative, $file.FullName)
    }
    if (-not $files.Contains($tocName)) { throw "Add $tocName to $($fileList.FullName)." }

    $metadata = @{}
    $loadOrder = [Collections.Generic.List[string]]::new()
    foreach ($line in (Get-Content -LiteralPath $files[$tocName] -Encoding utf8)) {
        $entry = $line.Trim()
        if ($entry -match '^##\s*([A-Za-z][A-Za-z0-9-]*):\s*(\S.*)$') {
            if ($metadata.ContainsKey($Matches[1])) { throw "Duplicate TOC field in ${name}: $($Matches[1])" }
            $metadata.Add($Matches[1], $Matches[2])
        } elseif ($entry -and -not $entry.StartsWith('#')) {
            if ($entry -cnotmatch '\.lua$' -or $files.Keys -cnotcontains $entry -or $loadOrder -contains $entry) {
                throw "TOC file entry must be a unique Lua path from package-files.txt in ${name}: $entry"
            }
            $loadOrder.Add($entry)
        }
    }
    foreach ($field in @('Interface', 'Title', 'Notes', 'Author', 'Version')) {
        if (-not $metadata.ContainsKey($field)) { throw "$tocName is missing $field metadata." }
    }
    if ($metadata.Interface -notmatch '^[1-9][0-9]{4,5}$') { throw "$tocName needs one numeric interface version." }
    if ($metadata.Version -cnotmatch '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(?:-(?:0|[1-9][0-9]*|[0-9]*[A-Za-z-][0-9A-Za-z-]*)(?:\.(?:0|[1-9][0-9]*|[0-9]*[A-Za-z-][0-9A-Za-z-]*))*)?(?:\+[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?$') {
        throw "$tocName Version must be a semantic version."
    }
    if ($loadOrder.Count -eq 0) { throw "$tocName needs at least one Lua entry point." }

    $files.Add('LICENSE', (Get-PlainItem (Join-Path $RepoRoot 'LICENSE')).FullName)
    return [pscustomobject]@{ Name = $name; Version = $metadata.Version; Interface = $metadata.Interface; Files = $files }
}
