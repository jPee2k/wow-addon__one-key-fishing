-- Settings: Esc -> Options -> AddOns -> OneKeyFishing.
-- Canvas pages with plain widgets, so they do not depend on the Settings setting-type API.
--   OneKeyFishing  - keys, feature toggles, actions
--   Fishing gear   - chosen pole and the list of extra fishing items
--   Shared database - the exchange of catch data with other players (Share.lua) and its state
--   Notifications  - the notices on the screen: their place, the catches, the warnings, the sounds' state (spec 034)
--   Sound effects  - the fishing sounds, their volume, game sound in the background, the splash focus (spec 013)
--   Auction prices - the price source of the catch value (spec 019)
--   Import and export - UI/TransferPage.lua, through SettingsUI.AddPage (spec 027); later pages the same way
local _, ns = ...
local L = ns.L

local SettingsUI = {}
ns.SettingsUI = SettingsUI

local PADDING = 16

-- Built when the page is created: the labels need the language, which is set after the files load.
local function Toggles()
    return {
        { key = "autoLoot", label = L["Auto loot while fishing"] },
        { key = "bobberIcon", label = L["Show the interact icon over the bobber"] },
        { key = "exitOnCombat", label = L["Leave fishing mode when attacked"] },
        { key = "gear", label = L["Equip fishing pole and fishing gear"] },
        { key = "lure", label = L["Apply lures automatically"] },
        { key = "openContainers", label = L["Open clams and fished containers"] },
        { key = "indicator", label = L["Show the action indicator and cast timer"] },
        { key = "lockIndicator", label = L["Lock the indicator position"] },
        { key = "sessionTimer", label = L["Show session fishing time under the indicator"] },
        -- fishing mode opens the statistics window folded and closes what it opened (UI/StatsFrame.lua, spec 036)
        { key = "compactWithMode", label = L["Open the compact statistics with fishing mode"] },
        { key = "pauseOnAFK", label = L["Pause the fishing timer while AFK"] },
        { key = "camera", label = L["Zoom the camera while fishing"] },
        { key = "minimapButton", label = L["Show the minimap button"] },
        { key = "tooltipChances", label = L["Show catch chances in tooltips"] },
        { key = "poolMap", label = L["Show fishing pools on the maps"] }, -- spec 040: both map layers
    }
end

local COLUMN_OFFSET = 300

local mainCategory, shareCategory, notificationsCategory, soundCategory

-- A settings page: an empty hidden frame, filled by its first OnShow, since most sessions open none (spec 044 research
-- R11). build(page) makes the widgets and listens to what they follow; it returns what every OnShow runs, the first
-- one too. A widget made in there gets no OnShow of its own that time, so it is filled where it is made or by that
-- function. The panel shows a page with SetParent + Show (Blizzard_SettingsPanel.lua DisplayLayout): a frame is
-- created shown, that Show would change nothing and send no OnShow, hence the Hide.
-- So a page appears complete at its first show, also when a command opens it (V133, confirmed 2027-01-02).
function SettingsUI.CreatePage(build)
    local page = CreateFrame("Frame")
    page:Hide()
    page:SetScript("OnShow", function()
        page:SetScript("OnShow", nil) -- an error in build is not repeated over what it left
        local Fill = build(page)
        page:SetScript("OnShow", Fill)
        Fill()
    end)
    return page
end

---------------------------------------------------------------------------
-- Widgets
---------------------------------------------------------------------------
local function CreateText(parent, template, text)
    local fontString = parent:CreateFontString(nil, "ARTWORK", template)
    fontString:SetJustifyH("LEFT")
    if text then
        fontString:SetText(text)
    end
    return fontString
end

local function CreateCheckbox(parent, label, getValue, setValue)
    local checkbox, text = ns.CreateCheckRow(parent, "UICheckButtonTemplate", label, COLUMN_OFFSET - 40)
    checkbox.label = text
    checkbox:SetChecked(getValue()) -- made while its page is shown: no OnShow the first time
    checkbox:SetScript("OnShow", function(self) self:SetChecked(getValue()) end)
    checkbox:SetScript("OnClick", function(self) setValue(self:GetChecked()) end)
    return checkbox
end

-- A checkbox for one key of ns.db.settings: writes it and fires SETTINGS_CHANGED (the key), which the modules read.
local function CreateSettingCheckbox(parent, key, label)
    return CreateCheckbox(parent, label,
        function() return ns.db.settings[key] == true end,
        function(value)
            ns.db.settings[key] = value == true
            ns.Fire("SETTINGS_CHANGED", key)
        end)
end

local CreateButton = ns.CreateButton -- UI/Widgets.lua

local ItemDisplay = ns.ItemDisplay -- Core/Data.lua

---------------------------------------------------------------------------
-- Language
---------------------------------------------------------------------------
local RELOAD_POPUP = "ONEKEYFISHING_RELOAD_LANGUAGE"

-- The stored preference as the menu sees it: a code that is not shipped (any more) counts as "auto".
local function SelectedLanguage()
    local preference = ns.db.settings.language
    return ns.translations[preference] and preference or "auto"
end

-- The text of the language button: a language by its own name, else the client's language.
function SettingsUI.LanguageLabel(value)
    local translation = value ~= "auto" and ns.translations[value]
    return translation and translation.name or L["Game client language"]
end

