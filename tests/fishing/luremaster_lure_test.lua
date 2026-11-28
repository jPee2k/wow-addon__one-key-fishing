-- The lure on the pole and a cast's talent state (spec 028, FR-003, FR-004, research P3, P4): the pole's temporary
-- enchant by ID against the lure enchants; the state at the cast's start, unknown when the lure changed by the
-- settle.

local TREE, NODE = 1187, 110293
player_map_id = 1415
fishing_rank = 300

load_addon()
local Luremaster = ns.Luremaster
local pole = true
ns.IsFishingPoleEquipped = function() return pole end

local function talent(rank)
    traits = { configs = { [TREE] = 4711 }, nodes = { [NODE] = { activeRank = rank } } }
    fire("TRAIT_CONFIG_LIST_UPDATED")
end

local function start()
    ns.Fire("FISHING_CAST_START", 7620)
    return ns.GetFishingCastID()
end

local function stop()
    ns.Fire("FISHING_CAST_STOP", 7620)
    advance(2)
end

test("each lure enchant is a lure; an oil's is not", function()
    pole = true
    for _, enchantID in ipairs({ 263, 264, 265, 266, 8773 }) do
        temp_enchant = { enchantID = enchantID }
        eq(Luremaster.LureEnchant(), enchantID, "enchant " .. enchantID)
        eq(Luremaster.IsLure(enchantID), true, "a lure: " .. enchantID)
    end
    eq(Luremaster.IsLure(2629), false, "Brilliant Mana Oil's enchant")
    temp_enchant = nil
end)

test("no temporary enchant or no pole: false", function()
    pole = true
    temp_enchant = nil
    eq(Luremaster.LureEnchant(), false, "nothing on the pole")
    pole = false
    temp_enchant = { enchantID = 265 }
    eq(Luremaster.LureEnchant(), false, "no pole")
    pole = true
    temp_enchant = nil
end)

test("without C_PaperDollInfo the older call answers; without both, unknown", function()
    pole = true
    -- An undefined global reads as a stub in the tests: a table without the call, and false for the function.
    local paperDoll, weapon = C_PaperDollInfo, GetWeaponEnchantInfo
    C_PaperDollInfo = {}
    temp_enchant = { enchantID = 264 }
    local older = Luremaster.LureEnchant()
    GetWeaponEnchantInfo = false
    local none = Luremaster.LureEnchant()
    GetWeaponEnchantInfo, C_PaperDollInfo, temp_enchant = weapon, paperDoll, nil
    eq(older, 264, "GetWeaponEnchantInfo's fourth value")
    eq(none, nil, "nothing to read")
end)

test("an empty answer of C_PaperDollInfo: the older call decides", function()
    pole = true
    local paperDoll = C_PaperDollInfo
    C_PaperDollInfo = { GetTemporaryEnchantmentInfo = function() return nil end }
    temp_enchant = { enchantID = 265 }
    local on = Luremaster.LureEnchant()
    temp_enchant = nil
    local off = Luremaster.LureEnchant()
    C_PaperDollInfo = { GetTemporaryEnchantmentInfo = function() return {} end }
    temp_enchant = { enchantID = 264 }
    local empty = Luremaster.LureEnchant()
    temp_enchant = nil
    C_PaperDollInfo = paperDoll
    eq(on, 265, "a lure the older call sees is no 'none'")
    eq(off, false, "both say none")
    eq(empty, 264, "a table without an enchant ID: the older call too")
end)

test("a lure at the start and at the settle: lure true, the rank of the start", function()
    pole = true
    talent(1)
    temp_enchant = { enchantID = 265 }
    local id = start()
    talent(2)
    advance(10)
    local state = Luremaster.CastState(id)
    eq(state.lure, true, "the lure")
    eq(state.rank, 1, "the rank at the start")
    eq(Luremaster.CouldProc(state), true, "could have had a proc")
    stop()
    temp_enchant = nil
end)

test("no lure at either end: false; no proc chance", function()
    pole = true
    talent(1)
    temp_enchant = nil
    local id = start()
    advance(10)
    local state = Luremaster.CastState(id)
    eq(state.lure, false, "no lure")
    eq(Luremaster.CouldProc(state), false, "no proc chance")
    stop()
end)

test("a lure put on or run out during the cast: unknown", function()
    pole = true
    talent(1)
    temp_enchant = nil
    local id = start()
    temp_enchant = { enchantID = 265 }
    eq(Luremaster.CastState(id).lure, nil, "put on during the cast")
    stop()
    local id2 = start()
    temp_enchant = nil
    eq(Luremaster.CastState(id2).lure, nil, "ran out during the cast")
    stop()
end)

test("the state is asked twice within a settle and answers the same", function()
    pole = true
    talent(1)
    temp_enchant = { enchantID = 8773 }
    local id = start()
    local first = Luremaster.CastState(id)
    temp_enchant = nil
    local second = Luremaster.CastState(id)
    eq(second.lure, first.lure, "the same answer")
    stop()
end)

test("a cast it did not see, and casts older than eight, have no state", function()
    eq(Luremaster.CastState(999999).lure, nil, "never seen")
    eq(Luremaster.CastState(999999).rank, nil, "never seen")
    pole = true
    talent(1)
    temp_enchant = { enchantID = 265 }
    local first = start()
    stop()
    for _ = 1, 9 do
        start()
        stop()
    end
    eq(Luremaster.CastState(first).lure, nil, "dropped")
    temp_enchant = nil
end)

test("a proc chance needs a lure and rank 1 or 2", function()
    eq(Luremaster.CouldProc({ lure = true, rank = 2 }), true, "rank 2")
    eq(Luremaster.CouldProc({ lure = true, rank = 0 }), false, "rank 0")
    eq(Luremaster.CouldProc({ lure = true }), false, "rank unknown")
    eq(Luremaster.CouldProc({ lure = nil, rank = 1 }), false, "lure unknown")
end)
