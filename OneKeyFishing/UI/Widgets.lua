-- Widgets: the frame helpers shared by the windows and pages of UI/: the panel button that grows to its text,
-- font strings, an item's link and icon, the item tooltip with the auction price, radio and checkbox menus, the
-- skill range label, the auction scan button's state and the price summary lines, and what the addon's windows share.
local _, ns = ...

-- A window frame of that size under UIParent: the game's BasicFrameTemplateWithInset (title bar, close button), or
-- on a client without it a plain frame with the dialog background and border (spec 031 FR-005). No point and no
-- behaviour: the caller anchors it and calls ns.SetupWindow.
function ns.CreateWindow(width, height)
    local ok, frame = pcall(CreateFrame, "Frame", nil, UIParent, "BasicFrameTemplateWithInset")
    if not ok then
        frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        frame:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 32,
            insets = { left = 8, right = 8, top = 8, bottom = 8 },
        })
    end
    frame:SetSize(width, height)
    return frame
end

-- The time of an auction scan as the statistics window and the settings page show it (spec 031: one format).
function ns.FormatDateTime(seconds)
    return date("%Y-%m-%d %H:%M", seconds)
end

-- The source of the auction prices in use, as one line, with the last scan's time (the "Auction prices" page and the
-- auction house's Fish tab, specs/038-auction-scan-button: one text in both).
function ns.PriceSourceText()
    local L = ns.L
    local source = ns.Prices.GetSource()
    if source == "auctionator" then
        return L["Prices come from Auctionator."]
    elseif source == "off" then
        return L["Auction prices are off: catch values use vendor prices."]
    end
    local lastScan = ns.Prices.GetLastScanTime()
    if lastScan then
        return (L["Prices come from the addon's own scan (last scan %s)."]):format(ns.FormatDateTime(lastScan))
    end
    return L["Prices come from the addon's own scan (no scan yet)."]
end

-- The counts of the character's own catches by the source of their auction price (Prices.CountSources), as one line
-- (the same two places).
function ns.CatchCountsText()
    local counts = ns.Prices.CountSources()
    return string.format(
        ns.L["Your catches: %d priced by Auctionator, %d by the addon's scan, %d at vendor price, %d without a price."],
        counts.auctionator, counts.own, counts.vendor, counts.none)
end

-- Keeps a shown frame's catch counts (ns.CatchCountsText) current: they change with a catch or a reset (the
-- statistics' version) and when the client loads the item data of a caught item (spec 031 FR-006, FR-007), checked
-- once a second (the data of many catches arrives in a burst after a login; one redraw for it). The frame's OnUpdate
-- (which runs only while it is shown) calls redraw then; redraw calls the returned function whenever it drew the
-- counts. Used by the "Auction prices" page and the auction house's Fish tab (spec 038).
function ns.FollowCatchCounts(frame, redraw)
    local drawnVersion -- the statistics' version the counts were drawn from
    local itemsArrived = false -- item data of a catch arrived since the counts were drawn
    local elapsed = 0
    frame:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed >= 1 then
            elapsed = 0
            if itemsArrived or drawnVersion ~= ns.Stats.GetVersion() then
                redraw()
            end
        end
    end)
    ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function(_, itemID, success)
        if success and frame:IsVisible() and ns.Stats.GetTotal().items[itemID] then -- visible: after the login
            itemsArrived = true
        end
    end)
    return function()
        drawnVersion, itemsArrived = ns.Stats.GetVersion(), false
    end
end

-- What every window of the addon shares (the statistics window, the copy window): its global name, Escape, the
-- strata, dragging, the close button and how it stacks with the other windows.
function ns.SetupWindow(frame, globalName)
    _G[globalName] = frame
    table.insert(UISpecialFrames, globalName) -- close on Escape
    -- Below the game's popups (StaticPopup: DIALOG, top-level), which the windows open (the reset questions, the
    -- map pin) and which a click on a top-level window of their strata would cover; HIGH is the Settings panel's.
    frame:SetFrameStrata("HIGH")
    -- A click raises the window with its children: without it two windows of one strata draw through each other.
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)

    -- The window template brings a close button; a frame built without the template gets one.
    local close = frame.CloseButton
    if not close then
        close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        frame.CloseButton = close -- where the template keeps its own (the statistics window's fold button sits by it)
    end
    -- The game's own script hides through HideUIPanel, which refuses addon code in combat without an error (the
    -- button then does nothing; seen in game 2026-11-18). Hiding the frame directly is allowed in a fight.
    close:SetScript("OnClick", function() frame:Hide() end)
end

-- Widens a button to its text when the text is wider than the button's own width (translations are often
-- longer than English). Buttons of ns.CreateButton do it on every SetText.
local function FitButton(button)
    local fontString = button:GetFontString()
    -- GetStringWidth can stop at the width the button already has; the unbounded width is the full text.
    local textWidth = fontString and (fontString.GetUnboundedStringWidth and fontString:GetUnboundedStringWidth()
        or fontString:GetStringWidth())
    if textWidth and textWidth + 16 > button.minWidth then
        button:SetWidth(textWidth + 24)
    else
        button:SetWidth(button.minWidth)
    end
