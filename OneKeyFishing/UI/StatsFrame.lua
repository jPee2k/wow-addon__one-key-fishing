-- StatsFrame: session / current zone / all-time statistics, top catches and zones, on the first of four tabs;
-- the second tab is the "What can be caught here" page (UI/CatchHere.lua), the third the catch catalog
-- (UI/CatalogTab.lua), the fourth the best places (UI/BestPlacesTab.lua, spec 024). The last open tab is saved.
-- Everything is recomputed when the data changed (catch, miss, cast, zone change, scan, Refresh);
-- otherwise only the time rows tick.
local _, ns = ...
local L = ns.L

local StatsFrame = {}
ns.StatsFrame = StatsFrame

-- 736: room for every row of the table (the camp bonus rows of spec 020, the Luremaster rows of spec 028) with 6
-- "Top catches" lines; hidden rows give their room to "Top catches" (spec 031), so the window keeps its height.
local WIDTH, HEIGHT = 580, 736
local LABEL_X = 20
-- The labels' column ends at 232 (spec 028: the Luremaster rows' labels, 212 px). The value columns keep their 110 px
-- and overlap by 5 px on the left: their texts are right-aligned and never that wide.
local COLUMN_X = { 240, 345, 450 }
local COLUMN_WIDTH = 110
local LINE_HEIGHT = 18
local SECTION_GAP = 6
-- "Top catches" lines with every row shown; each hidden row gives one more (spec 031). 5 since the always-shown "Cut
-- short" row (spec 032): with every row shown the places stay those of 1.5.0 to 1.8.0.
local TOP_ITEMS = 5
local MAX_TOP_ITEMS = 8
local TOP_ZONES = 5
local TICK_INTERVAL = 1

local frame
-- The window's pages in tab order, built by Create: { key, label, frame, refresh, tick }. The open one is saved
-- in OneKeyFishingDB.statsTab.
local pages

local FormatTime = ns.Stats.FormatTime -- Stats.lua loads earlier in the TOC
local FormatShortTime = ns.Stats.FormatShortTime
local CreateButton = ns.CreateButton -- UI/Widgets.lua

local function PerHour(amount, seconds)
    if seconds < 60 then
        return nil
    end
    return amount / (seconds / 3600)
end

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

-- Ends a drag of the window. The game anchors a dragged frame by a point of its own; the window hangs by its top-left
-- corner again, so a change of its height (LayoutButtons) still moves only its bottom edge (spec 031 review).
local function StopMoving(f)
    f:StopMovingOrSizing()
    -- GetLeft/GetTop after StopMovingOrSizing give the dropped place in UIParent's coordinates (V84, seen in game)
    local left, top = f:GetLeft(), f:GetTop()
    if left and top then
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end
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

