-- The compact view of the statistics window (specs/036-stats-window User Story 3, FR-013 to FR-017, FR-021, FR-026,
-- SC-003, SC-004): the fold button on every tab folds in place and unfolds to the tab; the compact size; the four
-- numbers follow the session; the icons in the Best catches order with their counts, scrolling by the wheel and the
-- arrows; the icon's tooltip and link; a long label widens the window; all of it in a fight. The tests run in order
-- and share one login.

local FISH, PERCH, JUNK = 6303, 6291, 91301
item_prices[FISH], item_prices[PERCH] = 5, 2
item_qualities[JUNK] = 0

load_addon()
ns.db.settings.compactWithMode = false -- the player's own fold here; fishing mode's: stats_compact_mode_test.lua

local L, BestCatches, StatsCompact = ns.L, ns.BestCatches, ns.StatsCompact
ns.Mode.IsActive = function() return true end
ns.Fire("MODE_CHANGED", true) -- the timer runs: the session's fishing time grows

ns.StatsFrame.Toggle()
local window = _G.OneKeyFishingStatsFrame
local compact = window.compact

local function fold()
    window.fold.scripts.OnClick(window.fold, "LeftButton")
end

local function number(i)
    return compact.numbers[i].text
end

local function shownIcons()
    local shown = {}
    for _, icon in ipairs(compact.icons) do
        if icon:IsShown() then
            table.insert(shown, icon.row.itemID)
        end
    end
    return shown
end

local function hasLine(text)
    for _, tooltipLine in ipairs(tooltip_lines) do
        if tooltipLine == text then
            return true
        end
    end
    return false
end

test("the fold button is on the window on every tab; a fold keeps the top-left corner, an unfold the tab", function()
    eq(window.fold.parent, window, "on the window, not a page")
    for _, tab in ipairs(window.Tabs) do
        tab.scripts.OnClick(tab)
        assert(window.fold:IsShown(), "shown on every tab")
    end
    click(L["Catch catalog"], window)
    local left, top = window:GetLeft(), window:GetTop()
    fold()
    eq(ns.StatsFrame.IsFolded(), true, "folded")
    eq(window.title.text, L["Session"], "the title")
    assert(compact:IsShown(), "the compact content")
    for _, field in ipairs({ "statsPage", "herePage", "catalogPage", "bestPage" }) do
        assert(not window[field]:IsShown(), field .. " hidden") -- every tab was clicked above, so every page is built
    end
    for _, tab in ipairs(window.Tabs) do
        assert(not tab:IsShown(), "no tab")
    end
    eq(window:GetLeft(), left, "the left edge kept")
    eq(window:GetTop(), top, "the top edge kept")
    window.fold.scripts.OnEnter(window.fold)
    eq(tooltip_lines[1], L["Unfold the window"], "the button's tooltip")
    fold()
    eq(ns.StatsFrame.IsFolded(), false, "unfolded")
    assert(window.catalogPage:IsShown(), "on the tab that was open")
    eq(window.title.text, L["OneKeyFishing - Statistics"], "the full title")
    eq(window:GetTop(), top, "the top edge kept")
    window.fold.scripts.OnEnter(window.fold)
    eq(tooltip_lines[1], L["Fold to the session"], "the button's tooltip")
    fold()
    eq(tooltip_lines[1], L["Unfold the window"], "a click under the mouse turns the tooltip too")
    fold()
    eq(tooltip_lines[1], L["Fold to the session"], "and back")
    window.fold.scripts.OnLeave(window.fold)
    click(L["Statistics"], window)
end)

test("the compact size: 420 wide in English, at most 3/4 of the width and 1/4 of the height", function()
    fold()
    eq(window:GetWidth(), 420, "420")
    assert(window:GetWidth() <= 580 * 3 / 4, "three quarters at most")
    assert(window:GetHeight() <= 736 / 4, "a quarter at most")
end)

