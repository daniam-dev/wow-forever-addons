# WoW Forever Addons

Independent, MIT-licensed addons for World of Warcraft: Forever. Each addon solves one problem and has its own version and distribution package.

| Addon | Purpose | Status |
| --- | --- | --- |
| [MiniAddonNest Forever](addons/MiniAddonNest/README.md) | Group third-party minimap buttons behind one button. | `0.2.0-alpha.2` pre-release |

From the repository root in PowerShell 7:

```powershell
./tools/validate.ps1 -All
./tools/package.ps1 MiniAddonNest
```

The second command writes `dist/MiniAddonNest-0.2.0-alpha.2.zip`. The addon is unpublished.

- [Development on Windows](docs/development.md)
- [Repository structure](docs/architecture.md)
- [Forever client compatibility](docs/compatibility.md)
- [CurseForge publishing plan](docs/publishing.md)
- [Contributing](CONTRIBUTING.md)
