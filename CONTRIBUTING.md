# Contributing

Read the [development guide](docs/development.md) and the affected addon's `AGENTS.md` before changing it. Keep the change within the addon's purpose and document Forever-specific behavior with the client build and a reproduction procedure.

Run `./tools/validate.ps1 -All -RequireLuaTools` and package the addon you changed. Review `git diff --cached` before committing. For runtime changes, include the client checks you ran and any cases still pending. Add tests for behavior that can be exercised outside the game.

Use [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/), for example `fix(miniaddonnest): preserve custom button tooltips`. Update the affected addon's changelog for player-visible changes. See [publishing](docs/publishing.md) for version tags.

Keep credentials, local settings, private memory and conversations out of patches and issue attachments.