-- Saves the preference ("auto" or a language code). The new language shows after a reload, which only the
-- player's click on "Reload now" starts.
function SettingsUI.ChooseLanguage(value)
    if value ~= "auto" and not ns.translations[value] then
        return
    end
    if value ~= ns.db.settings.language then
        ns.db.settings.language = value
        -- The player has found the language menu: the one-time hint about it (Core.lua) is no longer needed.
        ns.db.settings.languageHintShown = true
    end
    -- No reload when the interface would come back in the language it already has (e.g. "Deutsch" picked on
    -- a German client that follows the client language); a reload offered for an earlier choice is withdrawn.
    -- Picking a language that still waits for its reload ("Later") offers the reload again.
    if ns.ResolveLanguage(value, GetLocale()) == ns.language then
        StaticPopup_Hide(RELOAD_POPUP)
        return
    end
    ns.ShowPopup(RELOAD_POPUP, L["The language changes after reloading the interface."], function() ReloadUI() end,
        L["Reload now"], L["Later"])
end

-- "Game client language" first, then every shipped language by its own name.
local function LanguageChoices()
    local choices = { { value = "auto", text = SettingsUI.LanguageLabel("auto") } }
    for _, language in ipairs(ns.GetLanguages()) do
        table.insert(choices, { value = language.code, text = language.name })
    end
    return choices
end

local function OpenLanguageMenu(owner, onChosen)
    ns.OpenRadioMenu(owner, LanguageChoices(), function(value) return SelectedLanguage() == value end,
        function(value)
            SettingsUI.ChooseLanguage(value)
            onChosen()
        end, "language")
end

local function ShowLanguageTooltip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(L["Interface language"])
    local wrap = not ns.TallGlyphs() -- Core.lua: wrapped Korean and Chinese lines fell below the frame
    GameTooltip:AddLine(L["Korean and Chinese may show as squares on a game client in another language."],
        1, 1, 1, wrap)
    GameTooltip:AddLine(L["Pick English to get a readable interface back."], 1, 1, 1, wrap)
    if not wrap then
        GameTooltip:AddLine(" ")
    end
    GameTooltip:Show()
end

-- "Language: [button]" in the top right corner of the main page; returns a function that updates the button.
local function CreateLanguageControl(page)
    local button
    local function Update()
        button:SetText(SettingsUI.LanguageLabel(SelectedLanguage()))
    end
    button = CreateButton(page, "", 160, function(self) OpenLanguageMenu(self, Update) end)
    button:SetPoint("TOPRIGHT", -PADDING, -PADDING + 4)
    button:SetScript("OnEnter", ShowLanguageTooltip)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local label = CreateText(page, "GameFontHighlight", L["Language:"])
    label:SetPoint("RIGHT", button, "LEFT", -8, 0)
    return Update
end

---------------------------------------------------------------------------
-- Main page
---------------------------------------------------------------------------
local function BuildMainPage(page)
    local title = CreateText(page, "GameFontNormalLarge", "OneKeyFishing")
    title:SetPoint("TOPLEFT", PADDING, -PADDING)
    local version = CreateText(page, "GameFontDisableSmall", "v" .. ns.version)
    version:SetPoint("LEFT", title, "RIGHT", 8, 0)
    local UpdateLanguage = CreateLanguageControl(page)

    local keysHeader = CreateText(page, "GameFontNormal", L["Keys"])
    keysHeader:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -18)
    local keys = CreateText(page, "GameFontHighlight")
    keys:SetPoint("TOPLEFT", keysHeader, "BOTTOMLEFT", 0, -6)
    keys:SetWidth(560) -- up to two keys per action
    local keysHint = CreateText(page, "GameFontDisableSmall",
        L["Change them in Options -> Keybindings -> OneKeyFishing."])
    keysHint:SetPoint("TOPLEFT", keys, "BOTTOMLEFT", 0, -4)
    keysHint:SetWidth(560)
    -- WoW behaviour: punctuation keys are named by the character the current Windows layout types.
    local layoutHint = CreateText(page, "GameFontDisableSmall",
        L["WoW names punctuation keys (' ; [ , .) by keyboard language: bind them in both slots, once per language."])
    layoutHint:SetPoint("TOPLEFT", keysHint, "BOTTOMLEFT", 0, -2)
    layoutHint:SetWidth(560)

    local featuresHeader = CreateText(page, "GameFontNormal", L["Features"])
    featuresHeader:SetPoint("TOPLEFT", layoutHint, "BOTTOMLEFT", 0, -18)
    -- Two columns so the page fits without scrolling.
    local toggles = Toggles()
    local perColumn = math.ceil(#toggles / 2)
    local checkboxes = {}
    for i, toggle in ipairs(toggles) do
        checkboxes[i] = CreateSettingCheckbox(page, toggle.key, toggle.label)
    end
    local note = CreateText(page, "GameFontDisableSmall",
        L["Auto loot, bobber icon and gear changes apply the next time you enter fishing mode."])
    note:SetWidth(560)
    -- A label that wraps pushes the next checkbox down, and the note goes under the taller column. Laid out
    -- again on every show, because a wrapped label is only measured reliably once the page is shown.
    local function LayoutToggles()
        local bottom = { 0, 0 }
        for i, checkbox in ipairs(checkboxes) do
            local column = i <= perColumn and 1 or 2
            local y = bottom[column] - 4
            checkbox:ClearAllPoints()
            checkbox:SetPoint("TOPLEFT", featuresHeader, "BOTTOMLEFT", (column - 1) * COLUMN_OFFSET - 2, y)
            bottom[column] = y - 26 - math.max(0, (checkbox.label:GetStringHeight() or 0) - 14)
        end
        note:ClearAllPoints()
        note:SetPoint("TOPLEFT", featuresHeader, "BOTTOMLEFT", 0, math.min(bottom[1], bottom[2]) - 6)
    end

    -- Camera distance: - value +
    local cameraLabel = CreateText(page, "GameFontHighlight", L["Camera distance while fishing:"])
    cameraLabel:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -12)
    local cameraValue = CreateText(page, "GameFontHighlight")
    local function ChangeDistance(step)
        cameraValue:SetText(ns.Camera.SetDistance(ns.db.settings.cameraDistance + step))
    end
    local minus = CreateButton(page, "-", 26, function() ChangeDistance(-1) end)
    minus:SetPoint("LEFT", cameraLabel, "RIGHT", 8, 0)
    cameraValue:SetPoint("LEFT", minus, "RIGHT", 8, 0)
    cameraValue:SetWidth(24)
    cameraValue:SetJustifyH("CENTER")
    local plus = CreateButton(page, "+", 26, function() ChangeDistance(1) end)
    plus:SetPoint("LEFT", cameraValue, "RIGHT", 8, 0)

    local actionsHeader = CreateText(page, "GameFontNormal", L["Actions"])
    actionsHeader:SetPoint("TOPLEFT", cameraLabel, "BOTTOMLEFT", 0, -18)
    local toggleButton = CreateButton(page, L["Toggle fishing mode"], 180, function() ns.Mode.Toggle() end)
    toggleButton:SetPoint("TOPLEFT", actionsHeader, "BOTTOMLEFT", 0, -8)
    local reportButton = CreateButton(page, L["Debug report"], 140, function() ns.ShowDebugReport() end)
    reportButton:SetPoint("LEFT", toggleButton, "RIGHT", 8, 0)
    local statsButton = CreateButton(page, L["Open statistics"], 140, function() ns.StatsFrame.OpenStats() end)
    statsButton:SetPoint("LEFT", reportButton, "RIGHT", 8, 0)
    local resetButton = CreateButton(page, L["Reset indicator position"], 190, function()
        ns.Indicator.ResetPosition()
    end)
    resetButton:SetPoint("TOPLEFT", toggleButton, "BOTTOMLEFT", 0, -6)
    -- No auction scan button here: opening the settings closes the auction house window, so it could never be
    -- pressed (seen in game 2026-11-18).

    return function()
        LayoutToggles()
        UpdateLanguage()
        cameraValue:SetText(ns.db.settings.cameraDistance)
        keys:SetText((L["Fishing action: %s      Toggle fishing mode: %s"]):format(
            ns.KeyText("ONEKEYFISHING_ACTION"), ns.KeyText("ONEKEYFISHING_TOGGLE")))
    end
