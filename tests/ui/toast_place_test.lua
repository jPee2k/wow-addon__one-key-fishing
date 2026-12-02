-- UI/Toast.lua: the toasts' own place and the placement mode (specs/034-notification-settings US2, FR-014 to FR-020;
-- contract T3-T6, data-model "The placement mode").

local L

-- The container of the toast lines: the parent of a shown line.
local function container()
    ns.Toast("probe")
    return find_frame("probe").parent
end

local function sample()
    return _G.OneKeyFishingToastSample
end

local function click_sample(text)
    for _, frame in ipairs(frames) do
        if frame.text == text and frame.scripts.OnClick and frame.parent == sample() then
            frame.scripts.OnClick(frame, "LeftButton")
            return
        end
    end
    error("no sample button " .. text)
end

local function point()
    local p, relativeTo, relativePoint, x, y = container():GetPoint()
    return p, relativeTo, relativePoint, x, y
end

test("the default place: TOP at UIParent's TOP 0, -220, not on the indicator", function()
    load_addon()
    L = ns.L
    local p, relativeTo, relativePoint, x, y = point()
    eq(p, "TOP", "point")
    eq(relativeTo, UIParent, "on UIParent")
    eq(relativePoint, "TOP", "relative point")
    eq(x, 0, "x")
    eq(y, -220, "y")
    eq(#container().points, 1, "one anchor")
    eq(container().strata, "DIALOG", "over the addon's windows (HIGH) and the Settings panel")
end)

test("the indicator's reset leaves the toasts where they are", function()
    ns.Indicator.ResetPosition()
    local p, relativeTo = point()
    eq(p, "TOP", "point kept")
    eq(relativeTo, UIParent, "still on UIParent")
end)

test("a bad saved place gives the default (the saved one at login: toast_place_saved_test.lua)", function()
    for _, bad in ipairs({ "x", {}, { "TOP", "TOP", "a", 1 }, { "CENTRE", "CENTER", 0, 0 } }) do
        ns.db.toastPos = bad
        ns.Toasts.ApplyPosition()
        local p, _, relativePoint, x, y = point()
        eq(p .. " " .. relativePoint .. " " .. x .. " " .. y, "TOP TOP 0 -220", "the default")
    end
    ns.db.toastPos = nil
end)

test("outside the mode nothing takes the mouse", function()
    eq(container():IsMouseEnabled(), false, "the container")
    eq(ns.Toasts.IsPlacing(), false, "not placing")
end)

test("Move from the page: the panel closes, the sample shows and takes the mouse", function()
    SettingsPanel:Show()
    settings_closed = {}
    ns.Toasts.StartPlacement(true)
    eq(settings_closed[1], true, "Close(true): no game menu")
    eq(ns.Toasts.IsPlacing(), true, "placing")
    assert(sample() and sample():IsShown(), "the sample shown")
    eq(sample():IsMouseEnabled(), true, "the sample takes the mouse")
    eq(container():IsMouseEnabled(), false, "the container never does")
    local special = false
    for _, name in ipairs(UISpecialFrames) do
        special = special or name == "OneKeyFishingToastSample"
    end
    eq(special, true, "Escape closes the sample")
end)

test("a second start changes nothing; the panel opened again leaves the sample", function()
    settings_closed = {}
    SlashCmdList.ONEKEYFISHING("toasts")
    eq(#settings_closed, 0, "nothing closed again")
    eq(ns.Toasts.IsPlacing(), true, "still placing")
    SettingsPanel:Show()
    eq(sample():IsShown(), true, "the sample stays")
    eq(ns.Toasts.IsPlacing(), true, "the mode stays")
    SettingsPanel:Hide()
end)

test("Move from the page again while placing: the panel closes, and Done opens the page (review round 1)", function()
    SettingsPanel:Show()
    settings_closed = {}
    ns.Toasts.StartPlacement(true)
    eq(settings_closed[1], true, "the panel opened during the mode is closed")
    eq(sample():IsShown(), true, "the sample stays")
end)

test("/okf toasts leaves an open Settings panel alone (review round 3)", function()
    ns.Toasts.StopPlacement(false)
    SettingsPanel:Show()
    settings_closed = {}
    SlashCmdList.ONEKEYFISHING("toasts")
    eq(#settings_closed, 0, "not closed by the command")
    eq(sample():IsShown(), true, "the sample over the panel")
    ns.Toasts.StopPlacement(false)
    SettingsPanel:Hide()
end)

test("Move with unapplied game settings leaves the panel open: no discard popup from addon code (review round 3)",
    function()
        SettingsPanel:Show()
        SettingsPanel.unapplied = true
        settings_closed = {}
        ns.Toasts.StartPlacement(true)
        eq(#settings_closed, 0, "not closed")
        eq(sample():IsShown(), true, "the sample over the panel")
        SettingsPanel.unapplied = nil
        ns.Toasts.StopPlacement(false)
        SettingsPanel:Hide()
        ns.Toasts.StartPlacement(true) -- back to the mode the next tests continue
    end)

test("a drop of the sample saves the container's place", function()
    container():ClearAllPoints()
    container():SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 300, 700)
    sample().scripts.OnDragStart(sample())
    sample().scripts.OnDragStop(sample())
    local saved = ns.db.toastPos
    eq(type(saved), "table", "saved")
    eq(saved[1] .. " " .. saved[2] .. " " .. saved[3] .. " " .. saved[4], "TOPLEFT BOTTOMLEFT 300 700", "four values")
end)

test("Reset: the default place, nothing saved", function()
    click_sample(L["Reset"])
    eq(ns.db.toastPos, nil, "forgotten")
    local p, _, relativePoint, x, y = point()
    eq(p .. " " .. relativePoint .. " " .. x .. " " .. y, "TOP TOP 0 -220", "the default")
end)

test("Done after Move: the sample hides and the Notifications page opens", function()
    settings_opened = {}
    click_sample(L["Done"])
    eq(ns.Toasts.IsPlacing(), false, "off")
    eq(sample():IsShown(), false, "hidden")
    eq(settings_opened[1], settings_pages[L["Notifications"]].categoryID, "the page again")
end)

test("Done after /okf toasts opens nothing", function()
    SlashCmdList.ONEKEYFISHING("toasts")
    eq(ns.Toasts.IsPlacing(), true, "placing")
    settings_opened = {}
    click_sample(L["Done"])
    eq(#settings_opened, 0, "nothing opened")
end)

test("Escape (the sample hidden) ends the mode and opens nothing", function()
    ns.Toasts.StartPlacement(true)
    settings_opened = {}
    sample():Hide()
    eq(ns.Toasts.IsPlacing(), false, "off")
    eq(#settings_opened, 0, "nothing opened")
end)

test("a fight ends the mode, keeps the place and opens nothing", function()
    ns.Toasts.StartPlacement(true)
    container():ClearAllPoints()
    container():SetPoint("TOP", UIParent, "TOP", 0, -100)
    sample().scripts.OnDragStart(sample())
    settings_opened = {}
    fire("PLAYER_REGEN_DISABLED")
    eq(ns.Toasts.IsPlacing(), false, "off")
    eq(sample():IsShown(), false, "hidden")
    eq(#settings_opened, 0, "nothing opened")
    eq(ns.db.toastPos[1] .. " " .. ns.db.toastPos[4], "TOP -100", "the drag in progress saved")
    fire("PLAYER_REGEN_ENABLED")
end)

test("/okf toasts in a fight is refused with a line", function()
    in_combat = true
    fire("PLAYER_REGEN_DISABLED")
    chat = {}
    SlashCmdList.ONEKEYFISHING("toasts")
    eq(ns.Toasts.IsPlacing(), false, "not placing")
    eq(sample():IsShown(), false, "no sample")
    eq(chat_count(L["Notifications cannot be moved in combat."]), 1, "the line")
    in_combat = false
    fire("PLAYER_REGEN_ENABLED")
end)
