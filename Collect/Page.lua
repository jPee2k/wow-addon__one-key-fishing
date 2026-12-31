-- Page: collection mode's settings page, the last one, and its entry of the minimap menu, the last one too
-- (specs/045-collection-mode). Both use the public functions of Mode.lua only.
local _, ns = ...
local L = ns.L
local Collect = ns.Collect

local PADDING = 16
local WIDTH = 530
local STEP_MINUTES = 30

local function BuildPage(page)
    local title = ns.CreateText(page, "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", PADDING, -PADDING)
    title:SetText(L["Collection mode"])
    local about = ns.CreateText(page, "GameFontHighlightSmall")
    about:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    about:SetWidth(WIDTH)
    about:SetText(L["Asks other players for their catch records more often than usual and sends only your own."] .. " "
        .. L["Meant for preparing the bundled database."] .. " "
        .. L["While it is on, the addon reminds you before the game logs you out for inactivity."])

    local box, label = ns.CreateCheckRow(page, "UICheckButtonTemplate", L["Collect catch records"], WIDTH - 40)
    box:SetPoint("TOPLEFT", about, "BOTTOMLEFT", 0, -12)
    page.box = box

    local length = ns.CreateText(page, "GameFontHighlight")
    length:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 4, -16)
    page.length = length
    local function Step(minutes)
        return function() Collect.SetMinutes(Collect.Minutes() + minutes) end
    end
    local minus = ns.CreateButton(page, L["-30 min"], 80, Step(-STEP_MINUTES))
    minus:SetPoint("LEFT", length, "RIGHT", 12, 0)
    local plus = ns.CreateButton(page, L["+30 min"], 80, Step(STEP_MINUTES))
    plus:SetPoint("LEFT", minus, "RIGHT", 6, 0)

    local status = ns.CreateText(page, "GameFontHighlight")
    status:SetPoint("TOPLEFT", length, "BOTTOMLEFT", 0, -16)
    status:SetWidth(WIDTH)
    page.status = status

    local elapsed = 0
    local Fill
    local function OnUpdate(_, delta)
        elapsed = elapsed + delta
        if elapsed >= 1 then
            Fill()
        end
    end

    -- The state; the time left is redrawn once a second, only while the mode is on.
    function Fill()
        elapsed = 0
        local on = Collect.IsActive()
        local usable = on or ns.Share.IsEnabled()
        box:SetChecked(on)
        box:SetEnabled(usable)
        label:SetFontObject(usable and "GameFontHighlight" or "GameFontDisable")
        length:SetText(L["Length: %s"]:format(Collect.TimeText(Collect.Minutes() * 60)))
        status:SetText(Collect.StatusText())
        page:SetScript("OnUpdate", on and OnUpdate or nil)
    end

    box:SetScript("OnClick", function()
        Collect.Toggle()
        Fill() -- a refused start fires nothing, and the click has already changed the check
    end)
    ns.On("SETTINGS_CHANGED", function(key)
        if (key == "collect" or key == "shareDB") and page:IsShown() then
            Fill()
        end
    end)
    return Fill
end

ns.RegisterEvent("PLAYER_LOGIN", function()
    if Settings and Settings.RegisterCanvasLayoutSubcategory then
        ns.SettingsUI.AddPage(ns.SettingsUI.CreatePage(BuildPage), L["Collection mode"])
    end
end)

-- The entry says what a click does.
ns.MinimapMenu.AddEntries(function(root)
    local text
    if Collect.IsActive() then
        text = L["Stop collecting (%s left)"]:format(Collect.TimeText(Collect.Remaining()))
    else
        text = L["Start collecting (%s)"]:format(Collect.TimeText(Collect.Minutes() * 60))
    end
    root:CreateButton(text, Collect.Toggle)
end)
