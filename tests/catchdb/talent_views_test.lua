-- The Luremaster part in the views (spec 028 FR-015 to FR-017, research P13): every item's extras per catch of each
-- rank from the scope's l, the switch (filter.talent) adding its rank's to the chance and pieces under any camp
-- bonus choice, items only in l listed only with the switch on, HasTalentData and the fifth field of FilterKey.

local REDGILL, TROUT, OILY, ORE = 13758, 8365, 6358, 2772

player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230

OneKeyFishingDB = { shareNotice = true }
load_addon(function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {} }
end)

local CatchDB = ns.CatchDB

local function setSeed(cells)
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = cells }
    ns.Fire("SHARED_DATA_CHANGED")
end

-- 100 catches: Redgill 60 (60 pieces), Trout 40; 10 under the Hut with 5 ores. l: rank 1 over 80 catches, Trout 8
-- extra catches (8 pieces), Redgill merges 12 pieces, Oily (only in l) 4 catches 4 pieces.
local function cell()
    local out = catch_cell(100, 20, { [REDGILL] = { 60, 60 }, [TROUT] = { 40, 40 }, [ORE] = { 5, 5 } })
    out.c = 100
    out.k = 3
    out.q = { ["2"] = { c = 10, m = 2, k = 1, i = { [REDGILL] = { 6, 6 }, [TROUT] = { 4, 4 }, [ORE] = { 5, 5 } } } }
    out.l = { ["1"] = { c = 80, i = { [TROUT] = { 8, 8 }, [REDGILL] = { 0, 12 }, [OILY] = { 4, 4 } } } }
    return out
end

local function view(bonus, talent)
    return CatchDB.Query(1415, "47", { range = 3, source = "all", water = "all", bonus = bonus, talent = talent })
end

local function item(v, itemID)
    for _, entry in ipairs(v.items) do
        if entry.itemID == itemID then
            return entry
        end
    end
end

local function near(actual, expected, label)
    assert(actual and math.abs(actual - expected) < 1e-9, label .. ": expected " .. expected .. ", got " ..
        tostring(actual))
end

test("HasTalentData: none without l; a seed cell's rank", function()
    eq(CatchDB.HasTalentData(1), false, "nothing")
    setSeed({ ["1415:3:47"] = cell() })
    eq(CatchDB.HasTalentData(1), true, "rank 1")
    eq(CatchDB.HasTalentData(2), false, "no rank 2")
    setSeed({})
    eq(CatchDB.HasTalentData(1), false, "gone with the seed")
    setSeed({ ["1415:3:47"] = cell() })
end)

test("the switch off: the base numbers; every listed item carries its rank's extras", function()
    local v = view("all")
    local trout = item(v, TROUT)
    near(trout.chance, 0.40, "Trout's base chance")
    near(trout.pieces, 1, "its pieces")
    near(trout.talent[1].chance, 8 / 80, "the extra chance per catch")
    near(trout.talent[1].perCatch, 8 / 80, "the extra pieces per catch")
    near(item(v, REDGILL).talent[1].chance, 0, "a merge adds no chance")
    near(item(v, REDGILL).talent[1].perCatch, 12 / 80, "but pieces")
    eq(item(v, OILY), nil, "an item only in l is not listed while the switch is off")
    eq(trout.baseChance, nil, "no base copy while off")
end)

test("the switch on rank 1: the extras join the chance and the pieces", function()
    local v = view("all", 1)
    local trout = item(v, TROUT)
    near(trout.baseChance, 0.40, "the base kept")
    near(trout.basePieces, 1, "the base pieces kept")
    near(trout.chance, 0.40 + 0.10, "chance with the talent")
    near(trout.pieces, (0.40 + 0.10) / 0.50, "pieces per catch of the item")
    local redgill = item(v, REDGILL)
    near(redgill.chance, 0.60, "a merge leaves the chance")
    near(redgill.pieces, (0.60 + 12 / 80) / 0.60, "and adds pieces")
    local oily = item(v, OILY)
    assert(oily, "an item only in l joins")
    near(oily.chance, 4 / 80, "with its extra chance")
    near(oily.pieces, 1, "and its pieces")
    eq(v.catches, view("all").catches, "the catches do not change")
    eq(v.catchesPerHour, view("all").catchesPerHour, "nor the pace")
    eq(v.missRate, view("all").missRate, "nor the miss rate")
end)

test("rank 2 without data adds nothing", function()
    local v = view("all", 2)
    near(item(v, TROUT).chance, 0.40, "the base")
    eq(item(v, OILY), nil, "no rank 2 extras")
end)

test("the same extras under no camp bonus and under the Hut", function()
    local none = view("none", 1)
    near(item(none, TROUT).chance, 36 / 90 + 0.10, "No camp bonus: its base plus the cell-wide rate")
    local hut = view("hut", 1)
    near(item(hut, TROUT).chance, 4 / 10 + 0.10, "the Hut: its base plus the same rate")
    near(item(hut, TROUT).bonus and item(hut, TROUT).bonus.chance or item(hut, TROUT).chance, 4 / 10 + 0.10,
        "a tagged item's numbers follow")
end)

test("FilterKey has a fifth field for the switch", function()
    local off = CatchDB.FilterKey({ range = 3, source = "all", water = "all", bonus = "all" })
    local on = CatchDB.FilterKey({ range = 3, source = "all", water = "all", bonus = "all", talent = 1 })
    eq(select(2, off:gsub("|", "")), 4, "five fields")
    assert(off ~= on, "the switch changes the key")
    assert(off:find("|%-$"), "off is -")
    assert(on:find("|1$"), "rank 1")
end)

