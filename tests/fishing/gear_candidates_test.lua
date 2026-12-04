-- Fishing/Gear.lua: the fishing gear the player carries or wears ("Your items" of the gear page), "Add all", the
-- items whose slot an earlier item takes, the missing items named, and Alt+Click only for items the player has
-- (specs/037-simple-batch research R7, R9-R11; User Story 1 scenarios 1, 2, 4, 8-10).

local POLE_A, POLE_B = 6365, 6366 -- Strong, Darkwood
local LUCKY_HAT, LURE_HAT, BOOTS, PLAIN_HAT = 19972, 259846, 19969, 99101
local TRINKET_1, TRINKET_2, TRINKET_3 = 99201, 99202, 99203

fishing_rank = 300
load_addon()

local Gear = ns.Gear
local L = ns.L
local POLE = ns.GameData.FishingPoleClass

-- The client's slot names (the equip locations' global strings).
INVTYPE_HEAD, INVTYPE_FEET, INVTYPE_TRINKET, INVTYPE_2HWEAPON = "Head", "Feet", "Trinket", "Two-Hand"

local equipLocs = {
    [POLE_A] = "INVTYPE_2HWEAPON", [POLE_B] = "INVTYPE_2HWEAPON",
    [LUCKY_HAT] = "INVTYPE_HEAD", [LURE_HAT] = "INVTYPE_HEAD", [PLAIN_HAT] = "INVTYPE_HEAD", [BOOTS] = "INVTYPE_FEET",
    [TRINKET_1] = "INVTYPE_TRINKET", [TRINKET_2] = "INVTYPE_TRINKET", [TRINKET_3] = "INVTYPE_TRINKET",
}
local getInstant = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(item)
    local itemID, itemType, subType, equipLoc, icon, classID, subclassID = getInstant(item)
    return itemID, itemType, subType, equipLocs[itemID] or equipLoc, icon, classID, subclassID
end
item_classes[POLE_A] = { POLE.classID, POLE.subclassID }
item_classes[POLE_B] = { POLE.classID, POLE.subclassID }
for _, itemID in ipairs({ POLE_A, POLE_B, LUCKY_HAT, BOOTS, TRINKET_1, TRINKET_2, TRINKET_3 }) do
    item_stats[itemID] = { ITEM_MOD_FISHING_SHORT = itemID == POLE_B and 15 or 5 }
end
item_stats[LURE_HAT] = { ITEM_MOD_STAMINA_SHORT = 7, ITEM_MOD_SPIRIT_SHORT = 6 }
item_stats[PLAIN_HAT] = { ITEM_MOD_STAMINA_SHORT = 4 }

-- Bag 0 holds `bags`; bag_items counts them (C_Item.GetItemCount).
local bags = {}
local function Carry(list)
    bags, bag_items = list, {}
    for _, itemID in ipairs(list) do
        bag_items[itemID] = (bag_items[itemID] or 0) + 1
    end
end
C_Container.GetContainerNumSlots = function(bag)
    return bag == 0 and #bags or 0
end
C_Container.GetContainerItemInfo = function(bag, slot)
    return bag == 0 and bags[slot] and { itemID = bags[slot], stackCount = 1 } or nil
end

-- Worn items: the slot and IsEquippedItem.
local function Wear(slots)
    inventory, worn_items = {}, {}
    for slot, itemID in pairs(slots) do
        inventory[slot] = itemID
        worn_items[itemID] = true
    end
end

local function Reset()
    flush_timers() -- the wait of an earlier test's swap
    Carry({})
    Wear({})
    ns.charDB.gear.items, ns.charDB.gear.pole = {}, nil
    chat = {}
end

local function IDs(list)
    local ids = {}
    for _, entry in ipairs(list) do
        table.insert(ids, entry.itemID)
    end
    return table.concat(ids, ",")
end

test("Your items: the poles, the items with a bonus and the lure hat, from the bags and the worn slots", function()
    Reset()
    Carry({ PLAIN_HAT, LUCKY_HAT, POLE_A, BOOTS, LUCKY_HAT })
    Wear({ [1] = LURE_HAT, [16] = POLE_B })
    local list = Gear.Candidates()
    eq(IDs(list), table.concat({ POLE_B, POLE_A, LUCKY_HAT, LURE_HAT, BOOTS }, ","),
        "poles first, then by slot, then by bonus; one entry per item; no plain hat")
    local byID = {}
    for _, entry in ipairs(list) do
        byID[entry.itemID] = entry
    end
    eq(byID[POLE_B].kind, "pole", "a pole")
    eq(byID[POLE_B].worn, true, "the pole in the main hand is worn")
    eq(byID[LUCKY_HAT].kind, "item", "an item with a bonus")
    eq(byID[LUCKY_HAT].bonus, 5, "its bonus")
    eq(byID[LUCKY_HAT].slotName, "Head", "its slot")
    eq(byID[LURE_HAT].kind, "hat", "the lure hat")
    eq(byID[LURE_HAT].bonus, 0, "no constant bonus")
    eq(byID[LURE_HAT].worn, true, "worn")
end)

test("Your items leaves out the listed items and the chosen pole", function()
    Reset()
    Carry({ POLE_A, POLE_B, LUCKY_HAT, BOOTS })
    ns.charDB.gear.items, ns.charDB.gear.pole = { BOOTS }, POLE_A
    eq(IDs(Gear.Candidates()), table.concat({ POLE_B, LUCKY_HAT }, ","), "no boots, no chosen pole")
end)