end

---------------------------------------------------------------------------
-- Fishing gear page
---------------------------------------------------------------------------
-- Two scroll lists of the same rows (specs/037-simple-batch research R8): the gear list ("Extra fishing gear") and the
-- items the player has ("Your items"). The Settings window keeps the game's bags closed while it is open (a center
-- panel), so "Your items" is how the page adds gear without closing it. Fixed places from the page's top: a list
-- (ns.CreateList) is placed by its offset.
local GEAR_LINE = 24
local GEAR_LIST_ROWS = 5
local GEAR_LIST_WIDTH = 584
local GREY = 0.5

-- An element: { itemID, bonus (a number, or "hat"), blockedBy (an item ID or nil) }; the row's button runs
-- onClick(itemID).
local function GearRowInitializer(buttonLabel, onClick)
    return function(row, element)
        if not row.name then
            row:SetSize(GEAR_LIST_WIDTH - 24, GEAR_LINE)
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(20, 20)
            row.icon:SetPoint("LEFT")
            row.name = CreateText(row, "GameFontHighlight")
            row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
            row.name:SetWidth(230)
            row.name:SetWordWrap(false)
            row.bonus = CreateText(row, "GameFontHighlight")
            row.bonus:SetPoint("LEFT", row.name, "RIGHT", 6, 0)
            row.bonus:SetWidth(70)
            row.bonus:SetWordWrap(false)
            row.slot = CreateText(row, "GameFontDisable")
            row.slot:SetPoint("LEFT", row.bonus, "RIGHT", 6, 0)
            row.slot:SetWidth(150)
            row.slot:SetWordWrap(false)
            row.button = CreateButton(row, buttonLabel, 70, function() onClick(row.itemID) end)
            row.button:SetPoint("RIGHT")
            row:SetScript("OnEnter", function(self)
                if self.itemID then
                    ns.ShowItemTooltip(self, self.itemID)
                    if self.blockedBy then
                        -- The slot column cuts a long name: the tooltip names the item that takes the slot in full.
                        GameTooltip:AddLine(L["Slot taken by %s"]:format(ItemDisplay(self.blockedBy)), 1, 0.82, 0,
                            true)
                        GameTooltip:Show()
                    end
                end
            end)
            row:SetScript("OnLeave", function() GameTooltip:Hide() end)
            -- A chat link click gives the item's link (spec 037); the row's button keeps its own click.
            row:SetScript("OnMouseUp", function(self, button) ns.LinkItemClick(self.itemID, button) end)
        end
        local itemID = element.itemID
        row.itemID, row.blockedBy = itemID, element.blockedBy
        local display, icon = ItemDisplay(itemID)
        row.icon:SetTexture(icon)
        local blocked = element.blockedBy ~= nil
        row.icon:SetDesaturated(blocked)
        -- A blocked item: its plain name in grey (a link keeps its own colour), and the item that takes its slot.
        row.name:SetText(blocked and (C_Item.GetItemInfo(itemID) or display) or display)
        row.name:SetTextColor(blocked and GREY or 1, blocked and GREY or 1, blocked and GREY or 1)
        if element.bonus == "hat" then
            row.bonus:SetText(L["Lure hat"])
        else
            row.bonus:SetText((element.bonus or 0) > 0 and ("+%d"):format(element.bonus) or "")
        end
        if blocked then
            local taker = C_Item.GetItemInfo(element.blockedBy) or ItemDisplay(element.blockedBy)
            row.slot:SetText(L["Slot taken by %s"]:format(taker))
        else
            row.slot:SetText(ns.Gear.GetSlotName(itemID))
        end
    end
end

