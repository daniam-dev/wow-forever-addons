# Instance Quest Filter

Instance Quest Filter temporarily shows your accepted quests for the current dungeon in the standard World of Warcraft: Forever objective tracker. The quest list starts empty if you have no matching quests. Quests accepted inside the dungeon are picked up automatically. Use the quest log's normal tracking controls to add or remove a quest for the rest of the visit, including quests from outside the dungeon. Manual choices and the newest dungeon quest take priority over regular automatic watches when the tracker fills up. When you leave, the addon restores the quests you were tracking that are still in your journal.

Install the `InstanceQuestFilter` folder under `Interface/AddOns` and enable Instance Quest Filter from the character selection screen. Filtering is automatic. If you enter or leave in combat, the change waits until combat ends. The previous selection is stored per character so it survives a reload inside the dungeon.

## Dungeon coverage

The bundled list covers 28 live dungeon map IDs in WoW Forever 1.60.1, including the nine new Forever dungeons. Blackrock Spire's lower and upper sections count as one map. Wings that share a map ID share a quest list. Blizzard's objective tracker controls display order and the watch limit.

The catalog includes Alliance, Horde and class-specific quests with a start, objective or turn-in inside the instance. It also includes quests started by items found inside. Weekly quests with objectives across multiple dungeons appear in each relevant map. The addon checks the character's own quest log for acceptance and tracks uncatalogued quests accepted inside for the duration of that visit.

- The live roster comes from the [Wowhead Forever dungeon overview](https://www.wowhead.com/forever/guide/dungeons-overview-locations-details) and [Blizzard's launch dungeon list](https://worldofwarcraft.blizzard.com/en-us/news/24301455/). Map IDs come from the [Forever 1.60.1.71139 Map table](https://wago.tools/db2/Map?build=1.60.1.71139).
- Quest associations come primarily from [Wowhead's Forever dungeon-quest guide](https://www.wowhead.com/forever/guide/dungeons/every-dungeon-quest-location), individual Forever quest records and the [weekly dungeon quest guide](https://www.wowhead.com/forever/news/same-weekly-max-level-gold-quest-as-last-week-in-wow-forever-384030). [Blizzard game data](https://legacyofwarcraft.com/db/forever/quests/index.html), [Forever Companion](https://forevercompanion.io/developers) and the [Forever client quest-cache capture](https://wowforevertalents.com/quests/) supplement those records.
