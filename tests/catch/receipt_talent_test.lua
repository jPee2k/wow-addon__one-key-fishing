-- Receipt.lua (spec 035, FR-004): the value of the Luremaster talent's extra pieces is recorded as a sum of its own,
-- inside the catch's value, and moves with no later price.

local REDGILL, TROUT = 13758, 8365
local wall = 1800000000
time = function() return wall end

player_map_id = 1415
fishing_rank = 300
item_prices[REDGILL], item_prices[TROUT] = 10, 30
load_addon()
advance(3)
ns.IsFishingPoleEquipped = function() return true end
traits = { configs = { [1187] = 4711 }, nodes = { [110293] = { activeRank = 1 } } }
fire("TRAIT_CONFIG_LIST_UPDATED")

local Stats = ns.Stats

local function buckets()
    return { session = Stats.GetSession(), zone = Stats.GetCurrentZone(), total = Stats.GetTotal() }
end

test("the extras' value is recorded apart and stays inside the catch's value", function()
    temp_enchant = { enchantID = 265 }
    fish_cast({ { REDGILL, 1 }, { TROUT, 1 } }, nil, nil, { 1, 1 }) -- the later slot is the talent's: a Trout
    fish_cast({ { REDGILL, 2 } }, nil, nil, { 1 }) -- a merge: one extra Redgill
    for name, bucket in pairs(buckets()) do
        eq(bucket.talentItems[TROUT], 1, name .. " the extra Trout")
        eq(bucket.talentItems[REDGILL], 1, name .. " the extra Redgill")
        eq(bucket.talentWorth, 30 + 10, name .. " talentWorth")
        eq(Stats.GetTalentValue(bucket), 40, name .. " GetTalentValue")
        eq(bucket.worth, 3 * 10 + 30, name .. " every piece is in worth")
        assert(bucket.talentWorth <= bucket.worth, name .. " the extras are part of the value")
    end
end)

test("a later price moves neither sum", function()
    with({ { item_prices, TROUT, 5000 }, { item_prices, REDGILL, 1 } }, function()
        for name, bucket in pairs(buckets()) do
            eq(Stats.GetTalentValue(bucket), 40, name .. " the extras")
            eq(Stats.GetValue(bucket), 60, name .. " the value")
        end
    end)
end)

test("a catch without extras adds nothing to the talent's sum", function()
    temp_enchant = nil
    fish_cast({ { REDGILL, 1 } }, nil, nil, { 1 })
    eq(Stats.GetTalentValue(Stats.GetTotal()), 40, "unchanged")
    eq(Stats.GetValue(Stats.GetTotal()), 70, "the piece is in the value")
end)
