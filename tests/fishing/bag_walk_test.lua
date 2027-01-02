-- Fishing/Bags.lua, Core/Data.lua and Fishing/Action.lua (specs/044-performance, research R6): the search for a fished
-- container asks each slot's item ID and the info of a container only, the slot it finds, and the press that sets only
-- the attributes that differ.

local CONTAINER, SECOND, FISH, UNLISTED = 5523, 7973, 6291, 900001
local slots = {} -- bag -> { slot -> { itemID, count, locked, loot } }
local free, infos, ids = 5, 0, 0

C_Container.GetContainerNumSlots = function() return 16 end
C_Container.GetContainerNumFreeSlots = function(bag) return bag == 0 and free or 0, 0 end
C_Container.GetContainerItemID = function(bag, slot)
    ids = ids + 1
    local item = slots[bag] and slots[bag][slot]
    return item and item.itemID
end
C_Container.GetContainerItemInfo = function(bag, slot)
    infos = infos + 1
    local item = slots[bag] and slots[bag][slot]
    if not item then
        return nil
    end
    return { itemID = item.itemID, stackCount = item.count or 1, isLocked = item.locked or false,
        hasLoot = item.loot, iconFileID = 1 }
end
load_addon()

local Bags = ns.Bags

local function Find()
    infos, ids = 0, 0
    local bag, slot = Bags.FindContainer()
    return bag and bag .. ":" .. slot or "none"
end

local function Box(itemID, more)
    local item = { itemID = itemID, loot = true }
    for key, value in pairs(more or {}) do
        item[key] = value
    end
    return item
end

test("the info is asked for a fished container only", function()
    slots = { [0] = { { itemID = FISH }, { itemID = FISH }, [9] = { itemID = 117 } }, [1] = { { itemID = 118 } } }
    eq(Find(), "none")
    eq(infos, 0, "no container in the bags")
    eq(ids, 5 * 16)
    slots[1][4] = Box(CONTAINER)
    eq(Find(), "1:4")
    eq(infos, 1)
end)

test("the first of two containers, past a locked one and one without loot", function()
    slots = { [0] = { [3] = Box(CONTAINER, { locked = true }), [5] = Box(SECOND) }, [2] = { Box(CONTAINER) } }
    eq(Find(), "0:5")
    slots[0][3].locked = false
    eq(Find(), "0:3")
    slots[0][3].loot = false
    eq(Find(), "0:5")
    slots = { [0] = { [3] = { itemID = CONTAINER }, [4] = { itemID = UNLISTED } } }
    ns.db.fishedItems[UNLISTED] = true
    eq(Find(), "0:3", "without hasLoot the known list decides")
    slots[0][3] = nil
    eq(Find(), "none", "a caught item of no list")
    slots[0][4].loot = true
    eq(Find(), "0:4", "a caught item with loot")
end)

test("a container that moved is found in its new slot", function()
    slots = { [0] = { [2] = Box(CONTAINER) } }
    eq(Find(), "0:2")
    slots = { [3] = { [7] = Box(CONTAINER) } }
    eq(Find(), "3:7")
end)

test("nothing is opened over an open loot window", function()
    slots = { [0] = { Box(CONTAINER) } }
    fire("LOOT_READY")
    eq(Find(), "none")
    fire("LOOT_CLOSED")
    eq(Find(), "0:1")
end)

test("a container left with loot waits for a free slot", function()
    slots = { [0] = { Box(CONTAINER) } }
    free = 0
    Bags.NoteOpenAttempt(0, 1)
    fire("LOOT_READY")
    fire("LOOT_CLOSED")
    advance(1.5)
    eq(Find(), "none", "no free slot")
    free = 1
    eq(Find(), "0:1")
    free = 5
end)

test("a container that did not open is skipped, the next one is not", function()
    slots = { [0] = { Box(SECOND), Box(CONTAINER) } }
    Bags.NoteOpenAttempt(0, 1)
    advance(10)
    eq(Find(), "0:2")
end)

test("a second press with the same bags sets no attribute", function()
    local button = _G.OneKeyFishingButton
    local sets, set = 0, button.SetAttribute
    button.SetAttribute = function(...)
        sets = sets + 1
        return set(...)
    end
    slots = {}
    button.scripts.PreClick(button)
    eq(button:GetAttribute("type"), "spell")
    sets = 0
    button.scripts.PreClick(button)
    eq(sets, 0)
    slots = { [0] = { [2] = Box(CONTAINER) } }
    button.scripts.PreClick(button)
    eq(button:GetAttribute("type"), "item")
    eq(button:GetAttribute("item"), "0 2")
    sets = 0
    button.scripts.PreClick(button)
    eq(sets, 0)
    slots = {}
    button.scripts.PreClick(button)
    eq(button:GetAttribute("type"), "spell")
    eq(button:GetAttribute("item"), nil)
end)
