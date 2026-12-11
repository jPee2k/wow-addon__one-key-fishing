-- StatsCompact: the compact view of the statistics window (spec 036, research R9 to R11): the session's four numbers
-- and its items as icons in the Best catches order, scrolling sideways. UI/StatsFrame.lua keeps the window, the fold
-- state, the place, Escape and fishing mode; this file draws the content inside it.
local _, ns = ...
local L = ns.L

local StatsCompact = {}
ns.StatsCompact = StatsCompact

local WIDTH = 420 -- the compact width in English (FR-015), at most three quarters of the full window's 580
StatsCompact.HEIGHT = 110 -- the title bar, the numbers and the icon row: under a quarter of the full 736 (SC-003)
local MARGIN = 12 -- left and right of the content
local LABEL_PADDING = 8 -- around a label inside its column
local NUMBERS_Y = -30 -- the labels' top, under the title bar; the numbers under them
local ROW_Y = -68 -- the icon row's top
local ICON, GAP, ARROW = 30, 4, 14 -- an icon, the gap between two, an arrow at each end of the row
local MAX_COUNT = 9999 -- a count above it is written in thousands ("12k"); the tooltip has the exact one
local CONTEST_Y = -62 -- the Extravaganza's lines (spec 025), under the numbers; the row moves down by theirs
local CONTEST_LINE = 14

local content -- the frame built by Create
local rows = {} -- List's rows of the session, as Refresh got them
local offset = 0 -- the first row shown (0-based)

-- The labels of the four columns, as the statistics table names them.
local function Labels()
    return { L["Time fishing"], L["Catches"], L["Value"], L["Gold per hour"] }
end

-- The icons the row has room for at this window width.
local function IconsShown(width)
    return math.max(1, math.floor((width - 2 * MARGIN - 2 * (ARROW + GAP) + GAP) / (ICON + GAP)))
end

local function CountText(count)
    if count > MAX_COUNT then
        return (L["%dk"]):format(math.floor(count / 1000))
    end
    return tostring(count)
end

-- A Best catches row's tooltip, for an icon here and a line of the statistics tab (UI/StatsFrame.lua): the item's,
-- then its pieces and their value when caught, and with withPerPiece the price of one piece (FR-009, FR-017).
function StatsCompact.ShowRowTooltip(owner, withPerPiece)
    local row = owner.row
    if not row then
        return
    end
    ns.ShowItemTooltip(owner, row.itemID, true)
    GameTooltip:AddLine((L["Pieces caught: %d"]):format(row.count), 1, 1, 1)
    GameTooltip:AddLine((L["Value when caught: %s"]):format(ns.FormatMoney(row.value)), 1, 1, 1)
    if withPerPiece then
        GameTooltip:AddLine((L["Per piece: %s"]):format(ns.FormatMoney(row.perPiece)), 1, 1, 1)
    end
    GameTooltip:Show()
end

local function ShowIconTooltip(icon)
    StatsCompact.ShowRowTooltip(icon, false)
end

-- A part of the row that takes the mouse passes a drag on to the window, as the table's labels do, and the wheel on
-- to the row.
local function PassMouse(part, window)
    part:RegisterForDrag("LeftButton")
    part:SetScript("OnDragStart", function() window:StartMoving() end)
    part:SetScript("OnDragStop", function() window:GetScript("OnDragStop")(window) end)
    part:EnableMouseWheel(true)
    part:SetScript("OnMouseWheel", function(_, delta) StatsCompact.Scroll(-delta) end)
end

local function CreateIcon(index)
    local icon = CreateFrame("Button", nil, content.row)
    icon:SetSize(ICON, ICON)
    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints()
    icon.count = ns.CreateText(icon, "NumberFontNormal", "RIGHT")
    icon.count:SetPoint("BOTTOMRIGHT", -2, 2)
    icon:SetScript("OnEnter", ShowIconTooltip)
    icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- A chat link click gives the item's link (spec 037); the icon has no other click.
    icon:SetScript("OnMouseUp", function(self, button) ns.LinkItemClick(self.row and self.row.itemID, button) end)
    PassMouse(icon, content.window)
    content.icons[index] = icon
    return icon
end

