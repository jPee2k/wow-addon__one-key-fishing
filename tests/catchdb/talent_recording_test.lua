-- A catch that could have had a Luremaster proc (spec 028, FR-010 to FR-012, research P8): the base and the camp's
-- slots go into the cell's c, i and q as before; the talent's extras go into l[rank] only, with the catch counted
-- in l[rank].c. No lure, rank 0, an unknown state or a miss write no l.

local REDGILL, TROUT, ORE = 13758, 8365, 2772
local TREE, NODE, HUT = 1187, 110293, 1280342

player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 300
load_addon()
ns.IsFishingPoleEquipped = function() return true end

local KEY = "1415:4:47"

local function mine()
    return ns.db.shared.mine[KEY]
end

local function own()
    local shared = ns.db.shared
    return shared.records[shared.myID].builds["1.60.1"][KEY]
end

local function talent(rank)
    traits = { configs = { [TREE] = 4711 }, nodes = { [NODE] = { activeRank = rank } } }
    fire("TRAIT_CONFIG_LIST_UPDATED")
end

local function hut(on)
    auras = on and { [HUT] = { expirationTime = GetTime() + 3000, duration = 3600 } } or {}
    fire("UNIT_AURA", "player")
end

local function both(fn)
    for name, cell in pairs({ mine = mine(), record = own() }) do
        fn(name, cell)
    end
end

test("a second fish with a lure at rank 1: the base in i, the extra in l[\"1\"]", function()
    talent(1)
    hut(false)
    temp_enchant = { enchantID = 265 }
    fish_cast({ { REDGILL, 1 }, { TROUT, 1 } }, nil, nil, { 1, 1 })
    both(function(name, cell)
        eq(cell.c, 1, name .. " catches")
        eq(cell.i[REDGILL][2], 1, name .. " the base")
        eq(cell.i[TROUT], nil, name .. " the extra is not in i")
        local part = cell.l and cell.l["1"]
        assert(part, name .. " has l[\"1\"]")
        eq(part.c, 1, name .. " a catch that could have had a proc")
        eq(part.i[TROUT][1], 1, name .. " one extra catch")
        eq(part.i[TROUT][2], 1, name .. " one extra piece")
        eq(cell.l[1], nil, name .. " no number key")
    end)
end)

test("a merge adds pieces only", function()
    fish_cast({ { REDGILL, 2 } }, nil, nil, { 1 })
    both(function(name, cell)
        eq(cell.c, 2, name .. " catches")
        eq(cell.i[REDGILL][1], 2, name .. " catches with the item")
        eq(cell.i[REDGILL][2], 2, name .. " base pieces: one per catch")
        eq(cell.l["1"].c, 2, name .. " l catches")
        eq(cell.l["1"].i[REDGILL][1], 0, name .. " no extra catch for a merge")
        eq(cell.l["1"].i[REDGILL][2], 1, name .. " one extra piece")
    end)
end)

test("an ordinary catch with a lure counts in l[\"1\"].c only", function()
    fish_cast({ { REDGILL, 1 } }, nil, nil, { 1 })
    eq(own().l["1"].c, 3, "the denominator")
    eq(own().l["1"].i[REDGILL][2], 1, "no new extra")
end)

test("under the Hut: the camp's slot in i and q, the talent's in l", function()
    hut(true)
    fish_cast({ { REDGILL, 1 }, { TROUT, 1 }, { ORE, 1 } }, nil, nil, { 1, 1, 1 })
    both(function(name, cell)
        eq(cell.i[ORE][1], 1, name .. " the ore in i")
        eq(cell.q["2"].i[ORE][1], 1, name .. " and in the Hut's part")
        eq(cell.q["2"].i[TROUT], nil, name .. " the talent's fish not in the part")
        eq(cell.l["1"].i[TROUT][1], 2, name .. " the talent's fish in l")
        eq(cell.l["1"].c, 4, name .. " l catches")
    end)
    hut(false)
end)

test("rank 2 writes l[\"2\"]", function()
    talent(2)
    fish_cast({ { REDGILL, 1 }, { TROUT, 1 } }, nil, nil, { 1, 1 })
    eq(own().l["2"].c, 1, "rank 2 catches")
    eq(own().l["2"].i[TROUT][1], 1, "its extra")
    eq(own().l["1"].c, 4, "rank 1 unchanged")
end)

test("no lure, rank 0 or an unknown lure write no l; the base still counts", function()
    talent(1)
    local before = own().l["1"].c
    temp_enchant = nil
    fish_cast({ { REDGILL, 1 }, { TROUT, 1 } }, nil, nil, { 1, 1 })
    eq(own().l["1"].c, before, "no lure")
    eq(own().i[TROUT][1], 1, "without a lure the second slot is the camp's: in i")
    talent(0)
    temp_enchant = { enchantID = 265 }
    local c = own().c
    fish_cast({ { REDGILL, 1 }, { TROUT, 1 } }, nil, nil, { 1, 1 })
    eq(own().l["1"].c, before, "rank 0")
    eq(own().c, c + 1, "the catch counts")
    eq(own().i[TROUT][1], 2, "rank 0: nothing is the talent's, the second slot stays in i")
    talent(1)
    temp_enchant = nil
    ns.Fire("FISHING_CAST_START", 7620)
    temp_enchant = { enchantID = 265 } -- put on during the cast: unknown
    advance(10)
    loot = { fishing = true, items = { { REDGILL, 2 } } }
    loot_source_quantities = { 1 }
    fire("LOOT_READY")
    loot, loot_source_quantities = nil, {}
    ns.Fire("FISHING_CAST_STOP", 7620)
    advance(2)
    eq(own().l["1"].c, before, "an unknown state")
    eq(own().i[REDGILL][2], own().i[REDGILL][1], "its merge left the base")
end)

test("a miss writes no l", function()
    temp_enchant = { enchantID = 265 }
    local before = own().l["1"].c
    fish_cast(nil)
    eq(own().l["1"].c, before, "no catch")
end)

test("pieces are capped at 20 per catch and item", function()
    fish_cast({ { REDGILL, 1 }, { TROUT, 40 } }, nil, nil, { 1, 40 })
    eq(own().l["1"].i[TROUT][2] - 2, 20, "the cap")
end)

test("a talent slot recorded nowhere is not the own catch's (spec 023 R3): a /reload changes nothing", function()
    local CATFISH = 6363 -- 26 Pound Catfish: a trophy, never caught before here
    local first = {}
    ns.On("ITEM_FIRST_CAUGHT", function(itemID) first[itemID] = true end)
    temp_enchant = nil
    ns.Fire("FISHING_CAST_START", 7620)
    temp_enchant = { enchantID = 265 } -- put on during the cast: the state unknown, the trophy the talent's by kind
    advance(10)
    loot = { fishing = true, items = { { REDGILL, 1 }, { CATFISH, 1 } } }
    loot_source_quantities = { 1, 1 }
    fire("LOOT_READY")
    loot, loot_source_quantities = nil, {}
    ns.Fire("FISHING_CAST_STOP", 7620)
    advance(2)
    eq(own().i[CATFISH], nil, "not in the shared numbers")
    eq(ns.CatchDB.IsOwnItem(CATFISH), false, "not the own catch's")
    eq(first[CATFISH], nil, "no first catch told that a rebuild would tell again")
end)
