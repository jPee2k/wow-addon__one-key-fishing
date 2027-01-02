-- The Luremaster switch and tag in the catch catalog (spec 028 FR-016, FR-018): the button after Source, a row of an
-- item that came as an extra with the talent tag, and its line in the row's tooltip.

local REDGILL, TROUT = 13758, 8365
local TAG = 14
item_names[REDGILL] = "Raw Redgill"
item_names[TROUT] = "Raw Mithril Head Trout"
spell_textures[1225455] = 555

player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon(function()
    local cell = catch_cell(100, 0, { [REDGILL] = { 60, 60 }, [TROUT] = { 40, 40 } })
    cell.k = 3
    cell.l = { ["1"] = { c = 80, i = { [TROUT] = { 8, 8 } } } }
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = { ["1415:3:47"] = cell } }
end)

local L = ns.L
ns.StatsFrame.Toggle()
local window = _G.OneKeyFishingStatsFrame
local tab = stats_page("catalogPage")
click(L["Catch catalog"], window)
advance(0)
tick(window)

local function listRow(itemID)
    local all = tab.list.box and scroll_rows(tab.list.box) or tab.list.rows
    for _, row in ipairs(all) do
        if row:IsShown() and not row.kindHeader and row.itemID == itemID then
            return row
        end
    end
end

test("the button shows with talent data at the start of row C, below Water and Kinds", function()
    assert(tab.talentButton:IsShown(), "shown")
    eq(tab.talentButton:GetText(), L["Luremaster: Off"], "off")
    eq(tab.talentButton.points[1][1], "TOPLEFT", "at the row's start")
    eq(tab.talentButton.points[1][3], -140, "row C (spec 040: four buttons did not fit in row B)")
end)

test("a row that came as an extra carries the talent tag and its tooltip line", function()
    local trout = assert(listRow(TROUT), "Trout's row")
    assert(trout.talentTag:IsShown(), "the tag")
    eq(trout.talentTag.texture, 555, "its icon")
    local redgill = assert(listRow(REDGILL), "Redgill's row")
    assert(not redgill.talentTag:IsShown(), "no extra: no tag")
    eq(trout.name:GetWidth(), redgill.name:GetWidth() - TAG, "the name makes room")
    trout.scripts.OnEnter(trout)
    local line = (L["Without Luremaster: %s, with rank %d: %s"]):format("40%", 1, "50%")
    local n = 0
    for _, text in ipairs(tooltip_lines) do
        if text == line then
            n = n + 1
        end
    end
    eq(n, 1, "the line once")
end)

test("without a camp tag the talent tag takes the camp tag's place at the column's end", function()
    local trout = assert(listRow(TROUT), "Trout's row")
    assert(not trout.tag:IsShown(), "no camp tag")
    local point = trout.talentTag.points[1]
    eq(point[1], "CENTER", "centred")
    eq(point[2], trout.tag, "on the camp tag's place")
end)

test("with the switch on, the line still reads the chance without the talent", function()
    ns.CatalogTab.SetTalent(1)
    advance(0)
    tick(window)
    local trout = assert(listRow(TROUT), "Trout's row")
    eq(trout.talentLine, (L["Without Luremaster: %s, with rank %d: %s"]):format("40%", 1, "50%"),
        "40% without, 50% with")
    ns.CatalogTab.SetTalent(nil)
    advance(0)
    tick(window)
end)

test("a row drawn with the switch on and no line of its own keeps the item hook's line out", function()
    local row = assert(listRow(REDGILL), "Redgill's row")
    eq(ns.ShowTalentTag(row.talentTag, row.tag, row.name, { chance = 0.6 }, 2), false, "false with the switch on")
    eq(ns.ShowTalentTag(row.talentTag, row.tag, row.name, { chance = 0.6 }, nil), nil, "nil with it off")
    ns.ShowItemTooltip(row, REDGILL, false, nil, false)
    eq(ns.TooltipHasTalent(GameTooltip, REDGILL), true, "the hook adds no line")
    GameTooltip:Hide()
end)