end

-- A frame's saved place: { point, relativePoint, x, y } on UIParent (db.indicatorPos, db.toastPos). Only the nine
-- anchor points SetPoint takes and two numbers count: another value would raise an error after ClearAllPoints and
-- leave the frame without a place (spec 034 review).
local ANCHOR_POINTS = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true,
    BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }

-- Places the frame at the saved place, or at the default when none (or one of another shape) is saved.
function ns.PlaceFrame(frame, saved, default)
    local valid = type(saved) == "table" and ANCHOR_POINTS[saved[1]] == true and ANCHOR_POINTS[saved[2]] == true
        and type(saved[3]) == "number" and type(saved[4]) == "number"
    local position = valid and saved or default
    frame:ClearAllPoints()
    frame:SetPoint(position[1], UIParent, position[2], position[3], position[4])
end

-- The place a dragged frame was dropped at, for saving: after StopMovingOrSizing the game anchors it to UIParent.
function ns.FramePosition(frame)
    local point, _, relativePoint, x, y = frame:GetPoint()
    if point then
        return { point, relativePoint, x, y }
    end
end

-- One tab: the game's panel tab, or nil when the client lacks the template.
local function CreatePanelTab(f, text)
    local ok, tab = pcall(CreateFrame, "Button", nil, f, "PanelTabButtonTemplate")
    if ok and tab then
        tab:SetText(text)
        PanelTemplates_TabResize(tab, 0)
        return tab
    end
end

