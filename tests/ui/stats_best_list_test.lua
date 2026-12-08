-- The statistics tab's Best catches list (specs/036-stats-window User Story 1, FR-001, FR-002, FR-006, FR-009,
-- FR-012, FR-026): the title names the bucket, the two buttons open the addon's radio menus, the right column follows
-- the order, the line's tooltip and link, the grey lines, and the menus in a fight. The tests run in order and share
-- one login.

local FISH, PERCH, FREE, JUNK = 6303, 6291, 91201, 91202
item_names[FISH], item_names[PERCH], item_names[FREE] = "Fish", "Perch", "Free"
item_qualities[JUNK] = 0

player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon(function()
    -- the catalog: Fish 20 %, Perch 60 % (reliable), Free nowhere
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {
        ["1415:3:47"] = catch_cell(100, 0, { [FISH] = { 20, 20 }, [PERCH] = { 60, 60 } }),
    } }
end)

local L, BestCatches = ns.L, ns.BestCatches

-- The player's all-time catches with their recorded values, set directly: no time passes, so the catalog's index is
-- not built yet when the window first opens.
local total = ns.Stats.GetTotal()
total.worthItems = total.worthItems or {}
for itemID, entry in pairs({ [FISH] = { 4, 20 }, [PERCH] = { 10, 20 }, [FREE] = { 1, 0 } }) do
    total.items[itemID], total.worthItems[itemID] = entry[1], entry[2]
end

BestCatches.SetOrder("rarity")
ns.StatsFrame.Toggle()
local window = _G.OneKeyFishingStatsFrame

local function line(i)
    return window.itemLines[i]
end

local function grey(i)
    local text = line(i):IsShown() and line(i).name.text or ""
    return text
end

local function shownLines()
    local shown = 0
    for _, itemLine in ipairs(window.itemLines) do
        shown = shown + (itemLine:IsShown() and 1 or 0)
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

test("Rarity before the catalog's index is ready: one grey line, then the list by itself", function()
    assert(grey(1):find(L["Counting the catch..."], 1, true), "the catalog's grey line")
    eq(shownLines(), 1, "nothing else")
    eq(line(1).itemID, nil, "no item on it")
    flush_timers()
    tick(window)
    eq(line(1).itemID, FISH, "20 % first")
    eq(line(2).itemID, PERCH, "60 % next")
    eq(line(3).itemID, FREE, "no place last")
    eq(line(1).value.text, ns.Catalog.ChanceText(ns.Catalog.BestChance(FISH)), "the catalog's chance text")
    eq(line(3).value.text, L["Little data"], "no place: Little data")
end)

test("the title names the bucket; the order's button opens the addon's radio menu with the order marked", function()
    eq(window.itemsHeader.text, L["Best catches (all time)"], "All time")
    eq(window.orderButton.text, (L["Sort: %s"]):format(L["Rarity"]), "the order's button")
    eq(window.bucketButton.text, L["All time"], "the bucket's button")
    window.orderButton.scripts.OnClick(window.orderButton)
    local texts = {}
    for _, entry in ipairs(ns.MenuEntries()) do
        table.insert(texts, entry.text)
    end
    eq(table.concat(texts, ","), table.concat({ L["Quality"], L["Price"], L["Rarity"] }, ","), "the three orders")
    eq(menu_entry(L["Rarity"]).isSelected(), true, "Rarity marked")
    eq(menu_entry(L["Quality"]).isSelected(), false, "Quality not")
    menu_entry(L["Quality"]).onClick()
    eq(BestCatches.GetOrder(), "quality", "saved through the setter")
    tick(window)
    eq(window.orderButton.text, (L["Sort: %s"]):format(L["Quality"]), "the button follows")
    eq(line(1).itemID, FISH, "5c a piece first")
    eq(line(2).itemID, PERCH, "2c a piece")
end)

test("the right column: the price per piece when caught, \"-\" for a catch that had no price", function()
    eq(line(1).value.text, "5c", "20c over 4 pieces")
    eq(line(2).value.text, "2c", "20c over 10 pieces")
    eq(line(3).itemID, FREE, "the free item")
    eq(line(3).value.text, "-", "no price at its catch")
    eq(line(1).count.text, "x4", "the count")
end)

test("a line's tooltip: the item's, then the pieces, the value when caught and the price per piece", function()
    line(1).scripts.OnEnter(line(1))
    eq(tooltip_item, FISH, "the item's tooltip")
    assert(hasLine((L["Pieces caught: %d"]):format(4)), "the pieces")
    assert(hasLine((L["Value when caught: %s"]):format("20c")), "the value when caught")
    assert(hasLine((L["Per piece: %s"]):format("5c")), "the price per piece")
end)

test("Shift-click on a line gives the item's link", function()
    modified_clicks.CHATLINK = true
    inserted_links, insert_link_result = {}, true
    line(1).scripts.OnMouseUp(line(1), "LeftButton")
    modified_clicks.CHATLINK = nil
    eq(inserted_links[1], "[Item " .. FISH .. "]", "the link")
end)

test("the bucket's menu: Session, an empty session's grey line, also with junk only", function()
    window.bucketButton.scripts.OnClick(window.bucketButton)
    eq(menu_entry(L["All time"]).isSelected(), true, "All time marked")
    menu_entry(L["Session"]).onClick()
    tick(window)
    eq(window.itemsHeader.text, L["Best catches (this session)"], "the title follows")
    eq(window.bucketButton.text, L["Session"], "the button follows")
    assert(grey(1):find(L["Nothing caught this session yet."], 1, true), "the grey line")
    eq(shownLines(), 1, "one line")
    local session = ns.Stats.GetSession()
    session.items[JUNK] = 3
    ns.StatsFrame.Refresh()
    assert(grey(1):find(L["Nothing caught this session yet."], 1, true), "junk only: the grey line")
    session.items[JUNK] = nil
end)

test("a choice made elsewhere redraws the open list at the next tick", function()
    BestCatches.SetBucket("total")
    BestCatches.SetOrder("price")
    tick(window)
    eq(window.itemsHeader.text, L["Best catches (all time)"], "the title")
    eq(window.orderButton.text, (L["Sort: %s"]):format(L["Price"]), "the order's button")
    eq(line(1).itemID, FISH, "the price order")
end)

test("in a fight the menus open, a choice is saved and the list follows, with no error", function()
    in_combat = true
    window.orderButton.scripts.OnClick(window.orderButton)
    menu_entry(L["Rarity"]).onClick()
    window.bucketButton.scripts.OnClick(window.bucketButton)
    menu_entry(L["Session"]).onClick()
    tick(window)
    in_combat = false
    eq(BestCatches.GetOrder(), "rarity", "the order")
    eq(BestCatches.GetBucket(), "session", "the bucket")
    eq(window.itemsHeader.text, L["Best catches (this session)"], "redrawn")
    eq(#take_errors(), 0, "no error")
end)

test("All time with nothing ever caught: its grey line", function()
    BestCatches.SetBucket("total")
    ns.Stats.ResetAll()
    ns.StatsFrame.Refresh()
    assert(grey(1):find(L["You have not caught anything yet."], 1, true), "the grey line")
    eq(shownLines(), 1, "one line")
end)
