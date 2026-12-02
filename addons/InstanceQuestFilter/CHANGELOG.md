# Changelog

## 1.1.0

- Refresh the tracker when quests are accepted inside a supported dungeon, including uncatalogued quests for the current visit.
- Honor manual tracking and untracking during the visit and restore the entry selection on exit.
- Give manually tracked and newly accepted dungeon quests priority over automatically selected quests when reaching the game's watch limit.
- Keep the quest list empty when there are no matching or manually tracked quests.
- Audit the 28 live dungeon maps against Wowhead Forever, add missing faction and class quests, and remove outdoor-only steps.
- Track the four known In Demand weeklies in every map that contains one of their objectives.

## 1.0.0

- Automatically track accepted quests for the current dungeon in Blizzard's objective tracker.
- Keep the existing selection when there are no matching quests, and restore the previous selection on exit.
- Keep the saved selection across a UI reload inside the dungeon.
- Cover 28 dungeon maps, including the nine Forever dungeons.

## 0.1.0-alpha.3

- Rename the addon to Instance Quest Filter.

## 0.1.0-alpha.2

- Rename the addon to Dungeon Tracker Mode.

## 0.1.0-alpha.1

- Temporarily track accepted quests for the current dungeon in Blizzard's objective tracker.
- Restore the previous selection when leaving and retain the saved selection across reloads.