test("Add all lists every item but the poles, once (scenario 1.4)", function()
    Reset()
    Carry({ LUCKY_HAT, BOOTS, TRINKET_1, POLE_A, POLE_B })
    ns.charDB.gear.items = { TRINKET_1 }
    local fired = 0
    ns.On("GEAR_LIST_CHANGED", function() fired = fired + 1 end)
    eq(Gear.AddAll(), 2, "two added")
    eq(table.concat(ns.charDB.gear.items, ","), table.concat({ TRINKET_1, LUCKY_HAT, BOOTS }, ","), "the list")
    eq(ns.charDB.gear.pole, nil, "no pole chosen")
    eq(fired, 1, "one GEAR_LIST_CHANGED")
    eq(Gear.AddAll(), 0, "nothing more")
    eq(fired, 1, "no message for nothing")
end)

test("a second head item is blocked by the first, and free again when the first goes (scenario 1.8)", function()
    Reset()
    Carry({ LUCKY_HAT, LURE_HAT })
    ns.charDB.gear.items = { LUCKY_HAT, LURE_HAT }
    eq(Gear.Conflicts()[LURE_HAT], LUCKY_HAT, "the Wide-Brimmed Fishing Hat's slot is taken by the Lucky Fishing Hat")
    eq(Gear.Conflicts()[LUCKY_HAT], nil, "the first is worn")
    Gear.RemoveItem(LUCKY_HAT)
    eq(Gear.Conflicts()[LURE_HAT], nil, "free again")
end)

test("a missing item takes no slot", function()
    Reset()
    Carry({ LURE_HAT })
    ns.charDB.gear.items = { LUCKY_HAT, LURE_HAT }
    eq(Gear.Conflicts()[LURE_HAT], nil, "the Lucky Fishing Hat is not held: the lure hat is worn")
end)

test("a third trinket is blocked by the one planned in the last trinket slot", function()
    Reset()
    Carry({ TRINKET_1, TRINKET_2, TRINKET_3 })
    ns.charDB.gear.items = { TRINKET_1, TRINKET_2, TRINKET_3 }
    local conflicts = Gear.Conflicts()
    eq(conflicts[TRINKET_1], nil, "slot 13")
    eq(conflicts[TRINKET_2], nil, "slot 14")
    eq(conflicts[TRINKET_3], TRINKET_2, "taken by the trinket of slot 14")
end)

test("fishing mode names the missing items (scenario 1.9)", function()
    Reset()
    Carry({ POLE_A, BOOTS })
    ns.charDB.gear.items = { LUCKY_HAT, BOOTS }
    Gear.Equip()
    local link = select(2, C_Item.GetItemInfo(LUCKY_HAT))
    assert(chat_contains(L["Not in your bags: %s"]:format(link)), "the line names the Lucky Fishing Hat")
end)

-- Seen 2026-12-04: an item neither in the bags nor worn was named "item:19972" on the first entry.
test("the missing items' line waits for an item the client has not loaded, and names it", function()
    Reset()
    Carry({ POLE_A })
    ns.charDB.gear.items = { LUCKY_HAT }
    item_info_missing[LUCKY_HAT], item_load_requests = true, {}
    Gear.Equip()
    eq(chat_count(L["Not in your bags: %s"]:format("")), 0, "no line before the item came")
    eq(item_load_requests[1], LUCKY_HAT, "the item asked for")
    item_info_missing[LUCKY_HAT] = nil
    item_loaded(LUCKY_HAT, true)
    local link = select(2, C_Item.GetItemInfo(LUCKY_HAT))
    assert(chat_contains(L["Not in your bags: %s"]:format(link)), "the line names it once it has come")
    flush_timers()
    eq(chat_count(L["Not in your bags: %s"]:format("")), 1, "one line, not a second at the wait's end")
end)

test("an item the client never loads is named by its ID after the wait", function()
    Reset()
    Carry({ POLE_A })
    ns.charDB.gear.items = { LUCKY_HAT }
    item_info_missing[LUCKY_HAT] = true
    Gear.Equip()
    eq(chat_count(L["Not in your bags: %s"]:format("")), 0, "waiting")
    flush_timers()
    assert(chat_contains(L["Not in your bags: %s"]:format("item:" .. LUCKY_HAT)), "named by its ID")
    item_info_missing[LUCKY_HAT] = nil
end)

test("Alt+Click adds only an item the player has, and removes a listed one anywhere (scenario 1.10)", function()
    Reset()
    local ok, message = Gear.ToggleItem(LUCKY_HAT)
    eq(ok, false, "not held: refused")
    eq(message, L["Not in your bags."], "the reason")
    eq(#ns.charDB.gear.items, 0, "nothing added")
    Carry({ LUCKY_HAT })
    eq((Gear.ToggleItem(LUCKY_HAT)), true, "held: added")
    eq(ns.charDB.gear.items[1], LUCKY_HAT, "listed")
    Carry({})
    eq((Gear.ToggleItem(LUCKY_HAT)), true, "listed but not held: removed")
    eq(#ns.charDB.gear.items, 0, "gone")
    ns.charDB.gear.pole = POLE_A
    eq((Gear.ToggleItem(POLE_A)), true, "the chosen pole, not held: cleared")
    eq(ns.charDB.gear.pole, nil, "automatic again")
end)

test("the player has an item in the bags or worn", function()
    Reset()
    eq(Gear.Has(BOOTS), false, "nowhere")
    Carry({ BOOTS })
    eq(Gear.Has(BOOTS), true, "in the bags")
    Reset()
    Wear({ [8] = BOOTS })
    eq(Gear.Has(BOOTS), true, "worn")
end)
