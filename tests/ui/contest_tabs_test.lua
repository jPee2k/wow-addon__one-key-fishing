-- UI/ContestWindow.lua (spec 025, research R13, R14, R16): the window's two tabs, the last one kept; the status
-- for before, on and the turn-in hour; the progress, the checklist, the NPC rows and the places with their pins;
-- "No contest data yet" without places; the guide's paragraphs and item icons; Escape; the chat link opens it,
-- another addon's link does not.

local TASTY = 19807
fishing_rank = 150
waypoint_maps[1434] = true
titles_known[37] = true
set_realm_clock(realm_epoch(2026, 12, 12, 10, 0)) -- Saturday
load_addon()
local L, Contest, Window = ns.L, ns.Contest, ns.ContestWindow

local function frame()
    return _G.OneKeyFishingContestFrame
end

local function shownRows()
    return scroll_rows(frame().contestPage.list.box)
end

local function rowTexts()
    local out = {}
    for _, row in ipairs(shownRows()) do
        table.insert(out, row.name.text)
    end
    return out
end

local function contains(list, text)
    for _, value in ipairs(list) do
        if value == text then
            return true
        end
    end
    return false
end

test("opens on Contest with the status before the start; Escape closes it", function()
    Window.Open()
    assert(frame(), "the window")
    eq(frame():IsShown(), true, "shown")
    eq(frame().contestPage:IsShown(), true, "the Contest tab")
    eq(frame().contestPage.status.text, Contest.Status().text, "the status")
    eq(frame().contestPage.status.text:find(L["Next contest: %s (%s)"]:sub(1, 12), 1, true), 1, "before")
    local listed = false
    for _, name in ipairs(UISpecialFrames) do
        listed = listed or name == "OneKeyFishingContestFrame"
    end
    eq(listed, true, "Escape closes it")
end)

test("the NPC rows with pins, then No contest data yet", function()
    local rows = rowTexts()
    eq(contains(rows, L["Riggle Bassbait"] .. " - " .. L["takes the 40 Speckled Tastyfish"]), true, "Riggle")
    eq(contains(rows, L["Jang"] .. " - " .. L["trades the coins for prizes"]), true, "Jang")
    eq(contains(rows, L["Fishbot 5000"] .. " - " .. L["takes the rare fish"]), true, "Fishbot")
    eq(contains(rows, L["No contest data yet"]), true, "no places yet")
    local pins = 0
    for _, row in ipairs(shownRows()) do
        if row.pinButton:IsShown() then
            pins = pins + 1
        end
    end
    eq(pins, 3, "three NPC pins")
end)

test("the Tastyfish column ends left of the pin icon (review 2026-12-11)", function()
    local row = shownRows()[2]
    local left = anchor(row.tasty, "LEFT")
    -- the box (and every row) is the window's 560 less 20 and 38; the pin covers the last 2 to 18 pixels
    eq(left[2] + row.tasty.width <= 560 - 20 - 38 - 18, true, "no number under the pin")
end)

