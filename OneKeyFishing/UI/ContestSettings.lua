-- ContestSettings: the "Extravaganza" settings page (spec 025, research R18), the last page, after "Import and
-- export". The main switch, then its rows: the notices before the start and during the contest, the counter under the
-- indicator and in the compact statistics, the pin on Riggle at 40, the catch areas on the maps and when they show.
-- Each row writes its key of ns.db.settings and fires SETTINGS_CHANGED(key); the main switch greys the others and keeps
-- their values.
local _, ns = ...
local L = ns.L

local PADDING = 16
local INDENT = 24
local ROW_GAP = 6
local LABEL_WIDTH = 500

local page

-- The rows under the main switch (data-model "Settings"), built when the page is made: the texts need the language.
local function Rows()
    return {
        { key = "contestBefore", label = L["Notices before the start"],
            tooltip = L["A day, an hour, 30 minutes and 5 minutes before the start."] },
        { key = "contestDuring", label = L["Notices during the contest"],
            tooltip = L["The start, the first winner and the end."] },
        { key = "contestIndicator", label = L["Show the Tastyfish counter under the indicator"],
            tooltip = L["During the contest in Stranglethorn Vale."] },
        { key = "contestCompact", label = L["Show the Tastyfish counter in the compact statistics"],
            tooltip = L["During the contest in Stranglethorn Vale, and the title's end while it lasts."] },
        { key = "contestPin", label = L["Pin Riggle at 40"],
            tooltip = L["Once per contest, when the bags first hold 40 Speckled Tastyfish."] },
        { key = "contestAreas", label = L["Show catch areas on the maps"], legend = true },
    }
end

-- The areas' legend (research R19): the bands against the best square, paler from one player.
local function AddLegend()
    GameTooltip:AddLine(L["Where players of the addon caught Speckled Tastyfish, on the world map and the minimap:"],
        1, 1, 1, true)
    local colors = ns.ContestLayer.COLORS -- UI/ContestMapLayer.lua, loaded before this file
    for _, band in ipairs({ { "green", L["Green: the most"] }, { "yellow", L["Yellow: many"] },
        { "orange", L["Orange: some"] }, { "red", L["Red: few"] } }) do
        local c = colors[band[1]]
        GameTooltip:AddLine(band[2], c[1], c[2], c[3])
    end
    GameTooltip:AddLine(L["Paler: from one player only"], 0.8, 0.8, 0.8)
end

local function ShowTooltip(button)
    if not (button.tooltip or button.legend) then
        return
    end
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:AddLine(button.text:GetText())
    if button.tooltip then
        GameTooltip:AddLine(button.tooltip, 1, 1, 1, true)
    end
    if button.legend then
        AddLegend()
    end
    GameTooltip:Show()
end

-- A checkbox or radio row: the button and its label, the tooltip on the button.
local function CreateRow(parent, template, label)
    local button, text = ns.CreateCheckRow(parent, template, label, LABEL_WIDTH)
    button.text = text
    button:SetScript("OnEnter", ShowTooltip)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return button
end

local function Write(key, value)
    ns.db.settings[key] = value
    ns.Fire("SETTINGS_CHANGED", key)
end

local function CreatePage()
    local frame = CreateFrame("Frame")
    frame:Hide() -- the panel shows it with Show (UI/Settings.lua)
    local title = ns.CreateText(frame, "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", PADDING, -PADDING)
    title:SetText(L["Stranglethorn Fishing Extravaganza"])
    local about = ns.CreateText(frame, "GameFontHighlightSmall")
    about:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    about:SetWidth(LABEL_WIDTH + 30)
    about:SetText(L["The window and /okf event work with the helper off too."])

    local main = CreateRow(frame, "UICheckButtonTemplate", L["Extravaganza helper"])
    main:SetPoint("TOPLEFT", about, "BOTTOMLEFT", 0, -12)
    main.tooltip = L["Notices, the Tastyfish counter, the pin on Riggle and the catch areas of the Sunday contest."]
    main.key = "contestHelper"
    main:SetScript("OnClick", function(self) Write("contestHelper", self:GetChecked() == true) end)
    frame.boxes = { main }

    local below = main
    for _, row in ipairs(Rows()) do
        local box = CreateRow(frame, "UICheckButtonTemplate", row.label)
        box:SetPoint("TOPLEFT", below, "BOTTOMLEFT", below == main and INDENT or 0, -ROW_GAP)
        box.key, box.tooltip, box.legend = row.key, row.tooltip, row.legend
        box:SetScript("OnClick", function(self) Write(self.key, self:GetChecked() == true) end)
        table.insert(frame.boxes, box)
        below = box
    end

    -- "When": two radio rows under the areas' row.
    frame.radios = {}
    local choices = { { value = "day", label = L["On contest day"] }, { value = "always", label = L["Always"] } }
    for _, choice in ipairs(choices) do
        local radio = CreateRow(frame, "UIRadioButtonTemplate", choice.label)
        radio:SetSize(20, 20)
        radio.text:SetPoint("TOPLEFT", radio, "TOPRIGHT", 4, -4)
        radio:SetPoint("TOPLEFT", below, "BOTTOMLEFT", below == frame.boxes[#frame.boxes] and INDENT or 0, -ROW_GAP)
        radio.value = choice.value
        radio:SetScript("OnClick", function(self)
            Write("contestAreasWhen", self.value)
            frame.Sync()
        end)
        table.insert(frame.radios, radio)
        below = radio
    end

    -- The checks from the settings; the rows under the main switch greyed while it is off (their values kept), the
    -- radio rows also while the areas are off.
    function frame.Sync()
        local settings = ns.db.settings
        local on = settings.contestHelper == true
        for index, box in ipairs(frame.boxes) do
            box:SetChecked(settings[box.key] == true)
            if index > 1 then
                box:SetEnabled(on)
                box.text:SetFontObject(on and "GameFontHighlight" or "GameFontDisable")
            end
        end
        local when = settings.contestAreasWhen == "always" and "always" or "day"
        local areas = on and settings.contestAreas == true
        for _, radio in ipairs(frame.radios) do
            radio:SetChecked(radio.value == when)
            radio:SetEnabled(areas)
            radio.text:SetFontObject(areas and "GameFontHighlight" or "GameFontDisable")
        end
    end
    frame:SetScript("OnShow", frame.Sync)
    ns.On("SETTINGS_CHANGED", function(key)
        if type(key) == "string" and key:find("^contest") and frame:IsShown() then
            frame.Sync()
        end
    end)
    return frame
end

ns.RegisterEvent("PLAYER_LOGIN", function()
    if not (Settings and Settings.RegisterCanvasLayoutSubcategory and ns.SettingsUI and ns.SettingsUI.AddPage) then
        return
    end
    -- After UI/TransferPage.lua's page (TOC order): the last page under OneKeyFishing.
    page = CreatePage()
    ns.SettingsUI.AddPage(page, L["Extravaganza"])
end)
