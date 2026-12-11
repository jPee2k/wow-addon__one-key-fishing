-- Contest/Progress.lua Checklist, RareHeld, Winners (spec 025, data-model "The checklist", FR-016): the four rows
-- skill, pole, lure and bags, ok and failing, each failing row with its advice (225 named for the skill); the rare
-- contest fish in the bags.

local TASTY = 19807
fishing_rank = 150
local function cell(c)
    return { c = c, m = 0, t = c * 10, k = 2, px = 150 * c, py = 350 * c, i = { [TASTY] = { c, c } } }
end
load_addon(function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {
        ["1434:2:13"] = cell(40), -- from skill 150
        ["1434:3:13"] = cell(40),
    } }
end)
local Contest, L = ns.Contest, ns.L

local function rows()
    local byKey = {}
    for _, row in ipairs(Contest.Checklist()) do
        byKey[row.key] = row
    end
    return byKey
end

local function freeSlots(n)
    return { { C_Container, "GetContainerNumFreeSlots", function(bag) return bag == 0 and n or 0, 0 end } }
end

test("everything ready but the skill under 225", function()
    with(freeSlots(10), function()
        ns.IsFishingPoleEquipped = function() return true end
        weapon_enchant = true
        local list = rows()
        eq(#Contest.Checklist(), 4, "four rows")
        eq(list.skill.ok, true, "150 reaches the lowest spot's 150")
        eq(list.skill.text, L["Fishing skill %d"]:format(150), "the rank")
        eq(list.skill.advice, L["Fishing %d or more keeps the fish from escaping."]:format(225), "225 advised")
        eq(list.pole.ok, true, "a pole")
        eq(list.pole.advice, nil, "no advice")
        eq(list.lure.ok, true, "a lure on the pole")
        eq(list.bags.ok, true, "10 free slots")
        eq(list.bags.text, L["Free bag slots: %d"]:format(10), "the count")
        eq(list.lure.text, L["Lures: %d"]:format(0), "a lure on the pole, none in the bags")
    end)
end)

test("each row failing, with its advice", function()
    with(freeSlots(3), function()
        fishing_rank = 100
        ns.IsFishingPoleEquipped = function() return false end
        ns.Gear.FindBestPole = function() return nil end
        weapon_enchant = false
        local list = rows()
        eq(list.skill.ok, false, "100 is under the lowest spot's 150")
        eq(list.pole.ok, false, "no pole")
        eq(list.pole.advice, L["Buy a fishing pole from a fishing supplier"], "its advice")
        eq(list.lure.ok, false, "no lure")
        eq(list.lure.advice, L["Bring lures: they raise the catch"], "its advice")
        eq(list.bags.ok, false, "3 free slots")
        eq(list.bags.advice, L["Free at least %d bag slots"]:format(4), "its advice")
    end)
end)

test("a lure hat in the bags or worn counts (spec 037; review 2026-12-11)", function()
    weapon_enchant = false
    local HAT = 259846
    bag_items[HAT] = 1
    eq(rows().lure.ok, true, "in the bags")
    bag_items[HAT] = nil
    eq(rows().lure.ok, false, "none")
    worn_items[HAT] = true
    eq(rows().lure.ok, true, "worn")
    worn_items[HAT] = nil
end)

test("a lure in the bags counts; at 225 no skill advice", function()
    fishing_rank = 230
    bag_items[6530] = 5 -- Nightcrawlers
    bag_items[6532] = 2 -- Bright Baubles
    local list = rows()
    eq(list.lure.ok, true, "in the bags")
    eq(list.lure.text, L["Lures: %d"]:format(7), "every piece counted (author's check 2026-12-11)")
    eq(list.skill.advice, nil, "no advice at 230")
    bag_items[6530], bag_items[6532] = nil, nil
end)

test("RareHeld: the rare contest fish in the bags with Fishbot's reward", function()
    bag_items[19805], bag_items[19808] = 1, 2
    local held = Contest.RareHeld()
    eq(#held, 2, "two kinds")
    eq(held[1].itemID, 19805, "by item ID")
    eq(held[1].reward, 19972, "its reward")
    eq(held[2].count, 2, "count")
    eq(held[2].reward, false, "no reward for 19808")
    eq(Contest.Winners(), 0, "no clock: no winners")
end)