local function BuildGearPage(page)
    local title = CreateText(page, "GameFontNormalLarge", L["Fishing gear"])
    title:SetPoint("TOPLEFT", PADDING, -PADDING)

    -- Pole
    local poleHeader = CreateText(page, "GameFontNormal", L["Fishing pole"])
    poleHeader:SetPoint("TOPLEFT", PADDING, -50)
    local poleText = CreateText(page, "GameFontHighlight")
    poleText:SetPoint("TOPLEFT", PADDING, -68)
    poleText:SetWidth(560)
    local autoPoleButton = CreateButton(page, L["Use the best pole automatically"], 240, function()
        ns.Gear.ClearPole()
    end)
    autoPoleButton:SetPoint("TOPLEFT", PADDING, -86)

    local status = CreateText(page, "GameFontHighlightSmall")
    local function Report(ok, message)
        status:SetText((ok and "|cff55ff55%s|r" or "|cffff5555%s|r"):format(message))
    end

    -- The gear list
    local listHeader = CreateText(page, "GameFontNormal", L["Extra fishing gear"])
    listHeader:SetPoint("TOPLEFT", PADDING, -122)
    local listOpts = { height = GEAR_LIST_ROWS * GEAR_LINE, line = GEAR_LINE, x = PADDING, width = GEAR_LIST_WIDTH }
    page.gearList = ns.CreateList(page, -140, GearRowInitializer(L["Remove"], function(itemID)
        ns.Gear.RemoveItem(itemID)
    end), listOpts)
    local emptyText = CreateText(page, "GameFontDisable", L["No items yet."])
    emptyText:SetPoint("TOPLEFT", PADDING, -146)

    -- Your items
    local ownHeader = CreateText(page, "GameFontNormal", L["Your items"])
    ownHeader:SetPoint("TOPLEFT", PADDING, -282)
    local addAllButton = CreateButton(page, L["Add all"], 100, function()
        local added = ns.Gear.AddAll()
        Report(added > 0, added > 0 and L["Added %d item(s)."]:format(added)
            or L["No new items with a fishing bonus found."])
    end)
    addAllButton:SetPoint("LEFT", ownHeader, "RIGHT", 12, 0)
    page.ownList = ns.CreateList(page, -302, GearRowInitializer(L["Add"], function(itemID)
        Report(ns.Gear.AddItem(itemID))
    end), listOpts)
    local ownEmpty = CreateText(page, "GameFontDisable", L["No fishing gear in your bags."])
    ownEmpty:SetPoint("TOPLEFT", PADDING, -308)

    -- Add by name, and the advice
    local addHeader = CreateText(page, "GameFontNormal", L["Add an item"])
    addHeader:SetPoint("TOPLEFT", PADDING, -440)
    -- The switch of Alt+Click (spec 039): off for players whose other addons use Alt; the page's ways stay.
    local altClick = CreateSettingCheckbox(page, "gearAltClick", L["Alt+Click items to add or remove fishing gear"])
    altClick:SetPoint("TOPLEFT", PADDING - 2, -458)
    altClick.label:SetWidth(530)
    -- The hint names Alt+Click only while the switch is on (set in Refresh).
    local addHint = CreateText(page, "GameFontDisableSmall")
    addHint:SetPoint("TOPLEFT", PADDING, -486)
    addHint:SetWidth(560)

    local input = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
    input:SetSize(320, 22)
    input:SetAutoFocus(false)
    input:SetPoint("TOPLEFT", PADDING + 6, -526) -- room for a hint of three lines (German)

    local function AddItem(itemID)
        if not itemID then
            local message = ns.db.settings.gearAltClick == true
                and L["Item not found. Check the name, or Alt+Click the item in your bags."]
                or L["Item not found. Check the name."]
            status:SetText("|cffff5555" .. message .. "|r")
            return
        end
        local ok, message = ns.Gear.AddItem(itemID)
        Report(ok, message)
        if ok then
            input:SetText("")
            input:ClearFocus()
        end
    end

    local addButton = CreateButton(page, L["Add"], 80, function() AddItem(ns.ParseItem(input:GetText())) end)
    addButton:SetPoint("LEFT", input, "RIGHT", 8, 0)
    status:SetPoint("TOPLEFT", PADDING, -554)
    status:SetWidth(560)

    input:SetScript("OnEnterPressed", function(self) AddItem(ns.ParseItem(self:GetText())) end)
    input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    local function Refresh()
        if not page:IsVisible() then -- the OnShow refresh catches up
            return
        end
        if ns.db.settings.gearAltClick == true then
            addHint:SetText(
                L["Add an item from Your items above, or Alt+Click it in your bags when this window is closed."]
                .. "\n" .. L["Alt+Click it again to remove it. You can also type an item's name."])
        else
            addHint:SetText(
                L["Add an item from Your items above, or type its name. Remove it with Remove in the list."])
        end
        local chosen = ns.Gear.GetChosenPole()
        if chosen then
            local link = ItemDisplay(chosen)
            poleText:SetText((L["Chosen: %s (+%d)"]):format(link, ns.GetFishingBonus(chosen)))
            autoPoleButton:Show()
        else
            local best, bonus = ns.Gear.FindBestPole()
            poleText:SetText(best and (L["Automatic, best in your bags: %s (+%d)"]):format(ItemDisplay(best), bonus)
                or L["Automatic: no fishing pole in your bags."])
            autoPoleButton:Hide()
        end

        local items, blocked = ns.Gear.GetItems(), ns.Gear.Conflicts()
        local elements = {}
        for _, itemID in ipairs(items) do
            table.insert(elements, { itemID = itemID, blockedBy = blocked[itemID],
                bonus = ns.IsLureHat(itemID) and "hat" or ns.GetFishingBonus(itemID) })
        end
        page.gearList.Show(elements, true)
        emptyText:SetShown(#elements == 0)

        local own, addable = {}, false
        for _, candidate in ipairs(ns.Gear.Candidates()) do
            table.insert(own, { itemID = candidate.itemID,
                bonus = candidate.kind == "hat" and "hat" or candidate.bonus })
            -- Add all skips the poles (Gear.AddAll): with only poles listed it has nothing to add.
            addable = addable or candidate.kind ~= "pole"
        end
        page.ownList.Show(own, true)
        ownEmpty:SetShown(#own == 0)
        addAllButton:SetEnabled(addable)
    end

    ns.On("GEAR_LIST_CHANGED", Refresh)
    ns.On("SETTINGS_CHANGED", function(key)
        if key == "gearAltClick" then
            status:SetText("") -- a message may name Alt+Click
            Refresh()
        end
    end)
    -- Item names and icons load asynchronously the first time; the bags and the worn items change "Your items".
    ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", Refresh)
    ns.RegisterEvent("BAG_UPDATE_DELAYED", Refresh)
    ns.RegisterEvent("PLAYER_EQUIPMENT_CHANGED", Refresh)
    return function()
        status:SetText("")
        Refresh()
    end
end

---------------------------------------------------------------------------
-- Shared database page
---------------------------------------------------------------------------
local STATUS_INTERVAL = 1 -- seconds between status updates while the page is shown

-- Top to bottom: the setting, what is shared, the state. Part 3 (the public channel) adds its setting below the
-- first one and extends the text.
local function BuildSharePage(page)
    local title = CreateText(page, "GameFontNormalLarge", L["Shared database"])
    title:SetPoint("TOPLEFT", PADDING, -PADDING)

    local checkbox = CreateCheckbox(page, L["Use the shared catch database"],
        function() return ns.Share.IsEnabled() end,
        function(value) ns.Share.SetEnabled(value) end)
    checkbox:SetPoint("TOPLEFT", title, "BOTTOMLEFT", -2, -14)
    checkbox.label:SetWidth(520)

    -- The public channel (part 3), only while the release has it: a second setting, greyed out while sharing is off,
    -- and the channel's state under it.
    local below, channelBox, channelLine = checkbox, nil, nil
    if ns.Channel.AVAILABLE then
        channelBox = CreateCheckbox(page, L["Use the public channel"],
            function() return ns.Channel.IsEnabled() end,
            function(value) ns.Channel.SetEnabled(value) end)
        channelBox:SetPoint("TOPLEFT", checkbox, "BOTTOMLEFT", 0, -6)
        channelBox.label:SetWidth(520)
        channelLine = CreateText(page, "GameFontHighlightSmall")
        channelLine:SetPoint("TOPLEFT", channelBox, "BOTTOMLEFT", 30, -2)
        channelLine:SetWidth(530)
        page.channelBox, page.channelLine = channelBox, channelLine
        below = channelBox
    end

    local sentences = {
        L["Your catches (items, counts, map cells, the average spot you fish from) are shared under a random ID."],
        L["They go to addon users in your guild, group and friends list. No names or gear."],
        L["The players you exchange with can tell which ID is yours."],
    }
    if ns.Channel.AVAILABLE then
        table.insert(sentences,
            L["With the public channel on, they also go to every other addon user, through a hidden chat channel."])
        table.insert(sentences,
            L["Anyone who joins that channel by its name can see which characters in it use the addon."])
    end
    local about = CreateText(page, "GameFontHighlightSmall", table.concat(sentences, " "))
    about:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 2, channelLine and -24 or -12)
    about:SetWidth(560)
    local offText = CreateText(page, "GameFontHighlightSmall",
        L["Turned off: nothing is sent or received, and other players' data is not counted."] .. " "
        .. L["Data you imported still counts."])
    offText:SetPoint("TOPLEFT", about, "BOTTOMLEFT", 0, -6)
    offText:SetWidth(560)
    local hint = CreateText(page, "GameFontDisableSmall", "/okf share")
    hint:SetPoint("TOPLEFT", offText, "BOTTOMLEFT", 0, -6)

    local status = CreateText(page, "GameFontNormal")
    status:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -16)
    status:SetWidth(560)
    page.status = status

    -- The channel setting follows the first one: clickable only while sharing is on.
    local function SyncChannelBox()
        if channelBox then
            local on = ns.Share.IsEnabled()
            channelBox:SetEnabled(on)
            channelBox:SetChecked(ns.Channel.IsEnabled())
            channelBox.label:SetFontObject(on and "GameFontHighlight" or "GameFontDisable")
        end
    end
    ns.On("SETTINGS_CHANGED", function(key)
        if key == "shareDB" or key == "shareChannel" then
            SyncChannelBox()
        end
    end)

    local elapsed = 0
    local function Update()
        elapsed = 0
        status:SetText(ns.Share.StatusLine())
        if channelLine then
            channelLine:SetText(ns.Share.ChannelLine())
        end
    end
    page:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed >= STATUS_INTERVAL then
            Update()
        end
    end)
    return function()
        SyncChannelBox()
        Update()
    end
