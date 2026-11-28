-- The sort of a catch's loot slots (spec 028, FR-005 to FR-008, research P5): the base at its source quantity, a
-- merge to the talent, later slots by the lure, the camp mask and the item's kind; quest items outside the sort.

local TREE, NODE, HUT = 1187, 110293, 1280342
player_map_id = 1415
fishing_rank = 300

load_addon()
local Luremaster = ns.Luremaster
ns.IsFishingPoleEquipped = function() return true end
traits = { configs = { [TREE] = 4711 }, nodes = { [NODE] = { activeRank = 1 } } }
fire("TRAIT_CONFIG_LIST_UPDATED")

local function hut(on)
    auras = on and { [HUT] = { expirationTime = GetTime() + 3600, duration = 3600 } } or {}
    fire("UNIT_AURA", "player")
end

-- A cast with the lure (an enchant ID or nil) and the Hut on or off; returns its ID, the cast still running.
local function cast(lure, withHut)
    temp_enchant = lure and { enchantID = lure } or nil
    hut(withHut)
    ns.Fire("FISHING_CAST_START", 7620)
    return ns.GetFishingCastID()
end

local function finish()
    ns.Fire("FISHING_CAST_STOP", 7620)
    advance(2)
end

local function item(itemID, quantity, source)
    return { itemID = itemID, quantity = quantity or 1, sourceQuantity = source }
end

local function sides(sorted, count)
    local out = {}
    for i = 1, count do
        if sorted.base[i] then
            out[i] = "base"
        elseif sorted.camp[i] then
            out[i] = "camp"
        elseif sorted.talent[i] then
            out[i] = "talent"
        else
            out[i] = "none"
        end
    end
    return table.concat(out, " ")
end

test("one slot: the base at its source quantity", function()
    local id = cast(265, false)
    local sorted = Luremaster.Sort({ item(13758, 1, 1) }, id)
    eq(sorted.base[1], 1, "one piece")
    eq(sorted.procs, 0, "no proc")
    finish()
end)

test("a merge: the base at the source's quantity, the rest the talent's", function()
    local id = cast(265, false)
    local sorted = Luremaster.Sort({ item(13758, 2, 1) }, id)
    eq(sorted.base[1], 1, "the base piece")
    eq(sorted.talent[1], 1, "the merged piece")
    eq(sorted.procs, 1, "a proc")
    finish()
end)

test("a stack by nature stays whole in the base", function()
    local id = cast(265, false)
    local sorted = Luremaster.Sort({ item(13422, 3, 3) }, id)
    eq(sorted.base[1], 3, "Stonescale Eel x3")
    eq(sorted.talent[1], nil, "no merge")
    finish()
end)

test("no source quantity: the slot's quantity is the base", function()
    local id = cast(265, false)
    local sorted = Luremaster.Sort({ item(13758, 2) }, id)
    eq(sorted.base[1], 2, "the whole slot")
    eq(sorted.procs, 0, "no proc seen")
    finish()
end)

test("no lure: every later slot is the camp's", function()
    local id = cast(nil, true)
    eq(sides(Luremaster.Sort({ item(13758, 1, 1), item(2772, 1, 1) }, id), 2), "base camp", "the Hut's ore")
    finish()
    id = cast(nil, true)
    eq(sides(Luremaster.Sort({ item(13758, 1, 1), item(8365, 1, 1) }, id), 2), "base camp", "a fish without a lure")
    finish()
end)

test("a lure and no camp: every later slot is the talent's, with its quantity", function()
    local id = cast(265, false)
    local sorted = Luremaster.Sort({ item(13758, 1, 1), item(2772, 1, 1) }, id)
    eq(sides(sorted, 2), "base talent", "even a reagent")
    eq(sorted.talent[2], 1, "its pieces")
    finish()
    id = cast(8773, false)
    sorted = Luremaster.Sort({ item(13758, 1, 1), item(8365, 2, 2) }, id)
    eq(sorted.talent[2], 2, "a second slot of two")
    finish()
end)

test("a lure and the Hut: the second slot by its kind", function()
    for _, case in ipairs({
        { 8365, "talent", "a fish" }, { 13882, "talent", "a trophy" }, { 7973, "talent", "a container" },
        { 6149, "talent", "a potion" }, { 6645, "camp", "a Bloated fish" }, { 2772, "camp", "a reagent" },
        { 288206, "camp", "an other item" },
    }) do
        local id = cast(265, true)
        eq(sides(Luremaster.Sort({ item(13758, 1, 1), item(case[1], 1, 1) }, id), 2), "base " .. case[2], case[3])
        finish()
    end
    local id = cast(265, true)
    local sorted = Luremaster.Sort({ item(13758, 1, 1), item(4338, 2, 2) }, id)
    eq(sides(sorted, 2), "base camp", "a cloth stack")
    finish()
end)

test("three slots under a lure and the Hut: base, talent, camp", function()
    local id = cast(265, true)
    local sorted = Luremaster.Sort({ item(6149, 1, 1), item(13758, 1, 1), item(6647, 1, 1) }, id)
    eq(sides(sorted, 3), "base talent camp", "Greater Mana Potion, Raw Redgill, a Bloated catfish")
    finish()
end)

