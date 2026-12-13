-- GameData/Extravaganza: the Stranglethorn Fishing Extravaganza, the weekly fishing contest of Booty Bay
-- (docs/architecture/game-data.md, specs/025-fishing-extravaganza research R24). Data only: no logic and no L lookup.
-- The game's facts the helper (Contest/) reads: the IDs, the NPCs' points, the rewards and the schedule; the helper's
-- own tuning (the notices' thresholds, the pace, the map's grid) stays in its files.
-- Sources: the client's game data (holiday 301, quest 8193, title 37, aura 1299323; build 70685) and
-- docs/research/extravaganza-research.md sections 1 to 4 and 12.
local _, ns = ...
local GameData = ns.GameData or {}
ns.GameData = GameData

GameData.Extravaganza = {
    HOLIDAY = 301, -- the calendar's holiday ID (a weekly holiday, calendarType "HOLIDAY")
    QUEST = 8193, -- "Master Angler": 40 Speckled Tastyfish to Riggle Bassbait
    TITLE_MASK = 37, -- the title "Master Angler" (IsTitleKnown)
    AURA = 1299323, -- the title's aura on the player, its end the title's end
    MAP = 1434, -- Stranglethorn Vale (UiMap)
    TASTYFISH = 19807, -- Speckled Tastyfish
    GOAL = 40,
    -- The rare contest fish -> the reward Fishbot 5000 gives for it (false: none, Rockhide Strongfish is a mace).
    RARE = {
        [19803] = 19969, -- Brownell's Blue Striped Racer -> Nat Pagle's Extreme Anglin' Boots
        [19805] = 19972, -- Keefer's Angelfish -> Lucky Fishing Hat
        [19806] = 19971, -- Dezian Queenfish -> High Test Eternium Fishing Line
        [19808] = false, -- Rockhide Strongfish
    },
    -- The NPCs on Booty Bay's dock, points on map 1434 (0..1). Riggle: OneCast's waypoint (27.6, 77.6; LFCarry and
    -- OneCast's NPC list say 27.4, 76.8); Jang: FishFry 2.1.8; Fishbot 5000 has no source of its own: Riggle's LFCarry
    -- point, a guess (it stands beside him).
    -- VERIFY(V110): Riggle Bassbait, Jang and Fishbot 5000 stand at these points of map 1434
    NPCS = {
        riggle = { id = 15077, x = 0.276, y = 0.776 }, -- Riggle Bassbait
        jang = { id = 15078, x = 0.2673, y = 0.7633 }, -- Jang
        fishbot = { id = 15079, x = 0.274, y = 0.768 }, -- Fishbot 5000
    },
    PRIZES = { 276272, 276273, 276274, 276275, 19979 }, -- Jang's prizes, one coin each
    COIN = 274026, -- Extravagant Extravaganza Coin
    COIN_BAGS = { { 276278, 1 }, { 276279, 5 }, { 276280, 10 } }, -- Jang's coin bags: item, Tastyfish it takes
    POLE = 19970, -- Arcanite Fishing Pole, the winner's reward
    SKILL_ADVISED = 225, -- the Fishing skill advised against escapes
    -- Water walking for the schools out on the water (the author's check of 2026-12-13): the Draught of Water Walking
    -- (VERIFY(V121): 8827 is the draught in Forever, as in the classic game) and Jang's Surfer Shoes.
    WATER_WALKING = { 8827, 276274 },
    -- Every Sunday (weekday 1, as GetCurrentCalendarTime counts) 14:00-16:00 realm time; Riggle takes fish one hour
    -- more.
    SCHEDULE = { weekday = 1, hour = 14, minute = 0, hours = 2, turnIn = 1 },
}
