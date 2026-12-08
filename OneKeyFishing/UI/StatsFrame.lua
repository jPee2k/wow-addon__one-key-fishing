-- StatsFrame: session / current zone / all-time statistics, the Best catches list (Catalog/BestCatches.lua, spec 036)
-- and zones, on the first of four tabs; the second tab is the "What can be caught here" page (UI/CatchHere.lua), the
-- third the catch catalog (UI/CatalogTab.lua), the fourth the best places (UI/BestPlacesTab.lua, spec 024). The last
-- open tab is saved. Everything is recomputed when the data changed (catch, miss, cast, zone change, scan, Refresh);
-- otherwise only the time rows tick.
-- The window folds into a compact view of the session (UI/StatsCompact.lua, spec 036): the player's fold is saved for
-- the account with the window's place; the compact view stays on Escape; fishing mode opens it folded and closes what
-- it opened (settings.compactWithMode).
local _, ns = ...
local L = ns.L

local StatsFrame = {}
ns.StatsFrame = StatsFrame

-- 736: room for every row of the table (the camp bonus rows of spec 020, the Luremaster rows of spec 028) with 5
-- Best catches lines; hidden rows give their room to the list (spec 031, spec 036), so the window keeps its height.
local WIDTH, HEIGHT = 580, 736
local LABEL_X = 20
-- The labels' column ends at 232 (spec 028: the Luremaster rows' labels, 212 px). The value columns keep their 110 px
-- and overlap by 5 px on the left: their texts are right-aligned and never that wide.
local COLUMN_X = { 240, 345, 450 }
local COLUMN_WIDTH = 110
local LINE_HEIGHT = 18
local SECTION_GAP = 6
-- Best catches lines: every line between the list's header and Zones (StatsFrame.ListLines, spec 036 research R6), at
-- least 5 (every optional row shown); 9 with all four optional rows hidden, the most today's rows leave.
local MIN_LIST_LINES = 5
local MAX_LIST_LINES = 9
-- Zones' header, from the window's top, fixed: its place with every optional row shown (the list's header at -450,
-- its 5 lines and a 12 px gap: -450 - 6 * 18 - 12), so a hidden row or a wrap of the Scan button never moves it.
local ZONES_Y = -570
local TOP_ZONES = 5
local TICK_INTERVAL = 1