-- A tab per label below the window (the statistics window, the contest window): the game's panel tabs, or plain
-- buttons for all of them when the client lacks the template or its functions (one look for every tab). A click calls
-- onSelect(index); f.Tabs holds them, as PanelTemplates_* read.
function ns.CreateTabs(f, labels, onSelect)
    -- PanelTabButtonTemplate and PanelTemplates_* render tabs in Forever (V6, seen in game 2026-11-06)
    local tabs = {}
    if PanelTemplates_SetNumTabs and PanelTemplates_SetTab and PanelTemplates_TabResize then
        for index, label in ipairs(labels) do
            tabs[index] = CreatePanelTab(f, label)
            if not tabs[index] then
                for _, tab in ipairs(tabs) do
                    tab:Hide()
                end
                tabs = {}
                break
            end
        end
    end
    f.usesPanelTabs = #tabs == #labels
    for index, label in ipairs(labels) do
        local tab = tabs[index] or ns.CreateButton(f, label, 120, nil)
        tab:SetScript("OnClick", function() onSelect(index) end)
        if index == 1 then
            tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 12, 2)
        else
            tab:SetPoint("LEFT", tabs[index - 1], "RIGHT", 4, 0)
        end
        tabs[index] = tab
    end
    f.Tabs = tabs
    if f.usesPanelTabs then
        PanelTemplates_SetNumTabs(f, #tabs)
    end
end

-- Marks the selected tab of ns.CreateTabs.
function ns.SetTab(f, selected)
    if f.usesPanelTabs then
        PanelTemplates_SetTab(f, selected)
    else
        for index, tab in ipairs(f.Tabs) do
            tab:SetEnabled(index ~= selected)
        end
    end
end

-- A standard UI panel button; shared by the settings and statistics windows. `width` is the minimum width; the
-- button grows to its text whenever the text changes.
function ns.CreateButton(parent, text, width, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetHeight(22)
    button.minWidth = width
    local setText = button.SetText
    function button:SetText(newText)
        setText(self, newText)
        FitButton(self)
    end
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

-- A font string with the game's font object `template` (it picks a font for the text's script).
function ns.CreateText(parent, template, justify)
    local fontString = parent:CreateFontString(nil, "OVERLAY", template)
    fontString:SetJustifyH(justify or "LEFT")
    return fontString
end

-- A settings row: a check or radio button (`template`) with its label to the right, which wraps within `width` from
-- the top of the button down (translations can be longer). Returns the button and the label.
function ns.CreateCheckRow(parent, template, label, width)
    local button = CreateFrame("CheckButton", nil, parent, template)
    button:SetSize(26, 26)
    local text = ns.CreateText(button, "GameFontHighlight")
    text:SetPoint("TOPLEFT", button, "TOPRIGHT", 4, -7)
    text:SetWidth(width)
    text:SetText(label)
    return button, text
end

-- A row's click with the game's chat link modifier (Shift by default, the CHATLINK binding): the item's link goes to
-- the game, which puts it into the chat box or the auction house's search (specs/037-simple-batch research R15).
-- Returns true when the click was such a click, the link given or not (no link yet, a header row): the row then does
-- not do its own action. Not HandleModifiedItemClick: it would fall through to the dressing room and the profession
-- window, and it runs the addon's own Alt+Click hook (UI/ItemHooks.lua).
function ns.LinkItemClick(itemID, button)
    if button ~= "LeftButton" or not (IsModifiedClick and IsModifiedClick("CHATLINK")) then
        return false
    end
    local link = itemID and select(2, C_Item.GetItemInfo(itemID))
    if link and ChatFrameUtil and ChatFrameUtil.InsertLink then
        -- ChatFrameUtil.InsertLink from addon code leaves nothing tainted for a later fight (V103, seen 2026-12-04)
        ChatFrameUtil.InsertLink(link)
    end
    return true
end

-- The colour of the addon's own lines in item tooltips ("Caught in:", the camp bonus tag; UI/ItemHooks.lua).
ns.TOOLTIP_COLOR = { 0.2, 0.8, 1 }

-- A tooltip line with its colour both as a code in the text and in the arguments (ns.ColoredText, Core/Data.lua), so
-- a reset of the tooltip's line colours leaves it coloured.
function ns.AddColoredLine(tooltip, text, r, g, b, wrap)
    tooltip:AddLine(ns.ColoredText(text, r, g, b), r, g, b, wrap)
end

-- The camp bonus tag of a row (specs/020-camp-buffs research R19): the camp feature's icon at the right end of the
-- row's name column, whose right edge is at x; the name keeps the rest of the column. Both tabs' rows use it.
local TAG_SIZE = 14

function ns.CreateTagIcon(row, x)
    local tag = row:CreateTexture(nil, "OVERLAY")
    tag:SetSize(TAG_SIZE, TAG_SIZE)
    tag:SetPoint("LEFT", x - TAG_SIZE, 0)
    tag:Hide()
    return tag
end

-- Shows the tag's icon for a bonus (or hides it) and gives the name the column's `width` minus the icon.
function ns.ShowTag(tag, name, width, bonus)
    local icon = bonus and ns.Catalog.BonusIcon(bonus.key)
    if icon then
        tag:SetTexture(icon)
        tag:Show()
        name:SetWidth(width - TAG_SIZE)
    else
        tag:Hide()
        name:SetWidth(width)
    end
end

-- The Luremaster tag of a row (spec 028): the talent's icon, for an item that came as a talent extra at the rank
-- (Catalog.TalentLine), left of the camp tag when it shows, else in its place at the column's end; the name, already
-- sized by ShowTag, gives up the icon's width. Returns the tooltip line; else false with the switch on a rank (the
-- row's tooltip then takes no line from the item hook), nil with it off.
function ns.ShowTalentTag(tag, campTag, name, item, rank)
    local line = ns.Catalog.TalentLine(item, rank)
    if line then
        tag:SetTexture(ns.Catalog.TalentIcon())
        tag:ClearAllPoints()
        if campTag:IsShown() then
            tag:SetPoint("RIGHT", campTag, "LEFT", 0, 0)
        else
            tag:SetPoint("CENTER", campTag, "CENTER", 0, 0)
        end
        tag:Show()
        name:SetWidth(name:GetWidth() - TAG_SIZE)
    else
        tag:Hide()
    end
    if line == nil and rank ~= nil then
        return false
    end
    return line
end

-- The fishing pools tag of a place row (spec 040, research R21): a pool's signature fish, left of the camp tag when it
-- shows, else in its place; the name gives up the icon's width. None before a game restart after the update (the new
-- GameData/Pools.lua is not loaded by a /reload).
function ns.ShowPoolTag(tag, campTag, name, pools)
    if not (pools and ns.GameData.Pools) then
        tag:Hide()
        return
    end
    tag:SetTexture(C_Item.GetItemIconByID(ns.GameData.Pools.TAG_ITEM))
    tag:ClearAllPoints()
    if campTag:IsShown() then
        tag:SetPoint("RIGHT", campTag, "LEFT", 0, 0)
    else
        tag:SetPoint("CENTER", campTag, "CENTER", 0, 0)
    end
    tag:Show()
    name:SetWidth(name:GetWidth() - TAG_SIZE)
end

-- The camp bonus lines of a row's tooltip: the tag's name, its explanation and, unless the tag is plain, the chance
-- with the bonus and its players; whatever settings.tooltipChances says.

function ns.AddBonusLines(tooltip, bonus)
    if not bonus then
        return
    end
    local Catalog = ns.Catalog
    local r, g, b = unpack(ns.TOOLTIP_COLOR)
    ns.AddColoredLine(tooltip, Catalog.BonusTag(bonus.key), r, g, b)
    tooltip:AddLine(Catalog.BonusTip(bonus.key, bonus.several), 1, 1, 1, true)
    if not bonus.plain then
        tooltip:AddLine(Catalog.ChanceText(bonus.chance, bonus.littleData, bonus.players, true), 1, 1, 1)
    end
end

-- { owner, itemID } of the item tooltip ShowItemTooltip drew with its camp bonus lines, or nil: the game's item hook
-- (UI/ItemHooks.lua) then adds no second explanation line. Set on every call, after SetOwner and before SetItemByID
-- (the game runs the item hook inside SetItemByID); cleared when the tooltip hides.
local kept

