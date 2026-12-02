-- GameData/SoundKits: sound kit IDs of the game (docs/architecture/game-data.md). Data only: no logic and no L
-- lookup.
local _, ns = ...
local GameData = ns.GameData or {}
ns.GameData = GameData

GameData.SoundKits = {
    -- SOUNDKIT.RAID_WARNING: the game's warning sound, played on the "Sound Effects" channel at the game's volume
    -- (the spike of specs/034-notification-settings, S2). Fishing/Sound.lua plays it with a red notice of an event.
    warning = 8959,
}