end

---------------------------------------------------------------------------
-- Notifications page (specs/034-notification-settings)
---------------------------------------------------------------------------
-- The switches of the notices on the screen (moved from the main page with their keys, spec 034 D8), in groups.
local function NotificationGroups()
    return {
        { header = L["Catches"], rows = {
            { key = "toasts", label = L["Show catch notifications"] },
            { key = "missToasts", label = L["Show a notice when nothing is caught"] },
            { key = "trophyToasts", label = L["Show a notice for a new trophy"] },
        } },
        { header = L["Warnings"], rows = {
            { key = "skillCapWarning", label = L["Remind me about the next Fishing rank"] },
            { key = "campBonusWarning", label = L["Warn when a camp bonus is ending"] },
            { key = "luremasterWarning", label = L["Warn when Luremaster has no lure"] }, -- spec 028
        } },
        { header = L["Fishing pools"], rows = { -- spec 040
            { key = "poolNotices", label = L["Fishing pool notices"] },
        } },
    }
end

-- Top to bottom (FR-001): the toasts' place, the groups of switches, then the sounds' state with a button to their
-- page.
local function BuildNotificationsPage(page)
    local title = CreateText(page, "GameFontNormalLarge", L["Notifications"])
    title:SetPoint("TOPLEFT", PADDING, -PADDING)

    -- The placement mode closes the panel and shows a sample to drag (UI/Toast.lua, spec 034 D5).
    local positionHeader = CreateText(page, "GameFontNormal", L["Position"])
    positionHeader:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -18)
    local moveButton = CreateButton(page, L["Move notifications"], 200, function()
        ns.Toasts.StartPlacement(true)
    end)
    moveButton:SetPoint("TOPLEFT", positionHeader, "BOTTOMLEFT", 0, -6)

    -- Each row hangs from the bottom of the previous row's label (30 px right of its box, 7 px under its top), so a
    -- label that wraps in a longer translation pushes the rows under it down (review round 2).
    local below = moveButton
    for _, group in ipairs(NotificationGroups()) do
        local header = CreateText(page, "GameFontNormal", group.header)
        if below == moveButton then
            header:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 0, -14)
        else
            header:SetPoint("TOPLEFT", below.label, "BOTTOMLEFT", -28, -19)
        end
        for index, row in ipairs(group.rows) do
            local box = CreateSettingCheckbox(page, row.key, row.label)
            if index == 1 then
                box:SetPoint("TOPLEFT", header, "BOTTOMLEFT", -2, -4)
            else
                box:SetPoint("TOPLEFT", below.label, "BOTTOMLEFT", -30, -9)
            end
            box.label:SetWidth(520)
            below = box
        end
    end

    -- The sounds stay on their page (D9): their state and a button that opens it.
    local soundsHeader = CreateText(page, "GameFontNormal", L["Sound effects"])
    soundsHeader:SetPoint("TOPLEFT", below.label, "BOTTOMLEFT", -28, -19)
    local soundsLine = CreateText(page, "GameFontHighlight")
    soundsLine:SetPoint("TOPLEFT", soundsHeader, "BOTTOMLEFT", 0, -6)
    soundsLine:SetWidth(540)
    local soundsButton = CreateButton(page, L["Sound effects"], 160, function() SettingsUI.OpenSounds() end)
    soundsButton:SetPoint("TOPLEFT", soundsLine, "BOTTOMLEFT", 0, -8)

    local function SyncSounds()
        if not page:IsVisible() then -- the OnShow redraw catches up
            return
        end
        local function State(on)
            return on and L["On"] or L["Off"]
        end
        soundsLine:SetText(L["Fishing sounds: %s. Warning sound: %s."]:format(State(ns.Sound.IsEnabled()),
            State(ns.Sound.IsWarningEnabled())))
    end
    ns.On("SETTINGS_CHANGED", function(key)
        if key == "fishingSounds" or key == "warningSound" then
            SyncSounds()
        end
    end)
    return SyncSounds