-- The item tooltip of a row; withPrice adds the addon's auction price (Prices.AddTooltipLine); bonus (an item's camp
-- bonus table, spec 020) adds the tag's lines after the item's own; talentLine (spec 028) the row's Luremaster line,
-- so the game's item hook adds no line of its own for another place (false: the switch is on and the row has none,
-- so the hook adds none either).
function ns.ShowItemTooltip(owner, itemID, withPrice, bonus, talentLine)
    if not itemID then
        return -- an empty row: the game's tooltip refuses a nil item
    end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    kept = (bonus or talentLine ~= nil) and { owner = owner, itemID = itemID, bonus = bonus ~= nil,
        talent = talentLine ~= nil } or nil
    GameTooltip:SetItemByID(itemID)
    if withPrice then
        ns.Prices.AddTooltipLine(GameTooltip, itemID)
    end
    ns.AddBonusLines(GameTooltip, bonus)
    if talentLine then
        GameTooltip:AddLine(talentLine, 1, 1, 1, true)
    end
    GameTooltip:Show()
end

local function Kept(tooltip, itemID)
    return kept ~= nil and tooltip == GameTooltip and tooltip:GetOwner() == kept.owner and kept.itemID == itemID
end

-- Whether the tooltip is the one ShowItemTooltip drew for this item with its camp bonus lines.
function ns.TooltipHasBonus(tooltip, itemID)
    return Kept(tooltip, itemID) and kept.bonus
end

-- Whether the tooltip is the one ShowItemTooltip drew for this item with its Luremaster line (spec 028).
function ns.TooltipHasTalent(tooltip, itemID)
    return Kept(tooltip, itemID) and kept.talent
end

if GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnHide", function()
        kept = nil
    end)
end

---------------------------------------------------------------------------
-- Lists of the statistics window's tabs ("What can be caught here", the catalog): the game's scroll list, or a fixed
-- pool of rows with "and N more" when the client lacks the templates
---------------------------------------------------------------------------
local LIST_X, LIST_LINE, LIST_ROW_WIDTH = 20, 18, 520
local LIST_BOTTOM = 40 -- the lists end above the window's bottom edge
local LIST_WINDOW_HEIGHT = 736 -- the height the fallback rows are counted for: the statistics window's (StatsFrame)
local LIST_MAX_ROWS = 26 -- rows of the fixed list when the scroll templates are missing

-- initialize(row, element) draws an element on a row (made by the list, built on first use); list.Show(elements,
-- retain) shows them, retain keeping the scroll position. opts (optional; specs/037-simple-batch research R8, the
-- gear page's two lists): { height, line, x, width }: a list of that height (its bottom at top - height, not at the
-- window's bottom), rows of `line` pixels, from `x`, `width` wide with the scroll bar. Without opts the statistics
-- window's layout.
function ns.CreateList(parent, top, initialize, opts)
    opts = opts or {}
    local list = { initialize = initialize }
    local x, line = opts.x or LIST_X, opts.line or LIST_LINE
    local rowWidth = opts.width and (opts.width - 24) or LIST_ROW_WIDTH
    -- The scroll list, the scroll bar and the search box render inside the statistics window (V37, seen in game)
    local ok = pcall(function()
        local box = CreateFrame("Frame", nil, parent, "WowScrollBoxList")
        box:SetPoint("TOPLEFT", x, top)
        if opts.height then
            box:SetSize(rowWidth, opts.height)
        else
            box:SetPoint("BOTTOMRIGHT", -x - 18, LIST_BOTTOM)
        end
        local bar = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
        bar:SetPoint("TOPLEFT", box, "TOPRIGHT", 6, 0)
        bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 6, 0)
        local view = CreateScrollBoxListLinearView()
        view:SetElementExtent(line)
        view:SetElementInitializer("Button", initialize)
        ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
        list.box = box
    end)
    if not ok then
        list.box, list.rows = nil, {}
        local rows = opts.height and math.floor(opts.height / line) - 1
            or math.min(LIST_MAX_ROWS, math.floor((LIST_WINDOW_HEIGHT + top - LIST_BOTTOM) / line) - 1)
        for i = 1, rows do
            local row = CreateFrame("Button", nil, parent)
            row:SetSize(rowWidth, line)
            row:SetPoint("TOPLEFT", x, top - (i - 1) * line)
            list.rows[i] = row
        end
        list.more = ns.CreateText(parent, "GameFontDisableSmall")
        list.more:SetPoint("TOPLEFT", x, top - rows * line - 2)
    end
    -- Shows the elements; retain keeps the scroll position (new data, FR-028).
    function list.Show(elements, retain)
        if list.box then
            list.box:SetDataProvider(CreateDataProvider(elements), retain and true or nil)
            return
        end
        -- A kind header (spec 014) never takes the last row: it needs room for one of its items, as in CatchHere.
        local last = #list.rows
        if elements[last] and elements[last].header then
            last = last - 1
        end
        for i, row in ipairs(list.rows) do
            if i <= last and elements[i] then
                list.initialize(row, elements[i])
                row:Show()
            else
                row:Hide()
            end
        end
        -- "and N more" counts the elements left out, kind headers not.
        local more = 0
        for i = last + 1, #elements do
            if not elements[i].header then
                more = more + 1
            end
        end
        list.more:SetText(more > 0 and (ns.L["and %d more"]):format(more) or "")
    end
    return list
