-- The chat link click (Shift by default, the game's CHATLINK) in the five item lists (specs/037-simple-batch research
-- R15, User Story 4 scenarios 1-6): the item's link goes to the game (ChatFrameUtil.InsertLink) and the row does not
-- do its own action; another modifier is a plain click; a row without an item takes the click and gives nothing.
-- The tests share one login and run in order.

local FISH, BOOTS = 6291, 19969

player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
local alt = false
function IsAltKeyDown() return alt end
load_addon(function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {
        ["1415:3:47"] = catch_cell(80, 0, { [FISH] = { 80, 80 } }),
    } }
end)

local L = ns.L
local LINK = "[Item " .. FISH .. "]"
ns.StatsFrame.Toggle()
local window = _G.OneKeyFishingStatsFrame

-- Clicks a row: its OnMouseUp (CatchHere, the statistics' lines, the gear lists) or its OnClick (the catalog).
local function press(row, button)
    local script = row.scripts.OnMouseUp or row.scripts.OnClick
    script(row, button or "LeftButton")
end

-- Runs fn with the chat link modifier held (or not), from a clean log.
local function withLink(held, fn)
    modified_clicks.CHATLINK = held
    inserted_links, insert_link_result = {}, true
    fn()
    modified_clicks.CHATLINK = nil
end

local function itemRow(rows, itemID)
    for _, row in ipairs(rows) do
        if row.itemID == itemID then
            return row
        end
    end
end

local function headerRow(rows)
    for _, row in ipairs(rows) do
        if not row.itemID then
            return row
        end
    end
end

-- Counts calls of a module function while fn runs.
local function counting(module, name, fn)
    local calls, original = 0, module[name]
    module[name] = function(...)
        calls = calls + 1
    end
    fn()
    module[name] = original
    return calls
end

test("What can be caught here: a chat link click gives the link and does not open the catalog", function()
    click(L["What can be caught here"], window)
    tick(window)
    local rows = list_rows(window.herePage.list)
    local row = assert(itemRow(rows, FISH), "the fish's row")
    local opened = counting(ns.StatsFrame, "OpenCatalog", function()
        withLink(true, function()
            press(row)
            eq(inserted_links[1], LINK, "the link")
        end)
        withLink(true, function()
            insert_link_result = false -- nothing took it: still no catalog
            press(row)
            eq(#inserted_links, 1, "offered")
        end)
        withLink(true, function()
            press(assert(headerRow(rows), "the kind header"))
            eq(#inserted_links, 0, "a header gives nothing")
        end)
    end)
    eq(opened, 0, "the catalog never opened")
    opened = counting(ns.StatsFrame, "OpenCatalog", function()
        withLink(false, function()
            press(row)
            eq(#inserted_links, 0, "no link")
        end)
        withLink(false, function()
            alt = true -- Alt is not the chat link modifier: a plain click
            press(row)
            alt = false
            eq(#inserted_links, 0, "no link with Alt")
        end)
    end)
    eq(opened, 2, "the plain clicks open the catalog")
    eq(#ns.charDB.gear.items, 0, "no gear change")
end)

test("the catalog's list: a chat link click gives the link and does not open the item", function()
    click(L["Catch catalog"], window)
    advance(0)
    tick(window)
    local tab = window.catalogPage
    local rows = scroll_rows(tab.list.box)
    local row = assert(itemRow(rows, FISH), "the fish's row")
    local shown = counting(ns.CatalogTab, "Show", function()
        withLink(true, function()
            press(row)
            eq(inserted_links[1], LINK, "the link")
        end)
        withLink(true, function()
            press(assert(headerRow(rows), "the kind header"))
            eq(#inserted_links, 0, "a header gives nothing")
        end)
    end)
    eq(shown, 0, "no item page")
    shown = counting(ns.CatalogTab, "Show", function()
        withLink(false, function()
            press(row)
            eq(#inserted_links, 0, "no link")
        end)
    end)
    eq(shown, 1, "a plain click opens the item")
end)

test("the statistics' Best catches: a chat link click gives the link; an item not loaded gives none", function()
    for _ = 1, 3 do
        fish_cast({ { FISH, 1 } })
    end
    click(L["Statistics"], window)
    tick(window)
    local line = window.itemLines[1]
    eq(line.itemID, FISH, "the best line (the only item caught)")
    withLink(true, function()
        press(line)
        eq(inserted_links[1], LINK, "the link")
    end)
    withLink(false, function()
        press(line)
        eq(#inserted_links, 0, "a plain click gives nothing")
    end)
    withLink(true, function()
        item_info_missing[FISH] = true
        press(line)
        item_info_missing[FISH] = nil
        eq(#inserted_links, 0, "no link yet: nothing")
    end)
end)

test("both gear lists: a chat link click gives the link, and the list does not change", function()
    local page = assert(settings_pages[L["Fishing gear"]], "the gear page")
    local POLE = ns.GameData.FishingPoleClass
    item_classes[6365] = { POLE.classID, POLE.subclassID }
    bag_items[6365] = 1
    C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 1 or 0 end
    C_Container.GetContainerItemInfo = function(bag, slot)
        return bag == 0 and slot == 1 and { itemID = 6365, stackCount = 1 } or nil
    end
    ns.charDB.gear.items = { BOOTS }
    page:Show()
    ns.Fire("GEAR_LIST_CHANGED")
    local gearRow = assert(itemRow(list_rows(page.gearList), BOOTS), "the boots' row")
    local ownRow = assert(itemRow(list_rows(page.ownList), 6365), "the pole's row in Your items")
    withLink(true, function()
        press(gearRow)
        press(ownRow)
        eq(table.concat(inserted_links, ","), "[Item " .. BOOTS .. "],[Item 6365]", "both links")
    end)
    eq(table.concat(ns.charDB.gear.items, ","), tostring(BOOTS), "the list unchanged")
    eq(ns.charDB.gear.pole, nil, "no pole chosen")
    page:Hide()
end)

test("the toasts still take no mouse (FR-030)", function()
    ns.Toast("Caught: something", "default")
    local found = 0
    for _, frame in ipairs(frames) do
        if frame.strata == "DIALOG" and frame.parent == UIParent then
            found = found + 1
            eq(frame:IsMouseEnabled(), false, "the toast container")
        end
    end
    assert(found > 0, "the toast container")
end)
