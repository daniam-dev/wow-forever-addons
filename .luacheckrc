std = "lua51"
max_line_length = 120

files["addons/MiniAddonNest/*.lua"].read_globals = {
    "C_AddOns", "C_Timer", "CreateFrame", "GameTooltip", "GetCursorPosition", "InCombatLockdown", "LibStub", "Minimap", "UIParent",
    "hooksecurefunc",
}

files["addons/InstanceQuestFilter/*.lua"].read_globals = {
    "C_QuestLog", "C_SuperTrack", "C_Timer", "Constants", "CreateFrame", "GetInstanceInfo", "InCombatLockdown",
    "QuestMapFrame", "QuestMapQuestOptions_TrackQuest", "hooksecurefunc",
}
files["addons/InstanceQuestFilter/*.lua"].globals = { "InstanceQuestFilterVisit" }