end

---------------------------------------------------------------------------
-- The addon's own menu (specs/029-blocked-actions). The game's menus (MenuUtil, dropdowns) take their rows from
-- frame pools shared with every menu of the game; rows the pool first creates while addon code opens a menu stay
-- tainted, and a game menu that later reuses one is refused its protected call (a raid marker from a unit's menu,
-- reproduced in game 2026-11-26). This menu has its own frame and rows, so no game menu ever runs on them.
---------------------------------------------------------------------------
local MENU_ROW_HEIGHT = 18
local MENU_PADDING = 8
local MENU_MIN_WIDTH = 120
-- A disabled entry's highlight, as the game's menus dim it (MenuVariants.DisabledHighlightOpacity, Blizzard_Menu).
local MENU_DISABLED_HIGHLIGHT = 0.4
-- A radio or checkbox mark in two layers, as the game's UIRadioButtonTemplate and check buttons draw it: the frame
-- always (the ring, the first quarter of UI-RadioButton; the box), the dot (its second quarter) or check on top.
local MENU_MARK_SIZE = 14
local RADIO_FILE = "Interface\\Buttons\\UI-RadioButton"
local CHECK_BOX_FILE = "Interface\\Buttons\\UI-CheckBox-Up"
local CHECK_MARK_FILE = "Interface\\Buttons\\UI-CheckBox-Check"

-- The entries a menu's generator adds: the methods of the game's menu root that the addon uses (an extension of the
-- minimap menu may call them too, specs/027 contracts/extension-points.md). The functions get the entry's data, as
-- the game's do; an entry keeps them bound to it (entry.isSelected(), entry.onClick()).
local function MenuRoot(entries)
    local root = {}
    local function Bind(fn, data)
        return fn and function() return fn(data) end
    end
    local function Add(kind, text, a, b, data)
        -- enabled: nil (as the game) or the boolean SetEnabled set (the game's also takes a function; not this one)
        local entry = { kind = kind, text = text }
        if kind == "radio" or kind == "checkbox" then
            entry.isSelected, entry.onClick = Bind(a, data), Bind(b, data)
        else
            entry.onClick = Bind(a, data)
        end
        table.insert(entries, entry)
        return { SetEnabled = function(_, enabled) entry.enabled = enabled and true or false end }
    end
    function root:CreateButton(text, onClick, data) return Add("button", text, onClick, nil, data) end
    function root:CreateRadio(text, isSelected, onClick, data) return Add("radio", text, isSelected, onClick, data) end
    function root:CreateCheckbox(text, isSelected, onClick, data)
        return Add("checkbox", text, isSelected, onClick, data)
    end
    return root
end

local menu -- the menu frame, built on first use
local RenderMenu

-- A click: a checkbox keeps the menu open and redraws its marks (as the game's checkbox does), anything else closes.
local function ClickEntry(entry)
    if not (entry and entry.enabled ~= false and entry.onClick) then
        return
    end
    if entry.kind ~= "checkbox" then
        menu:Hide()
    end
    ns.Safe("menu " .. tostring(menu.name), entry.onClick) -- a failing entry is logged (/okf debug)
    if entry.kind == "checkbox" and menu:IsShown() and not ns.Safe("menu " .. tostring(menu.name), RenderMenu) then
        menu:Hide()
    end
end

local function MenuRow(index)
    local row = menu.rows[index]
    if not row then
        row = CreateFrame("Button", nil, menu)
        row:SetHeight(MENU_ROW_HEIGHT)
        row:EnableMouse(true)
        row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.text:SetJustifyH("LEFT")
        row.box = row:CreateTexture(nil, "ARTWORK")
        row.box:SetSize(MENU_MARK_SIZE, MENU_MARK_SIZE)
        row.box:SetPoint("LEFT", 2, 0)
        row.mark = row:CreateTexture(nil, "OVERLAY")
        row.mark:SetSize(MENU_MARK_SIZE, MENU_MARK_SIZE)
        row.mark:SetPoint("LEFT", 2, 0)
        row.highlight = row:CreateTexture(nil, "HIGHLIGHT")
        row.highlight:SetAllPoints()
        row.highlight:SetColorTexture(1, 1, 1, 0.15)
        row:SetScript("OnClick", function(self) ClickEntry(self.entry) end)
        menu.rows[index] = row
    end
    return row
end

function RenderMenu()
    local width, top = MENU_MIN_WIDTH, -MENU_PADDING
    for index, entry in ipairs(menu.entries) do
        local row = MenuRow(index)
        row.entry = entry
        local enabled = entry.enabled ~= false
        local radio = entry.kind == "radio"
        local marked = radio or entry.kind == "checkbox"
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", MENU_PADDING, top)
        row:SetPoint("TOPRIGHT", -MENU_PADDING, top) -- both points on the row's own top: its height is its own
        -- Everything below is set on every render: rows are reused by the next menu (a radio's row for a checkbox).
        if marked then
            row.box:SetTexture(radio and RADIO_FILE or CHECK_BOX_FILE)
            row.box:SetTexCoord(0, radio and 0.25 or 1, 0, 1)
            row.mark:SetTexture(radio and RADIO_FILE or CHECK_MARK_FILE)
            row.mark:SetTexCoord(radio and 0.25 or 0, radio and 0.5 or 1, 0, 1)
        end
        row.box:SetShown(marked)
        row.mark:SetShown(marked and entry.isSelected() and true or false)
        local inset = marked and MENU_MARK_SIZE + 6 or 2
        row.text:ClearAllPoints()
        row.text:SetPoint("LEFT", inset, 0)
        row.text:SetText(entry.text or "")
        row.text:SetFontObject(enabled and "GameFontHighlightSmall" or "GameFontDisableSmall")
        row.highlight:SetAlpha(enabled and 1 or MENU_DISABLED_HIGHLIGHT)
        row:Show()
        top = top - row:GetHeight()
        width = math.max(width, (row.text:GetStringWidth() or 0) + inset + 2 * MENU_PADDING + 2)
    end
    for index = #menu.entries + 1, #menu.rows do
        menu.rows[index]:Hide()
        menu.rows[index].entry = nil
    end
    menu:SetSize(width, -top + MENU_PADDING)
end

local function CreateMenuFrame()
    menu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    _G.OneKeyFishingMenu = menu
    -- Escape closes it with the special frames, as the addon's windows (so also the window behind it). Not through
    -- the game's RegisterGameMenuEscHandler: addon code would write into the game's own table of Escape handlers,
    -- and every Escape after it would run tainted (docs/forever-api.md).
    table.insert(UISpecialFrames, "OneKeyFishingMenu")
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    if menu.SetBackdrop then
        menu:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 },
        })
        menu:SetBackdropColor(0, 0, 0, 0.92)
    end
    menu.rows, menu.entries = {}, {}
    -- A press anywhere but on the menu closes it, as a game menu closes. A press on its owner also notes the owner:
    -- the owner's click that follows (with the release, however late) does not open it again, so a second click on
    -- the owner closes it. Any press while it is closed forgets that note. GLOBAL_MOUSE_DOWN reaches the menu before
    -- the owner's OnClick, which comes with the release (V81, seen in game 2026-11-27).
    menu:RegisterEvent("GLOBAL_MOUSE_DOWN")
    menu:SetScript("OnEvent", function(self)
        if not self:IsShown() then
            self.closedBy = nil
        elseif not self:IsMouseOver() then
            self.closedBy = self.owner and self.owner:IsMouseOver() and self.owner or nil
            self:Hide()
        end
    end)
    menu:SetScript("OnHide", function(self) self.owner = nil end)
    -- It closes with its owner (a window hidden by a key, a command or Escape), as a game menu does.
    menu:SetScript("OnUpdate", function(self)
        if self.owner and not self.owner:IsVisible() then
            self:Hide()
        end
    end)
    menu:Hide()
