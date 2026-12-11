-- UI/Minimap.lua (spec 025, research R23): the menu's Extravaganza entry with its status after "Best places", absent
-- with the main switch off, opening the window; the tooltip's line only within a day before the start, during the
-- contest and its turn-in hour.

fishing_rank = 150
set_realm_clock(realm_epoch(2026, 12, 11, 8, 48)) -- Friday: 2 d 5 h 12 min before the start
load_addon()
local L = ns.L

local function OpenMenu()
    OneKeyFishing_OnAddonCompartmentClick(nil, "RightButton")
end

local function texts()
    local out = {}
    for _, entry in ipairs(menu_entries) do
        table.insert(out, entry.text)
    end
    return table.concat(out, "|")
end

local function tooltipHas(text)
    OneKeyFishing_OnAddonCompartmentEnter(nil, nil)
    for _, line in ipairs(tooltip_lines) do
        if line:find(text, 1, true) then
            return true
        end
    end
    return false
end

test("the entry after Best places, with its status; it opens the window", function()
    OpenMenu()
    local entry = L["Extravaganza: %s"]:format(L["in %d d %d h"]:format(2, 5))
    assert(texts():find(L["Best places"] .. "|" .. entry, 1, true), texts())
    menu_entry(entry).onClick()
    local f = _G.OneKeyFishingContestFrame
    eq(f:IsShown(), true, "the window")
    eq(f.guidePage:IsShown(), false, "on Contest")
    f.Tabs[2].scripts.OnClick(f.Tabs[2])
    f:Hide()
    OpenMenu()
    menu_entry(entry).onClick()
    eq(f.guidePage:IsShown(), true, "the menu keeps the last tab (Guide)")
    ns.ContestWindow.Open(1)
    eq(f.contestPage:IsShown(), true, "/okf event and the chat link: Contest")
    f:Hide()
end)

test("on and the turn-in hour", function()
    set_realm_clock(realm_epoch(2026, 12, 13, 14, 48))
    OpenMenu()
    assert(menu_entry(L["Extravaganza: on, %s left"]:format("1:12")), texts())
    set_realm_clock(realm_epoch(2026, 12, 13, 16, 10))
    OpenMenu()
    local turnIn = ns.Contest.TimeText(realm_epoch(2026, 12, 13, 17, 0))
    assert(menu_entry(L["Extravaganza: turn in until %s"]:format(turnIn)), texts())
end)

test("no entry with the main switch off", function()
    ns.db.settings.contestHelper = false
    OpenMenu()
    assert(not texts():find("Extravaganza", 1, true), texts())
    ns.db.settings.contestHelper = true
end)

test("the tooltip's line: within a day, during the contest, the turn-in hour", function()
    set_realm_clock(realm_epoch(2026, 12, 18, 10, 0)) -- Friday: more than a day before
    eq(tooltipHas("Extravaganza"), false, "not 2 days before")
    set_realm_clock(realm_epoch(2026, 12, 19, 15, 0)) -- Saturday 15:00: 23 h before
    eq(tooltipHas(L["Extravaganza: %s"]:format(L["in %d h"]:format(23))), true, "within a day")
    set_realm_clock(realm_epoch(2026, 12, 20, 15, 0))
    eq(tooltipHas(L["Extravaganza: on, %s left"]:format("1:00")), true, "during")
    ns.db.settings.contestHelper = false
    eq(tooltipHas("Extravaganza"), false, "main switch off")
    ns.db.settings.contestHelper = true
end)
