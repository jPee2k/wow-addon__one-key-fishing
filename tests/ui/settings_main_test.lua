-- The main settings page's switch for the compact statistics (specs/036-stats-window FR-024): in the column of the
-- session timer's, right after it, checked by default; a click writes the setting and fires SETTINGS_CHANGED.

load_addon()

local L = ns.L
local page = assert(settings_pages["OneKeyFishing"], "the main page")
page:Show()

local function checkbox(label)
    local text = assert(find_frame(label, page), "the label " .. label)
    return text.parent
end

test("the switch comes right after the session timer's, checked by default", function()
    local timer = checkbox(L["Show session fishing time under the indicator"])
    local switch = checkbox(L["Open the compact statistics with fishing mode"])
    local timerPoint, switchPoint = anchor(timer, "TOPLEFT"), anchor(switch, "TOPLEFT")
    eq(switchPoint[4], timerPoint[4], "the same column")
    assert(switchPoint[5] < timerPoint[5], "below it")
    switch.scripts.OnShow(switch) -- the panel shows its checkboxes with the page
    eq(switch:GetChecked(), true, "checked")
end)

test("a click writes the setting and fires SETTINGS_CHANGED", function()
    local switch = checkbox(L["Open the compact statistics with fishing mode"])
    local keys = {}
    ns.On("SETTINGS_CHANGED", function(key) table.insert(keys, key) end)
    switch:SetChecked(false)
    switch.scripts.OnClick(switch)
    eq(ns.db.settings.compactWithMode, false, "written")
    eq(keys[#keys], "compactWithMode", "the message")
end)

-- The keys sit in their own group of the Keybindings window (specs/039-gear-alt-click, FR-008).
test("the keys hint names Options -> Keybindings -> OneKeyFishing", function()
    assert(find_frame(L["Change them in Options -> Keybindings -> OneKeyFishing."], page), "the new place")
end)
