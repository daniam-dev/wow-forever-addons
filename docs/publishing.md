# Publishing on CurseForge

Plan one CurseForge project per addon. For MiniAddonNest Forever the proposed slug is `miniaddonnest-forever` and the category is Map & Minimap. The project and game version IDs are pending. CurseForge already lists files for **WoW Forever 1.60.1**. [Existing Forever listing](https://www.curseforge.com/wow/addons/forever-windows)

## Versions and packaging

Use a SemVer tag for the specific addon, such as `miniaddonnest/v0.1.0` or `futureaddon/v0.1.0`. Match the tag's version to that addon's TOC and changelog. A future workflow should map the tag prefix to a known addon and package only that directory.

Build the candidate artifact with `./tools/package.ps1 MiniAddonNest`. Inspect the ZIP and test it in the client before publishing. This uses an explicit list of payload files and adds `LICENSE`.

For an optional BigWigs build, `.pkgmeta` supplies `package-as`, `manual-changelog` and `ignore`. BigWigs Packager v2.7.0 maps `16001` to Forever. A local `-d -z` run against an isolated Git checkout selected `1.60.1`, read the namespaced tag and manual changelog, and staged the TOC, Lua files and MIT license. `-d` disables uploads and `-z` skips ZIP creation. [BigWigs Packager options and metadata](https://github.com/BigWigsMods/packager/tree/v2.7.0), [Forever flavor handling](https://github.com/BigWigsMods/packager/blob/v2.7.0/release.sh)

The `-t` option requires the version-control checkout root. Pointing it at `addons/MiniAddonNest` failed because the directory has no `.git`. A run from the monorepo root with `-m` pointing at the addon `.pkgmeta` also failed to find the TOC. To use BigWigs, stage the selected addon's approved files, `.pkgmeta`, changelog and license in a dedicated checkout. Verify the selected tag and payload before adopting this route in CI. The PowerShell ZIP and Upload API require no staging checkout.

## Publish the validated ZIP

The CurseForge Upload API can publish the PowerShell ZIP directly. Once a project exists, record its numeric project ID as a repository or environment variable. Query `GET /api/game/versions` on the CurseForge WoW site using an author token and confirm the entry for the supported Forever version. The CurseForge ID is assigned by CurseForge. The TOC interface number comes from the client.

Use `POST /api/projects/{projectId}/upload-file` with the validated ZIP in `file` and a JSON `metadata` field containing the changelog, verified `gameVersions` IDs and an explicit `releaseType`. Use `alpha` for experimental builds, `beta` for wider testing, and `release` for a client-tested release. Record the returned file ID and check the listing. [CurseForge Upload API](https://support.curseforge.com/support/solutions/articles/9000197321)

Keep the upload token in a GitHub Actions environment secret such as `CF_API_TOKEN`. Pass it to the publishing step through the environment and the `X-Api-Token` header, without logging the token. Keep the publish job separate from pull request CI. [GitHub Actions secrets](https://docs.github.com/en/actions/security-for-github-actions/security-guides/using-secrets-in-github-actions)

Phase 0 CI validates and builds local ZIPs. Add a publishing workflow once the addon works in the client and the project and target version IDs are available.
