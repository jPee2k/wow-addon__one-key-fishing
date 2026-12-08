-- Catalog/BestCatches.lua and Catalog.BestChance: the Rarity order reads the catalog's best place (spec 036
-- FR-005, FR-006, research R4, R5): while the default index is not ready the rows come in the Quality order with the
-- state "building"; ready, the reliable chances lower first, then the little-data items, then the items without a
-- place; the other orders never ask the catalog. The tests run in order and share one login.

local RARE, COMMON, FEW, FEWER, NOWHERE, FILLER, BLOATED = 92001, 92002, 92003, 92004, 92005, 92007, 6643
local NAMES = { [RARE] = "Rare", [COMMON] = "Common", [FEW] = "Few", [FEWER] = "Fewer", [NOWHERE] = "Nowhere" }
for itemID, name in pairs(NAMES) do
    item_names[itemID] = name
end
item_qualities[RARE], item_qualities[FEWER] = 2, 3 -- Quality would put them first

-- A seed cell (as tests/catalog/sort_test.lua's); c catches of the place.
local function cell(c, items, q)
    local out = catch_cell(c, 0, items)
    out.k, out.q = 1, q
    return out
end

player_map_id = 1415
fishing_rank = 230
load_addon(function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {
        -- reliable: RARE 5 %, COMMON 40 %
        ["1415:3:47"] = cell(100, { [RARE] = { 5, 5 }, [COMMON] = { 40, 40 } }),
        -- little data: FEW 30 %, FEWER 10 %
        ["1416:3:11"] = cell(10, { [FEW] = { 3, 3 }, [FEWER] = { 1, 1 } }),
        -- a camp bonus item: 7.5 % plain, 30 % under the Fishing Rack (tests/catalog/bonus_test.lua)
        ["3003:3:x"] = cell(200, { [FILLER] = { 185, 185 }, [BLOATED] = { 15, 15 } },
            { ["1"] = { c = 50, m = 0, k = 1, i = { [FILLER] = { 35, 35 }, [BLOATED] = { 15, 15 } } } }),
    } }
end)

local BestCatches, Catalog = ns.BestCatches, ns.Catalog

-- The player's bucket: one piece of each, the same value, so only the order's own key sorts them.
local BUCKET = { items = {}, worthItems = {} }
for _, itemID in ipairs({ RARE, COMMON, FEW, FEWER, NOWHERE }) do
    BUCKET.items[itemID], BUCKET.worthItems[itemID] = 1, 10
end

local function ids(rows)
    local out = {}
    for _, row in ipairs(rows) do
        table.insert(out, row.itemID)
    end
    return table.concat(out, " ")
end

-- Counts calls of a module function while fn runs.
local function counting(module, name, fn)
    local calls, original = 0, module[name]
    module[name] = function(...)
        calls = calls + 1
        return original(...)
    end
    fn()
    module[name] = original
    return calls
end

test("BestChance is nil while the default index is not built", function()
    eq(Catalog.BestChance(RARE), nil, "no index yet (built 10 s after the loading screen)")
end)

test("Rarity before the index is ready: \"building\" and the rows in the Quality order", function()
    local rows, state = BestCatches.List(BUCKET, "rarity")
    eq(state, "building", "the index is building")
    eq(ids(rows), ids(BestCatches.List(BUCKET, "quality")), "the Quality order")
    eq(rows[1].chance, nil, "no chance read")
end)

test("ready: reliable chances lower first, then the little data lower first, then no place; ties by name", function()
    flush_timers()
    local rows, state = BestCatches.List(BUCKET, "rarity")
    eq(state, "ready", "the index is ready")
    eq(ids(rows), table.concat({ RARE, COMMON, FEWER, FEW, NOWHERE }, " "), "the Rarity order")
    near(rows[1].chance, 0.05, "the chance of the best place")
    eq(rows[1].littleData, false, "reliable")
    eq(rows[3].littleData, true, "little data")
    eq(rows[5].chance, nil, "no place: no chance")
    -- two items without a place: by name
    local b = { items = { [NOWHERE] = 1, [92006] = 1 }, worthItems = {} }
    item_names[92006] = "Anywhere"
    eq(ids(BestCatches.List(b, "rarity")), table.concat({ 92006, NOWHERE }, " "), "Anywhere before Nowhere")
end)

test("BestChance: the best place's chance, little-data flag and players; nil without a place", function()
    local chance, littleData, players = Catalog.BestChance(COMMON)
    near(chance, 0.40, "the best place's 40 %")
    eq(littleData, false, "reliable")
    eq(players, 1, "the seed's player")
    eq(Catalog.BestChance(NOWHERE), nil, "no place")
    eq(select(2, Catalog.BestChance(FEW)), true, "little data")
end)

test("a camp bonus item: the chance with the bonus, as the catalog's line shows it", function()
    local row
    for _, item in ipairs(Catalog.Items(Catalog.DefaultFilter())) do
        row = item.itemID == BLOATED and item or row
    end
    assert(row, "the catalog's row")
    near(Catalog.BestChance(BLOATED), 0.30, "under the Fishing Rack")
    near(Catalog.BestChance(BLOATED), row.chance, "the catalog's number")
end)

test("Quality and Price never ask the catalog", function()
    local chances
    local states = counting(Catalog, "State", function()
        chances = counting(Catalog, "BestChance", function()
            BestCatches.List(BUCKET, "quality")
            BestCatches.List(BUCKET, "price")
        end)
    end)
    eq(states, 0, "no State")
    eq(chances, 0, "no BestChance")
    local asked = counting(Catalog, "BestChance", function()
        BestCatches.List(BUCKET, "rarity")
    end)
    eq(asked, 5, "Rarity asks once per item")
end)
