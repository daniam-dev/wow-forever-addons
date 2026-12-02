# Publish addons on CurseForge

Create one CurseForge project per addon. A stable Git tag triggers the ZIP build and submission for MiniAddonNest Forever (`miniaddonnest/vX.Y.Z`, project `1832858`) and Instance Quest Filter (`instancequestfilter/vX.Y.Z`, project `1838119`).

## Onboard a new addon

1. With approval, create the project manually in CurseForge Authors and record its numeric project ID. The upload endpoint uses that ID to submit files to the project. Section 2 shows the MiniAddonNest setup. [CurseForge submission guide](https://support.curseforge.com/support/solutions/articles/9000199552-project-submission-guide-and-tips) · [CurseForge Upload API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api)
2. Register the addon's directory, tag prefix and project ID in the workflow. Include its test suite if it has one. Reuse the `curseforge` environment, its Tag rule `*/v*` and its `CF_API_TOKEN` if the token holder can upload files to the new project.
3. Follow section 5 for the first stable ZIP. Check the returned file ID in the new project's **Files** tab and verify the channel and game version. CurseForge reviews the submission before it goes live. The first API submission to a new project remains unverified.

## 1. Prepare the release ZIP

1. Choose the candidate version. Match the TOC and changelog to the per-addon Git tag, such as `miniaddonnest/v0.2.0-alpha.5` or `miniaddonnest/v1.0.0`. Record the source commit for the candidate.
2. From the repository root, use PowerShell 7 to validate and build the package.

   ```powershell
   ./tools/validate.ps1 -All -RequireLuaTools
   $zip = ./tools/package.ps1 MiniAddonNest
   $archive = [IO.Compression.ZipFile]::OpenRead($zip)
   try { $archive.Entries.FullName } finally { $archive.Dispose() }
   Get-FileHash -LiteralPath $zip
   ```

3. Compare the contents with [package-files.txt](../addons/MiniAddonNest/package-files.txt) and the root license. The ZIP under `dist/` should contain one `MiniAddonNest/` folder with the TOC, three Lua files, the medallion texture and `LICENSE`.
4. Extract that ZIP into the Forever client's `Interface/AddOns` directory and restart the client. Follow the [compatibility checks](compatibility.md), including collecting several buttons, entering and leaving combat, dragging the unlocked medallion and reloading to check its saved position and lock state. Record the build and results. Keep the ZIP and its SHA-256 for the upload.

## 2. Create the project

1. In [CurseForge for Authors](https://authors.curseforge.com/#/projects/create/choose-game), select **World of Warcraft**.
2. In **General**, use **MiniAddonNest Forever** for **Project name**, **Addons** for **Class**, **Map & Minimap** for **Main category** and **Miscellaneous** as the additional category. Attach an original PNG logo. We used a 400 × 400 image of the four-diamond medallion. Enter the one-line English summary “Groups third-party minimap buttons into one flyout in World of Warcraft: Forever.” [CurseForge submission guide](https://support.curseforge.com/support/solutions/articles/9000199552-project-submission-guide-and-tips)
3. In **Description**, explain which buttons are collected, how to open, move and lock the medallion, when the panel is unavailable and whether the addon has dependencies. Use the [addon README](../addons/MiniAddonNest/README.md) to check the details.
4. In **License**, select **MIT License**, matching the [repository license](../LICENSE). For **Project distribution** we chose **Don't allow distribution to 3rd party**. This controls access to project information and files through the CurseForge third-party API. [CurseForge distribution setting](https://support.curseforge.com/support/solutions/articles/9000207877-project-distribution-toggle)
5. With authorization to register the project, click **Create**. Record the assigned slug and numeric project ID from the author dashboard. MiniAddonNest Forever uses `miniaddonnest-forever` and project ID `1832858`. Reuse that project for future MiniAddonNest uploads. [MiniAddonNest Files dashboard](https://authors.curseforge.com/#/projects/1832858/files)

## 3. Submit and check the first file

Use these dashboard steps for a manual submission, including Alpha and Beta builds.

1. Open **Files → Add File**, then attach the verified ZIP using **Choose File**. Enter a **Display name** with the addon name and version. Paste the matching changelog in English. Leave **Related Projects (Dependencies)** empty for MiniAddonNest.
2. After attaching the ZIP, choose **Game Version → WoW Forever → 1.60.1**. The tested client build was `1.60.1.71139` and reported TOC interface `16001`. Use the client build when recording test results and the dashboard version when uploading. [Client capture](compatibility.md#evidence-from-client-captures)
3. Set **Release Type** to **Alpha** for experimental builds, **Beta** for wider testing or **Release** for a stable build. The form defaults to Release. Under **Release Options**, choose whether to publish automatically after moderation or to publish manually once approved. The first alpha used automatic publication after approval. [CurseForge file options](https://support.curseforge.com/support/solutions/articles/9000197242-file-project-types-and-additional-fields)
4. With authorization to submit the file, click **Add File** to send it to moderation. Check that the file appears in **Files** and record its ID and status. If the form reports an error or the response is missing, check the list before retrying. If the file is absent and another attempt fails, capture the HTTP status and error message in the browser's Network panel. Omit request headers and credentials from any report.
5. After approval and publication, verify the public file's version, channel and changelog. Download the ZIP and compare its SHA-256 with the build artifact. For a stable release, confirm that installing from CurseForge puts `MiniAddonNest/MiniAddonNest.toc` in the Forever add-on directory and that the addon loads.

## 4. Verify the Upload API

Generate an author token in the [CurseForge API Tokens dashboard](https://authors.curseforge.com/#/settings/api-tokens). For a local read-only check, enter the token at the PowerShell prompt. BigWigs Packager v2.7.0 uses the WoW endpoint below and identifies Forever with `gameVersionTypeID` `88568`. Use the returned row's `id` in the upload metadata. [CurseForge Upload API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api) · [BigWigs version lookup](https://github.com/BigWigsMods/packager/blob/v2.7.0/release.sh)

```powershell
$token = Read-Host 'CurseForge author token' -AsSecureString
try {
    $headers = @{ 'X-Api-Token' = [Net.NetworkCredential]::new('', $token).Password }
    $versions = Invoke-RestMethod -Uri 'https://wow.curseforge.com/api/game/wow/versions' `
        -Headers $headers -MaximumRedirection 0 -TimeoutSec 30
    $forever = @($versions | Where-Object {
        $_.name -eq '1.60.1' -and $_.gameVersionTypeID -eq 88568
    })
    if ($forever.Count -ne 1 -or [int]$forever[0].id -le 0) {
        throw 'Expected one CurseForge version ID for WoW Forever 1.60.1.'
    }
    $forever | Select-Object id, name, gameVersionTypeID
} finally {
    Remove-Variable headers, token -ErrorAction SilentlyContinue
}
```

<a id="5-pilot-github-actions-delivery"></a>

## 5. Publish stable versions with GitHub Actions

Create the `curseforge` environment in **Settings → Environments**. Under **Deployment branches and tags**, select **Selected branches and tags** and add one rule of type **Tag** for `*/v*`. This rule matches tags such as `miniaddonnest/v1.2.0` and can be shared by future addons. The workflow still selects which addon tags trigger a submission. Add `CF_API_TOKEN` as an environment secret using an author token from section 4. The job resolves the numeric game version ID from the TOC and the CurseForge response. [Manage environments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments)

1. Test the candidate in the Forever client and record the tested build. Match the TOC version and first changelog entry. Remove the scaffold's `(unreleased)` suffix when preparing the first release. Merge the candidate to `main`.
2. When authorized to release, push a new stable tag `<addon>/vX.Y.Z` for that commit, such as `miniaddonnest/v1.2.0`. The [CI workflow](../.github/workflows/ci.yml) runs Busted under Lua 5.1 and checks lint, formatting, the TOC and packaging. A manual CI run on a branch can check those controls before tagging.
3. Once both jobs pass, the publish job downloads the ZIP from the same run, checks its SHA-256 and submits it with the version's changelog as **Release**. A failed check skips the upload. CurseForge publishes the file after approval. The Actions summary includes the tag, commit, checksum, supported game version and CurseForge file link. [CurseForge Upload API](https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api)
4. Confirm the first automated submission in the CurseForge dashboard. If the upload times out or the run fails after contacting CurseForge, look for the version in the dashboard before rerunning the failed job. The upload API creates a file on each successful submission. Use sections 1–3 for manual uploads, including Alpha and Beta builds.

## 6. Checks for 1.0.0

The local tester confirmed that the alpha.5 panel displayed correctly with 11 addons and that clicks on the medallion worked where it overlapped the minimap, including after reloading. [Panel check](compatibility.md#test-multiple-buttons) · [Overlap check](compatibility.md#test-overlap-with-the-minimap)

- Test the grid with 20 supported icons, paging when they no longer fit, and discovery of an addon or shortcut that loads late. Verify that clicks, tooltips and owner visibility settings still work. Repeat a combat transition with the panel open and check for Lua errors, blocked actions and taint. [Multiple buttons](compatibility.md#test-multiple-buttons) · [Grid and paging](compatibility.md#test-the-medallion-and-adaptive-grid)
- Install the candidate ZIP by itself to check startup without dependencies. Run strict validation and the Lua 5.1 tests on the candidate commit, verify the six ZIP entries and retain the tested SHA-256. [Development checks](development.md) · [Test commands](../tests/README.md)
- Set the TOC and changelog to `1.0.0` and tag the tested commit `miniaddonnest/v1.0.0`. After approval to publish, use that ZIP for GitHub Releases and CurseForge **Release**. Verify the downloads, installation and startup. Sections 1–3 describe the manual route used for this release.

## Verification so far

On November 26, 2026, strict validation and all 16 Lua 5.1 Busted tests passed. The `0.2.0-alpha.5` ZIP matched the six expected paths. The first manual upload returned a generic error and no file appeared. A later attempt registered file `9827783` as **Alpha**, for **1.60.1**. The dashboard showed **Under Review**. The ZIP served by the CurseForge CDN matched the local SHA-256 `E92FCC8550BE54465B9BCFCCDCC2940968049989D6DBC1A48289A1A91D590CA3`. [Author dashboard file](https://authors.curseforge.com/#/projects/1832858/files/9827783)

The WoW version endpoint returned HTTP 401 without an author token. A local test of the upload example verified the multipart request and returned file ID handling. The authenticated lookup and the first hosted upload through the API remain to be verified.

The `1.0.0` package is tagged locally at `miniaddonnest/v1.0.0`. Strict validation and all 16 Busted tests passed. Its six entries match the manifest. Only the TOC version differs from the alpha.5 payload that was tested in Forever. On November 26, 2026, CurseForge accepted the stable ZIP as file `9827976`, channel **Release**, game version **1.60.1**, with automatic publication after approval. The dashboard showed **Processing** after upload, and the CDN ZIP matched the local SHA-256 `B2901F8527A978FE31DA2E5460FC1F37BF2BB7DFDB92592FC8FF1149F07A4B4C`. [Author dashboard file](https://authors.curseforge.com/#/projects/1832858/files/9827976)

BigWigs Packager v2.7.0 also recognized the Forever TOC in a staged single-addon checkout. Running it from the addon directory failed because it requires the Git root. Running it from the monorepo root with the addon's `.pkgmeta` failed to locate the TOC. The existing PowerShell packager already handles the repository layout and includes the file manifest and license. [BigWigs Packager v2.7.0](https://github.com/BigWigsMods/packager/tree/v2.7.0)

On November 26, 2026, CurseForge accepted MiniAddonNest 1.1.0-alpha.1 as file 9830885, channel **Alpha**, for WoW Forever **1.60.1**. The dashboard showed **Under Review** with automatic publication selected. The CDN ZIP matched the local SHA-256 `A512E1E647F95C56441FB68AF4EF69C0C36465354A6B4A524E4D943D5C53E2B8`. [Author dashboard file](https://authors.curseforge.com/#/projects/1832858/files/9830885)

On November 26, 2026, CurseForge accepted MiniAddonNest 1.1.0 as file 9830923, channel **Release**, for WoW Forever **1.60.1**. The dashboard showed **Under Review**, with automatic publication selected. The package is tagged locally at `miniaddonnest/v1.1.0`. Strict validation, 16 Busted specs and the interaction mocks passed. The CDN ZIP matched the local SHA-256 `47C3EC69A9DAF439741314C9A09E813B7A406C0B94D4D65B1C4F314797694BD9`. [Author dashboard file](https://authors.curseforge.com/#/projects/1832858/files/9830923)

On November 26, 2026, CurseForge accepted MiniAddonNest 1.1.1 as file 9831834, channel **Release**, for WoW Forever **1.60.1**. The dashboard showed **Processing** with automatic publication selected. The package is tagged locally at `miniaddonnest/v1.1.1`. The CDN ZIP matched the local SHA-256 `CC3750C97921EEBE80DF706109767808242640381319ABE869D02AFFB43E7BD8`. [Author dashboard file](https://authors.curseforge.com/#/projects/1832858/files/9831834)
