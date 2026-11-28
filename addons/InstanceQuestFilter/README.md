# Instance Quest Filter

Instance Quest Filter temporarily shows only your accepted quests for the current dungeon in the standard World of Warcraft: Forever objective tracker. If you have no matching quests, your tracker stays as it is. When you leave, the addon restores the quests you were tracking that are still in your journal.

Install the `InstanceQuestFilter` folder under `Interface/AddOns` and enable Instance Quest Filter from the character selection screen. Filtering is automatic. If you enter or leave in combat, the change waits until combat ends. The previous selection is stored per character so it survives a reload inside the dungeon.

## Dungeon coverage

The initial list covers 28 dungeon maps, including the nine Forever dungeons. Wings that share a map ID share a quest list. Blizzard's objective tracker controls display order and the watch limit. Quest matching depends on the bundled list and can miss new or changed quests.

- Map IDs come from the [Forever 1.60.1.71139 Map table](https://wago.tools/db2/Map?build=1.60.1.71139).
- Quest IDs and their dungeon associations use [Forever Companion](https://forevercompanion.io/developers), checked against the [Forever beta quest-cache capture](https://wowforevertalents.com/quests/). Known outdoor-only steps were omitted.