-- An arrow at one end of the row: the scroll bar's up arrow turned to the left or to the right.
local function CreateArrow(rotation, steps)
    local arrow = CreateFrame("Button", nil, content.row)
    arrow:SetSize(ARROW, ARROW)
    arrow.texture = arrow:CreateTexture(nil, "ARTWORK")
    arrow.texture:SetAllPoints()
    -- The scroll bar's arrow texture shows on a plain button (V106, seen 2026-12-08); its turn by SetRotation is
    -- accepted without a check (V106: unturned, the arrows point up and still scroll the row)
    arrow.texture:SetTexture("Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up")
    arrow.texture:SetRotation(rotation)
    arrow:SetScript("OnClick", function() StatsCompact.Scroll(steps) end)
    PassMouse(arrow, content.window)
    return arrow
end

-- Builds the compact content into the window, hidden; returns it.
function StatsCompact.Create(window)
    content = CreateFrame("Frame", nil, window)
    content:SetAllPoints()
    content.window = window
    content.labels, content.numbers, content.icons = {}, {}, {}
    for index, text in ipairs(Labels()) do
        local label = ns.CreateText(content, "GameFontNormalSmall", "CENTER")
        label:SetText(text)
        local number = ns.CreateText(content, "GameFontHighlight", "CENTER")
        content.labels[index], content.numbers[index] = label, number
    end
    content.row = CreateFrame("Frame", nil, content)
    content.row:SetHeight(ICON)
    content.row:EnableMouseWheel(true)
    content.row:SetScript("OnMouseWheel", function(_, delta) StatsCompact.Scroll(-delta) end)
    content.left = CreateArrow(math.pi / 2, -1)
    content.right = CreateArrow(-math.pi / 2, 1)
    content.empty = ns.CreateText(content, "GameFontDisable")
    content.empty:SetText(L["Nothing caught this session yet."])
    content.contest = {}
    for index = 1, 2 do
        content.contest[index] = ns.CreateText(content, "GameFontHighlightSmall", "CENTER")
    end
    content:Hide()
    return content
end

-- The compact width in the current language: 420, or wider so that no label and no number shown is cut (FR-015; a
-- large Value in gold, silver and copper is as wide as a long label).
function StatsCompact.Width()
    local widest = 0
    for index, label in ipairs(content.labels) do
        widest = math.max(widest, label:GetUnboundedStringWidth() or 0,
            content.numbers[index]:GetUnboundedStringWidth() or 0)
    end
    return math.max(WIDTH, 4 * (widest + 2 * LABEL_PADDING) + 2 * MARGIN)
end

