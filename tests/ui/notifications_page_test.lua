-- UI/Settings.lua: the "Notifications" page (specs/034-notification-settings US1, FR-001 to FR-007; contract P1-P5):
-- its place among the pages, its switches, the main page without them, the sounds' state line and its button, and
-- the "Move notifications" button (US2).

load_addon()

local L = ns.L
local page = settings_pages[L["Notifications"]]
local main = settings_pages["OneKeyFishing"]

local function checkbox_of(text, within)
    local label = find_frame(text, within or page)
    return label and label.parent
end

local function inside(frame, ancestor)
    while frame do
        if frame == ancestor then
            return true
        end
        frame = frame.parent
    end
    return false
end

-- A button (a frame with a click) by its text: the page's header and its button share "Sound effects".
local function button_of(text, within)
    for _, frame in ipairs(frames) do
        if frame.text == text and frame.scripts.OnClick and inside(frame, within or page) then
            return frame
        end
    end
end

local function index_of(name)
    for index, registered in ipairs(settings_order) do
        if registered == name then
            return index
        end
    end
end

local SWITCHES = {
    { key = "toasts", label = "Show catch notifications" },
    { key = "missToasts", label = "Show a notice when nothing is caught" },
    { key = "trophyToasts", label = "Show a notice for a new trophy" },
    { key = "skillCapWarning", label = "Remind me about the next Fishing rank" },
    { key = "campBonusWarning", label = "Warn when a camp bonus is ending" },
    { key = "luremasterWarning", label = "Warn when Luremaster has no lure" },
    { key = "poolNotices", label = "Fishing pool notices" }, -- spec 040
}

test("the page sits between Shared database and Sound effects", function()
    assert(page, "registered as a subcategory")
    local index = assert(index_of(L["Notifications"]), "registered")
    eq(index_of(L["Shared database"]), index - 1, "after Shared database")
    eq(index_of(L["Sound effects"]), index + 1, "before Sound effects")
end)

test("each switch shows its saved value and writes it with SETTINGS_CHANGED", function()
    local changed
    ns.On("SETTINGS_CHANGED", function(key) changed = key end)
    for _, switch in ipairs(SWITCHES) do
        page:Show()
        local box = assert(checkbox_of(L[switch.label]), "the checkbox " .. switch.key)
        eq(box:GetChecked(), ns.db.settings[switch.key], switch.key .. " shows its value at the first show")
        ns.db.settings[switch.key] = false
        box.scripts.OnShow(box) -- the page shown again
        eq(box:GetChecked(), false, switch.key .. " shows off")
        box:SetChecked(true)
        box.scripts.OnClick(box)
        eq(ns.db.settings[switch.key], true, switch.key .. " written")
        eq(changed, switch.key, switch.key .. " fired")
    end
end)

test("the main page no longer has the moved switches; the indicator's rows stay", function()
    main:Show()
    for _, switch in ipairs(SWITCHES) do
        eq(checkbox_of(L[switch.label], main), nil, "not on the main page: " .. switch.key)
    end
    assert(checkbox_of(L["Lock the indicator position"], main), "the indicator's lock stays")
    assert(button_of(L["Reset indicator position"], main), "the indicator's reset stays")
end)

test("the sounds' state line follows both switches while shown", function()
    ns.Sound.SetEnabled(false)
    ns.Sound.SetWarningEnabled(false)
    page:Hide()
    page:Show()
    local off = L["Fishing sounds: %s. Warning sound: %s."]:format(L["Off"], L["Off"])
    assert(find_frame(off, page), "both off")
    ns.Sound.SetEnabled(true)
    ns.Sound.SetWarningEnabled(true)
    local on = L["Fishing sounds: %s. Warning sound: %s."]:format(L["On"], L["On"])
    assert(find_frame(on, page), "both on, redrawn while shown")
    ns.Sound.SetEnabled(false)
    ns.Sound.SetWarningEnabled(false)
end)

test("the Sound effects button opens that page", function()
    local button = assert(button_of(L["Sound effects"]), "the button")
    settings_opened = {}
    button.scripts.OnClick(button, "LeftButton")
    eq(settings_opened[1], settings_pages[L["Sound effects"]].categoryID, "the Sound effects page")
end)

test("Move notifications starts the placement mode from the page and closes the panel", function()
    local button = assert(button_of(L["Move notifications"]), "the button")
    SettingsPanel:Show()
    settings_closed = {}
    button.scripts.OnClick(button, "LeftButton")
    eq(ns.Toasts.IsPlacing(), true, "placing")
    eq(settings_closed[1], true, "the panel closed without the game menu")
    ns.Toasts.StopPlacement(false)
end)
