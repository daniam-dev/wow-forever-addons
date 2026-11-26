# Lua tests

The MiniAddonNest specs cover LibDBIcon and custom discovery, deduplication, deferred updates, safety checks and pagination. The collector specs use test doubles for the frame calls. Use the client for rendered behavior and taint checks.

On Windows, use Lua 5.1 and a compatible [LuaRocks installation](https://github.com/luarocks/luarocks/blob/main/docs/installation_instructions_for_windows.md). Install [Busted](https://lunarmodules.github.io/busted/) into an ignored repo-local tree. Add the tree to the current PowerShell session with [LuaRocks path](https://github.com/luarocks/luarocks/blob/main/docs/luarocks_path.md).

```powershell
luarocks --lua-version=5.1 --tree=build/rocks install busted
$env:PATH = "$(luarocks --lua-version=5.1 --tree=build/rocks path --lr-bin);$env:PATH"
$env:LUA_PATH = "$(luarocks --lua-version=5.1 --tree=build/rocks path --lr-path);;"
$env:LUA_CPATH = "$(luarocks --lua-version=5.1 --tree=build/rocks path --lr-cpath);;"
```

Run `busted tests/MiniAddonNest` from the repository root with the Lua 5.1 interpreter configured for LuaRocks. Record dependency versions when adding tests to CI. See the [manual client checks](../docs/compatibility.md#test-multiple-buttons).