end

-- Opens the addon's menu under `owner`; generator(owner, root) adds the entries (the signature of the game's
-- MenuUtil.CreateContextMenu). A click on the owner of the open menu closes it (the press closed it just before).
function ns.OpenMenu(owner, generator, name)
    if not menu then
        CreateMenuFrame()
    end
    if owner and menu.closedBy == owner then -- the click of the press that closed it
        menu.closedBy = nil
        return
    end
    name = name or "menu"
    ns.NoteMenu(name)
    local entries = {}
    -- A failing generator is logged and leaves the menu as it was.
    if not ns.Safe("menu " .. name, generator, owner, MenuRoot(entries)) then
        return
    end
    menu.entries, menu.name = entries, name
    menu.owner = owner
    if not ns.Safe("menu " .. name, RenderMenu) then -- a failing mark (isSelected) is logged; no menu
        menu:Hide()
        return
    end
    menu:ClearAllPoints()
    if not owner then -- no owner frame: at the cursor
        local x, y = GetCursorPosition()
        local cursorScale = UIParent:GetEffectiveScale() or 1
        menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (x or 0) / cursorScale, (y or 0) / cursorScale)
        menu:Show()
        return
    end
    -- Below its owner, or above it when the screen ends first (clamped, it would cover the owner, and a second click
    -- there would pick a row).
    local bottom = owner:GetBottom()
    local scale = (owner:GetEffectiveScale() or 1) / (menu:GetEffectiveScale() or 1)
    if bottom and bottom * scale < menu:GetHeight() + 4 then
        menu:SetPoint("BOTTOMLEFT", owner, "TOPLEFT", 0, 2)
    else
        menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -2)
    end
    menu:Show()
end

-- The entries of the menu built last (for the tests); read only.
function ns.MenuEntries()
    return menu and menu.entries or {}
end

-- A menu of choices ({ value, text }) of the kind "radio" or "checkbox": isMarked(value) marks a choice,
-- onClick(value) runs on a click; `name` names it in a blocked action's state line (ns.NoteMenu).
local function OpenMarkedMenu(owner, choices, isMarked, onClick, kind, name)
    ns.OpenMenu(owner, function(_, root)
        local create = kind == "radio" and root.CreateRadio or root.CreateCheckbox
        for _, choice in ipairs(choices) do
            create(root, choice.text, isMarked, onClick, choice.value)
        end
    end, name or (kind .. " menu"))