end

---------------------------------------------------------------------------
-- Sound effects page (specs/013-fishing-sounds)
---------------------------------------------------------------------------
-- An explanation under a checkbox, in the small font of the other pages: under its label, which may wrap to a second
-- line in a longer translation.
local function CreateNote(page, box, text)
    local note = CreateText(page, "GameFontHighlightSmall", text)
    note:SetPoint("TOPLEFT", box.label, "BOTTOMLEFT", 0, -4)
    note:SetWidth(530)
    return note
end

-- Top to bottom (FR-002): the fishing sounds, their volume, game sound in the background, the splash focus.
local function BuildSoundPage(page)
    local title = CreateText(page, "GameFontNormalLarge", L["Sound effects"])
    title:SetPoint("TOPLEFT", PADDING, -PADDING)

    -- The sounds switch only through Sound.SetEnabled (CLAUDE.md, cross-module rules).
    local soundsBox = CreateCheckbox(page, L["Play fishing sounds"],
        function() return ns.Sound.IsEnabled() end,
        function(value) ns.Sound.SetEnabled(value) end)
    soundsBox:SetPoint("TOPLEFT", title, "BOTTOMLEFT", -2, -14)
    soundsBox.label:SetWidth(520)
    local soundsNote = CreateNote(page, soundsBox, table.concat({
        L["A bell rings when you cast, and a sound plays when you hook."],
        L["A notification follows when the loot holds an Uncommon or better item."],
        L["Only while fishing mode is on; silent in a fight."],
    }, " "))

    -- The volume: Blizzard's own settings slider, 0-100 in steps of 10 (FR-010). A value the player picks is stored
    -- and played as a sample; setting the stored value on show plays nothing.
    -- A client without the template keeps the page and the saved volume, only without the slider (Principle IV).
    local volumeLabel = CreateText(page, "GameFontHighlight", L["Volume"])
    volumeLabel:SetPoint("TOPLEFT", soundsNote, "BOTTOMLEFT", 0, -14)
    local slider
    local mixin = MinimalSliderWithSteppersMixin
    if mixin and mixin.Event and mixin.Label then
        slider = CreateFrame("Frame", nil, page, "MinimalSliderWithSteppersTemplate")
        slider:SetPoint("LEFT", volumeLabel, "RIGHT", 16, 0)
        slider:SetSize(250, 20)
        -- Init takes the number of steps, not their size: (max - min) / step.
        -- Seen in game 2026-11-16 (V50): the template, its label, the callback and the value on .Slider work.
        local Sound = ns.Sound -- its volume grid (Sound.VOLUME_MIN, _MAX, _STEP)
        slider:Init(Sound.Volume(), Sound.VOLUME_MIN, Sound.VOLUME_MAX,
            (Sound.VOLUME_MAX - Sound.VOLUME_MIN) / Sound.VOLUME_STEP, {
            [mixin.Label.Right] = function(value) return L["%d%%"]:format(math.floor(value + 0.5)) end,
        })
        slider:RegisterCallback(mixin.Event.OnValueChanged, function(_, value)
            local percent = math.floor(value + 0.5)
            if percent ~= ns.Sound.Volume() then
                ns.Sound.SetVolume(percent)
                ns.Sound.Preview()
            end
        end, page)
    end

    -- Game audio settings for the time of fishing mode (Fishing/Mode.lua rows, applied at once while fishing). They
    -- work with the addon's sounds off too, so they are never greyed.
    local function CreateGameSetting(below, key, label, notes)
        local box = CreateSettingCheckbox(page, key, label)
        box:SetPoint("TOPLEFT", below, "BOTTOMLEFT", -30, -16)
        box.label:SetWidth(520)
        return box, CreateNote(page, box, table.concat(notes, " "))
    end
    local _, backgroundNote = CreateGameSetting(volumeLabel, "backgroundSound",
        L["Fishing sound in the background"], {
            L["All game sound keeps playing while the game window is in the background."],
            L["Only while fishing mode is on; your own game setting comes back when the mode ends."],
        })

    local _, focusNote = CreateGameSetting(backgroundNote, "splashFocus", L["Splash focus while fishing"], {
        L["Music, ambience and dialog are silenced and sound effects raised, so the bobber's splash stands out."],
        L["Lifted in a fight; everything comes back when fishing mode ends."],
    })

    -- The warning sound (spec 034): the game's sound with a red notice, its own switch (Sound.SetWarningEnabled),
    -- independent of the fishing sounds and their volume, so never greyed.
    local warningBox = CreateCheckbox(page, L["Play a sound with warnings"],
        function() return ns.Sound.IsWarningEnabled() end,
        function(value) ns.Sound.SetWarningEnabled(value) end)
    warningBox:SetPoint("TOPLEFT", focusNote, "BOTTOMLEFT", -30, -16)
    warningBox.label:SetWidth(520)
    CreateNote(page, warningBox,
        L["Red warnings (skill cap, camp bonus, Luremaster) play the game's warning sound. Silent in a fight."])

    -- The sounds switch can change from the minimap menu, the warning sound's from elsewhere too; the two game
    -- settings change only here (their checkboxes read the setting on show).
    local function Sync()
        local on = ns.Sound.IsEnabled()
        soundsBox:SetChecked(on)
        warningBox:SetChecked(ns.Sound.IsWarningEnabled())
        volumeLabel:SetFontObject(on and "GameFontHighlight" or "GameFontDisable")
        if slider then
            slider:SetEnabled(on)
            -- The mixin has no GetValue; the value is on its child Slider (Blizzard_SharedXML MinimalSlider.lua).
            if slider.Slider:GetValue() ~= ns.Sound.Volume() then
                slider:SetValue(ns.Sound.Volume())
            end
        end
    end
    ns.On("SETTINGS_CHANGED", function(key)
        if key == "fishingSounds" or key == "warningSound" then
            Sync()
        end
    end)
    return Sync
