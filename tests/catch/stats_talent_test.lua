-- Luremaster in the player's own statistics (spec 028 FR-019, research P12): the procs and the talent's extra pieces
-- in the session, the current zone and the total; the items stay the real amounts; a saved bucket without the
-- fields reads 0; the value of the extras.

local REDGILL, TROUT = 13758, 8365

player_map_id = 1415
fishing_rank = 300
item_prices[REDGILL], item_prices[TROUT] = 10, 30
load_addon()
ns.IsFishingPoleEquipped = function() return true end
traits = { configs = { [1187] = 4711 }, nodes = { [110293] = { activeRank = 1 } } }
fire("TRAIT_CONFIG_LIST_UPDATED")

local Stats = ns.Stats

local function buckets()
    return { session = Stats.GetSession(), zone = Stats.GetCurrentZone(), total = Stats.GetTotal() }
end

test("a saved bucket without the fields reads 0", function()
    local old = { casts = 3, catches = 2, misses = 1, modeTime = 10, castTime = 5, items = {} }
    eq(Stats.GetTalentValue(old), 0, "no value")
    eq(old.talentProcs or 0, 0, "no procs")
end)

test("three procs: two later slots and a merge", function()
    temp_enchant = { enchantID = 265 }
    fish_cast({ { REDGILL, 1 }, { TROUT, 1 } }, nil, nil, { 1, 1 })
    fish_cast({ { REDGILL, 2 } }, nil, nil, { 1 })
    fish_cast({ { TROUT, 1 }, { REDGILL, 1 } }, nil, nil, { 1, 1 })
    fish_cast({ { REDGILL, 1 } }, nil, nil, { 1 })
    for name, bucket in pairs(buckets()) do
        eq(bucket.talentProcs, 3, name .. " procs")
        eq(bucket.talentItems[TROUT], 1, name .. " the extra Trout")
        eq(bucket.talentItems[REDGILL], 2, name .. " the extra Redgill (a slot and a merge)")
        eq(bucket.items[REDGILL], 5, name .. " every Redgill caught")
        eq(bucket.items[TROUT], 2, name .. " every Trout caught")
        eq(Stats.GetTalentValue(bucket), 30 + 2 * 10, name .. " the extras' value")
    end
end)

test("a proc in an unknown state still counts for the player", function()
    temp_enchant = nil
    ns.Fire("FISHING_CAST_START", 7620)
    temp_enchant = { enchantID = 265 } -- put on during the cast
    advance(10)
    loot = { fishing = true, items = { { REDGILL, 2 } } }
    loot_source_quantities = { 1 }
    fire("LOOT_READY")
    loot, loot_source_quantities = nil, {}
    ns.Fire("FISHING_CAST_STOP", 7620)
    advance(2)
    eq(Stats.GetTotal().talentProcs, 4, "counted")
    temp_enchant = nil
end)
