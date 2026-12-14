-- UI/Settings.lua, the settings pages: right from their first view (spec 007, User Story 1).
-- The Settings panel shows a page with SetParent + Show (Blizzard_SettingsPanel.lua DisplayLayout); a page that is
-- still shown from its creation gets no OnShow there. The test shows the pages the same way.

-- The game's tooltip refuses an item without an ID; the test's tooltip does the same.
local tooltipItems, tooltipLines = {}, {}
GameTooltip = {
    SetOwner = function() tooltipLines = {} end,
    GetOwner = function() end,
    SetItemByID = function(_, itemID)
        assert(itemID, "Usage: GameTooltip:SetItemByID(itemID)")
        table.insert(tooltipItems, itemID)
    end,
    Show = function() end,
    Hide = function() end,
    AddLine = function(_, text) table.insert(tooltipLines, text) end,
    AddDoubleLine = function() end,
}

load_addon()
local L = ns.L
local page = assert(settings_pages[L["Fishing gear"]], "the Fishing gear page is registered")
local main = assert(settings_pages["OneKeyFishing"], "the main page is registered")

test("the pages wait hidden for the panel, which shows them", function()
    assert(not page:IsShown() and not main:IsShown(), "hidden after creation")
    page:Show()
end)

-- Shown for the player: the frame and every parent up to the page.
local function visible(frame)
    while frame and frame ~= page do
        if not frame:IsShown() then
            return false
        end
        frame = frame.parent
    end
    return frame == page
end

-- The items of the page (specs/037-simple-batch research R8): a pole, the Lucky Fishing Hat, the Wide-Brimmed
-- Fishing Hat (a lure hat) and Nat Pagle's boots, with their slots and bonuses; bag 0 holds `bags`.
local POLE_A, LUCKY_HAT, LURE_HAT, BOOTS = 6365, 19972, 259846, 19969
local POLE = ns.GameData.FishingPoleClass
INVTYPE_HEAD, INVTYPE_FEET, INVTYPE_2HWEAPON = "Head", "Feet", "Two-Hand"
local equipLocs = { [POLE_A] = "INVTYPE_2HWEAPON", [LUCKY_HAT] = "INVTYPE_HEAD", [LURE_HAT] = "INVTYPE_HEAD",
    [BOOTS] = "INVTYPE_FEET" }
local getInstant = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(item)
    local itemID, itemType, subType, equipLoc, icon, classID, subclassID = getInstant(item)
    if itemID and itemID >= 30000 and itemID < 30100 then
        equipLoc = "INVTYPE_FEET" -- the many boots of the long list
    end
    return itemID, itemType, subType, equipLocs[itemID] or equipLoc, icon, classID, subclassID
end
item_classes[POLE_A] = { POLE.classID, POLE.subclassID }
for _, itemID in ipairs({ POLE_A, LUCKY_HAT, BOOTS }) do
    item_stats[itemID] = { ITEM_MOD_FISHING_SHORT = 5 }
end
item_stats[LURE_HAT] = { ITEM_MOD_STAMINA_SHORT = 7 }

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

-- The rows the two lists show now, made as the game makes the rows in sight.
local function gearRows()
    return list_rows(page.gearList)
end
local function ownRows()
    return list_rows(page.ownList)
end
local function rowOf(rows, itemID)
    for _, row in ipairs(rows) do
        if row.itemID == itemID then
            return row
        end
    end
