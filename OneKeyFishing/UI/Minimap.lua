-- Minimap: a draggable minimap button and the Addon Compartment entry.
--   Left-click: toggle fishing mode     Shift+Left-click: statistics     Right-click: menu with every action
local _, ns = ...
local L = ns.L

local Minimap_ = {} -- the module's own table: no other file reads it

local ICON = "Interface\\Icons\\Trade_Fishing"

local button

-- Entries added by files loaded later (specs/027-import-export, contracts/extension-points.md): fn(root) adds its
-- buttons after the addon's own; each runs protected, so one that fails leaves the menu whole.
local addedEntries = {}
ns.MinimapMenu = {
    AddEntries = function(fn)
        table.insert(addedEntries, fn)
    end,
}

-- The addon's own menu (ns.OpenMenu, UI/Widgets.lua), never the game's: rows the game's menu pool creates for addon
-- code stay tainted, and a unit menu reusing one could not set a raid marker in a fight (specs/029-blocked-actions).
local function OpenMenu(owner)
    ns.OpenMenu(owner, function(_, root)
        root:CreateButton(ns.Mode.IsActive() and L["Leave fishing mode"] or L["Enter fishing mode"], ns.Mode.Toggle)
        root:CreateButton(L["Statistics"], ns.StatsFrame.OpenStats)
        root:CreateButton(L["Catalog"], function() ns.StatsFrame.OpenCatalog() end)
        root:CreateButton(L["Best places"], ns.StatsFrame.OpenBest)
        -- The Extravaganza's window, its status in the entry (spec 025); none before a restart after the update.
        if ns.ContestWindow and ns.Contest and ns.Contest.IsOn() then
            root:CreateButton(ns.Contest.Status().line, function() ns.ContestWindow.Open() end)
        end
        root:CreateButton(L["Settings"], ns.SettingsUI.Open)
        -- A button whose text says what a click does, like the fishing mode entry above.
        root:CreateButton(ns.Sound.IsEnabled() and L["Turn fishing sounds off"] or L["Turn fishing sounds on"],
            function() ns.Sound.SetEnabled(not ns.Sound.IsEnabled()) end)
        -- No scan entry while the prices come from Auctionator (specs/019-auctionator-prices).
        if ns.Auction.IsOffered() then
            local scanText = ns.Auction.GetState() == "stalled" and L["Auction house not answering"]
                or L["Scan auction prices"]
            local scan = root:CreateButton(scanText, ns.Auction.Scan)
            if not ns.Auction.CanScan() then
                scan:SetEnabled(false)
            end
        end
        local advice = ns.Skill.GetNextRank()
        if advice and advice.pin then
            root:CreateButton(L["Pin: next Fishing rank"], ns.Skill.PinNextRank)
        end
        root:CreateButton(L["Reset indicator position"], ns.Indicator.ResetPosition)
        root:CreateButton(L["Debug report"], ns.ShowDebugReport)
        for _, add in ipairs(addedEntries) do
            ns.Safe("MinimapMenu.AddEntries", add, root)
        end
    end, "minimap")
end

-- Each coloured line carries its colour as a code in its text as well as in the arguments (ns.ColoredText,
-- Core/Data.lua: the game once turned every line of the shared tooltip white).
local Colored = ns.ColoredText

local function AddLine(text, r, g, b, wrap)
    ns.AddColoredLine(GameTooltip, text, r, g, b, wrap)
end

local function AddDoubleLine(left, right, lr, lg, lb, rr, rg, rb)
    GameTooltip:AddDoubleLine(Colored(left, lr, lg, lb), Colored(right, rr, rg, rb), lr, lg, lb, rr, rg, rb)
end

