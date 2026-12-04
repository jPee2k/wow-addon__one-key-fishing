-- Fishing/Bags.lua and Fishing/Action.lua: the worn Wide-Brimmed Fishing Hat puts its lure on the pole through its
-- slot, before the bag lures; its cooldown and a failed use follow the lure rules (specs/037-simple-batch research
-- R4-R6, User Story 2 scenarios 1-6 and 8).

local HAT, NIGHTCRAWLERS = 259846, 6530
local HEAD, MAIN_HAND = 1, 16

fishing_rank = 100
load_addon()
ns.IsFishingPoleEquipped = function() return true end
local Bags, Action = ns.Bags, ns.Action
local BUTTON = OneKeyFishingButton

local readyFired = 0
ns.On("LURE_READY", function() readyFired = readyFired + 1 end)

local function OnCooldown(itemID, remaining, duration)
    duration = duration or 600
    item_cooldowns[itemID] = { now - (duration - remaining), duration }
end

-- The hat worn, a pole in the main hand without a lure, Nightcrawlers in the bags, the lure switch on.
local function Reset()
    flush_timers()
    ns.Fire("MODE_CHANGED", true) -- a new session: nothing skipped
    inventory = { [HEAD] = HAT, [MAIN_HAND] = 6365 }
    worn_items = { [HAT] = true, [6365] = true }
    bag_items = { [NIGHTCRAWLERS] = 5 }
    item_cooldowns, slot_cooldowns, weapon_enchant = {}, {}, false
    ns.db.settings.lure = true
    chat = {}
end

local function Press()
    BUTTON.scripts.PreClick(BUTTON, "LeftButton", true)
end

test("a ready worn hat comes first, used from its slot on the pole (scenario 2.1)", function()
    Reset()
    local kind, slot, itemID = Action.Resolve()
    eq(kind, "hat", "kind")
    eq(slot, HEAD, "the head slot")
    eq(itemID, HAT, "the hat")
    Press()
    eq(BUTTON:GetAttribute("type"), "item", "type")
    eq(BUTTON:GetAttribute("item"), "1", "the slot, never item:259846")
    eq(BUTTON:GetAttribute("target-slot"), MAIN_HAND, "on the pole")
end)

test("a hat on cooldown gives the bag lure, and LURE_READY when it is ready (scenario 2.2)", function()
    Reset()
    OnCooldown(HAT, 300)
    eq(select(2, Action.Resolve()), NIGHTCRAWLERS, "the bag lure")
    eq((Action.Resolve()), "lure", "kind")
    readyFired = 0
    advance(301)
    assert(readyFired >= 1, "LURE_READY after the cooldown")
    eq((Action.Resolve()), "hat", "the hat again")
end)

test("a hat in the bags is never used (scenario 2.3)", function()
    Reset()
    inventory[HEAD], worn_items[HAT] = nil, nil
    bag_items[HAT] = 1
    eq((Action.Resolve()), "lure", "the bag lure")
    Press()
    eq(BUTTON:GetAttribute("item"), "item:" .. NIGHTCRAWLERS, "the item named is the lure")
end)

test("the lure switch off, or a lure on the pole, gives a cast (scenarios 2.4, 2.5)", function()
    Reset()
    ns.db.settings.lure = false
    eq((Action.Resolve()), "cast", "the switch off")
    Reset()
    weapon_enchant = true
    eq((Action.Resolve()), "cast", "a lure on the pole")
end)

test("a use that leaves no lure or cooldown skips the hat until fishing mode is on again (scenario 2.6)", function()
    Reset()
    Press()
    advance(9)
    eq((Action.Resolve()), "lure", "the bag lure")
    assert(chat_contains("until fishing mode is turned on again"), "the failed-lure line")
    local described = table.concat(Bags.DescribeLures(), "\n")
    assert(described:find("worn lure hat 259846: skipped", 1, true), "the report: " .. described)
    ns.Fire("MODE_CHANGED", true)
    eq((Action.Resolve()), "hat", "offered again")
end)

test("a cooldown that started after the press is not a failure", function()
    Reset()
    Press()
    OnCooldown(HAT, 600)
    advance(10)
    eq((Action.Resolve()), "lure", "the bag lure while the hat cools down")
    assert(not chat_contains("until fishing mode is turned on again"), "no failed-lure line")
end)

test("a bag lure ready before the cooling hat gives LURE_READY at its own time (review)", function()
    Reset()
    OnCooldown(HAT, 300)
    OnCooldown(NIGHTCRAWLERS, 20, 60)
    eq((Action.Resolve()), "cast", "both cool down")
    readyFired = 0
    advance(21)
    eq(readyFired, 1, "the bag lure's time, not the hat's")
    eq(select(2, Action.Resolve()), NIGHTCRAWLERS, "the bag lure")
    readyFired = 0
    advance(280)
    eq(readyFired, 1, "then the hat's")
    eq((Action.Resolve()), "hat", "the hat again")
end)

-- Seen 2026-12-04: an item with a use is on a 30 s cooldown after it is put on, which only its slot shows
-- (C_Container.GetItemCooldown by ID gives 0); the gear swap of fishing mode puts the hat on.
test("the hat just put on: the key waits for it and spends no bag lure, then uses it", function()
    Reset()
    slot_cooldowns[HEAD] = { now, 30 }
    eq((Action.Resolve()), "cast", "no bag lure while the hat is being put on")
    Press()
    eq(BUTTON:GetAttribute("type"), "spell", "a cast")
    readyFired = 0
    advance(31)
    eq(readyFired, 1, "LURE_READY when the hat is ready")
    eq((Action.Resolve()), "hat", "the hat")
    Press()
    eq(BUTTON:GetAttribute("item"), "1", "the hat's use, from its slot")
    weapon_enchant = true -- its lure landed
    advance(9)
    Action.Resolve()
    assert(not chat_contains("until fishing mode is turned on again"), "never skipped for the session")
end)

test("the hat's use cooldown, read from its slot, still gives the bag lure", function()
    Reset()
    slot_cooldowns[HEAD] = { now - 60, 600 }
    eq(select(2, Action.Resolve()), NIGHTCRAWLERS, "the bag lure")
    local described = table.concat(Bags.DescribeLures(), "\n")
    assert(described:find("worn lure hat 259846: cooldown 540 s", 1, true), "the report: " .. described)
end)

test("a skill rise with the hat skipped raises no error", function()
    Reset()
    Press()
    advance(9)
    Action.Resolve()
    fishing_rank = 150
    fire("SKILL_LINES_CHANGED")
    fishing_rank = 100
end)

test("the report has the worn hat's line: ready or cooling", function()
    Reset()
    local described = table.concat(Bags.DescribeLures(), "\n")
    assert(described:find("worn lure hat 259846: ready", 1, true), "ready: " .. described)
    OnCooldown(HAT, 300)
    described = table.concat(Bags.DescribeLures(), "\n")
    assert(described:find("worn lure hat 259846: cooldown 300 s", 1, true), "cooling: " .. described)
end)

-- The Luremaster notice with the hat worn (FR-020) stays proven by tests/fishing/luremaster_notice_test.lua.
