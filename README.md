# WoW Forever Addons

Independent, MIT-licensed addons for World of Warcraft: Forever. Each addon solves one problem and has its own version and distribution package.

| Addon | Purpose | Status |
| --- | --- | --- |
| [MiniAddonNest Forever](addons/MiniAddonNest/README.md) | Group third-party minimap buttons behind one button. | `1.1.1` |
| [Instance Quest Filter](addons/InstanceQuestFilter/README.md) | Temporarily track accepted quests for the current dungeon. | `1.1.0` |

From the repository root in PowerShell 7:

```powershell
./tools/validate.ps1 -All
./tools/package.ps1 MiniAddonNest
```

The second command writes `dist/MiniAddonNest-<version>.zip` using the version in the TOC.

- [Development on Windows](docs/development.md)
- [Repository structure](docs/architecture.md)
- [Forever client compatibility](docs/compatibility.md)
- [CurseForge project setup and releases](docs/publishing.md)
- [Contributing](CONTRIBUTING.md)