test("the best places' gold per hour follows the switch", function()
    item_prices[TROUT], item_prices[REDGILL], item_prices[OILY], item_prices[ORE] = 100, 50, 30, 10
    local off = view("all")
    local on = view("all", 1)
    local function value(v)
        local total = 0
        for _, entry in ipairs(v.items) do
            total = total + entry.chance * entry.pieces * (item_prices[entry.itemID] or 0)
        end
        return total
    end
    near(value(on) - value(off), 8 / 80 * 100 + 12 / 80 * 50 + 4 / 80 * 30, "the extras' value per catch")
end)

test("ScanItems lists an item other players caught only as a talent extra", function()
    local _, others = CatchDB.ScanItems()
    eq(others[OILY], nil, "the seed's l is the seed's (its items are the first set)")
    local seedItems = CatchDB.ScanItems()
    eq(seedItems[OILY], true, "an item only in the seed's l is a seed item")
end)

test("ScanItems lists an item three other players caught only as a talent extra", function()
    ns.Share.SetEnabled(true)
    local ids = { "taaaaaa2", "taaaaaa3", "taaaaaa4" }
    for n, id in ipairs(ids) do
        local other = catch_cell(10, 0, { [REDGILL] = { 10, 10 } })
        other.l = { ["1"] = { c = 10, i = { [21153] = { 1, 1 } } } }
        local record = prove({ id = id, epoch = 0, seq = 1, builds = { ["1.60.1"] = { ["1416:3:x"] = other } } })
        eq(ns.Share.Store.Accept(ns.db.shared, record, 100 + n), "new", "stored " .. id)
    end
    ns.Fire("SHARED_DATA_CHANGED")
    local _, others = CatchDB.ScanItems()
    eq(others[21153], true, "Raw Greater Sagefish, only in the others' l")
end)

test("a zone's extras follow its base: one rich spot's talent data does not raise the zone by as much", function()
    -- Spot 47 (talent data): Redgill 50 of 100 catches, rank 1 adds 10 extra Redgill over 100 catches (+10 points).
    local rich = catch_cell(100, 0, { [REDGILL] = { 50, 50 }, [TROUT] = { 50, 50 } })
    rich.k = 3
    rich.l = { ["1"] = { c = 100, i = { [REDGILL] = { 10, 10 } } } }
    -- Spot 48 (no talent data): Redgill 10 of 400 catches.
    local poor = catch_cell(400, 0, { [REDGILL] = { 10, 10 }, [TROUT] = { 390, 390 } })
    poor.k = 3
    setSeed({ ["1415:3:47"] = cell(), ["1418:3:47"] = rich, ["1418:3:48"] = poor })
    local spot = CatchDB.Query(1418, "47", { range = 3, source = "all", talent = 1 })
    near(item(spot, REDGILL).talent[1].chance, 0.10, "at the spot: as measured")
    local zone = CatchDB.QueryMap(1418, { range = 3, source = "all", talent = 1 })
    local redgill = item(zone, REDGILL)
    -- The zone: Redgill 60 of 500 (0.12); measured 0.10 where it is 0.5, so 0.10 * 0.12 / 0.5 = 0.024.
    near(redgill.baseChance, 0.12, "the zone's base")
    near(redgill.talent[1].chance, 0.024, "scaled to the zone's base, not +0.10")
    near(redgill.chance, 0.144, "with the talent")
end)

test("an item only in l under the Hut keeps its extras: the scale reads the bases before the filters", function()
    local hutCell = catch_cell(100, 0, { [REDGILL] = { 60, 60 }, [TROUT] = { 40, 40 } })
    hutCell.k = 3
    hutCell.q = { ["2"] = { c = 10, m = 0, k = 3, i = { [REDGILL] = { 10, 10 } } } }
    hutCell.l = { ["1"] = { c = 80, i = { [TROUT] = { 8, 8 } } } }
    setSeed({ ["1415:3:47"] = cell(), ["1419:3:47"] = hutCell })
    local hut = CatchDB.Query(1419, "47", { range = 3, source = "all", bonus = "hut", talent = 1 })
    local trout = item(hut, TROUT)
    assert(trout, "Trout listed with the switch (no catch of it under the Hut)")
    near(trout.talent[1].chance, 0.10, "its extras as measured, not 0")
end)

test("a small base where the talent was seen never scales its extras up", function()
    -- Redgill 2 of the talent cell's 100 catches, 10 extras; 300 of the other cell's 400.
    local rich = catch_cell(100, 0, { [REDGILL] = { 2, 2 }, [TROUT] = { 98, 98 } })
    rich.k = 3
    rich.l = { ["1"] = { c = 100, i = { [REDGILL] = { 10, 10 } } } }
    local other = catch_cell(400, 0, { [REDGILL] = { 300, 300 }, [TROUT] = { 100, 100 } })
    other.k = 3
    setSeed({ ["1415:3:47"] = cell(), ["1420:3:47"] = rich, ["1420:3:48"] = other })
    local zone = CatchDB.QueryMap(1420, { range = 3, source = "all", talent = 1 })
    near(item(zone, REDGILL).talent[1].chance, 0.10, "as measured: 2 base catches cannot carry a scale of 30")
end)

test("the chance with the talent stays at most 100%", function()
    local full = catch_cell(10, 0, { [REDGILL] = { 10, 10 } })
    full.k = 3
    full.l = { ["1"] = { c = 10, i = { [REDGILL] = { 1, 1 } } } }
    setSeed({ ["1415:3:47"] = cell(), ["1417:3:47"] = full })
    local v = CatchDB.Query(1417, "47", { range = 3, source = "all", talent = 1 })
    local redgill = item(v, REDGILL)
    near(redgill.chance, 1, "capped at 1, not 1.1")
    near(redgill.baseChance, 1, "the base")
    near(redgill.chance * redgill.pieces, 1 + 1 / 10, "the pieces per catch keep the extra")
end)
