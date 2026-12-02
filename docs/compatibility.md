# World of Warcraft: Forever compatibility

## Evidence from client captures

A local Forever client check on November 26, 2026 returned `1.60.1.71139` (build date `Nov 24 2026`) and interface `16001` from `/dump GetBuildInfo()`. `/dump _VERSION` returned `Lua 5.1`.

| Topic | Finding |
| --- | --- |
| Interface | The `1.60.1.69893` beta capture and an independent `1.60.1.69913` report both record `16001` as the fourth result of `GetBuildInfo()`. A Forever addon author reports the same value from the live 1.60.1 client. This is the value in the initial TOC. [Beta capture](https://github.com/Thunderz96/forever-addon-kit), [second capture](https://github.com/realworldbuilder/wowwrapped/blob/main/docs/addon-api.md), [live report](https://github.com/tobarisu1/wow_forever_addons#interface-version) |
| Lua | The live addon repository reports a Lua 5.1 baseline. Use Lua 5.1 syntax and the matching tool settings. WoW controls the available globals, standard-library functions and extensions. Confirm any function the addon needs on the target build. [Live addon report](https://github.com/tobarisu1/wow_forever_addons#readme), [Lua 5.1 manual](https://www.lua.org/manual/5.1/) |
| API | The Blizzard UI export for `1.60.1.71139` includes modern namespaces such as `C_Traits`, `C_Item` and `C_Spell`. The beta evidence also records missing Retail specialization APIs, secret values, restricted combat actions and event differences. Classic Era and Retail code both need a Forever-specific review. A numeric `GetBuildInfo()` threshold such as `>= 100000` will misclassify Forever. [Beta findings](https://github.com/Thunderz96/forever-addon-kit), [November 25 client export](https://github.com/reckhou/WoWBlzCode) |
| TOC | A matching directory and plain `<Addon>.toc` with `## Interface: 16001` is used in the Atraeau example. `_Camelot.toc` is available for flavor-specific projects. Use a single plain TOC for this Forever-only scaffold. [Example TOC](https://github.com/Atraeau/WoW-Addons/blob/main/src/HelloForever/HelloForever.toc), [captured suffix behavior](https://github.com/realworldbuilder/wowwrapped/blob/main/docs/addon-api.md) |
| Development references | Atraeau's `WowApiExport` reads the client's own API documentation. Use an export or the Forever UI source for signatures and verify runtime behavior in the client. The WoW Forever developer guide has reproduction examples. [API exporter](https://github.com/Atraeau/WoW-Addons/tree/main/src/WowApiExport), [Forever developer guide](https://wowforeverguides.com/es/addons/developers) |

The [Warcraft Wiki API index](https://warcraft.wiki.gg/wiki/API) returned HTTP 403 during research. Its [TOC format reference](https://warcraft.wiki.gg/wiki/.toc) discusses client flavors and load directives. Check the Forever sources when using a cross-version reference.

## Dungeon quest tracking feasibility

The exported API for Forever `1.60.1.71139` lists `C_QuestLog.GetNumQuestLogEntries`, `GetInfo`, `GetQuestIDForQuestWatchIndex`, `AddQuestWatch`, and `RemoveQuestWatch`. [Quest log API export](https://raw.githubusercontent.com/reckhou/WoWBlzCode/1b05ef13b99e97474cab1954e97a94ea20376d6d/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_APIDocumentationGenerated/QuestLogDocumentation.lua)

In the published QuestTrackerPlus 0.5 ZIP, `QuestTrackerPlus/Core.lua` uses `PLAYER_ENTERING_WORLD` and `IsInInstance()` to schedule dungeon tracking. `TrackDungeonQuests` identifies the dungeon using the instance ID or name from `GetInstanceInfo()` and uses quest data bundled with the addon. `QueueAuto` switches to optional zone tracking upon leaving the instance and does not restore the previous selection. This is an external source inspection. [QuestTrackerPlus 0.5](https://www.curseforge.com/wow/addons/questtrackerplus/files/9578782)

Instance Quest Filter calls `C_QuestLog.IsOnQuest` for IDs mapped to the current dungeon and refreshes the watches on `QUEST_ACCEPTED`. The list includes both factions and respects `Constants.QuestWatchConsts.MAX_QUEST_WATCHES`. Removing a watch can clear the current super-tracked quest, so the addon attempts to restore it when restoring the selection. [Native quest tracker](https://raw.githubusercontent.com/reckhou/WoWBlzCode/1b05ef13b99e97474cab1954e97a94ea20376d6d/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_ObjectiveTracker/Blizzard_QuestObjectiveTracker.lua) · [Native super-tracking](https://raw.githubusercontent.com/reckhou/WoWBlzCode/1b05ef13b99e97474cab1954e97a94ea20376d6d/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_FrameXMLUtil/Mainline/Blizzard_QuestSuperTracking.lua)

On November 28, 2026, the local tester confirmed that leaving the dungeon restored the quests previously tracked. The client build and dungeon were unspecified. The current Lua 5.1 tests cover entry and exit, accepting quests inside, manual tracking and untracking, reloads, combat and rejected watch changes. The current changes still need these live checks. Record the build reported by `/dump GetBuildInfo()`.

1. Track two outdoor quests and accept quests for two different dungeons. For example, accept An Ancient Grudge (96395) for the Hall of Thanes and Red Silk Bandanas (214) for the Deadmines. Leave the quest log category collapsed to check that matching does not depend on the journal's display.
2. Enter the Hall of Thanes and check that the quest section shows the accepted Hall of Thanes quests. Use `/dump GetInstanceInfo()` to check the eighth result against map ID 3065. Leave and check that the original watched quests and the original focused quest return if they are still in the journal.
3. Enter a supported dungeon with no matching quests and check that the quest section is empty. Track an outdoor quest from the quest log and confirm it stays visible after `/reload`. Untrack it from the objective tracker and check that the prior selection returns when you leave.
4. In Ruins of Lordaeron, accept a quest started by an item inside the dungeon, such as Remember That I Love You (`92415`), Crest of Lordaeron (`95189` on Alliance), or Unending Torment (`97288`). Check that the quest appears immediately with Blizzard's automatic tracking turned off. Exit and reenter with the quest still in the journal and check that it appears again. [Blizzard game data mirror](https://legacyofwarcraft.com/db/forever/quests/ruins-of-lordaeron.html)
5. Start combat inside the dungeon and then leave, or simulate another transition with combat lockdown active. Check that pending changes apply when combat ends. Watch for Lua errors and blocked actions.
6. Enter Alcaz Prison with The Secret Prison (`95262`, Alliance) or The Honor of the Kor'kron (`95454`, Horde) in the journal and confirm the corresponding quest is shown. During the right weekly rotation, check that In Demand - Titan Relics (`96088`) appears in Sunken Temple, Blackmaw Hold and the Shaper's Terrace. [Weekly quest objectives](https://www.wowhead.com/forever/quest=96088/in-demand-titan-relics)

## Verify in the client

1. Open the live Forever client with the addon disabled. Record `/dump GetBuildInfo()` and `/dump _VERSION`. Compare the fourth build-info value to `## Interface`.
2. When testing is authorized, deploy the addon, restart the client, and confirm the AddOns list shows it as current. Turn on Lua errors with `/console scriptErrors 1` and check startup and `/reload`.
3. Before implementing collection, probe the exact APIs and events on that build, including `type(CreateFrame)`, `type(InCombatLockdown)` and the availability of `Minimap`. Check event registration and frame behavior at runtime, including protected frames and taint during combat. Test with and without a third-party addon that uses LibDBIcon.
4. Record the build, steps and observed behavior. Keep beta-only issues alongside their build ranges. Update the documentation when a newer build changes a result.

## Test the Phase 1 prototype

On November 26, 2026, a local test of MiniAddonNest 0.2.0-alpha.1 on Forever 1.60.1.71139 confirmed that the Dungeon Quest Atlas icon appeared and the clicks tried worked. The tester also confirmed that the tooltip appeared and that the prototype behaved correctly during combat.

The Dungeon Quest Atlas 3.14 source registers `DungeonQuestAtlas` with LibDBIcon during `PLAYER_LOGIN`. MiniAddonNest waits for `PLAYER_ENTERING_WORLD`. It moves the original visible `Button` into its own frame and retains the click and tooltip scripts. The Forever UI export documents the frame methods used for parenting, anchoring and combat protection. [Client UI export](https://github.com/reckhou/WoWBlzCode), [LibDBIcon](https://www.curseforge.com/wow/addons/libdbicon-1-0)

1. Enable MiniAddonNest Forever and Dungeon Quest Atlas. Leave the Dungeon Quest Atlas minimap icon enabled. On the first install, restart the game if MiniAddonNest is missing from the AddOns list.
2. Out of combat, look for **N** by the lower-left edge of the minimap. The original Dungeon Quest Atlas button should be inside the closed flyout. Click **N** twice to check that the flyout opens and closes without leaving a duplicate icon.
3. Open the flyout and hover over Dungeon Quest Atlas. Check its original tooltip. Left-click to open its window, right-click to open its settings, and Shift-right-click to open its run tracker.
4. Start combat with the flyout open. Confirm that it closes and stays closed when you click **N**. Leave combat, then open it and check the button again. Watch for Lua errors and blocked actions.
5. Hide the Dungeon Quest Atlas icon in its settings and reopen the flyout. It should report that the icon is unavailable. Re-enable the icon and reopen the flyout to check that the slot is restored. Disable MiniAddonNest and reload to restore the original minimap position and drag behavior.

## Test multiple buttons

On November 26, 2026, the local tester reported that the panel displayed correctly with 11 addons in the alpha.5 test and considered the build stable.

On November 26, 2026, the local tester confirmed that MiniAddonNest 0.2.0-alpha.2 worked after reloading the Forever client. The collector also checks for new buttons when WoW loads another addon, when LibDBIcon announces a registration and when the flyout opens.

The collector uses `GetButtonList` and `GetMinimapButton` for LibDBIcon shortcuts and listens for the library's registration callback. For a custom shortcut it checks the global name `<AddonName>MinimapButton` against the loaded addon list, then checks the frame type, protection, visibility and parent. WorldDetailForever uses this name and parent convention. HandyNotes minimap pins use a different naming scheme and should stay on the map. [Forever addon API](https://github.com/reckhou/WoWBlzCode/blob/main/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_APIDocumentationGenerated/AddOnsDocumentation.lua), [LibDBIcon](https://www.curseforge.com/wow/addons/libdbicon-1-0)

1. Enable a combination of Dungeon Quest Atlas, Attune, What's Training?, Leatrix Maps and WorldDetailForever. Enable each addon's minimap shortcut in its own settings, then reload out of combat.
2. Open **N**. Check that each visible shortcut appears once in the panel and retains its native tooltip and clicks. Check that Blizzard controls and HandyNotes pins stay on the minimap.
3. With the panel open, hide and show a shortcut from its own addon settings. Check that the other icons close the gap and that the restored icon returns to its slot. Repeat a combat transition with the panel open.
4. With more than 15 supported shortcuts, use both arrows to move between pages. Check that changing pages does not hide any shortcut in its owner's settings.

## Test the medallion and adaptive grid

MiniAddonNest 0.2.0-alpha.3 uses the round four-diamond medallion. The Forever 1.60.1.71139 UI export documents the region bounds and scale methods, texture methods and resize events used by the flyout. Blizzard's NineSlice code shows the texture-coordinate order used for the rounded corners. [Forever export](https://github.com/reckhou/WoWBlzCode/tree/1b05ef13b99e97474cab1954e97a94ea20376d6d), [NineSlice.lua](https://github.com/reckhou/WoWBlzCode/blob/1b05ef13b99e97474cab1954e97a94ea20376d6d/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_SharedXML/NineSlice.lua)

1. Start or reload Forever and open the medallion out of combat. Check that all four diamonds, four panel corners and the pointer are visible. Click a collected button and hover over another to check the original action and tooltip.
2. With 20 supported buttons, confirm a five-column by four-row grid when there is room. Reduce the available width enough for only four columns while preserving room for five rows. Confirm that all 20 are still visible.
3. Reduce the available height further or add more than 20 buttons. Step through both page arrows and check that the panel dimensions and arrow positions stay fixed. Confirm that changing the window size or UI scale updates the open panel.
4. Start combat with the panel open. Check that it closes and stays closed during combat, then reopen it and watch for Lua errors or blocked actions.

## Check the blue medallion

The new medallion uses the same texture methods as the four-diamond version. Its color and size are based on a screenshot of the minimap's sun button. The appearance in Forever 1.60.1.71139 is pending verification.

1. Restart Forever with the test build. Compare the medallion and sun button at the same UI scale. Check that the four diamonds are legible and the rim appears round.
2. Hover over the medallion and open the flyout. Check that the tooltip appears and that the panel opens beside the larger button. Check both the default position and a saved position.

## Test the movable medallion

On November 26, 2026, the local tester confirmed that MiniAddonNest 0.2.0-alpha.4 could be moved and locked in WoW Forever and that the medallion kept its position after `/reload`.

MiniAddonNest 0.2.0-alpha.4 saves the medallion position and lock state in `MiniAddonNestDB`. The Forever 1.60.1.71139 export documents the mouse button and drag registration APIs, region anchors and `GetCursorPosition` used by the medallion. [Frame API](https://github.com/reckhou/WoWBlzCode/blob/1b05ef13b99e97474cab1954e97a94ea20376d6d/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation.lua), [Input API](https://github.com/reckhou/WoWBlzCode/blob/1b05ef13b99e97474cab1954e97a94ea20376d6d/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_APIDocumentationGenerated/InputDocumentation.lua)

1. Restart Forever after installing the version that adds SavedVariables. On a fresh install, the locked medallion should start at the minimap.
2. Right-click the medallion, check that its tooltip offers the drag action, and drag with the left mouse button. Check that releasing the button leaves the flyout closed. Open it with a separate left-click and verify that it opens beside the new position.
3. Lock the medallion with another right-click. Try dragging, then run `/reload` and check that the medallion keeps its position and lock state.
4. Unlock it again, drag it against a screen edge, and change the window size or UI scale. Check that it stays visible. Enter combat during a drag to verify that movement stops and the client reports no blocked addon actions.

## Test overlap with the minimap

The local tester reported that the minimap sometimes covered part of the movable medallion and prevented clicks in `0.2.0-alpha.4`. The Forever `1.60.1.71139` UI export defines the mouse-enabled `MinimapCluster` at `LOW` strata and nests `Minimap` inside it. `0.2.0-alpha.5` puts the medallion at `MEDIUM` so its priority does not depend on the minimap's frame level. [Forever minimap XML](https://github.com/reckhou/WoWBlzCode/blob/1b05ef13b99e97474cab1954e97a94ea20376d6d/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_Minimap/Mainline/Minimap.xml)

On November 26, 2026, the local tester confirmed that both mouse buttons worked on the overlapping part of the medallion, including after `/reload`.

1. Out of combat, unlock the medallion and drag it so half of it overlaps the minimap.
2. Left-click the overlapping half to open and close the flyout. Right-click the same half to lock the medallion. Check that the minimap still responds outside the medallion.
3. Run `/reload` and repeat both click checks at the saved position.

## Test the flyout during combat

MiniAddonNest 1.1.0-alpha.1 lays out the collected buttons out of combat. The medallion and page arrows change visibility during combat. The following checks are pending in Forever 1.60.1.71139.

1. Restart the client and open the flyout out of combat. Verify that the expected minimap shortcuts appear.
2. Enter combat with the flyout open. Check that it stays open and that left-clicking the medallion closes and reopens it. If the grid has multiple pages, use both arrows to check that every page remains accessible.
3. Try to drag an unlocked medallion or change its lock state during combat. Check that the position and lock state stay the same.
4. Leave combat and verify that collection resumes. Watch for Lua errors and blocked addon actions throughout the test.

### Check a shortcut that moves during combat

A combat report showed an empty slot and a shortcut beside the minimap during combat. The installed World Detail Forever 1.0.0 source contains an example of the relevant pattern: it clears the shortcut's anchors and anchors it to the minimap when the map changes size. The source inspection does not identify the shortcut in the report.

The 1.1.1 collector tests reproduce repeated anchor changes in combat. The repair applies only to an unprotected shortcut that remains a child of its unprotected slot and panel. Client verification is pending.

1. Open the flyout in Forever 1.60.1.71139, enter combat and repeat the action that displaced the shortcut.
2. Check that the icon stays in its slot while the flyout is open, including after closing and reopening it during the same fight.
3. Leave combat, check the original tooltip and click behavior, and watch for Lua errors and blocked addon actions.