test("the checklist's four rows", function()
    local checks = frame().contestPage.checks
    eq(#checks, 4, "four")
    assert(checks[1].text:find(L["Fishing skill %d"]:format(150), 1, true), checks[1].text)
end)

test("during the contest: the counter, the rare fish, the winners heard, Master Angler until", function()
    set_realm_clock(realm_epoch(2026, 12, 13, 14, 48))
    bag_items[TASTY], bag_items[19805] = 2, 1
    fire("BAG_UPDATE_DELAYED")
    ns.charDB.contest.titleUntil = realm_epoch(2026, 12, 20, 2, 48)
    Window.Refresh()
    local progress = frame().contestPage.progress.text
    assert(progress:find(L["Tastyfish %d/%d"]:format(2, 40), 1, true), progress)
    assert(progress:find(L["Winners heard on your layer: %d"]:format(0), 1, true), progress)
    assert(progress:find(L["Master Angler until %s"]:format(Contest.DayText(realm_epoch(2026, 12, 20, 2, 48))), 1,
        true), progress)
    assert(progress:find("x1", 1, true), "the rare fish")
    eq(frame().contestPage.status.text, L["The contest is on: %s left"]:format("1:12"), "on")
    set_realm_clock(realm_epoch(2026, 12, 13, 16, 30))
    Window.Refresh()
    eq(frame().contestPage.status.text:find(L["The schools are gone; Riggle Bassbait takes fish until %s"]:sub(1, 20),
        1, true), 1, "the turn-in hour")
end)

test("the Guide tab: paragraphs and item icons; the tab is kept", function()
    frame().Tabs[2].scripts.OnClick(frame().Tabs[2])
    local guide = frame().guidePage
    eq(guide:IsShown(), true, "the guide")
    eq(guide.paragraphs[1].title.text, L["Rules"], "the rules")
    assert(guide.paragraphs[1].body.text:find(L["The first 250 players of each game mode win."], 1, true), "body")
    assert(#guide.rewardIcons >= 9, "the rewards' icons")
    eq(guide.rewardIcons[1].itemID, 19970, "the pole first")
    frame():Hide()
    Window.Open()
    eq(frame().guidePage:IsShown(), true, "the last tab kept")
    frame():Hide()
end)

test("the guide's camera buttons and water walking (the author's check of 2026-12-13)", function()
    Window.Open()
    frame().Tabs[2].scripts.OnClick(frame().Tabs[2])
    local guide = frame().guidePage
    local preparation = guide.paragraphs[2].body.text
    assert(preparation:find("/console cameraDistanceMaxZoomFactor 4", 1, true), "the command named")
    assert(preparation:find(L["Farther camera"], 1, true), "the button named")
    assert(preparation:find("|Hitem:8827", 1, true), "the draught as a link")
    assert(preparation:find("|Hitem:276274", 1, true), "the shoes as a link")
    guide.scripts.OnHyperlinkEnter(guide, "item:8827")
    eq(tooltip_item, 8827, "its tooltip on the mouse")
    guide.scripts.OnHyperlinkLeave(guide)
    eq(guide.farCamera.text, L["Farther camera"], "the far button")
    eq(guide.defaultCamera.text, L["Default camera"], "the default button")
    local function camera()
        return C_CVar.GetCVar("cameraDistanceMaxZoomFactor")
    end
    with({ { C_CVar, "GetCVarDefault", function() return "1" end } }, function()
        C_CVar.SetCVar("cameraDistanceMaxZoomFactor", "2") -- the player's own slider
        click(L["Default camera"], guide)
        eq(camera(), "2", "nothing kept and not far: the player's own value stays (review 2026-12-13)")
        C_CVar.SetCVar("cameraDistanceMaxZoomFactor", "1.5")
        click(L["Farther camera"], guide)
        eq(camera(), "4", "zoomed out as far as the console command")
        click(L["Farther camera"], guide)
        eq(ns.charDB.farCamera.before, "1.5", "a second click keeps the player's value")
        click(L["Default camera"], guide)
        eq(camera(), "1.5", "the player's own value back, not the CVar's 1")
        eq(ns.charDB.farCamera, nil, "nothing kept after")
        click(L["Farther camera"], guide)
        C_CVar.SetCVar("cameraDistanceMaxZoomFactor", "2") -- the player's slider afterwards
        click(L["Default camera"], guide)
        eq(camera(), "2", "changed by hand since: the player's newer value stays (review 2026-12-13)")
        eq(ns.charDB.farCamera, nil, "and nothing kept")
        C_CVar.SetCVar("cameraDistanceMaxZoomFactor", "1.5")
        local setCVar = C_CVar.SetCVar
        with({ { C_CVar, "SetCVar", function(name, value) -- a client that caps the limit at 2.6
            setCVar(name, tonumber(value) > 2.6 and "2.6" or value)
        end } }, function()
            click(L["Farther camera"], guide)
            click(L["Farther camera"], guide)
            eq(ns.charDB.farCamera.before, "1.5", "a capped 4 is still the addon's: the player's value kept")
            click(L["Default camera"], guide)
            eq(camera(), "1.5", "and put back")
        end)
        C_CVar.SetCVar("cameraDistanceMaxZoomFactor", "5") -- the console's
        click(L["Farther camera"], guide)
        eq(camera(), "5", "already farther: left alone")
        eq(ns.charDB.farCamera, nil, "and nothing kept")
        click(L["Default camera"], guide)
        eq(camera(), "1", "nothing kept and far: the game's default")
        in_combat = true
        click(L["Farther camera"], guide)
        in_combat = false
        eq(camera(), "1", "never in a fight")
    end)
    eq(select(2, guide.farCamera:GetPoint()), guide.npcs, "the buttons under the last text, never over it")
    frame():Hide()
end)

test("an item the game cannot name yet is left out, then named when it comes (review 2026-12-13)", function()
    item_info_missing[8827], unknown_items[8827] = true, true
    item_info_missing[276274], unknown_items[276274] = true, true
    Window.Open()
    frame().Tabs[2].scripts.OnClick(frame().Tabs[2])
    local guide = frame().guidePage
    local text = guide.paragraphs[2].body.text
    eq(text:find("item:8827]", 1, true), nil, "no raw placeholder")
    eq(text:find(L["Water walking takes you to the schools on the water: %s."]:sub(1, 20), 1, true), nil,
        "no sentence without an item")
    item_info_missing[8827], unknown_items[8827] = nil, nil
    fire("GET_ITEM_INFO_RECEIVED", 8827, true)
    text = guide.paragraphs[2].body.text
    assert(text:find("|Hitem:8827", 1, true), "named when its data came")
    eq(text:find("item:276274]", 1, true), nil, "the other still left out")
    item_info_missing[276274], unknown_items[276274] = nil, nil
    frame():Hide()
end)

test("the chat link opens it on Contest; another addon's link does not", function()
    click_addon_link("addon:OtherAddon:event")
    eq(frame():IsShown(), false, "not another addon's")
    click_addon_link("addon:OneKeyFishing:event")
    eq(frame():IsShown(), true, "opened")
    eq(frame().contestPage:IsShown(), true, "on Contest")
end)

test("the 1 s tick redraws the status, the checklist and the list only every 10 s (review 2026-12-11)", function()
    Window.Open(1)
    local checks = 0
    with({ { Contest, "Checklist", function()
        checks = checks + 1
        return {}
    end } }, function()
        for _ = 1, 9 do
            tick(frame(), 1)
        end
        eq(checks, 0, "not each second")
        tick(frame(), 1)
        eq(checks, 1, "every tenth")
    end)
    frame():Hide()
end)

test("without the realm's clock the window shows no winners' line (review 2026-12-11)", function()
    with({ { Contest, "Current", function() return nil end } }, function()
        Window.Open(1)
        local text = frame().contestPage.progress.text or ""
        eq(text:find(L["Winners heard on your layer: %d"]:format(0), 1, true), nil, "no winners line")
    end)
    frame():Hide()
end)