-- Places the table from its shown rows only, then "Top catches" and "Zones" under it (spec 031): a hidden row leaves
-- no gap, and the room the hidden rows free goes to "Top catches", up to MAX_TOP_ITEMS lines. With every row shown
-- the places are those of 1.5.0 to 1.8.0 (spec 032: the always-shown "Cut short" row takes one line of "Top
-- catches"). f.topCount is the number of "Top catches" lines in use.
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
    f.topCount = math.min(MAX_TOP_ITEMS, TOP_ITEMS + hidden)
    for i, line in ipairs(f.itemLines) do
        Place(line, "TOPLEFT", LABEL_X, itemsY - i * LINE_HEIGHT - 2)
        if i > f.topCount then
            line:Hide()
        end
    end

    local zonesY = itemsY - (f.topCount + 1) * LINE_HEIGHT - 12
    Place(f.zonesHeader, "TOPLEFT", LABEL_X, zonesY)
    for i, line in ipairs(f.zoneLines) do
        Place(line.name, "TOPLEFT", LABEL_X, zonesY - i * LINE_HEIGHT - 2)
        Place(line.detail, "TOPRIGHT", -LABEL_X, zonesY - i * LINE_HEIGHT - 2)
    end
end

-- The bottom row: a Scan button that wraps (StatsFrame.ButtonRows) has a row of its own while it is shown, and the
-- window grows by it; hidden (the prices come from Auctionator), its row goes too (spec 031 FR-004).
local function LayoutButtons(f)
    local raised = f.scanWraps and f.scan:IsShown()
    local height = raised and HEIGHT + 28 or HEIGHT
    if f:GetHeight() ~= height then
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

local function Create()
    ROWS = BuildRows()
    local f = ns.CreateWindow(WIDTH, HEIGHT) -- UI/Widgets.lua: the game's template or a frame with a backdrop
    -- Hung by its top edge, centered for HEIGHT: the wrap row of the buttons (LayoutButtons) changes the height at the
    -- bottom only, and the title and the table stay put.
    f:SetPoint("TOP", UIParent, "CENTER", 0, HEIGHT / 2)
    ns.SetupWindow(f, "OneKeyFishingStatsFrame")
    f:SetScript("OnDragStop", StopMoving) -- instead of SetupWindow's: hung by its top again after a drag

    local title = CreateText(f, "GameFontHighlight", "CENTER")
    title:SetPoint("TOP", 0, -6)
    title:SetText(L["OneKeyFishing - Statistics"])

    -- Four pages over the same area, switched by the tabs below the window: today's statistics,
    -- "What can be caught here" (UI/CatchHere.lua), the catch catalog (UI/CatalogTab.lua) and the best places
    -- (UI/BestPlacesTab.lua, spec 024).
    local page = CreateFrame("Frame", nil, f)
    page:SetAllPoints()
    f.statsPage = page
    f.herePage = ns.CatchHere.Create(f)
    f.catalogPage = ns.CatalogTab.Create(f)
    f.bestPage = ns.BestPlacesTab.Create(f)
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

    -- Top catches (placed by Layout)
    local itemsHeader = CreateText(page, "GameFontNormal")
    itemsHeader:SetText(L["Top catches (all time)"])
    f.itemsHeader = itemsHeader
    f.itemLines = {}
    for i = 1, MAX_TOP_ITEMS do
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
        line:SetScript("OnEnter", function(self)
            if self.itemID then
                ns.ShowItemTooltip(self, self.itemID, true)
            end
        end)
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
    f:SetScript("OnShow", function()
        f:Raise() -- above the addon's other window
        -- The scan button and its row follow Auctionator on every tab: the statistics page's refresh is not the only
        -- way in (spec 031 review).
        ns.UpdateScanButton(f.scan)
        LayoutButtons(f)
        SelectTab(ns.db.statsTab)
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

local function MarkDirty()
    dirty = true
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

    local items = total.items
    local itemIDs = SortedKeys(items, function(a, b) return items[a] > items[b] end)
    for i, line in ipairs(frame.itemLines) do
        local itemID = i <= frame.topCount and itemIDs[i] or nil -- only the lines Layout gave room
        line.itemID = itemID
        if itemID then
            local text, icon = ns.ItemDisplay(itemID)
            line.icon:SetTexture(icon)
            line.name:SetText(text)
            line.count:SetText("x" .. items[itemID])
            -- what the item's pieces were worth when they were caught (spec 035), so the lines add up to Value
            line.value:SetText(ns.FormatMoney(ns.Stats.GetItemValue(total, itemID)))
            line:Show()
        else
            line:Hide()
        end
    end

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
            line.name:SetText(i == 1 and ("|cff888888" .. L["No catches yet."] .. "|r") or "")
            line.detail:SetText("")
        end
    end
end

-- Every second: the open page's tick.
function StatsFrame.Tick()
    if not IsShown() then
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
    if dirty or shownVersion ~= ns.Stats.GetVersion() then
        StatsFrame.Refresh()
    else
        RefreshTime()
    end
end

function StatsFrame.Toggle()
    frame = frame or Create()
    frame:SetShown(not frame:IsShown())
end

-- Shows the window on the tab with this key; a closed window opens on it at once (OnShow selects the saved tab), so
-- the tab used last is never built on the way.
local function Open(key)
    frame = frame or Create()
    ns.db.statsTab = key
    if frame:IsShown() then
        SelectTab(key)
    else
        frame:Show()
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
