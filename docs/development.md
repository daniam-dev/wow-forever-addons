# Development on Windows

Use Git and PowerShell 7. Run the examples from the repository root.

| Command | Result |
| --- | --- |
| `./tools/new-addon.ps1 ExampleAddon` | Creates a directory from `templates/addon/`. Names use ASCII letters and digits, start with a letter, and must be unique regardless of casing. |
| `./tools/validate.ps1 MiniAddonNest` | Checks the TOC, package paths and available Lua analysis tools for this addon. |
| `./tools/validate.ps1 -All -RequireLuaTools` | Checks all addons, PowerShell syntax, the Git ignore rule and index, and requires Luacheck and StyLua. |
| `./tools/package.ps1 MiniAddonNest` | Creates a ZIP in `dist/`. Use `-All` to build one ZIP per addon. |
| `./tools/deploy.ps1 MiniAddonNest` | Copies the files in the package to the configured local client. Use `-All` for every addon. |

The scripts stop on errors. Run them through `pwsh -NoProfile -File` when you need a process exit code. Without `-RequireLuaTools`, validation reports which optional checks it skipped.

## Lua analysis

| Tool | Windows setup |
| --- | --- |
| Lua Language Server | Use the [LuaLS editor extension or binary](https://luals.github.io/wiki/usage/). Open the repository root to load `.luarc.json`. For CLI diagnostics, use `lua-language-server --check addons --configpath (Resolve-Path .luarc.json).Path`. |
| Luacheck | Download the [Windows executable for v1.2.0](https://github.com/lunarmodules/luacheck/releases/tag/v1.2.0). Place `luacheck.exe` in `build/dev-tools/`. |
| StyLua | Download the [Windows x64 ZIP for v2.6.0](https://github.com/JohnnyMorganz/StyLua/releases/tag/v2.6.0). Extract `stylua.exe` to `build/dev-tools/`. |
| Busted | Use a local Lua 5.1 and LuaRocks installation when there are unit tests. See [tests](../tests/README.md). |

Add the executables to the current PowerShell session and run the same lint and formatting checks as CI.

```powershell
$env:PATH = "$(Join-Path $PWD 'build/dev-tools');$env:PATH"
./tools/validate.ps1 -All -RequireLuaTools
stylua --config-path stylua.toml addons
```

Pin tooling updates in the workflow and this guide. Run validation again after an update. Add LuaLS definitions or Luacheck globals only for specific APIs with Forever evidence. Keep all development tools outside the addon ZIP.

## Package files

Add addon-root `.lua` files and the matching `.toc` to `package-files.txt`. List each asset separately under `Media/` and preserve its casing. The current scripts support flat Lua files and common media formats in that directory. Keep TOC Lua paths in load order. The tools copy the MIT license automatically.

Inspect ZIP entries before distribution.

```powershell
$zip = [IO.Compression.ZipFile]::OpenRead((Resolve-Path 'dist/MiniAddonNest-0.2.0-alpha.2.zip').Path)
try { $zip.Entries.FullName } finally { $zip.Dispose() }
```

## Deploy for client testing

Find the Forever installation from Battle.net and set `WOW_FOREVER_ADDONS_PATH` for the current PowerShell session. Substitute your own path. The directory must already exist.

```powershell
$env:WOW_FOREVER_ADDONS_PATH = 'D:\Games\World of Warcraft\_forever_\Interface\AddOns'
./tools/deploy.ps1 MiniAddonNest
```

The script replaces only a same-named install bearing its own marker. Keep edits in the source checkout because redeployment replaces the managed copy. Move an existing manual install out of `AddOns` before deploying under the same name. Restart the client after TOC or file-list changes and use `/reload` for Lua-only changes. See [client validation](compatibility.md#verify-in-the-client).