local frame
-- The window's pages in tab order, built by Create: { key, label, frame, refresh, tick }. The open one is saved
-- in OneKeyFishingDB.statsTab.
local pages
local GLOBAL_NAME = "OneKeyFishingStatsFrame"
-- The view shown now: the compact one or the full window (db.statsFolded is the player's choice, research R12).
local folded = false
-- Fishing mode opened the window and the player has not unfolded it since (for this session only, research R14).
local openedByMode = false

local FormatTime = ns.Stats.FormatTime -- Stats.lua loads earlier in the TOC
local FormatShortTime = ns.Stats.FormatShortTime
local PerHour = ns.Stats.PerHour
local CreateButton = ns.CreateButton -- UI/Widgets.lua
local BestCatches = ns.BestCatches -- Catalog/BestCatches.lua loads earlier in the TOC
-- The game loads a file an update added only after a restart: after an update and a /reload this file is new and
-- Catalog/BestCatches.lua and UI/StatsCompact.lua are missing (as Catch/Receipt.lua for Catch/Stats.lua, spec 035).
-- Without them the window has no fold, fishing mode opens nothing, and the list is the all-time catch by count.
local BUILT = ns.BestCatches ~= nil and ns.StatsCompact ~= nil

-- The session column ticks visibly, so it keeps the seconds; the totals do not need them.
local function ColumnTime(column, seconds)
    return column == 1 and FormatTime(seconds) or FormatShortTime(seconds)
end

-- Sections and rows; `key` names a row's cells in frame.cells. A row's text(c) gets the column context:
-- c.bucket, c.column, c.liveMode, c.liveCast (seconds not yet in the bucket), c.value (Stats.GetValue: the value
-- recorded when the catches were made, spec 035). A row's `tip` is a text, or a function that returns the tooltip's
-- lines when it is shown.
-- `live` rows are updated every second while the timer runs; the rest only on events. Built by Create(): the
-- labels need the language, which is set after the files load.
local ROWS
local function BuildRows()
    -- The Value row's tooltip (spec 035): the price rule, that a catch keeps the price of its moment, and, while
    -- catches still wait for a fresh auction price (Catch/Receipt.lua), how many pieces. The sum carries no mark.
    local function ValueTip()
        local lines = {
            L["Items caught, at the higher of vendor and auction price; with few lots listed, the vendor price."],
            L["Each catch keeps the price of the moment it was caught."],
        }
        local open = ns.Stats.OpenPieces()
        if open > 0 then
            table.insert(lines, (L["Waiting for a fresh auction price (up to 7 days): %d"]):format(open))
        end
        return lines
    end
    return {
        { section = L["Time"] },
        { key = "timeFishing", label = L["Time fishing"], live = true,
            tip = L["Time in fishing mode. Paused while AFK if that option is on."],
            text = function(c) return ColumnTime(c.column, c.bucket.modeTime + c.liveMode) end },
        { key = "timeCasting", label = L["Time casting"], live = true,
            tip = L["Time with the bobber in the water."],
            text = function(c) return ColumnTime(c.column, c.bucket.castTime + c.liveCast) end },
        { section = L["Results"] },
        { key = "casts", label = L["Casts"], tip = L["Fishing casts made in fishing mode."],
            text = function(c) return tostring(c.bucket.casts) end },
        { key = "catches", label = L["Catches"], tip = L["Casts that brought loot."],
            text = function(c) return tostring(c.bucket.catches) end },
        { key = "misses", label = L["Nothing caught"],
            tip = L["Casts the game ended without loot: no fish hooked, or the line ran out. Not those you cut short."],
            text = function(c) return tostring(c.bucket.misses) end },
        -- The casts the player ended before the game did (spec 032); always shown, 0 in a bucket of 1.8.0.
        { key = "cut", label = L["Cut short"],
            tip = L["Casts you ended before the game did: a recast, a step, another spell."],
            text = function(c) return tostring(c.bucket.cut or 0) end },
        { key = "catchesPerHour", label = L["Catches per hour"],
            tip = L["Catches per hour of fishing time. Updated with every cast and with Refresh."],
            text = function(c)
                local value = PerHour(c.bucket.catches, c.bucket.modeTime + c.liveMode)
                return value and ns.FormatDecimal(value, 1) or "-"
            end },
        -- The camp bonus (spec 020): shown once the total has a bonus cast (bonusOnly); hidden, they leave no gap.
        { key = "bonusCasts", label = L["Casts with a camp bonus"], bonusOnly = true,
            text = function(c) return tostring(c.bucket.bonusCasts or 0) end },
        { key = "bonusCatches", label = L["Bonus catches"], bonusOnly = true,
            text = function(c) return tostring(c.bucket.bonusCatches or 0) end },
        -- The Luremaster talent (spec 028): shown once the total has a proc (talentOnly); hidden, they leave no gap.
        { key = "talentPieces", label = L["Luremaster extra fish"], talentOnly = true,
            tip = L["Extra pieces the Luremaster talent brought."],
            text = function(c)
                local pieces = 0
                for _, count in pairs(c.bucket.talentItems or {}) do
                    pieces = pieces + count
                end
                return tostring(pieces)
            end },
        { section = L["Money"] },
        -- The receipt (spec 035): what the catches were worth when they were made.
        { key = "value", label = L["Value"], tip = ValueTip,
            text = function(c) return ns.FormatMoney(c.value) end },
        { key = "goldPerHour", label = L["Gold per hour"],
            tip = L["Value per hour of fishing time. Updated with every cast and with Refresh."],
            text = function(c)
                local perHour = PerHour(c.value, c.bucket.modeTime + c.liveMode)
                return perHour and ns.FormatMoney(perHour) or "-"
            end },
        { key = "talentValue", label = L["Luremaster value"], talentOnly = true,
            tip = L["Value of the extra pieces of the Luremaster talent."],
            text = function(c) return ns.FormatMoney(ns.Stats.GetTalentValue(c.bucket)) end },
    }
end

local CreateText = ns.CreateText -- UI/Widgets.lua

local function ShowRowTooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(self.label)
    local tip = self.tip
    if type(tip) == "function" then
        for _, line in ipairs(tip()) do
            GameTooltip:AddLine(line, 1, 1, 1, true)
        end
    elseif tip then
        GameTooltip:AddLine(tip, 1, 1, 1, true)
    end
    GameTooltip:Show()
end

-- Hangs the window by its top-left corner where it is now, so a change of its size (LayoutButtons, a fold) moves only
-- its bottom and right edges (spec 031 review, spec 036 FR-018).
local function HangByTopLeft(f)
    -- GetLeft/GetTop give the place in UIParent's coordinates, also after StopMovingOrSizing (V84, seen in game)
    local left, top = f:GetLeft(), f:GetTop()
    if left and top then
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end
end

-- The window's place for the account (db.statsPos, spec 036): one place for both views.
local function SavePlace(f)
    local left, top = f:GetLeft(), f:GetTop()
    if left and top then
        ns.db.statsPos = { "TOPLEFT", "BOTTOMLEFT", left, top }
    end
end

-- `left, top` of a rectangle moved by the least that puts it whole on the screen; one larger than the screen keeps its
-- top-left corner on it (spec 036 FR-018, research R12).
function StatsFrame.OnScreen(left, top, width, height, screenWidth, screenHeight)
    left = math.max(0, math.min(left, screenWidth - width))
    top = math.min(screenHeight, math.max(top, height))
    return left, top
end

-- Moves a window that sticks out of the screen back onto it and saves the place it took (SetClampedToScreen guards a
-- drag, not a resize).
local function KeepOnScreen(f)
    local left, top = f:GetLeft(), f:GetTop()
    if not (left and top) then
        return
    end
    -- The full window's tabs hang below it (their top 2 px inside, CreateTabs): they stay on the screen too.
    local tab = not folded and f.Tabs and f.Tabs[1]
    local below = tab and math.max(0, (tab:GetHeight() or 0) - 2) or 0
    local newLeft, newTop = StatsFrame.OnScreen(left, top, f:GetWidth(), f:GetHeight() + below, UIParent:GetWidth(),
        UIParent:GetHeight())
    if newLeft ~= left or newTop ~= top then
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", newLeft, newTop)
        SavePlace(f)
    end
end

-- Ends a drag of the window: the game anchors a dragged frame by a point of its own; the window hangs by its top-left
-- corner again, and the place is saved.
local function StopMoving(f)
    f:StopMovingOrSizing()
    HangByTopLeft(f)
    SavePlace(f)
end

-- Rows and section headers from ROWS, on the statistics page, in f.tableEntries; Layout places them.
local function CreateTable(f, page)
    f.cells = {} -- row key -> its three cells (session, this zone, all time)
    f.rowParts = {} -- row key -> { label, hover }: with f.cells, what a bonusOnly or talentOnly row hides
    f.tableEntries = {} -- in ROWS order: { definition, header, divider } or { definition, label, hover, cells }
    for _, definition in ipairs(ROWS) do
        if definition.section then
            local header = CreateText(page, "GameFontNormalSmall")
            header:SetText(definition.section)
            local divider = page:CreateTexture(nil, "ARTWORK")
            divider:SetColorTexture(1, 1, 1, 0.15)
            divider:SetHeight(1)
            table.insert(f.tableEntries, { definition = definition, header = header, divider = divider })
        else
            local label = CreateText(page, "GameFontHighlight")
            label:SetText(definition.label)
            -- A long translation is cut at the first column; the row tooltip shows it in full.
            label:SetWidth(COLUMN_X[1] - LABEL_X - 8)
            label:SetWordWrap(false)
            -- Font strings take no mouse input: a frame over the label shows the explanation.
            local hover = CreateFrame("Frame", nil, page)
            hover:SetSize(COLUMN_X[1] - LABEL_X - 8, LINE_HEIGHT)
            hover:EnableMouse(true)
            hover.label, hover.tip = definition.label, definition.tip
            hover:SetScript("OnEnter", ShowRowTooltip)
            hover:SetScript("OnLeave", function() GameTooltip:Hide() end)
            -- It takes the mouse, so pass dragging on to the window.
            hover:RegisterForDrag("LeftButton")
            hover:SetScript("OnDragStart", function() f:StartMoving() end)
            hover:SetScript("OnDragStop", function() StopMoving(f) end)
            assert(definition.key and not f.cells[definition.key], "every ROWS row needs its own key")
            local cells = {}
            f.cells[definition.key] = cells
            for column = 1, 3 do
                local cell = CreateText(page, "GameFontHighlight", "RIGHT")
                cell:SetWidth(COLUMN_WIDTH)
                cells[column] = cell
            end
            f.rowParts[definition.key] = { label = label, hover = hover }
            table.insert(f.tableEntries, { definition = definition, label = label, hover = hover, cells = cells })
        end
    end
end

-- Whether a row of ROWS shows: the camp bonus rows once the total has a bonus cast (spec 020), the Luremaster rows
-- once it has a proc (spec 028), every other row always.
local function RowShown(definition, bonus, talent)
    if definition.bonusOnly then
        return bonus
    elseif definition.talentOnly then
        return talent
    end
    return true
end

local function Place(region, point, x, y)
    region:ClearAllPoints()
    region:SetPoint(point, x, y)
end

-- The Best catches lines between the list's header (listTop) and Zones' header (zonesTop): every line that fits with
-- the header's line and a 12 px gap, at least MIN_LIST_LINES (spec 036 FR-011, research R6).
function StatsFrame.ListLines(listTop, zonesTop)
    return math.max(MIN_LIST_LINES, math.floor((listTop - zonesTop - 12) / LINE_HEIGHT) - 1)
end

-- Places the table from its shown rows only, then the Best catches list under it and Zones at their fixed place (spec
-- 031, spec 036): a hidden row leaves no gap, and the room it frees goes to the list. With every row shown the places
-- are those of 1.5.0 to 1.8.4. f.listCount is the number of Best catches lines in use.
local function Layout(f, bonus, talent)
    local y, hidden = f.tableTop, 0
    for _, entry in ipairs(f.tableEntries) do
        local definition = entry.definition
        if definition.section then
            y = y - LINE_HEIGHT - SECTION_GAP
            Place(entry.header, "TOPLEFT", LABEL_X, y)
            entry.divider:ClearAllPoints()
            entry.divider:SetPoint("TOPLEFT", LABEL_X, y - LINE_HEIGHT + 4)
            entry.divider:SetPoint("TOPRIGHT", -LABEL_X, y - LINE_HEIGHT + 4)
        elseif RowShown(definition, bonus, talent) then
            y = y - LINE_HEIGHT
            Place(entry.label, "TOPLEFT", LABEL_X, y)
            Place(entry.hover, "TOPLEFT", LABEL_X, y)
            for column, cell in ipairs(entry.cells) do
                Place(cell, "TOPLEFT", COLUMN_X[column], y)
            end
        else
            hidden = hidden + 1
        end
    end

    local itemsY = y - LINE_HEIGHT - 16
    Place(f.itemsHeader, "TOPLEFT", LABEL_X, itemsY)
    -- the list's two buttons at the header's right, the bucket's at the page's right margin
    Place(f.bucketButton, "TOPRIGHT", -LABEL_X, itemsY + 4)
    f.orderButton:ClearAllPoints()
    f.orderButton:SetPoint("RIGHT", f.bucketButton, "LEFT", -6, 0)
    f.listCount = math.min(#f.itemLines, StatsFrame.ListLines(itemsY, ZONES_Y))
    for i, line in ipairs(f.itemLines) do
        Place(line, "TOPLEFT", LABEL_X, itemsY - i * LINE_HEIGHT - 2)
        if i > f.listCount then
            line:Hide()
        end
    end

    Place(f.zonesHeader, "TOPLEFT", LABEL_X, ZONES_Y)
    for i, line in ipairs(f.zoneLines) do
        Place(line.name, "TOPLEFT", LABEL_X, ZONES_Y - i * LINE_HEIGHT - 2)
        Place(line.detail, "TOPRIGHT", -LABEL_X, ZONES_Y - i * LINE_HEIGHT - 2)
    end
end

-- The bottom row: a Scan button that wraps (StatsFrame.ButtonRows) has a row of its own while it is shown, and the
-- window grows by it; hidden (the prices come from Auctionator), its row goes too (spec 031 FR-004).
local function LayoutButtons(f)
    local raised = f.scanWraps and f.scan:IsShown()
    local height = raised and HEIGHT + 28 or HEIGHT
    if not folded and f:GetHeight() ~= height then -- the compact view keeps its own height
        f:SetHeight(height)
    end
    Place(f.resetSession, "BOTTOMLEFT", 14, raised and 40 or 12)
    if f.scanWraps then
        Place(f.scan, "BOTTOMLEFT", 14, 12)
    else
        Place(f.scan, "BOTTOMRIGHT", -14, 12)
    end
end

-- The bottom buttons' layout: the window is at least `minWidth` and widens for the left row (its width with the
-- margins); returns that width and whether the Scan button wraps to a second row.
function StatsFrame.ButtonRows(leftWidth, scanWidth, minWidth)
    local width = math.max(minWidth, leftWidth)
    return width, leftWidth + 8 + scanWidth > width
end

-- Shows the page with this key (the first one for an unknown key) and marks its tab.
local function SelectTab(key)
    local selected = 1
    for index, page in ipairs(pages) do
        if page.key == key then
            selected = index
        end
    end
    ns.db.statsTab = pages[selected].key
    for index, page in ipairs(pages) do
        page.frame:SetShown(index == selected)
    end
    if frame.usesPanelTabs then
        PanelTemplates_SetTab(frame, selected)
    else
        for index, tab in ipairs(frame.Tabs) do
            tab:SetEnabled(index ~= selected)
        end
    end
    pages[selected].refresh()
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

-- A tab per page below the window: the game's panel tabs, or plain buttons for all of them when the client
-- lacks the template or its functions (one look for every tab).
local function CreateTabs(f)
    -- PanelTabButtonTemplate and PanelTemplates_* render tabs in Forever (V6, seen in game 2026-11-06)
    local tabs = {}
    if PanelTemplates_SetNumTabs and PanelTemplates_SetTab and PanelTemplates_TabResize then
        for index, page in ipairs(pages) do
            tabs[index] = CreatePanelTab(f, page.label)
            if not tabs[index] then
                for _, tab in ipairs(tabs) do
                    tab:Hide()
                end
                tabs = {}
                break
            end
        end
    end
    f.usesPanelTabs = #tabs == #pages
    for index, page in ipairs(pages) do
        local tab = tabs[index] or ns.CreateButton(f, page.label, 120, nil)
        tab:SetScript("OnClick", function() SelectTab(page.key) end)
        if index == 1 then
            tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 12, 2)
        else
            tab:SetPoint("LEFT", tabs[index - 1], "RIGHT", 4, 0)
        end
        tabs[index] = tab
    end
    f.Tabs = tabs -- what PanelTemplates_* read
    if f.usesPanelTabs then
        PanelTemplates_SetNumTabs(f, #tabs)
    end
end

-- The window's name in the game's Escape list (UISpecialFrames, where ns.SetupWindow put it): out while folded, so
-- Escape passes the compact view and opens the game menu (FR-020, research R13); in once while full.
local function SetEscape(on)
    for i = #UISpecialFrames, 1, -1 do
        if UISpecialFrames[i] == GLOBAL_NAME then
            table.remove(UISpecialFrames, i)
        end
    end
    if on then
        table.insert(UISpecialFrames, GLOBAL_NAME)
    end
end

local RefreshCompact -- the compact view's full redraw, below

-- The fold button: the scroll bar's down arrow on the full window, its up arrow on the compact view; its tooltip
-- says what a click does. The textures' empty margins are cut, so the arrow fills the button as the cross fills the
-- close button (the author's check: uncut, the arrow drew too small).
local function UpdateFoldButton(f)
    local path = "Interface\\Buttons\\UI-ScrollBar-Scroll" .. (folded and "Up" or "Down") .. "Button-"
    -- the scroll bar's arrow textures show on the fold button (V106, seen 2026-12-08)
    f.fold:SetNormalTexture(path .. "Up")
    f.fold:SetPushedTexture(path .. "Down")
    f.fold:SetHighlightTexture(path .. "Highlight")
    for _, texture in ipairs({ f.fold:GetNormalTexture(), f.fold:GetPushedTexture(), f.fold:GetHighlightTexture() }) do
        texture:SetTexCoord(0.2, 0.8, 0.2, 0.8)
    end
end

local function ShowFoldTooltip(button)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:AddLine(folded and L["Unfold the window"] or L["Fold to the session"])
    GameTooltip:Show()
end

-- Shows the compact view or the full window in the same frame, its top-left corner kept, and keeps it on the screen
-- at the size of the view it shows: a saved place off the screen (another resolution) comes back onto it at every
-- show (FR-013, FR-018; data-model "The window's states").
local function ShowView(compact)
    local f = frame
    folded = compact
    HangByTopLeft(f)
    if compact then
        for _, page in ipairs(pages) do
            page.frame:Hide()
        end
        for _, tab in ipairs(f.Tabs) do
            tab:Hide()
        end
        f.title:SetText(L["Session"])
        -- BasicFrameTemplateWithInset draws right at the compact size (title bar, inset, close button; V106, seen
        -- 2026-12-08)
        f:SetSize(ns.StatsCompact.Width(), ns.StatsCompact.HEIGHT)
        f.compact:Show()
        ns.StatsCompact.ResetScroll()
        -- With its name out of UISpecialFrames, Escape leaves the compact view open and nothing is tainted for a later
        -- fight (V105, seen 2026-12-08)
        SetEscape(false)
        RefreshCompact()
    else
        f.compact:Hide()
        for _, tab in ipairs(f.Tabs) do
            tab:Show()
        end
        f.title:SetText(L["OneKeyFishing - Statistics"])
        f:SetWidth(f.fullWidth)
        SetEscape(true)
        -- The scan button and its row follow Auctionator on every tab: the statistics page's refresh is not the only
        -- way in (spec 031 review).
        ns.UpdateScanButton(f.scan)
        LayoutButtons(f)
        SelectTab(ns.db.statsTab)
    end
    UpdateFoldButton(f)
    KeepOnScreen(f)
end

-- A Best catches line's tooltip: the item's, then its count, the value when caught and the price per piece (FR-009).
local function ShowLineTooltip(line)
    if BUILT then
        ns.StatsCompact.ShowRowTooltip(line, true)
    elseif line.itemID then
        ns.ShowItemTooltip(line, line.itemID, true)
    end
end

-- The order's and the bucket's menus (the addon's own, spec 029): a click saves the choice through its setter, whose
-- SETTINGS_CHANGED redraws the list at the next tick.
local function OpenOrderMenu(owner)
    local choices = {}
    for _, order in ipairs(BestCatches.ORDERS) do
        table.insert(choices, { value = order, text = BestCatches.OrderText(order) })
    end
    ns.OpenRadioMenu(owner, choices, function(value) return BestCatches.GetOrder() == value end,
        BestCatches.SetOrder, "Best catches order")
end

local function OpenBucketMenu(owner)
    local choices = {}
    for _, bucket in ipairs(BestCatches.BUCKETS) do
        table.insert(choices, { value = bucket, text = BestCatches.BucketText(bucket) })
    end
    ns.OpenRadioMenu(owner, choices, function(value) return BestCatches.GetBucket() == value end,
        BestCatches.SetBucket, "Best catches bucket")
end

local function Create()
    ROWS = BuildRows()
    local f = ns.CreateWindow(WIDTH, HEIGHT) -- UI/Widgets.lua: the game's template or a frame with a backdrop
    -- The saved place (spec 036), else hung by its top edge, centered for HEIGHT: the wrap row of the buttons
    -- (LayoutButtons) changes the height at the bottom only, and the title and the table stay put.
    ns.PlaceFrame(f, ns.db.statsPos, { "TOP", "CENTER", 0, HEIGHT / 2 })
    ns.SetupWindow(f, GLOBAL_NAME)
    f:SetScript("OnDragStop", StopMoving) -- instead of SetupWindow's: hung by its top again, the place saved

    local title = CreateText(f, "GameFontHighlight", "CENTER")
    title:SetPoint("TOP", 0, -6)
    title:SetText(L["OneKeyFishing - Statistics"])
    f.title = title -- "Session" in the compact view

    -- The fold button beside the close button (ns.SetupWindow's or the template's), on every tab and in the compact
    -- view (FR-013).
    local fold = CreateFrame("Button", nil, f)
    fold:SetSize(24, 24)
    fold:SetPoint("RIGHT", f.CloseButton, "LEFT", -2, 0) -- the arrow fills its button: a small gap to the cross
    fold:SetScript("OnClick", function(self)
        StatsFrame.Fold(not folded)
        if GameTooltip:IsShown() and GameTooltip:GetOwner() == self then
            ShowFoldTooltip(self) -- the click turned the arrow: the tooltip says what the next click does
        end
    end)
    fold:SetScript("OnEnter", ShowFoldTooltip)
    fold:SetScript("OnLeave", function() GameTooltip:Hide() end)
    fold:SetShown(BUILT)
    f.fold = fold

    -- Four pages over the same area, switched by the tabs below the window: today's statistics,
    -- "What can be caught here" (UI/CatchHere.lua), the catch catalog (UI/CatalogTab.lua) and the best places
    -- (UI/BestPlacesTab.lua, spec 024).
    local page = CreateFrame("Frame", nil, f)
    page:SetAllPoints()
    f.statsPage = page
    f.herePage = ns.CatchHere.Create(f)
    f.catalogPage = ns.CatalogTab.Create(f)
    f.bestPage = ns.BestPlacesTab.Create(f)
    -- the compact view's content (UI/StatsCompact.lua), hidden until a fold; none before a restart (BUILT)
    f.compact = BUILT and ns.StatsCompact.Create(f) or CreateFrame("Frame", nil, f)
    pages = {
        { key = "stats", label = L["Statistics"], frame = page,
            refresh = StatsFrame.Refresh, tick = StatsFrame.TickStatistics },
        { key = "here", label = L["What can be caught here"], frame = f.herePage,
            refresh = ns.CatchHere.Refresh, tick = ns.CatchHere.Tick },
        { key = "catalog", label = L["Catch catalog"], frame = f.catalogPage,
            refresh = ns.CatalogTab.Refresh, tick = ns.CatalogTab.Tick },
        { key = "best", label = L["Best places"], frame = f.bestPage,
            refresh = ns.BestPlacesTab.Refresh, tick = ns.BestPlacesTab.Tick },
    }

    f.skill = CreateText(page, "GameFontNormal")
    f.skill:SetPoint("TOPLEFT", LABEL_X, -32)
    -- The values line: two lines at most, as wide as the next-rank line, so it stays inside the window and clear of
    -- the Pin button (with Auctionator it also counts the catches without its price, spec 019).
    f.prices = CreateText(page, "GameFontDisableSmall")
    f.prices:SetPoint("TOPLEFT", f.skill, "BOTTOMLEFT", 0, -4)
    f.prices:SetWidth(WIDTH - 2 * LABEL_X - 90)
    f.prices:SetMaxLines(2)
    -- The next Fishing rank (three lines at most) and the map pin for its place
    f.nextRank = CreateText(page, "GameFontHighlightSmall")
    f.nextRank:SetPoint("TOPLEFT", f.prices, "BOTTOMLEFT", 0, -4)
    f.nextRank:SetWidth(WIDTH - 2 * LABEL_X - 90)
    f.nextRank:SetMaxLines(3) -- the table header leaves room for five lines under the skill: values and next rank
    f.pin = CreateButton(page, L["Pin"], 60, function() ns.Skill.PinNextRank() end)
    f.pin:SetPoint("TOPLEFT", f.nextRank, "TOPRIGHT", 10, 4) -- beside its line, clear of the prices line

    -- Table header
    local headerY = -106
    local headers = { L["Session"], L["This zone"], L["All time"] }
    for i, text in ipairs(headers) do
        local header = CreateText(page, "GameFontNormal", "RIGHT")
        header:SetPoint("TOPLEFT", COLUMN_X[i], headerY)
        header:SetWidth(COLUMN_WIDTH)
        header:SetText(text)
    end
    f.zoneName = CreateText(page, "GameFontDisableSmall")
    f.zoneName:SetPoint("TOPLEFT", LABEL_X, headerY)
    f.zoneName:SetWidth(COLUMN_X[1] - LABEL_X - 8)

    CreateTable(f, page)
    f.tableTop = headerY - 4

    -- Best catches (placed by Layout): the title names the bucket; the order's and the bucket's buttons at its right
    local itemsHeader = CreateText(page, "GameFontNormal")
    f.itemsHeader = itemsHeader
    f.orderButton = CreateButton(page, "", 110, OpenOrderMenu)
    f.bucketButton = CreateButton(page, "", 90, OpenBucketMenu)
    f.orderButton:SetShown(BUILT)
    f.bucketButton:SetShown(BUILT)
    f.itemLines = {}
    for i = 1, MAX_LIST_LINES do
        local line = CreateFrame("Frame", nil, page)
        line:SetSize(WIDTH - 2 * LABEL_X, LINE_HEIGHT)
        line.icon = line:CreateTexture(nil, "ARTWORK")
        line.icon:SetSize(16, 16)
        line.icon:SetPoint("LEFT")
        line.name = CreateText(line, "GameFontHighlight")
        line.name:SetPoint("LEFT", line.icon, "RIGHT", 6, 0)
        line.name:SetWidth(300)
        line.count = CreateText(line, "GameFontHighlight", "RIGHT")
        line.count:SetPoint("LEFT", line.name, "RIGHT", 4, 0)
        line.count:SetWidth(60)
        line.value = CreateText(line, "GameFontHighlight", "RIGHT")
        line.value:SetPoint("RIGHT")
        line.value:SetWidth(140)
        line:EnableMouse(true)
        line:SetScript("OnEnter", ShowLineTooltip)
        line:SetScript("OnLeave", function() GameTooltip:Hide() end)
        -- A chat link click gives the item's link (spec 037); the line has no other click.
        line:SetScript("OnMouseUp", function(self, button) ns.LinkItemClick(self.itemID, button) end)
        f.itemLines[i] = line
    end

    -- Zones (placed by Layout)
    f.zonesHeader = CreateText(page, "GameFontNormal")
    f.zonesHeader:SetText(L["Zones (all time)"])
    f.zoneLines = {}
    for i = 1, TOP_ZONES do
        local name = CreateText(page, "GameFontHighlight")
        name:SetWidth(320)
        local detail = CreateText(page, "GameFontHighlight", "RIGHT")
        detail:SetWidth(200)
        f.zoneLines[i] = { name = name, detail = detail }
    end
    -- No statistics yet: the rows that need a bonus cast or a proc are left out until the first refresh shows them.
    Layout(f, false, false)
    f.layoutKey = "00"

    -- Buttons
    local resetSession = CreateButton(page, L["Reset session"], 130, function()
        ns.ShowPopup("ONEKEYFISHING_RESET_SESSION", L["Reset the fishing statistics of this session?"], function()
            ns.Stats.ResetSession()
            StatsFrame.Refresh() -- right away: the old buckets are gone
        end)
    end)
    f.resetSession = resetSession
    local resetAll = CreateButton(page, L["Reset all"], 130, function()
        ns.ShowPopup("ONEKEYFISHING_RESET_ALL", L["Delete ALL fishing statistics of this character?"], function()
            ns.Stats.ResetAll()
            StatsFrame.Refresh()
        end)
    end)
    resetAll:SetPoint("LEFT", resetSession, "RIGHT", 8, 0)
    local refresh = CreateButton(page, L["Refresh"], 90, function() StatsFrame.Refresh() end)
    refresh:SetPoint("LEFT", resetAll, "RIGHT", 8, 0)
    f.scan = CreateButton(page, L["Scan auction prices"], 160, function() ns.Auction.Scan() end)
    -- Translated buttons can be too wide: the window widens for the three left buttons, and a Scan button that
    -- does not fit beside them wraps like text: the left three move up a row, Scan starts the row below at the
    -- left (the window grows by that row while the button is shown, so the zone list stays clear of the buttons).
    local leftRow = 14 + (resetSession:GetWidth() or 0) + 8 + (resetAll:GetWidth() or 0) + 8
        + (refresh:GetWidth() or 0) + 14
    local width, wraps = StatsFrame.ButtonRows(leftRow, f.scan:GetWidth() or 0, WIDTH)
    f:SetWidth(width)
    f.fullWidth = width -- the full window's width; the compact view has its own
    f.scanWraps = wraps
    LayoutButtons(f)

    CreateTabs(f)

    local elapsed = 0
    f:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed >= TICK_INTERVAL then
            elapsed = 0
            StatsFrame.Tick()
        end
    end)
    -- The opener sets `folded` (Toggle from db.statsFolded, a named tab false, fishing mode true) before it shows it.
    f:SetScript("OnShow", function()
        f:Raise() -- above the addon's other window
        ShowView(folded)
    end)
    -- Any way the window closes ends fishing mode's claim on it (research R14). A hidden UIParent (Alt+Z, a cinematic)
    -- also runs OnHide while the window itself stays shown: that is no close.
    f:SetScript("OnHide", function()
        if not f:IsShown() then
            openedByMode = false
        end
    end)
    -- New frames are shown; start hidden so the first Toggle opens it.
    f:Hide()
    return f
end

local function SortedKeys(tbl, compare)
    local keys = {}
    for key in pairs(tbl) do
        table.insert(keys, key)
    end
    table.sort(keys, compare)
    return keys
end

local function IsShown()
    return frame and frame:IsShown()
end

local function UpdateScanButton()
    ns.UpdateScanButton(frame.scan) -- UI/Widgets.lua (also hidden while the prices come from Auctionator)
    LayoutButtons(frame) -- a hidden button leaves no row behind
end

-- The column contexts for ROWS; values come from the last full refresh.
local contexts = { {}, {}, {} }

-- The camp bonus rows show once the total has a bonus cast (spec 020), the Luremaster rows once it has a proc (spec
-- 028); a change of the shown rows lays the table out again (spec 031: a hidden row leaves no gap).
local function ShowBonusRows()
    local bucket = contexts[3].bucket
    local bonus = (bucket and bucket.bonusCasts or 0) > 0
    local talent = (bucket and bucket.talentProcs or 0) > 0
    local key = (bonus and "1" or "0") .. (talent and "1" or "0")
    if key ~= frame.layoutKey then
        frame.layoutKey = key
        Layout(frame, bonus, talent)
    end
    for _, definition in ipairs(ROWS) do
        if definition.bonusOnly or definition.talentOnly then
            local shown = RowShown(definition, bonus, talent)
            local parts = frame.rowParts[definition.key]
            parts.label:SetShown(shown)
            parts.hover:SetShown(shown)
            for _, cell in ipairs(frame.cells[definition.key]) do
                cell:SetShown(shown)
            end
        end
    end
end

local function FillCells(liveOnly)
    for _, definition in ipairs(ROWS) do
        if definition.text and (definition.live or not liveOnly) then
            for column, context in ipairs(contexts) do
                frame.cells[definition.key][column]:SetText(definition.text(context))
            end
        end
    end
    if not liveOnly then
        ShowBonusRows()
    end
end

-- The current zone's line in the zone list; its time ticks like the "This zone" column.
local currentZoneLine, currentZoneData

local function ZoneDetail(data, liveMode)
    local time = FormatShortTime(data.modeTime + liveMode)
    if data.catches == 1 then
        return (L["1 catch, %s"]):format(time)
    end
    return (L["%d catches, %s"]):format(data.catches, time)
end

-- Only the time rows: cheap, called every second while the timer runs. A stopping timer flushes its time
-- into the buckets, which bumps the Stats version, so Tick does a full refresh then.
local function RefreshTime()
    local liveMode, liveCast = ns.Stats.GetLiveTime()
    if liveMode == 0 and liveCast == 0 then
        return -- nothing running: the window shows the saved totals
    end
    for _, context in ipairs(contexts) do
        context.liveMode, context.liveCast = liveMode, liveCast
    end
    FillCells(true)
    if currentZoneLine then
        currentZoneLine.detail:SetText(ZoneDetail(currentZoneData, liveMode))
    end
end

-- Set by changes the Stats version does not cover (auction prices, skill, settings, item info).
local dirty = false
local shownVersion
-- The catalog's version when the list was drawn under Rarity (nil under the other orders): the tick redraws when it
-- moved, so the Rarity order comes by itself once the index is ready (research R5).
local shownCatalogVersion

local function MarkDirty()
    dirty = true
end

-- Whether the drawn view is behind the data: a full redraw at the next tick.
local function Behind()
    return dirty or shownVersion ~= ns.Stats.GetVersion()
        or (shownCatalogVersion ~= nil and shownCatalogVersion ~= ns.Catalog.GetVersion())
end

-- Before a restart (BUILT false): the all-time catch by count, as the list of 1.8.4, its price per piece from the
-- recorded value.
local function CountRows()
    local total, rows = ns.Stats.GetTotal(), {}
    for itemID, count in pairs(total.items) do
        local value = ns.Stats.GetItemValue(total, itemID)
        local perPiece = count > 0 and value / count or 0
        table.insert(rows, { itemID = itemID, count = count, value = value, perPiece = perPiece })
    end
    table.sort(rows, function(a, b)
        if a.count ~= b.count then
            return a.count > b.count
        end
        return a.itemID < b.itemID
    end)
    return rows, "ready"
end

-- The rows of a bucket choice ("total" or "session") in the chosen order; reads the catalog's version after List,
-- which may bring the index up to date.
local function BestRows(choice, order)
    if not BUILT then
        shownCatalogVersion = nil
        return CountRows()
    end
    local rows, state = BestCatches.List(BestCatches.Bucket(choice), order)
    shownCatalogVersion = order == "rarity" and ns.Catalog.GetVersion() or nil
    return rows, state
end

-- The grey line of the list: one line instead of the rows (FR-006, FR-012).
local function GreyText(text)
    return "|cff888888" .. text .. "|r"
end

-- The Best catches list: its title and buttons, then a line per row as Layout gave room, or one grey line (an empty
-- bucket, or the catalog's index still building under Rarity).
local function FillList()
    local choice = BUILT and BestCatches.GetBucket() or "total"
    local order = BUILT and BestCatches.GetOrder() or "quality"
    frame.itemsHeader:SetText(BUILT and BestCatches.Title(choice) or L["Best catches (all time)"])
    if BUILT then
        frame.orderButton:SetText((L["Sort: %s"]):format(BestCatches.OrderText(order)))
        frame.bucketButton:SetText(BestCatches.BucketText(choice))
    end
    local rows, state = BestRows(choice, order)
    local grey
    if state == "building" then
        grey = L["Counting the catch..."]
    elseif #rows == 0 then
        grey = choice == "session" and L["Nothing caught this session yet."] or L["You have not caught anything yet."]
    end
    for i, line in ipairs(frame.itemLines) do
        local row = not grey and i <= frame.listCount and rows[i] or nil
        line.row, line.itemID = row, row and row.itemID
        if row then
            local text, icon = ns.ItemDisplay(row.itemID)
            line.icon:SetTexture(icon)
            line.name:SetText(text)
            line.count:SetText("x" .. row.count)
            if order == "rarity" then
                line.value:SetText(ns.Catalog.ChanceText(row.chance, row.littleData, row.players))
            else
                -- the price per piece when caught (spec 035); "-" for a catch that had no price
                line.value:SetText(row.value > 0 and ns.FormatMoney(row.perPiece) or "-")
            end
            line:Show()
        elseif grey and i == 1 then
            line.icon:SetTexture(nil)
            line.name:SetText(GreyText(grey))
            line.count:SetText("")
            line.value:SetText("")
            line:Show()
        else
            line:Hide()
        end
    end
end

-- The "Next rank" line (FR-021) and its pin button (FR-022, only with a place the game allows a pin on).
local function RefreshNextRank()
    local advice = ns.Skill.GetNextRank()
    if not advice then
        frame.nextRank:SetText("")
        frame.pin:Hide()
        return
    end
    frame.nextRank:SetText(ns.Skill.DescribeNextRank(advice))
    frame.pin:SetShown(advice.pin ~= nil)
end

-- Everything, including values and rates. Called on show, by the Refresh button, and by Tick when the data changed.
function StatsFrame.Refresh()
    if not (IsShown() and frame.statsPage:IsShown()) then
        return
    end
    dirty, shownVersion = false, ns.Stats.GetVersion()
    local session, zone, total = ns.Stats.GetSession(), ns.Stats.GetCurrentZone(), ns.Stats.GetTotal()

    local rank, maxRank = ns.Skill.Get()
    if rank then
        local gained = session.skillStart and rank - session.skillStart or 0
        frame.skill:SetText((L["Fishing skill: %d/%d %s%s"]):format(rank, maxRank, ns.Skill.GetRankName(maxRank),
            gained > 0 and ("  |cff55ff55" .. L["(+%d this session)"]:format(gained) .. "|r") or ""))
    else
        frame.skill:SetText(L["Fishing is not learned."])
    end
    frame.zoneName:SetText(zone.name or "")
    RefreshNextRank()

    local lastScan = ns.Prices.GetLastScanTime()
    if ns.Prices.UsesAuctionator() then
        -- The prices are Auctionator's (specs/019-auctionator-prices); the own catches it has no price for (grey junk
        -- left out: nobody lists it) are counted, with the advice to run its scan.
        local counts = ns.Prices.CountSources()
        local missing = counts.missing
        local text = L["Values: higher of vendor and Auctionator price."]
        if missing > 0 then
            text = text .. " " .. (L["%d of your catches have no Auctionator price: run its scan."]):format(missing)
        end
        frame.prices:SetText(text)
        -- The advice may take a second line: the next-rank line then keeps two, so both stay above the table.
        frame.nextRank:SetMaxLines(missing > 0 and 2 or 3)
    elseif ns.db.settings.auctionPrices and lastScan then
        frame.nextRank:SetMaxLines(3)
        frame.prices:SetText((L["Values: higher of vendor and auction price (scanned %s)"]):format(
            ns.FormatDateTime(lastScan)))
    else
        frame.nextRank:SetMaxLines(3)
        frame.prices:SetText(L["Values: vendor price (scan the auction house for market prices)"])
    end
    UpdateScanButton()

    local liveMode, liveCast = ns.Stats.GetLiveTime()
    for column, bucket in ipairs({ session, zone, total }) do
        local context = contexts[column]
        context.bucket, context.column = bucket, column
        context.liveMode, context.liveCast = liveMode, liveCast
        context.value = ns.Stats.GetValue(bucket)
    end
    FillCells(false)

    FillList()

    local zones = ns.Stats.GetZones()
    local zoneKeys = SortedKeys(zones, function(a, b) return zones[a].catches > zones[b].catches end)
    currentZoneLine, currentZoneData = nil, nil
    for i, line in ipairs(frame.zoneLines) do
        local data = zones[zoneKeys[i]]
        if data and data.catches > 0 then
            line.name:SetText(data.name or "?")
            line.detail:SetText(ZoneDetail(data, data == zone and liveMode or 0))
            if data == zone then
                currentZoneLine, currentZoneData = line, data
            end
        else
            line.name:SetText(i == 1 and GreyText(L["No catches yet."]) or "")
            line.detail:SetText("")
        end
    end
end

-- The compact view's full redraw: the session's numbers and its items in the Best catches order (FR-014, FR-021).
RefreshCompact = function()
    dirty, shownVersion = false, ns.Stats.GetVersion()
    ns.StatsCompact.Refresh((BestRows("session", BestCatches.GetOrder())))
    KeepOnScreen(frame) -- a number grown wider widens the window at its right edge
end

-- Every second: the compact view's tick, or the open page's.
function StatsFrame.Tick()
    if not IsShown() then
        return
    end
    if folded then
        if Behind() then
            RefreshCompact()
        else
            ns.StatsCompact.Tick()
        end
        return
    end
    for _, page in ipairs(pages) do
        if page.frame:IsShown() then
            page.tick()
        end
    end
end

-- The statistics page's tick: a full refresh when something changed, otherwise just the time rows.
function StatsFrame.TickStatistics()
    if Behind() then
        StatsFrame.Refresh()
    else
        RefreshTime()
    end
end

-- `/okf stats` and the minimap button's click: hides a shown window; shows a hidden one in the state the player left
-- it, folded or full (FR-020a).
function StatsFrame.Toggle()
    frame = frame or Create()
    if frame:IsShown() then
        frame:Hide()
    else
        folded = BUILT and ns.db.statsFolded or false
        frame:Show()
    end
end

-- The player's fold or unfold (the fold button): saved for the account (FR-019); an unfold makes a window fishing mode
-- opened the player's (FR-023).
function StatsFrame.Fold(compact)
    if not BUILT then
        return
    end
    ns.db.statsFolded = compact and true or false
    if not compact then
        openedByMode = false
    end
    if frame and frame:IsShown() then
        ShowView(compact and true or false)
    end
end

-- Whether the compact view is shown.
function StatsFrame.IsFolded()
    return IsShown() and folded or false
end

-- Shows the window on the tab with this key; a closed window opens on it at once (OnShow selects the saved tab), so
-- the tab used last is never built on the way. A named tab is the player's unfold (FR-020a): a folded window, or a
-- closed one saved folded, opens full on that tab, never the compact view first.
local function Open(key)
    frame = frame or Create()
    ns.db.statsTab = key
    ns.db.statsFolded, openedByMode = false, false
    if not frame:IsShown() then
        folded = false
        frame:Show()
    elseif folded then
        ShowView(false)
    else
        SelectTab(key)
    end
    frame:Raise() -- also when the window was already shown
end

-- Shows the window on the statistics (the minimap menu's entry; Toggle keeps the last tab).
function StatsFrame.OpenStats()
    Open("stats")
end

-- Shows the window on the catch catalog; arg as CatalogTab.Show takes it (an item ID, a search text or nil).
function StatsFrame.OpenCatalog(arg)
    Open("catalog")
    ns.CatalogTab.Show(arg)
end

-- Shows the window on the best places (spec 024).
function StatsFrame.OpenBest()
    Open("best")
end

-- Fishing mode (research R14): with the switch on, its start opens a closed window folded without changing the
-- player's saved state (also the resume after a /reload), and its end closes the window only when it opened it and the
-- player has not unfolded it since. An end after a fight comes when the fight is over; a plain frame may show and hide
-- in a fight anyway.
ns.On("MODE_CHANGED", function(active)
    if not BUILT then
        return
    end
    if not ns.db.settings.compactWithMode then
        -- Switched off while the mode's window was open: it is the player's now, so a later end never closes it.
        openedByMode = false
        return
    end
    if active then
        if not IsShown() then
            frame = frame or Create()
            folded = true
            frame:Show()
            openedByMode = true -- after Show: the window's OnShow keeps it
        end
    elseif openedByMode and IsShown() then
        frame:Hide()
    end
end)

-- Statistics changes are seen through the Stats version; these only mark the window dirty, so a burst
-- of them costs one refresh on the next tick.
-- A change of the price source also shows or hides the scan button and its row at once, on any tab.
local function PricesOrSettingsChanged()
    MarkDirty()
    if IsShown() then
        UpdateScanButton()
    end
end
ns.On("PRICES_CHANGED", PricesOrSettingsChanged) -- an auction scan finished or stopped, Auctionator failed
-- Fires for every item of a scan: only the button changes.
ns.On("AUCTION_STATE", function()
    if IsShown() then
        UpdateScanButton()
    end
end)
ns.On("SETTINGS_CHANGED", PricesOrSettingsChanged) -- e.g. auction prices on or off
-- Skill.lua listens to both: either can come first after a skill-up.
ns.RegisterEvent("SKILL_LINES_CHANGED", MarkDirty)
ns.RegisterEvent("CHAT_MSG_SKILL", MarkDirty)
-- The next-rank line: the level it may wait for (UnitLevel can lag behind PLAYER_LEVEL_UP), and the names of the
-- book, the quest and the rank spells, which the client loads later. Other items, quests and spells are ignored.
ns.RegisterEvent("PLAYER_LEVEL_UP", function() C_Timer.After(1, MarkDirty) end)
local function MarkDirtyForAdvice(_, id)
    if ns.IsFishingSpell(id) then -- a rank spell
        MarkDirty()
        return
    end
    for _, step in pairs(ns.GameData.FishingRanks) do
        if id == step.source.itemID or id == step.source.questID then
            MarkDirty()
            return
        end
    end
end
ns.RegisterEvent("ITEM_DATA_LOAD_RESULT", MarkDirtyForAdvice)
ns.RegisterEvent("QUEST_DATA_LOAD_RESULT", MarkDirtyForAdvice)
ns.RegisterEvent("SPELL_DATA_LOAD_RESULT", MarkDirtyForAdvice)
ns.RegisterEvent("SPELL_TEXT_UPDATE", MarkDirtyForAdvice) -- the spell subtext (rank name) arrives with it
-- Names, icons and vendor prices of caught items the client did not know yet arrive later.
-- Other items (bags, auction house) and failed lookups are ignored.
ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function(_, itemID, success)
    if success and IsShown() and ns.Stats.GetTotal().items[itemID] then
        MarkDirty()
    end
end)
