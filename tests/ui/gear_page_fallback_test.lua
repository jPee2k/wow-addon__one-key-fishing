-- UI/Settings.lua, the "Fishing gear" page without the game's scroll templates (specs/037-simple-batch research R8):
-- the lists fall back to the rows that fit, and "and N more" counts the rest.

no_scroll_templates = true
load_addon()
local L = ns.L
local page = assert(settings_pages[L["Fishing gear"]], "the Fishing gear page is registered")
page:Show()

test("the gear list shows the rows that fit and counts the rest, each Remove removes its own", function()
    for itemID = 30001, 30006 do
        table.insert(ns.charDB.gear.items, itemID)
    end
    ns.Fire("GEAR_LIST_CHANGED")
    local rows = list_rows(page.gearList)
    eq(#rows, 4, "the rows that fit five lines, one kept for the count")
    assert(find_frame(L["and %d more"]:format(2), page), "the count of the rest")
    local first = rows[1].itemID
    rows[1].button.scripts.OnClick(rows[1].button, "LeftButton")
    assert(not ns.Gear.IsFishingGear(first), "removed")
    eq(#ns.charDB.gear.items, 5, "the others stay")
    assert(find_frame(L["and %d more"]:format(1), page), "one more left out")
end)
