-- The check of a received record's talent part l (spec 028, data-model.md "Validation", research P9): at most two
-- ranks keyed "1" and "2", each with a count of catches within the cell's, and items whose extra catches fit it and
-- whose pieces are at least the catches and at most 20 per catch. Any fault refuses the record.

local FISH, TROUT = 6291, 8365

player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon()
local CatchDB = ns.CatchDB

-- A record of one cell at 1415:3:47: 10 catches with the fish, 4 misses, and l.
local function check(l)
    local cell = catch_cell(10, 4, { [FISH] = { 10, 10 } })
    cell.l = l
    return CatchDB.CheckRecord(prove({ id = "rrrrrrrr", epoch = 0, seq = 1,
        builds = { ["1.60.1"] = { ["1415:3:47"] = cell } } }))
end

local function rank(c, items)
    return { c = c, i = items }
end

test("a valid l passes; a cell without l passes", function()
    eq((check(nil)), true, "no l")
    eq((check({ ["1"] = rank(8, { [TROUT] = { 2, 2 }, [FISH] = { 0, 1 } }) })), true, "rank 1, a merge")
    eq((check({ ["1"] = rank(4), ["2"] = rank(6, { [TROUT] = { 6, 120 } }) })), true, "both ranks, the cap")
end)

test("each broken rule is refused with its reason", function()
    local cases = {
        { "x", "the talent part is not a table" },
        { { ["1"] = rank(1), ["2"] = rank(1), ["3"] = rank(1) }, "talent part 3: not a rank" },
        { { [1] = rank(1) }, "talent part 1: not a rank" },
        { { ["0"] = rank(1) }, "talent part 0: not a rank" },
        { { ["1"] = 5 }, "talent part 1: not a part" },
        { { ["1"] = { i = {} } }, "talent part 1: not a part" },
        { { ["1"] = rank(-1) }, "talent part 1: not a part" },
        { { ["1"] = rank(11) }, "talent part 1: more catches than the cell" },
        { { ["1"] = rank(5, "x") }, "talent part 1: items are not a table" },
        { { ["1"] = rank(5, { [0] = { 1, 1 } }) }, "talent part 1: item ID 0 is not a positive 32-bit number" },
        { { ["1"] = rank(5, { [TROUT] = { 6, 6 } }) }, "talent part 1: item 8365 has impossible counts" },
        { { ["1"] = rank(5, { [TROUT] = { 2, 1 } }) }, "talent part 1: item 8365 has impossible counts" },
        { { ["1"] = rank(5, { [TROUT] = { 0, 0 } }) }, "talent part 1: item 8365 has impossible counts" },
        { { ["1"] = rank(5, { [TROUT] = { 1, 101 } }) }, "talent part 1: item 8365 has impossible counts" },
        { { ["1"] = rank(5, { [TROUT] = "x" }) }, "talent part 1: item 8365 has impossible counts" },
    }
    for i, case in ipairs(cases) do
        local ok, reason = check(case[1])
        eq(ok, false, "case " .. i)
        eq(reason, "1415:3:47: " .. case[2], "reason " .. i)
    end
end)

test("the two ranks together hold the cell's catches at most", function()
    eq((check({ ["1"] = rank(4), ["2"] = rank(6) })), true, "4 + 6 of 10")
    local ok, reason = check({ ["1"] = rank(6), ["2"] = rank(6) })
    eq(ok, false, "6 + 6 of 10")
    assert(reason:find("more catches than the cell", 1, true), "the reason: " .. tostring(reason))
end)

test("the own record written with the talent passes the check", function()
    ns.IsFishingPoleEquipped = function() return true end
    traits = { configs = { [1187] = 4711 }, nodes = { [110293] = { activeRank = 1 } } }
    fire("TRAIT_CONFIG_LIST_UPDATED")
    temp_enchant = { enchantID = 265 }
    fish_cast({ { FISH, 1 }, { TROUT, 1 } }, nil, nil, { 1, 1 })
    fish_cast({ { FISH, 2 } }, nil, nil, { 1 })
    fish_cast({ { FISH, 1 } }, nil, nil, { 1 })
    local shared = ns.db.shared
    local own = shared.records[shared.myID]
    local copy = { id = "wwwwwwww", epoch = own.epoch, seq = 1, builds = own.builds }
    local ok, reason = CatchDB.CheckRecord(prove(copy))
    eq(ok, true, tostring(reason))
    assert(own.builds["1.60.1"]["1415:3:47"].l["1"], "the talent part")
    temp_enchant = nil
end)
