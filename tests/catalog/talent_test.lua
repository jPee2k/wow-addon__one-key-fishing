-- The Luremaster switch in the catalog and the best places (spec 028 FR-016 to FR-018, research P13): the labels, the
-- tooltip line for the player's rank (rank 1 without the talent), the filter copies keeping the switch, and gold
-- per hour with it. The tests run in order and share one login.

local REDGILL, TROUT = 13758, 8365
item_names[REDGILL] = "Raw Redgill"
item_names[TROUT] = "Raw Mithril Head Trout"

local function cell(c, items, l)
    local out = catch_cell(c, 0, items)
    out.k, out.l = 3, l
    out.px, out.py = 450 * c, 720 * c
    return out
end

player_map_id = 3101
player_map_position = { 0.45, 0.72 }
fishing_rank = 230
load_addon(function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {
        -- Trout 40 %, rank 1 adds 10 % more catches of it; rank 2 adds 20 %.
        ["3101:3:47"] = cell(100, { [REDGILL] = { 60, 60 }, [TROUT] = { 40, 40 } }, {
            ["1"] = { c = 80, i = { [TROUT] = { 8, 8 } } },
            ["2"] = { c = 50, i = { [TROUT] = { 10, 10 } } },
        }),
        -- Trout only under the Hut (half the catches): 20 % of all, 40 % under the Hut; rank 1 adds 10 % more
        -- catches of it and 20 % more pieces (merges too).
        ["3102:3:47"] = (function()
            local out = cell(100, { [REDGILL] = { 80, 80 }, [TROUT] = { 20, 20 } },
                { ["1"] = { c = 40, i = { [TROUT] = { 4, 8 } } } })
            out.q = { ["2"] = { c = 50, m = 0, i = { [REDGILL] = { 30, 30 }, [TROUT] = { 20, 20 } } } }
            return out
        end)(),
    } }
end)

local Catalog, L = ns.Catalog, ns.L
local ALL = Catalog.DefaultFilter()

local function settle(filter)
    Catalog.Items(filter or ALL)
    advance(0)
end

local function near(actual, expected, label)
    assert(actual and math.abs(actual - expected) < 1e-6, label .. ": expected " .. expected .. ", got "
        .. tostring(actual))
end

test("the switch's labels", function()
    eq(Catalog.TalentLabel(nil), L["Luremaster: Off"], "off")
    eq(Catalog.TalentLabel(1), L["Luremaster: Rank 1"], "rank 1")
    eq(Catalog.TalentLabel(2), L["Luremaster: Rank 2"], "rank 2")
end)

test("the tooltip line takes the player's rank, rank 1 without the talent", function()
    local trout = { chance = 0.40, talent = { [1] = { chance = 0.10, perCatch = 0.10 }, [2] = { chance = 0.2,
        perCatch = 0.2 } } }
    eq(Catalog.TalentLine(trout), (L["Without Luremaster: %s, with rank %d: %s"]):format("40%", 1, "50%"),
        "no talent: rank 1")
    traits = { configs = { [1187] = 4711 }, nodes = { [110293] = { activeRank = 2 } } }
    fire("TRAIT_CONFIG_LIST_UPDATED")
    eq(Catalog.TalentLine(trout), (L["Without Luremaster: %s, with rank %d: %s"]):format("40%", 2, "60%"),
        "the player's rank 2")
    traits = { configs = { [1187] = 4711 }, nodes = { [110293] = { activeRank = 1 } } }
    fire("TRAIT_CONFIG_LIST_UPDATED")
    eq(Catalog.TalentLine({ chance = 0.6, talent = { [1] = { chance = 0, perCatch = 0.15 } } }), nil,
        "a merge only: no line")
    eq(Catalog.TalentLine({ chance = 0.6 }), nil, "no talent data")
    local on = { chance = 0.5, baseChance = 0.4, talent = trout.talent }
    eq(Catalog.TalentLine(on), (L["Without Luremaster: %s, with rank %d: %s"]):format("40%", 1, "50%"),
        "the base while the switch is on")
    local tagged = { chance = 0.2, talent = trout.talent, bonus = { key = 2, chance = 0.6 } }
    eq(Catalog.TalentLine(tagged), (L["Without Luremaster: %s, with rank %d: %s"]):format("60%", 1, "70%"),
        "a camp bonus tag: the chance the row shows")
    tagged.bonus = { key = 2, chance = 0.7, baseChance = 0.6 }
    eq(Catalog.TalentLine(tagged), (L["Without Luremaster: %s, with rank %d: %s"]):format("60%", 1, "70%"),
        "the tag's base while the switch is on")
    tagged.bonus.talent = { [1] = { chance = 0.25, perCatch = 0.25 } }
    eq(Catalog.TalentLine(tagged), (L["Without Luremaster: %s, with rank %d: %s"]):format("60%", 1, "85%"),
        "the tag view's extras with the tag's base")
    eq(Catalog.TalentLine({ chance = 0.2, talent = trout.talent, bonus = { key = 2, plain = true } }),
        (L["Without Luremaster: %s, with rank %d: %s"]):format("20%", 1, "30%"), "a plain tag: the item's")
    eq(Catalog.TalentLine({ chance = 0.95, talent = trout.talent }),
        (L["Without Luremaster: %s, with rank %d: %s"]):format("95%", 1, "100%"), "never above 100%")
end)

