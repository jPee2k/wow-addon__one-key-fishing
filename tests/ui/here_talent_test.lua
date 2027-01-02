-- The Luremaster switch in "What can be caught here" (spec 028 FR-016 to FR-018, research P13): a filter button
-- "Luremaster: Off / Rank N" after Source, shown once talent data exists; its menu Off and each
-- rank with data, the own rank marked; a rank requeries with the extras; the talent tag on a row that came as an
-- extra, and its line in the row's tooltip, once. The tests run in order and share one login.

local REDGILL, TROUT = 13758, 8365
local TAG = 14
local NAME_WIDTH = 195
spell_textures[1225455] = 555

player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon(function()
    local cell = catch_cell(100, 0, { [REDGILL] = { 60, 60 }, [TROUT] = { 40, 40 } })
    cell.k = 3
    cell.l = { ["1"] = { c = 80, i = { [TROUT] = { 8, 8 }, [REDGILL] = { 0, 12 } } } }
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = { ["1415:3:47"] = cell } }
end)
advance(10)

local L, Catalog = ns.L, ns.Catalog
ns.StatsFrame.Toggle()
local window = _G.OneKeyFishingStatsFrame
local here = stats_page("herePage")
click(L["What can be caught here"], window)
tick(window)

local function rowOf(itemID)
    for _, row in ipairs(list_rows(here.list)) do
        if row:IsShown() and row.itemID == itemID then
            return row
        end
    end
end

local function menuTexts(button)
    menu_entries = {}
    button.scripts.OnClick(button)
    local texts = {}
    for _, entry in ipairs(menu_entries) do
        table.insert(texts, entry.text)
    end
    return table.concat(texts, ";")
end

local function count(text)
    local n = 0
    for _, line in ipairs(tooltip_lines) do
        if line == text then
            n = n + 1
        end
    end
    return n
end

local line = (L["Without Luremaster: %s, with rank %d: %s"]):format("40%", 1, "50%")

test("the button shows with talent data in row C, its state in its text", function()
    local button = here.talentButton
    assert(button:IsShown(), "shown")
    eq(button:GetText(), L["Luremaster: Off"], "off, worded like the other filters")
    eq(button.points[1][1], "TOPLEFT", "at the start of row C")
    eq(button.points[1][3], here.waterButton.slotY - 26, "row C, below row B (spec 040)")
end)

test("its menu: Off and the rank with data; the player's rank marked", function()
    eq(menuTexts(here.talentButton), table.concat({ L["Off"], (L["Rank %d"]):format(1) }, ";"), "no talent")
    traits = { configs = { [1187] = 4711 }, nodes = { [110293] = { activeRank = 1 } } }
    fire("TRAIT_CONFIG_LIST_UPDATED")
    eq(menuTexts(here.talentButton), table.concat({ L["Off"], (L["Rank %d (yours)"]):format(1) }, ";"), "rank 1")
end)

test("a row that came as an extra carries the talent tag and its line in the tooltip, once", function()
    local trout = assert(rowOf(TROUT), "Trout's row")
    assert(trout.talentTag:IsShown(), "the talent tag")
    eq(trout.talentTag.texture, 555, "its icon")
    eq(trout.name:GetWidth(), NAME_WIDTH - TAG, "the name makes room")
    local redgill = assert(rowOf(REDGILL), "Redgill's row")
    assert(not redgill.talentTag:IsShown(), "a merge only: no tag")
    trout.scripts.OnEnter(trout)
    eq(count(line), 1, "the line once")
end)

test("rank 1 chosen: the extras join the numbers; Off brings the base back", function()
    local before = rowOf(TROUT).chance.text
    menuTexts(here.talentButton)
    menu_entry((L["Rank %d (yours)"]):format(1)).onClick()
    tick(window)
    eq(here.talentButton:GetText(), L["Luremaster: Rank 1"], "rank 1 in its text")
    eq(rowOf(TROUT).chance.text, ns.Catalog.ChanceText(0.5, false), "Trout with the talent")
    menuTexts(here.talentButton)
    menu_entry(L["Off"]).onClick()
    tick(window)
    eq(rowOf(TROUT).chance.text, before, "the base again")
end)

test("the button's tooltip names the state and what it does", function()
    here.talentButton.scripts.OnEnter(here.talentButton)
    eq(count(Catalog.TalentLabel(nil)), 1, "the state")
    eq(count(
        L["Adds the extra fish of the Luremaster talent at the chosen rank to the chances, pieces and gold per hour."]),
        1, "the explanation")
end)

test("an item the client does not know yet keeps its talent line in the row's tooltip", function()
    unknown_items[TROUT] = true
    ns.Fire("SHARED_DATA_CHANGED")
    tick(window)
    local trout
    for _, row in ipairs(list_rows(here.list)) do
        if row:IsShown() and row.unknown and row.unknown.itemID == TROUT then
            trout = row
        end
    end
    assert(trout, "Trout's row, unknown")
    trout.scripts.OnEnter(trout)
    eq(count(line), 1, "the line")
    GameTooltip:Hide()
    unknown_items[TROUT] = nil
end)

test("without talent data the button hides", function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {
        ["1415:3:47"] = catch_cell(100, 0, { [REDGILL] = { 100, 100 } }) } }
    ns.Fire("SHARED_DATA_CHANGED")
    tick(window)
    assert(not here.talentButton:IsShown(), "hidden")
end)
