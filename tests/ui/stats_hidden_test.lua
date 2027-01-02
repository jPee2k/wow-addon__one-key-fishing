-- UI/StatsFrame.lua (specs/044-performance, FR-023): the item, quest and spell data the client loads costs a hidden
-- statistics window nothing; a shown one redraws, and opening it draws from scratch.

local BOOK = 16083
fishing_rank, fishing_max_rank = 150, 150
load_addon()
ns.db.settings.compactWithMode = false
local spells = { ns.GameData.FishingSpells[1].spellID }

local looks, look = 0, ns.IsFishingSpell
ns.IsFishingSpell = function(...)
    looks = looks + 1
    return look(...)
end

local refreshes, refresh = 0, ns.StatsFrame.Refresh
ns.StatsFrame.Refresh = function(...)
    refreshes = refreshes + 1
    return refresh(...)
end

local function Data()
    looks, refreshes = 0, 0
    fire("ITEM_DATA_LOAD_RESULT", BOOK, true)
    fire("QUEST_DATA_LOAD_RESULT", 6607, true)
    fire("SPELL_DATA_LOAD_RESULT", spells[1], true)
    fire("SPELL_TEXT_UPDATE", spells[1])
    fire("GET_ITEM_INFO_RECEIVED", BOOK, true)
end

test("the window never opened: nothing is looked at", function()
    Data()
    eq(looks, 0)
end)

test("shown, the next tick redraws; hidden again, nothing", function()
    ns.StatsFrame.Toggle()
    ns.StatsFrame.Tick()
    refreshes = 0
    ns.StatsFrame.Tick()
    eq(refreshes, 0, "nothing new")
    Data()
    assert(looks > 0)
    ns.StatsFrame.Tick()
    eq(refreshes, 1)
    ns.StatsFrame.Toggle()
    Data()
    eq(looks, 0)
    eq(refreshes, 0)
    ns.StatsFrame.Toggle()
    assert(refreshes > 0, "opening draws")
end)