test("TooltipLines gives the best place's Luremaster line third", function()
    settle()
    local _, _, line = Catalog.TooltipLines(TROUT)
    eq(line, (L["Without Luremaster: %s, with rank %d: %s"]):format("40%", 1, "50%"), "Trout")
    local _, _, none = Catalog.TooltipLines(REDGILL)
    eq(none, nil, "Redgill came as no extra")
end)

test("the filter copies keep the switch", function()
    local bonusOnly = { range = "all", source = "all", water = "all", bonus = "bonusOnly", talent = 1 }
    eq(Catalog.ViewFilter(bonusOnly).talent, 1, "the view filter of Bonus catches only")
    local rows = Catalog.Items({ range = "all", source = "all", water = "all", bonus = "all", talent = 1 })
    advance(0)
    rows = Catalog.Items({ range = "all", source = "all", water = "all", bonus = "all", talent = 1 })
    local trout
    for _, row in ipairs(rows or {}) do
        if row.itemID == TROUT then
            trout = row
        end
    end
    assert(trout, "Trout listed with the switch")
end)

test("Bonus catches only: a tagged item's chance and pieces come from the same view", function()
    item_prices[TROUT], item_prices[REDGILL] = 100, 0
    ns.BestPlaces.SetSafe(false)
    local off = { range = "all", source = "all", water = "all", bonus = "bonusOnly" }
    local on = { range = "all", source = "all", water = "all", bonus = "bonusOnly", talent = 1 }
    ns.BestPlaces.Zones(off)
    ns.BestPlaces.Zones(on)
    flush_timers()
    local spotOff = assert(ns.BestPlaces.Spots(3102, off)[1], "the spot")
    local spotOn = assert(ns.BestPlaces.Spots(3102, on)[1], "the spot with the switch")
    -- Under the Hut: 0.4 Trout a catch, 0.6 with rank 1 (0.5 catches of 1.2 pieces: the talent's rate is the cell's,
    -- before the camp filter); not 0.5 times the pieces of all catches.
    near(spotOn.goldPerHour / spotOff.goldPerHour, 0.6 / 0.4, "the talent counted once")
    item_prices[TROUT], item_prices[REDGILL] = nil, nil
end)

test("best places' gold per hour adds the extras' value with the switch", function()
    item_prices[TROUT], item_prices[REDGILL] = 100, 0
    ns.BestPlaces.SetSafe(false)
    local off = { range = "all", source = "all", water = "all", bonus = "all" }
    local on = { range = "all", source = "all", water = "all", bonus = "all", talent = 1 }
    ns.BestPlaces.Zones(off)
    ns.BestPlaces.Zones(on)
    flush_timers()
    local spotOff = ns.BestPlaces.Spots(3101, off)[1]
    local spotOn = ns.BestPlaces.Spots(3101, on)[1]
    -- 100 catches in 1000 s: 360 catches an hour; the extra 0.1 Trout a catch at 100 copper.
    near(spotOn.goldPerHour - spotOff.goldPerHour, 0.10 * 100 * 360, "the extras' gold per hour")
    item_prices[TROUT], item_prices[REDGILL] = nil, nil
end)