end

---------------------------------------------------------------------------
-- Auction prices page (specs/019-auctionator-prices)
---------------------------------------------------------------------------
-- Why the Auctionator switch is inactive (spec 031: a loaded Auctionator of another shape is not "not installed"),
-- or "" while it is ready.
local function AuctionatorNote(status)
    if status == "failed" then
        return L["Auctionator failed this session: the addon's own scan is in use."]
    elseif status == "unsupported" then
        return L["This version of Auctionator is not supported."]
    elseif status == "missing" then
        return L["Auctionator is not installed."]
    end
    return ""
end

-- Top to bottom: the auction price switch (moved here from the main page), the Auctionator switch nested under it,
-- the source in use and the counts; then the auction house's Fish tab: shown or not, and where the scan is without it
-- (specs/038-auction-scan-button). No scan button: opening the settings closes the auction house window.
local function BuildAuctionPage(page)
    local title = CreateText(page, "GameFontNormalLarge", L["Auction prices"])
    title:SetPoint("TOPLEFT", PADDING, -PADDING)

    -- Both switch only through Prices' setters (CLAUDE.md, cross-module rules).
    local pricesBox = CreateCheckbox(page, L["Use auction prices for catch value"],
        function() return ns.db.settings.auctionPrices == true end,
        function(value) ns.Prices.SetAuctionPrices(value) end)
    pricesBox:SetPoint("TOPLEFT", title, "BOTTOMLEFT", -2, -14)
    pricesBox.label:SetWidth(520)

    local auctionatorBox = CreateCheckbox(page, L["Take prices from Auctionator"],
        function() return ns.db.settings.auctionatorPrices == true end,
        function(value) ns.Prices.SetAuctionator(value) end)
    auctionatorBox:SetPoint("TOPLEFT", pricesBox, "BOTTOMLEFT", 24, -6)
    auctionatorBox.label:SetWidth(496)
    -- Why the switch is inactive although auction prices are on: Auctionator is missing, or it failed.
    local note = CreateText(page, "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", auctionatorBox.label, "BOTTOMLEFT", 0, -4)
    note:SetWidth(496)

    local status = CreateText(page, "GameFontHighlight")
    status:SetPoint("TOPLEFT", pricesBox, "BOTTOMLEFT", 2, -78)
    status:SetWidth(540)
    local counts = CreateText(page, "GameFontHighlight")
    counts:SetPoint("TOPLEFT", status, "BOTTOMLEFT", 0, -8)
    counts:SetWidth(540)

    -- The auction house's Fish tab (spec 038, UI/AuctionTab.lua): only the tab follows the switch (a made tab through
    -- SETTINGS_CHANGED at once, or when its shown panel hides; one not made yet at the next opening, since opening
    -- the settings closes the auction house); with Auctionator's prices it is hidden anyway, so the switch is
    -- inactive and keeps its value.
    local tabBox = CreateSettingCheckbox(page, "auctionTab", L["Show the Fish tab on the auction house"])
    tabBox:SetPoint("TOPLEFT", counts, "BOTTOMLEFT", -2, -16)
    tabBox.label:SetWidth(520)
    -- The minimap menu is there without the minimap button too: the Addon Compartment opens it (UI/Minimap.lua).
    local elsewhere = CreateText(page, "GameFontDisableSmall",
        L["The scan stays in the statistics window, the minimap menu and /okf scan."])
    elsewhere:SetPoint("TOPLEFT", tabBox.label, "BOTTOMLEFT", 0, -4)
    elsewhere:SetWidth(496)

    -- IsVisible: a page left selected when the settings panel closes keeps its own shown flag (spec 031 review).
    -- The page gets OnShow again when the panel reopens on it (V85, seen in game 2026-11-29).
    local CountsDrawn -- set below by ns.FollowCatchCounts
    local function Sync()
        if not page:IsVisible() then
            return
        end
        CountsDrawn()
        local on = ns.db.settings.auctionPrices == true
        local auctionator = ns.Prices.AuctionatorStatus()
        local installed = auctionator == "ready"
        pricesBox:SetChecked(on)
        auctionatorBox:SetChecked(ns.db.settings.auctionatorPrices == true)
        auctionatorBox:SetEnabled(on and installed)
        auctionatorBox.label:SetFontObject(on and installed and "GameFontHighlight" or "GameFontDisable")
        note:SetText(AuctionatorNote(auctionator))
        note:SetShown(not installed)
        status:SetText(ns.PriceSourceText()) -- UI/Widgets.lua: the same lines as the auction house's Fish tab
        counts:SetText(ns.CatchCountsText())
        local usable = not ns.Prices.UsesAuctionator()
        local shown = ns.db.settings.auctionTab == true
        tabBox:SetChecked(shown)
        tabBox:SetEnabled(usable)
        tabBox.label:SetFontObject(usable and "GameFontHighlight" or "GameFontDisable")
        elsewhere:SetShown(usable and not shown)
    end
    -- A switch changed; prices changed (the counts), or Auctionator failed (Prices.lua sends PRICES_CHANGED).
    ns.On("SETTINGS_CHANGED", function(key)
        if key == "auctionPrices" or key == "auctionatorPrices" or key == "auctionTab" then
            Sync()
        end
    end)
    ns.On("PRICES_CHANGED", Sync)
    -- While shown, the counts follow the catches, a reset and the item data of a catch the client loads later
    -- (spec 031 FR-006, FR-007; UI/Widgets.lua).
    CountsDrawn = ns.FollowCatchCounts(page, Sync)
    return Sync