end

-- A menu of choices with the selected one marked; choose(value) runs on a click.
function ns.OpenRadioMenu(owner, choices, isSelected, choose, name)
    OpenMarkedMenu(owner, choices, isSelected, choose, "radio", name)
end

-- A menu of checkboxes; toggle(value) runs on a click. A checkbox keeps the menu open and redraws its marks, as the
-- game's does (specs/014-catch-filters, research R6).
function ns.OpenCheckboxMenu(owner, choices, isChecked, toggle, name)
    OpenMarkedMenu(owner, choices, isChecked, toggle, "checkbox", name)
end

-- Every key bound to a binding, readable, joined with " / " (players bind a punctuation key once per keyboard
-- layout, so two keys are common). The order is the game's (GetBindingKey), as in its Keybindings columns; the game
-- may swap the two on a reload. It is the same wherever the keys are shown. `short` asks the game for the short key
-- names (small labels); `unbound` is the text without a key, the red "not bound" by default; `separator`
-- joins two keys, " / " by default.
function ns.KeyText(binding, short, unbound, separator)
    local texts, seen = {}, {}
    for _, key in ipairs({ GetBindingKey(binding) }) do
        if not seen[key] then
            seen[key] = true
            table.insert(texts, GetBindingText(key, short))
        end
    end
    if #texts == 0 then
        return unbound or ("|cffff5555" .. ns.L["not bound"] .. "|r")
    end
    return table.concat(texts, separator or " / ")
end

-- The skill ranges min to max of CatchDB (whole ranges of RANGE_STEP points; max defaults to min): "0-74",
-- "75-224", "300+", "75+". Real ranges only: the catalog's Skill column and the Skill button's miss range.
function ns.RangeLabel(min, max)
    max = max or min
    local step = ns.CatchDB.RANGE_STEP
    local from = min * step
    if max == ns.CatchDB.MAX_RANGE then
        return from .. "+"
    end
    return from .. "-" .. ((max + 1) * step - 1)
end

-- The skill filter of both tabs (specs/021-cumulative-skill-filter): a value 0 to 3 sums the ranges up to it and
-- reads "up to" the range's top; "all" (300+) sums every range. The misses come from the value's own range.
local function SkillTop(range)
    return (range + 1) * ns.CatchDB.RANGE_STEP - 1
end

local function AllFrom()
    return ns.CatchDB.MAX_RANGE * ns.CatchDB.RANGE_STEP
end

-- The Skill button's text: "Skill: Up to 224", "Skill: All".
function ns.SkillFilterLabel(value)
    if value == "all" then
        return ns.L["Skill: All"]
    end
    return (ns.L["Skill: Up to %d"]):format(SkillTop(value))
end

-- A value's text in the Skill menu, with "(yours)" when it is the own range's value `own` (nil: none).
function ns.SkillMenuText(value, own)
    local L, yours = ns.L, value == own
    if value == "all" then
        return (yours and L["All (%d+) (yours)"] or L["All (%d+)"]):format(AllFrom())
    end
    return (yours and L["Up to %d (yours)"] or L["Up to %d"]):format(SkillTop(value))
end

-- The Skill button's tooltip: what the list sums and the one range its miss rate comes from.
function ns.ShowSkillTooltip(button, value)
    local L = ns.L
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:AddLine(L["Skill"])
    local all = value == "all"
    local holds = all and L["Catches with any skill."] or (L["Catches with skill up to %d."]):format(SkillTop(value))
    GameTooltip:AddLine(holds, 1, 1, 1, true)
    local miss = all and ns.CatchDB.MAX_RANGE or value
    GameTooltip:AddLine((L["Misses only with skill %s."]):format(ns.RangeLabel(miss)), 1, 1, 1, true)
    GameTooltip:Show()
end

local function ShowReason(button)
    if button.reason then
        GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        GameTooltip:AddLine(button.reason, 1, 1, 1, true)
        GameTooltip:Show()
    end
end

-- Shows button.reason (when set) in the game tooltip on hover, also while the button is disabled. Set up once.
function ns.ShowReasonOnHover(button)
    if button.showsReason then
        return
    end
    button.showsReason = true
    button:SetMotionScriptsWhileDisabled(true)
    button:HookScript("OnEnter", ShowReason)
    button:HookScript("OnLeave", function(self)
        if GameTooltip:GetOwner() == self then
            GameTooltip:Hide()
        end
    end)
end

-- Sets the reason ShowReasonOnHover shows; a tooltip the button owns follows it at once (the state may change
-- while the pointer rests on the button), and a hovered button that showed nothing gets its tooltip.
function ns.SetReason(button, reason)
    button.reason = reason
    if GameTooltip:GetOwner() == button then
        GameTooltip:Hide()
        ShowReason(button)
    elseif button.showsReason and button:IsVisible() and button:IsMouseMotionFocus() then
        -- The pointer rests on a button that had nothing to show (a scan running): its reason now shows. The motion
        -- focus, not the rectangle: a frame of another addon over the button keeps its own tooltip.
        ShowReason(button)
    end