local function ShowTooltip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:ClearLines() -- no line of an earlier owner (an item row of the statistics window) is kept
    GameTooltip:AddDoubleLine("OneKeyFishing", Colored(ns.version, 0.6, 0.6, 0.6), nil, nil, nil, 0.6, 0.6, 0.6)
    local state = ns.Mode.IsActive() and ("|cff55ff55" .. L["ON"] .. "|r") or ("|cffaaaaaa" .. L["OFF"] .. "|r")
    AddLine(L["Fishing mode: %s"]:format(state), 1, 1, 1)
    local rank, maxRank = ns.Skill.Get()
    if rank then
        local text = L["Fishing skill: %d/%d %s"]:format(rank, maxRank, ns.Skill.GetRankName(maxRank))
        AddLine(text, 1, 1, 1)
        local advice = ns.Skill.GetNextRank()
        if advice then
            AddLine(ns.Skill.DescribeNextRank(advice), 1, 0.82, 0, not ns.TallGlyphs())
        end
    end
    local session = ns.Stats.GetSession()
    if session then
        local time = ns.Stats.FormatTime(ns.Stats.GetSessionTime())
        local text = session.catches == 1 and (L["Session: 1 catch, %s"]):format(time)
            or (L["Session: %d catches, %s"]):format(session.catches, time)
        AddLine(text, 1, 1, 1)
    end
    -- The Extravaganza within a day of its start, during it and its turn-in hour (spec 025).
    local contestLine = ns.Contest and ns.Contest.TooltipLine()
    if contestLine then
        AddLine(contestLine, 1, 0.82, 0)
    end
    -- In fishing mode: the likely catches of this place (specs/005-catch-catalog, FR-018).
    local chances = ns.Catalog.MinimapLines()
    if chances then
        GameTooltip:AddLine(" ")
        AddLine(L["Likely catch here:"], 1, 0.82, 0)
        for _, item in ipairs(chances.items) do
            AddDoubleLine("  " .. item.name, item.right, 1, 1, 1, 1, 1, 1)
        end
        AddLine("  " .. chances.footer, 0.8, 0.8, 0.8)
    end
    GameTooltip:AddLine(" ")
    AddDoubleLine(L["Fishing key:"], ns.KeyText("ONEKEYFISHING_ACTION"), 1, 0.82, 0, 1, 1, 1)
    AddDoubleLine(L["Toggle mode key:"], ns.KeyText("ONEKEYFISHING_TOGGLE"), 1, 0.82, 0, 1, 1, 1)
    GameTooltip:AddLine(" ")
    AddLine(L["How to use: press the toggle key, then the fishing key to cast,"], 0.8, 0.8, 0.8)
    AddLine(L["and the same key again when the bobber splashes."], 0.8, 0.8, 0.8)
    if ns.db.settings.gearAltClick == true then -- the switch of the "Fishing gear" page (spec 039)
        AddLine(L["Alt+Click items in your bags to add fishing gear."], 0.8, 0.8, 0.8)
    end
    GameTooltip:AddLine(" ")
    AddLine(L["Left-click: toggle fishing mode"], 0, 1, 0)
    AddLine(L["Shift+Left-click: statistics"], 0, 1, 0)
    AddLine(L["Right-click: menu"], 0, 1, 0)
    if owner == button then
        AddLine(L["Drag: move this button"], 0, 1, 0)
    end
    if ns.TallGlyphs() then
        GameTooltip:AddLine(" ")
    end
    GameTooltip:Show()
end

local function OnClick(owner, mouseButton)
    if mouseButton == "RightButton" then
        OpenMenu(owner)
    elseif IsShiftKeyDown() then
        ns.StatsFrame.Toggle()
    else
        ns.Mode.Toggle()
    end
end

---------------------------------------------------------------------------
-- Minimap button
---------------------------------------------------------------------------
local function UpdatePosition()
    local angle = math.rad(ns.db.minimapAngle)
    local radius = Minimap:GetWidth() / 2 + 5
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function OnDragUpdate()
    local centerX, centerY = Minimap:GetCenter()
    local cursorX, cursorY = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    ns.db.minimapAngle = math.deg(math.atan2(cursorY / scale - centerY, cursorX / scale - centerX))
    UpdatePosition()
end

local function UpdateIcon()
    if button then
        button.icon:SetDesaturated(not ns.Mode.IsActive())
    end
end

local function CreateButton()
    button = CreateFrame("Button", "OneKeyFishingMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetSize(20, 20)
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetPoint("TOPLEFT", 7, -5)

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetSize(17, 17)
    button.icon:SetTexture(ICON)
    button.icon:SetPoint("TOPLEFT", 7, -6)

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetPoint("TOPLEFT")

    button:SetScript("OnClick", OnClick)
    button:SetScript("OnEnter", ShowTooltip)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", OnDragUpdate)
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
end

function Minimap_.Update()
    if not ns.db.settings.minimapButton then
        if button then
            button:Hide()
        end
        return
    end
    if not button then
        CreateButton()
    end
    UpdatePosition()
    UpdateIcon()
    button:Show()
end

ns.RegisterEvent("PLAYER_LOGIN", Minimap_.Update)
ns.On("SETTINGS_CHANGED", Minimap_.Update)
ns.On("MODE_CHANGED", UpdateIcon)

---------------------------------------------------------------------------
-- Addon Compartment (the addons button by the minimap), declared in the TOC
---------------------------------------------------------------------------
function OneKeyFishing_OnAddonCompartmentClick(_, mouseButton)
    OnClick(AddonCompartmentFrame, mouseButton)
end

function OneKeyFishing_OnAddonCompartmentEnter(_, menuButtonFrame)
    ShowTooltip(menuButtonFrame or AddonCompartmentFrame)
end

function OneKeyFishing_OnAddonCompartmentLeave()
    GameTooltip:Hide()
end