end

---------------------------------------------------------------------------
-- Registration
---------------------------------------------------------------------------
local function OpenCategory(category)
    if not category then
        return
    end
    if InCombatLockdown() then
        ns.Print(L["Settings cannot be opened in combat."])
        return
    end
    Settings.OpenToCategory(category:GetID())
end

function SettingsUI.Open()
    OpenCategory(mainCategory)
end

-- The "Shared database" page (the "Settings" button of the one-time popup).
function SettingsUI.OpenShare()
    OpenCategory(shareCategory)
end

-- The "Sound effects" page (/okf sound).
function SettingsUI.OpenSounds()
    OpenCategory(soundCategory)
end

-- The "Notifications" page (spec 034: "Done" of the toasts' placement mode started from it).
function SettingsUI.OpenNotifications()
    OpenCategory(notificationsCategory)
end

-- Pages added by other files (specs/027-import-export, contracts/extension-points.md): registered after the addon's
-- own pages at the PLAYER_LOGIN registration, queued until then. Returns a function that opens the page.
local addedPages = {} -- { frame, title, category }
local registered = false

local function RegisterAdded(entry)
    entry.frame:Hide()
    entry.category = Settings.RegisterCanvasLayoutSubcategory(mainCategory, entry.frame, entry.title)
end

function SettingsUI.AddPage(frame, title)
    local entry = { frame = frame, title = title }
    table.insert(addedPages, entry)
    if registered then
        RegisterAdded(entry)
    end
    return function() OpenCategory(entry.category) end
end

-- The "Import and export" page on a choice ("import" or "export"; /okf share import|export). Set by
-- UI/TransferPage.lua.
function SettingsUI.OpenTransfer(choice)
    if SettingsUI.transferOpener then
        SettingsUI.transferOpener(choice)
    end
end

ns.RegisterEvent("PLAYER_LOGIN", function()
    if not (Settings and Settings.RegisterCanvasLayoutCategory) then
        ns.Print(L["Settings panel is not available in this client."])
        return
    end
    mainCategory = Settings.RegisterCanvasLayoutCategory(SettingsUI.CreatePage(BuildMainPage), "OneKeyFishing")
    local function Register(build, name)
        return Settings.RegisterCanvasLayoutSubcategory(mainCategory, SettingsUI.CreatePage(build), name)
    end
    Register(BuildGearPage, L["Fishing gear"])
    shareCategory = Register(BuildSharePage, L["Shared database"])
    notificationsCategory = Register(BuildNotificationsPage, L["Notifications"])
    soundCategory = Register(BuildSoundPage, L["Sound effects"])
    Register(BuildAuctionPage, L["Auction prices"])
    registered = true
    for _, entry in ipairs(addedPages) do
        RegisterAdded(entry)
    end
    Settings.RegisterAddOnCategory(mainCategory)
end)
