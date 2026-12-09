-- UI/ItemHooks.lua: the item tooltip's Alt+Click hint and the Alt+Click itself, for items the player has only
-- (specs/037-simple-batch research R11, FR-010). The game routes an Alt+Click on a chat link, or on another
-- character's item in a bag addon, like one on a bag item.

local LUCKY_HAT, LURE_HAT, BOOTS = 19972, 259846, 19969

-- The game's item click handler and its hook (the stubs record nothing by themselves).
function HandleModifiedItemClick() end
function hooksecurefunc(name, hook)
    if type(name) ~= "string" then
        return -- a table's function (the catalog's link hook): not this file's subject
    end
    local original = _G[name]
    _G[name] = function(...)
        local result = original(...)
        hook(...)
        return result
    end
end
local alt = false
function IsAltKeyDown() return alt end
function IsShiftKeyDown() return false end
function IsControlKeyDown() return false end

load_addon()
local L = ns.L

local getInstant = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(item)
    local itemID, itemType, subType, _, icon, classID, subclassID = getInstant(item)
    local loc = (itemID == BOOTS and "INVTYPE_FEET") or ((itemID == LUCKY_HAT or itemID == LURE_HAT) and "INVTYPE_HEAD")
    return itemID, itemType, subType, loc or "", icon, classID, subclassID
end
item_stats[LUCKY_HAT] = { ITEM_MOD_FISHING_SHORT = 5 }
item_stats[BOOTS] = { ITEM_MOD_FISHING_SHORT = 5 }
item_stats[LURE_HAT] = { ITEM_MOD_STAMINA_SHORT = 7 }

local ADD = L["OneKeyFishing: Alt+Click to add to fishing gear"]
local REMOVE = L["OneKeyFishing: fishing gear (Alt+Click to remove)"]

local function Lines(itemID)
    show_item_tooltip(GameTooltip, itemID)
    return table.concat(tooltip_lines, "\n")
end

local function Link(itemID)
    return "|cff1eff00|Hitem:" .. itemID .. "::::::::60:::::|h[Item " .. itemID .. "]|h|r"
end

test("the add hint shows for a fishing item the player has, and for a lure hat worn or carried", function()
    bag_items, worn_items = { [LUCKY_HAT] = 1 }, { [LURE_HAT] = true }
    assert(Lines(LUCKY_HAT):find(ADD, 1, true), "a held fishing item")
    assert(Lines(LURE_HAT):find(ADD, 1, true), "a worn lure hat")
    bag_items, worn_items = { [LURE_HAT] = 1 }, {}
    assert(Lines(LURE_HAT):find(ADD, 1, true), "a carried lure hat")
end)

test("no add hint for a fishing item the player does not have (a chat link)", function()
    bag_items, worn_items = {}, {}
    assert(not Lines(BOOTS):find(ADD, 1, true), "boots seen in a link")
    assert(not Lines(LURE_HAT):find(ADD, 1, true), "a lure hat seen in a link")
end)

test("a listed item shows the remove hint, held or not", function()
    bag_items, worn_items = {}, {}
    ns.charDB.gear.items = { BOOTS }
    assert(Lines(BOOTS):find(REMOVE, 1, true), "the remove hint")
    ns.charDB.gear.items = {}
end)

test("an Alt+Click on an item the player does not have adds nothing and says why", function()
    bag_items, worn_items, chat = {}, {}, {}
    alt = true
    HandleModifiedItemClick(Link(BOOTS))
    alt = false
    eq(#ns.charDB.gear.items, 0, "nothing added")
    assert(chat_contains(L["Not in your bags."]), "the reason in chat")
end)

test("an Alt+Click on an item the player has adds it", function()
    bag_items, worn_items, chat = { [BOOTS] = 1 }, {}, {}
    alt = true
    HandleModifiedItemClick(Link(BOOTS))
    alt = false
    eq(ns.charDB.gear.items[1], BOOTS, "added")
    ns.charDB.gear.items = {}
end)