end

-- An auction scan button (the statistics window's, the auction house's Fish tab's): clickable while a scan can start,
-- the reason it cannot on hover (Auction.WhyNot); hidden while the prices come from Auctionator
-- (specs/019-auctionator-prices).
function ns.UpdateScanButton(button)
    button:SetShown(ns.Auction.IsOffered())
    ns.ShowReasonOnHover(button)
    button:SetEnabled(ns.Auction.CanScan())
    ns.SetReason(button, ns.Auction.WhyNot())
end

---------------------------------------------------------------------------
-- The minimap's offset of a map point (spec 040, research R20): the contest layer and the pools layer
---------------------------------------------------------------------------
local rotates -- whether the minimap turns with the player (its CVar), nil: read again
ns.RegisterEvent("CVAR_UPDATE", function(_, name)
    if name == "rotateMinimap" then
        rotates = nil
    end
end)

-- The player's facing while the minimap turns with it, else nil.
local function MinimapFacing()
    if rotates == nil then
        rotates = C_CVar.GetCVar("rotateMinimap") == "1"
    end
    return rotates and GetPlayerFacing() or nil
end

local minimapView = {} -- the one table ns.MinimapView fills

-- The player's view on a map for one placing of the minimap's icons: the position, the map's size in yards, the view
-- radius, pixels per yard (scale) and the minimap's turn; nil without the position, the map's size or the radius. The
-- same table at every call.
function ns.MinimapView(mapID)
    local position = C_Map.GetPlayerMapPosition(mapID, "player")
    local px, py
    if position then
        px, py = position:GetXY()
    end
    local width, height = C_Map.GetMapWorldSize(mapID)
    local radius = C_Minimap.GetViewRadius()
    if not (px and py and (width or 0) > 0 and (height or 0) > 0 and (radius or 0) > 0) then
        return nil
    end
    local facing, view = MinimapFacing(), minimapView
    view.rotated = type(facing) == "number"
    view.px, view.py, view.width, view.height, view.radius = px, py, width, height, radius
    view.scale = (Minimap:GetWidth() / 2) / radius
    view.sin, view.cos = math.sin(view.rotated and facing or 0), math.cos(view.rotated and facing or 0)
    return view
end

-- dx, dy (yards from the minimap's centre, turned with the facing when the minimap rotates) of the point x, y (0..1)
-- of the view's map, and the view's scale (pixels per yard); nil when the point lies more than `margin` yards (default
-- 0; an area's half size) beyond the view radius.
function ns.MinimapOffset(view, x, y, margin)
    local dx, dy = (x - view.px) * view.width, (y - view.py) * view.height
    if view.rotated then
        dx, dy = dx * view.cos - dy * view.sin, dx * view.sin + dy * view.cos
    end
    if math.sqrt(dx * dx + dy * dy) - (margin or 0) > view.radius then
        return nil
    end
    return dx, dy, view.scale
end

-- True when the icons of an overlay (a child of Minimap) already stand where the player's place and facing, the view
-- radius and the minimap's width put them; else these are remembered for the next call and the caller places the icons.
-- Where the game gives no position (an instance) nothing is remembered: the icons are placed every time.
function ns.MinimapUnchanged(overlay)
    local x, y = UnitPosition("player")
    local facing, radius, width = MinimapFacing(), C_Minimap.GetViewRadius(), Minimap:GetWidth()
    if type(x) ~= "number" or ns.IsSecret(x) or ns.IsSecret(facing) then
        overlay.placedX = nil
        return false
    end
    if overlay.placedX == x and overlay.placedY == y and overlay.placedFacing == facing
        and overlay.placedRadius == radius and overlay.placedWidth == width then
        return true
    end
    overlay.placedX, overlay.placedY, overlay.placedFacing = x, y, facing
    overlay.placedRadius, overlay.placedWidth = radius, width
    return false
end

-- Drops what the overlay and its textures remember, after their list was made again or hidden from outside: the next
-- placing touches every one.
function ns.ForgetMinimapPlaces(overlay, textures)
    overlay.placedX = nil
    for _, texture in ipairs(textures or {}) do
        texture.atX = nil
    end
end

-- Puts a texture of an overlay at ns.MinimapOffset's answer from the minimap's centre, or hides it without one; a
-- texture that stands there (atX, atY; atX false while hidden) is not touched.
function ns.PlaceOnMinimap(texture, dx, dy, scale)
    if not dx then
        if texture.atX ~= false then
            texture:Hide()
            texture.atX = false
        end
        return
    end
    local x, y = dx * scale, -dy * scale
    if texture.atX == x and texture.atY == y then
        return
    end
    texture:ClearAllPoints()
    texture:SetPoint("CENTER", Minimap, "CENTER", x, y)
    if not texture.atX then
        texture:Show()
    end
    texture.atX, texture.atY = x, y
end