end
test("an empty gear list shows no row and says so, on the first view", function()
    eq(#ns.charDB.gear.items, 0, "no extra gear")
    eq(#gearRows(), 0, "rows")
    assert(visible(find_frame(L["No items yet."], page)), "the empty text is shown")
    eq(#ownRows(), 0, "nothing carried")
    assert(visible(find_frame(L["No fishing gear in your bags."], page)), "the empty text of Your items")
end)

test("the advice names Your items, and the page has no Find fishing items button (R16)", function()
    local advice = L["Add an item from Your items above, or Alt+Click it in your bags when this window is closed."]
        .. "\n" .. L["Alt+Click it again to remove it. You can also type an item's name."]
    assert(visible(find_frame(advice, page)), "the two advice lines")
    eq(find_frame("Find fishing items", page), nil, "no search button")
end)

test("added items get one row each with a tooltip, without switching pages", function()
    table.insert(ns.charDB.gear.items, 10001)
    table.insert(ns.charDB.gear.items, 10002)
    ns.Fire("GEAR_LIST_CHANGED")
    local rows = gearRows()
    eq(#rows, 2, "rows")
    assert(not visible(find_frame(L["No items yet."], page)), "the empty text is hidden")
    for _, row in ipairs(rows) do
        row.scripts.OnEnter(row)
    end
    eq(#tooltipItems, 2, "a tooltip for each row")
end)

test("a row's Remove takes its item off the list", function()
    local row = rowOf(gearRows(), 10001)
    row.button.scripts.OnClick(row.button, "LeftButton")
    eq(#gearRows(), 1, "rows")
    eq(ns.charDB.gear.items[1], 10002, "the other stays")
    ns.Gear.RemoveItem(10002)
end)

test("Your items shows the carried poles and fishing gear with their bonus and slot (scenario 1.1)", function()
    Carry({ LUCKY_HAT, LURE_HAT, POLE_A, BOOTS })
    fire("BAG_UPDATE_DELAYED")
    local rows = ownRows()
    eq(#rows, 4, "a row per item")
    eq(rows[1].itemID, POLE_A, "the pole first")
    local lucky, hat, boots = rowOf(rows, LUCKY_HAT), rowOf(rows, LURE_HAT), rowOf(rows, BOOTS)
    eq(lucky.bonus:GetText(), "+5", "the bonus")
    eq(lucky.slot:GetText(), "Head", "the slot")
    eq(hat.bonus:GetText(), L["Lure hat"], "the lure hat")
    eq(boots.slot:GetText(), "Feet", "the boots' slot")
    eq(lucky.button:GetText(), L["Add"], "the row's button")
    assert(not visible(find_frame(L["No fishing gear in your bags."], page)), "the empty text is hidden")
end)

test("Add on an item lists it, and on a pole makes it the chosen pole (scenario 1.2)", function()
    local row = rowOf(ownRows(), LUCKY_HAT)
    row.button.scripts.OnClick(row.button, "LeftButton")
    eq(ns.charDB.gear.items[1], LUCKY_HAT, "listed")
    eq(rowOf(ownRows(), LUCKY_HAT), nil, "it leaves Your items")
    assert(rowOf(gearRows(), LUCKY_HAT), "and shows in the gear list")
    row = rowOf(ownRows(), POLE_A)
    row.button.scripts.OnClick(row.button, "LeftButton")
    eq(ns.charDB.gear.pole, POLE_A, "the chosen pole")
    eq(rowOf(ownRows(), POLE_A), nil, "the chosen pole leaves Your items")
end)

test("Add all lists the rest but the poles and says how many (scenario 1.4)", function()
    click(L["Add all"], page)
    eq(table.concat(ns.charDB.gear.items, ","), table.concat({ LUCKY_HAT, LURE_HAT, BOOTS }, ","), "the list")
    assert(find_frame("|cff55ff55" .. L["Added %d item(s)."]:format(2) .. "|r", page), "the status line")
    click(L["Add all"], page)
    assert(find_frame("|cffff5555" .. L["No new items with a fishing bonus found."] .. "|r", page), "nothing more")
end)

test("a second head item is greyed with the item that takes its slot (scenario 1.8)", function()
    local hat = rowOf(gearRows(), LURE_HAT)
    local name = C_Item.GetItemInfo(LUCKY_HAT)
    eq(hat.slot:GetText(), L["Slot taken by %s"]:format(name), "the slot column")
    eq(hat.name.textColor[1], 0.5, "greyed")
    eq(hat.icon.desaturated, true, "the icon greyed")
    -- The column cuts a long name (seen 2026-12-04): the tooltip names the item that takes the slot in full.
    hat.scripts.OnEnter(hat)
    eq(tooltipLines[#tooltipLines], L["Slot taken by %s"]:format(ns.ItemDisplay(LUCKY_HAT)), "the tooltip")
    local lucky = rowOf(gearRows(), LUCKY_HAT)
    lucky.scripts.OnEnter(lucky)
    for _, line in ipairs(tooltipLines) do
        assert(not tostring(line):find(L["Slot taken by %s"]:format(""), 1, true), "no such line on a free row")
    end
    eq(lucky.slot:GetText(), "Head", "the first hat keeps its slot")
    eq(lucky.name.textColor[1], 1, "not greyed")
    lucky.button.scripts.OnClick(lucky.button, "LeftButton")
    hat = rowOf(gearRows(), LURE_HAT)
    eq(hat.slot:GetText(), "Head", "free again")
    eq(hat.icon.desaturated, false, "the icon in colour")
end)

test("the bags and the worn items redraw Your items while the page is shown (R8)", function()
    ns.charDB.gear.items, ns.charDB.gear.pole = {}, nil
    ns.Fire("GEAR_LIST_CHANGED")
    Carry({})
    fire("BAG_UPDATE_DELAYED")
    eq(#ownRows(), 0, "nothing carried")
    inventory, worn_items = { [8] = BOOTS }, { [BOOTS] = true }
    fire("PLAYER_EQUIPMENT_CHANGED", 8, false)
    eq(ownRows()[1] and ownRows()[1].itemID, BOOTS, "the worn boots")
    inventory, worn_items = {}, {}
    -- An item the client does not know yet joins once its data comes.
    local late = 30099
    unknown_items[late] = true
    item_stats[late] = { ITEM_MOD_FISHING_SHORT = 3 }
    Carry({ late })
    fire("BAG_UPDATE_DELAYED")
    eq(#ownRows(), 0, "not known yet")
    item_loaded(late, true)
    fire("GET_ITEM_INFO_RECEIVED", late, true)
    eq(ownRows()[1] and ownRows()[1].itemID, late, "listed once known")
    Carry({})
    fire("BAG_UPDATE_DELAYED")
end)

test("Add all is off while Your items holds only poles: it adds no pole (review)", function()
    ns.charDB.gear.items, ns.charDB.gear.pole = {}, nil
    ns.Fire("GEAR_LIST_CHANGED")
    local button = assert(find_frame(L["Add all"], page), "the button")
    Carry({ POLE_A })
    fire("BAG_UPDATE_DELAYED")
    eq(#ownRows(), 1, "the pole is listed")
    eq(button:IsEnabled(), false, "nothing to add")
    Carry({ POLE_A, BOOTS })
    fire("BAG_UPDATE_DELAYED")
    eq(button:IsEnabled(), true, "the boots can be added")
    Carry({})
    fire("BAG_UPDATE_DELAYED")
end)

test("20 listed items are all reachable and each Remove removes its own (scenario 1.5)", function()
    ns.charDB.gear.items = {}
    for itemID = 30001, 30020 do
        table.insert(ns.charDB.gear.items, itemID)
    end
    ns.Fire("GEAR_LIST_CHANGED")
    local rows = gearRows()
    eq(#rows, 20, "a row per item")
    for _, row in ipairs(rows) do
        local itemID = row.itemID
        row.button.scripts.OnClick(row.button, "LeftButton")
        assert(not ns.Gear.IsFishingGear(itemID), "removed " .. itemID)
    end
    eq(#ns.charDB.gear.items, 0, "all removed")
end)

test("the page is not rebuilt while it is off screen", function()
    local searches = 0
    local find = ns.Gear.FindBestPole
    ns.Gear.FindBestPole = function(...)
        searches = searches + 1
        return find(...)
    end
    -- The panel closed: the page is still shown, its parent (the panel's canvas) is not.
    local canvas = CreateFrame("Frame")
    page.parent = canvas
    canvas:Hide()
    fire("BAG_UPDATE_DELAYED")
    fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
    eq(searches, 0, "no pole search while the panel is closed")
    page.parent = nil
    ns.Gear.FindBestPole = find
end)

test("the main page shows both keys of each action on its first view, within the page width", function()
    bindings.ONEKEYFISHING_ACTION = { "`", "'" }
    main:Show()
    local found
    for _, frame in ipairs(frames) do
        if frame.parent == main and type(frame.text) == "string" and frame.text:find("` / '", 1, true) then
            found = frame
        end
    end
    assert(found, "the key line names both keys")
    eq(found:GetWidth(), 560, "key line width")
end)

-- The Alt+Click switch (specs/039-gear-alt-click, FR-001, FR-007).
local SWITCH = L["Alt+Click items to add or remove fishing gear"]

local function nameBox()
    for _, frame in ipairs(frames) do
        if frame.objectType == "EditBox" and frame.parent == page then
            return frame
        end
    end
end

test("the Alt+Click checkbox sits under Add an item, on by default, and writes its setting", function()
    local label = assert(find_frame(SWITCH, page), "the checkbox label")
    local box = label.parent
    -- The game shows the page's children with it; the stub's Show runs only the frame's own OnShow.
    box.scripts.OnShow(box)
    eq(box:GetChecked(), true, "on by default")
    local changed
    ns.On("SETTINGS_CHANGED", function(key) changed = key end)
    box:SetChecked(false)
    box.scripts.OnClick(box)
    eq(ns.db.settings.gearAltClick, false, "written off")
    eq(changed, "gearAltClick", "SETTINGS_CHANGED with its key")
    box:SetChecked(true)
    box.scripts.OnClick(box)
    eq(ns.db.settings.gearAltClick, true, "written on")
end)

test("with the switch off the page's own ways still change the gear", function()
    ns.db.settings.gearAltClick = false
    ns.charDB.gear.items, ns.charDB.gear.pole = {}, nil
    ns.Fire("GEAR_LIST_CHANGED")
    Carry({ LUCKY_HAT, BOOTS })
    fire("BAG_UPDATE_DELAYED")
    local row = rowOf(ownRows(), LUCKY_HAT)
    row.button.scripts.OnClick(row.button, "LeftButton")
    eq(ns.charDB.gear.items[1], LUCKY_HAT, "Add")
    row = rowOf(gearRows(), LUCKY_HAT)
    row.button.scripts.OnClick(row.button, "LeftButton")
    eq(#ns.charDB.gear.items, 0, "Remove")
    click(L["Add all"], page)
    eq(#ns.charDB.gear.items, 2, "Add all")
    ns.charDB.gear.items = {}
    local box = assert(nameBox(), "the name box")
    box:SetText(tostring(BOOTS))
    box.scripts.OnEnterPressed(box)
    eq(ns.charDB.gear.items[1], BOOTS, "a typed item")
    ns.charDB.gear.items = {}
    ns.db.settings.gearAltClick = true
    Carry({})
    fire("BAG_UPDATE_DELAYED")
end)

test("the hint and the unknown-name message follow the switch at once (FR-006)", function()
    local HINT_ON = L["Add an item from Your items above, or Alt+Click it in your bags when this window is closed."]
        .. "\n" .. L["Alt+Click it again to remove it. You can also type an item's name."]
    local HINT_OFF = L["Add an item from Your items above, or type its name. Remove it with Remove in the list."]
    local box = assert(nameBox(), "the name box")
    local function unknown()
        box:SetText("No Such Item At All")
        box.scripts.OnEnterPressed(box)
    end
    page:Hide()
    page:Show()
    assert(visible(find_frame(HINT_ON, page)), "on: the Alt+Click hint")
    unknown()
    assert(find_frame("|cffff5555" .. L["Item not found. Check the name, or Alt+Click the item in your bags."] .. "|r",
        page), "on: the message names Alt+Click")

    ns.db.settings.gearAltClick = false
    ns.Fire("SETTINGS_CHANGED", "gearAltClick")
    eq(find_frame("|cffff5555" .. L["Item not found. Check the name, or Alt+Click the item in your bags."] .. "|r",
        page), nil, "off: the old message is cleared")
    assert(visible(find_frame(HINT_OFF, page)), "off: redrawn at once, without Alt+Click")
    eq(find_frame(HINT_ON, page), nil, "off: the Alt+Click hint is gone")
    unknown()
    assert(find_frame("|cffff5555" .. L["Item not found. Check the name."] .. "|r", page), "off: the short message")

    ns.db.settings.gearAltClick = true
    ns.Fire("SETTINGS_CHANGED", "gearAltClick")
    assert(visible(find_frame(HINT_ON, page)), "on again")
end)
