-- UI/ContestSettings.lua (spec 025, research R18): the "Extravaganza" page, the last one after "Import and export";
-- the rows in the order of data-model "Settings"; a click writes its key and fires SETTINGS_CHANGED(key); the main
-- switch greys the others and keeps their values; "When" as two radio rows; the areas' tooltip holds the legend.

load_addon()
local L = ns.L
local changed = {}
ns.On("SETTINGS_CHANGED", function(key) table.insert(changed, key) end)

local page = assert(settings_pages[L["Extravaganza"]], "the page is registered")
page:Show()

local function click(button)
    button:SetChecked(not button:GetChecked())
    button.scripts.OnClick(button)
end

test("the last page, after Import and export", function()
    eq(settings_order[#settings_order], L["Extravaganza"], "last")
    eq(settings_order[#settings_order - 1], L["Import and export"], "after Import and export")
end)

test("the rows in the order of the data model, all on by default", function()
    local keys = {}
    for _, box in ipairs(page.boxes) do
        table.insert(keys, box.key)
        eq(box:GetChecked(), true, box.key .. " on")
    end
    eq(table.concat(keys, ","), "contestHelper,contestBefore,contestDuring,contestIndicator,contestCompact,"
        .. "contestPin,contestAreas", "the order")
    eq(page.boxes[1].text.text, L["Extravaganza helper"], "the main switch")
    eq(#page.radios, 2, "two radio rows")
    eq(page.radios[1].text.text, L["On contest day"], "day")
    eq(page.radios[1]:GetChecked(), true, "day by default")
    eq(page.radios[2]:GetChecked(), false, "not always")
end)

test("a click writes its key and fires SETTINGS_CHANGED", function()
    changed = {}
    click(page.boxes[6])
    eq(ns.db.settings.contestPin, false, "written")
    eq(changed[1], "contestPin", "fired")
    click(page.boxes[6])
    eq(ns.db.settings.contestPin, true, "back on")
    changed = {}
    page.radios[2].scripts.OnClick(page.radios[2])
    eq(ns.db.settings.contestAreasWhen, "always", "always")
    eq(changed[1], "contestAreasWhen", "fired")
    eq(page.radios[1]:GetChecked(), false, "day unticked")
    eq(page.radios[2]:GetChecked(), true, "always ticked")
    page.radios[1].scripts.OnClick(page.radios[1])
    eq(ns.db.settings.contestAreasWhen, "day", "day again")
end)

test("the main switch greys the others and keeps their values", function()
    click(page.boxes[1])
    eq(ns.db.settings.contestHelper, false, "off")
    for index = 2, #page.boxes do
        eq(page.boxes[index]:IsEnabled(), false, page.boxes[index].key .. " greyed")
        eq(page.boxes[index].text.fontObject, "GameFontDisable", "its label grey")
        eq(ns.db.settings[page.boxes[index].key], true, page.boxes[index].key .. " kept")
    end
    eq(page.radios[1]:IsEnabled(), false, "the radio rows greyed")
    click(page.boxes[1])
    eq(page.boxes[2]:IsEnabled(), true, "enabled again")
    eq(page.radios[2]:IsEnabled(), true, "radio enabled again")
end)

test("the areas off greys When", function()
    click(page.boxes[7])
    eq(page.radios[1]:IsEnabled(), false, "greyed")
    click(page.boxes[7])
    eq(page.radios[1]:IsEnabled(), true, "enabled")
end)

test("the areas' tooltip holds the legend; a row's tooltip its text", function()
    page.boxes[7].scripts.OnEnter(page.boxes[7])
    local text = table.concat(tooltip_lines, "\n")
    for _, line in ipairs({ L["Green: the most"], L["Yellow: many"], L["Orange: some"], L["Red: few"],
        L["Paler: from one player only"] }) do
        assert(text:find(line, 1, true), line)
    end
    page.boxes[2].scripts.OnEnter(page.boxes[2])
    text = table.concat(tooltip_lines, "\n")
    assert(text:find(L["A day, an hour, 30 minutes and 5 minutes before the start."], 1, true), text)
end)