test("a merge under the Hut stays the talent's", function()
    local id = cast(265, true)
    local sorted = Luremaster.Sort({ item(13758, 2, 1), item(3577, 1, 1) }, id)
    eq(sorted.base[1], 1, "the base piece")
    eq(sorted.talent[1], 1, "the merge")
    eq(sorted.camp[2], true, "the Gold Bar")
    finish()
end)

test("an unknown lure or camp state is sorted as a lure and a camp", function()
    -- The lure put on during the cast: unknown.
    local id = cast(nil, false)
    temp_enchant = { enchantID = 265 }
    local sorted = Luremaster.Sort({ item(13758, 1, 1), item(2772, 1, 1), item(8365, 1, 1) }, id)
    eq(sides(sorted, 3), "base camp talent", "each later slot by its kind: the ore the camp's, the fish the talent's")
    finish()
    id = cast(nil, false)
    temp_enchant = { enchantID = 265 }
    sorted = Luremaster.Sort({ item(13758, 1, 1), item(8365, 1, 1), item(6358, 1, 1) }, id)
    eq(sides(sorted, 3), "base talent camp", "the talent has one extra at most")
    finish()
    id = cast(nil, false)
    temp_enchant = { enchantID = 265 }
    sorted = Luremaster.Sort({ item(13758, 2, 1), item(8365, 1, 1) }, id)
    eq(sorted.talent[1], 1, "a merge is the talent's extra")
    eq(sorted.camp[2], true, "so a later fish is the camp's")
    finish()
    id = cast(nil, false)
    temp_enchant = { enchantID = 265 }
    eq(sides(Luremaster.Sort({ item(13758, 1, 1), item(8365, 1, 1) }, id), 2), "base talent", "a fish")
    finish()
    -- The Hut came during the cast: the camp state unknown.
    id = cast(265, false)
    hut(true)
    eq(sides(Luremaster.Sort({ item(13758, 1, 1), item(2772, 1, 1) }, id), 2), "base camp", "a reagent")
    finish()
end)

test("quest items are outside the sort; the next slot is the base", function()
    local id = cast(265, false)
    local sorted = Luremaster.Sort({ item(6718, 1, 1), item(13758, 1, 1), item(8365, 1, 1) }, id)
    eq(sides(sorted, 3), "none base talent", "Electropeller, then the base, then the talent's")
    finish()
    id = cast(265, false)
    sorted = Luremaster.Sort({ item(13758, 1, 1), item(6718, 1, 1) }, id)
    eq(sides(sorted, 2), "base none", "a quest item second")
    eq(sorted.procs, 0, "no proc")
    finish()
end)

test("a quest fish of class 15 (the quest kind by ID) is outside the sort too", function()
    item_classes[19805] = { 15, 0 } -- Keefer's Angelfish: of the Miscellaneous class in game
    local id = cast(265, false)
    local sorted = Luremaster.Sort({ item(19805, 1, 1), item(13758, 1, 1) }, id)
    eq(sides(sorted, 2), "none base", "the water's fish is the base, not the talent's")
    eq(sorted.procs, 0, "no proc")
    finish()
    item_classes[19805] = nil
end)

test("under a lure and the Hut, an item the client does not know yet is the talent's", function()
    unknown_items[250001] = true -- a hidden item: no class, not in ItemKinds
    local id = cast(265, true)
    local sorted = Luremaster.Sort({ item(13758, 1, 1), item(250001, 1, 1) }, id)
    eq(sides(sorted, 2), "base talent", "a new fish of the water, not a camp's reagent")
    finish()
    unknown_items[250001] = nil
    hut(false)
end)

test("rank 0 read from the tree: nothing is the talent's", function()
    traits = { configs = { [TREE] = 4711 }, nodes = { [NODE] = { activeRank = 0 } } }
    fire("TRAIT_CONFIG_LIST_UPDATED")
    local id = cast(265, false)
    local sorted = Luremaster.Sort({ item(13758, 2, 1), item(8365, 1, 1) }, id)
    eq(sorted.base[1], 2, "the stack whole")
    eq(sides(sorted, 2), "base camp", "a later slot the camp's")
    eq(sorted.procs, 0, "no proc")
    finish()
    traits = { configs = { [TREE] = 4711 }, nodes = { [NODE] = { activeRank = 1 } } }
    fire("TRAIT_CONFIG_LIST_UPDATED")
end)

test("no lure: the stack whole in the base", function()
    local id = cast(nil, false)
    local sorted = Luremaster.Sort({ item(13758, 2, 1) }, id)
    eq(sorted.base[1], 2, "no merge without a lure")
    eq(sorted.procs, 0, "no proc")
    finish()
end)

test("the same cast asked twice gives the same table", function()
    local id = cast(265, false)
    local items = { item(13758, 1, 1), item(8365, 1, 1) }
    local first = Luremaster.Sort(items, id)
    temp_enchant = nil
    eq(Luremaster.Sort(items, id), first, "one answer for Stats and CatchDB")
    finish()
end)