test("with nothing caught this session one grey line; the numbers are the session's", function()
    assert(compact.empty:IsShown(), "the grey line")
    eq(compact.empty.text, L["Nothing caught this session yet."], "its text")
    eq(#shownIcons(), 0, "no icon")
    eq(number(2), "0", "no catch")
    eq(number(4), "-", "no rate under a minute")
end)

test("a catch is on the compact view at the next tick; a miss and the time follow too", function()
    fish_cast({ { FISH, 2 } })
    tick(window)
    eq(number(2), "1", "one catch")
    eq(number(3), ns.FormatMoney(ns.Stats.GetValue(ns.Stats.GetSession())), "the value")
    eq(table.concat(shownIcons(), " "), tostring(FISH), "its icon")
    eq(compact.icons[1].count.text, "2", "its count")
    assert(not compact.empty:IsShown(), "no grey line")
    local time = number(1)
    fish_cast(nil) -- a miss: the time moves, the catches stay
    tick(window)
    eq(number(2), "1", "still one catch")
    assert(number(1) ~= time, "the time moved")
    time = number(1)
    advance(1)
    tick(window)
    assert(number(1) ~= time, "the time ticks every second")
    advance(60)
    tick(window)
    eq(number(4), "-", "the rate moves only with the next full redraw, as the table's Gold per hour row")
    fish_cast({ { FISH, 1 } })
    tick(window)
    assert(number(4) ~= "-", "a rate after a minute")
    local rate = number(4)
    advance(30)
    tick(window)
    eq(number(4), rate, "a plain tick moves the time only")
end)

test("a price change redraws the compact view; a catch's recorded value stays", function()
    local value = number(3)
    item_prices[FISH] = 500
    local refreshes, original = 0, StatsCompact.Refresh
    StatsCompact.Refresh = function(...)
        refreshes = refreshes + 1
        return original(...)
    end
    tick(window)
    eq(refreshes, 0, "nothing changed: no full redraw")
    ns.Fire("PRICES_CHANGED")
    tick(window)
    StatsCompact.Refresh = original
    eq(refreshes, 1, "redrawn at the next tick")
    eq(number(3), value, "the value recorded at the catch")
    item_prices[FISH] = 5
end)

test("the icons in the Best catches order, a change of the order, the counts, no junk", function()
    fish_cast({ { PERCH, 1 }, { JUNK, 1 } })
    tick(window)
    eq(table.concat(shownIcons(), " "), FISH .. " " .. PERCH, "Fish (5c) before Perch (2c); no junk")
    local session = ns.Stats.GetSession()
    session.items[PERCH] = 12345
    ns.Fire("PRICES_CHANGED") -- a change the Stats version does not cover: redrawn at the next tick
    tick(window)
    eq(compact.icons[2].count.text, "12k", "thousands above 9999")
    BestCatches.SetOrder("price")
    session.worthItems[PERCH] = 12345 * 10
    tick(window)
    eq(table.concat(shownIcons(), " "), PERCH .. " " .. FISH, "the price order: Perch's 10c a piece first")
    BestCatches.SetOrder("quality")
    tick(window)
end)

test("an icon's tooltip: the item's, the session's pieces and their value; Shift-click gives the link", function()
    local icon
    for _, each in ipairs(compact.icons) do
        icon = icon or (each:IsShown() and each.row.itemID == FISH and each)
    end
    icon.scripts.OnEnter(icon)
    eq(tooltip_item, FISH, "the item's tooltip")
    assert(hasLine((L["Pieces caught: %d"]):format(ns.Stats.GetSession().items[FISH])), "the pieces")
    assert(hasLine((L["Value when caught: %s"]):format(ns.FormatMoney(ns.Stats.GetItemValue(ns.Stats.GetSession(),
        FISH)))), "the value when caught")
    modified_clicks.CHATLINK = true
    inserted_links, insert_link_result = {}, true
    icon.scripts.OnMouseUp(icon, "LeftButton")
    modified_clicks.CHATLINK = nil
    eq(inserted_links[1], "[Item " .. FISH .. "]", "the link")
end)

test("14 items: the wheel and the arrows move the row by one icon; an arrow only while there is more", function()
    local session = ns.Stats.GetSession()
    for i = 1, 12 do
        local itemID = 93000 + i
        session.items[itemID] = 1
        session.worthItems[itemID] = 1000 - i -- an order by price per piece: 93001 first
    end
    ns.Fire("PRICES_CHANGED")
    tick(window)
    local shown = #shownIcons()
    assert(shown == 10 or shown == 11, "10 or 11 icons, got " .. shown)
    assert(not compact.left:IsShown(), "no left arrow at the start")
    assert(compact.right:IsShown(), "the right arrow")
    eq(compact.row.mouseWheel, true, "the row takes the wheel")
    compact.row.scripts.OnMouseWheel(compact.row, -1)
    eq(StatsCompact.Offset(), 1, "a wheel step: one icon")
    assert(compact.left:IsShown(), "the left arrow now")
    compact.right.scripts.OnClick(compact.right)
    eq(StatsCompact.Offset(), 2, "the right arrow: one more")
    compact.icons[1].scripts.OnMouseWheel(compact.icons[1], -1)
    eq(StatsCompact.Offset(), 3, "the wheel over an icon too")
    for _ = 1, 20 do
        compact.right.scripts.OnClick(compact.right)
    end
    eq(StatsCompact.Offset(), 14 - shown, "at the end")
    assert(not compact.right:IsShown(), "no right arrow at the end")
    compact.left.scripts.OnClick(compact.left)
    eq(StatsCompact.Offset(), 14 - shown - 1, "the left arrow: one back")
    fish_cast({ { FISH, 1 } })
    tick(window)
    eq(StatsCompact.Offset(), 14 - shown - 1, "a new catch keeps the offset")
    fold()
    fold()
    eq(StatsCompact.Offset(), 0, "the row starts at its first icon when the view shows again")
end)

test("in a fight: fold, unfold, the wheel, the arrows and close work, with no error", function()
    in_combat = true
    fold()
    eq(ns.StatsFrame.IsFolded(), false, "unfolded")
    fold()
    eq(ns.StatsFrame.IsFolded(), true, "folded")
    compact.row.scripts.OnMouseWheel(compact.row, -1)
    compact.right.scripts.OnClick(compact.right)
    compact.left.scripts.OnClick(compact.left)
    eq(StatsCompact.Offset(), 1, "scrolled")
    window.CloseButton.scripts.OnClick(window.CloseButton)
    assert(not window:IsShown(), "closed")
    in_combat = false
    eq(#take_errors(), 0, "no error")
    ns.StatsFrame.Toggle()
    eq(ns.StatsFrame.IsFolded(), true, "opens folded again")
end)

test("a long label widens the compact window so that none is cut", function()
    string_widths[L["Gold per hour"]] = 200
    fold()
    fold()
    assert(window:GetWidth() > 420, "wider")
    for _, label in ipairs(compact.labels) do
        assert(label:GetWidth() >= 200, "each column holds the widest label")
    end
    string_widths[L["Gold per hour"]] = nil
end)

test("a number wider than its column widens the compact window at its redraw", function()
    fold()
    fold()
    eq(window:GetWidth(), 420, "420 first")
    local value = ns.FormatMoney(ns.Stats.GetValue(ns.Stats.GetSession()))
    string_widths[value] = 150
    ns.Fire("PRICES_CHANGED")
    tick(window)
    assert(window:GetWidth() >= 4 * 150, "wide enough for the value in each column")
    string_widths[value] = nil
    ns.Fire("PRICES_CHANGED")
    tick(window)
    eq(window:GetWidth(), 420, "narrow again once the numbers are")
end)

test("Reset session: the numbers and the row follow", function()
    ns.Stats.ResetSession()
    tick(window)
    eq(number(2), "0", "no catch")
    assert(compact.empty:IsShown(), "the grey line")
    eq(#shownIcons(), 0, "no icon")
end)

test("a session of one junk item only: the grey line, no icon", function()
    fish_cast({ { JUNK, 1 } })
    tick(window)
    eq(number(2), "1", "the catch counts")
    assert(compact.empty:IsShown(), "the grey line")
    eq(#shownIcons(), 0, "no icon for junk")
end)