-- The Extravaganza's lines (spec 025, research R15): the counter while ShowsCounter("compact"), and "Master Angler
-- until <day, time>" while the title lasts (the main switch and contestCompact only, any day and anywhere); the
-- counter's "Master Angler" gives way to it. Contest/ is missing until a game restart after an update.
local function ContestLines()
    local Contest, lines = ns.Contest, {}
    if not (Contest and Contest.IsOn() and ns.db.settings.contestCompact) then
        return lines
    end
    local titleUntil = Contest.TitleUntil()
    if Contest.ShowsCounter("compact") then
        local counter = Contest.Counter()
        if counter and not (counter.won and titleUntil) then
            lines[#lines + 1] = Contest.CounterText(counter)
        end
    end
    if titleUntil then
        lines[#lines + 1] = L["Master Angler until %s"]:format(Contest.DayText(titleUntil))
    end
    return lines
end

-- The compact height: the base, and a line more for each of the Extravaganza's lines shown.
function StatsCompact.Height()
    local shown = 0
    for _, text in ipairs(content and content.contest or {}) do
        if text:GetText() and text:GetText() ~= "" then
            shown = shown + 1
        end
    end
    return StatsCompact.HEIGHT + shown * CONTEST_LINE
end

local function FillContest()
    local lines = ContestLines()
    for index, text in ipairs(content.contest) do
        text:SetText(lines[index] or "")
    end
end

-- The four columns over the window's width, and the row between its arrows.
local function Layout(width)
    local column = (width - 2 * MARGIN) / 4
    for index, label in ipairs(content.labels) do
        local x = MARGIN + (index - 1) * column
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", x, NUMBERS_Y)
        label:SetWidth(column)
        local number = content.numbers[index]
        number:ClearAllPoints()
        number:SetPoint("TOPLEFT", x, NUMBERS_Y - 16)
        number:SetWidth(column)
    end
    for index, text in ipairs(content.contest) do
        text:ClearAllPoints()
        text:SetPoint("TOPLEFT", MARGIN, CONTEST_Y - (index - 1) * CONTEST_LINE)
        text:SetWidth(width - 2 * MARGIN)
    end
    content.row:ClearAllPoints()
    content.row:SetPoint("TOPLEFT", MARGIN, ROW_Y - (StatsCompact.Height() - StatsCompact.HEIGHT))
    content.row:SetWidth(width - 2 * MARGIN)
    content.left:ClearAllPoints()
    content.left:SetPoint("LEFT", content.row, "LEFT", 0, 0)
    content.right:ClearAllPoints()
    content.right:SetPoint("RIGHT", content.row, "RIGHT", 0, 0)
    content.empty:ClearAllPoints()
    content.empty:SetPoint("LEFT", content.row, "LEFT", 0, 0)
end

-- The session's fishing time, the number that moves every second while the timer runs (as the table's live row).
local function SessionSeconds()
    return ns.Stats.GetSession().modeTime + ns.Stats.GetLiveTime()
end

local function FillTime()
    content.numbers[1]:SetText(ns.Stats.FormatTime(SessionSeconds()))
end

-- The icons from the offset, and an arrow only while there is more on its side (FR-016).
local function DrawRow()
    local shown = IconsShown(content.window:GetWidth())
    offset = math.max(0, math.min(offset, #rows - shown))
    for index = 1, math.max(shown, #content.icons) do
        local icon = content.icons[index] or (index <= shown and CreateIcon(index))
        local row = index <= shown and rows[offset + index] or nil
        if icon then
            icon.row = row
            if row then
                local _, texture = ns.ItemDisplay(row.itemID)
                icon.texture:SetTexture(texture)
                icon.count:SetText(CountText(row.count))
                icon:ClearAllPoints()
                icon:SetPoint("LEFT", content.row, "LEFT", ARROW + GAP + (index - 1) * (ICON + GAP), 0)
                icon:Show()
            else
                icon:Hide()
            end
        end
    end
    content.left:SetShown(offset > 0)
    content.right:SetShown(offset + shown < #rows)
    content.empty:SetShown(#rows == 0)
end

-- Draws the session's numbers and its rows (BestCatches.List of the session) as icons; with no row the grey line. The
-- per-hour value is computed here only, as the table's Gold per hour row is (FR-014, FR-021: the same numbers). A
-- number grown wider than its column widens the window; once the numbers are narrow again (a reset) it narrows back.
function StatsCompact.Refresh(newRows)
    rows = newRows or {}
    local session = ns.Stats.GetSession()
    local value = ns.Stats.GetValue(session)
    content.numbers[2]:SetText(tostring(session.catches))
    content.numbers[3]:SetText(ns.FormatMoney(value))
    local perHour = ns.Stats.PerHour(value, SessionSeconds())
    content.numbers[4]:SetText(perHour and ns.FormatMoney(perHour) or "-")
    FillTime()
    FillContest()
    local width = StatsCompact.Width()
    if width ~= content.window:GetWidth() then
        content.window:SetWidth(width)
    end
    if StatsCompact.Height() ~= content.window:GetHeight() then
        content.window:SetHeight(StatsCompact.Height())
    end
    Layout(content.window:GetWidth())
    DrawRow()
end

-- Every second while nothing else changed: the fishing time and the Extravaganza's lines (a line that comes or goes
-- changes the height and the row's place). True when the height changed: the window is kept on the screen.
function StatsCompact.Tick()
    FillTime()
    local height = StatsCompact.Height()
    FillContest()
    if StatsCompact.Height() ~= height then
        content.window:SetHeight(StatsCompact.Height())
        Layout(content.window:GetWidth())
        return true
    end
    return false
end

-- Moves the row by `steps` icons within its range.
function StatsCompact.Scroll(steps)
    offset = offset + steps
    DrawRow()
end

-- The row starts at its first icon whenever the compact view shows.
function StatsCompact.ResetScroll()
    offset = 0
end

-- The first row shown (0-based), for the tests.
function StatsCompact.Offset()
    return offset
end
