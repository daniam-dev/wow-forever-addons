# Repository structure

Each directory in `addons/` contains one installable addon with a matching TOC, a version, a changelog and `package-files.txt`. In the game, these addons have separate load paths and may be installed independently. Keep Lua inside its own addon until real duplication justifies sharing code.

The TOC lists the files loaded by the client in order. `package-files.txt` lists the files copied into the ZIP and the development install. The tools add the root `LICENSE` to each package. This gives a standalone archive with one top-level directory named after the addon.

`tools/` holds shared PowerShell scripts. `templates/addon/` is the input to `new-addon.ps1`. `tests/` describes where to add tests and mocks when there is behavior to cover.

Project Cortex has one optional local installation at the checkout root. All `.codex/` content is private. Public technical findings live in `docs/` with the build, evidence and verification steps where available.
