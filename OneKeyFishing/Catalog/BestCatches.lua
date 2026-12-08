-- BestCatches: the Best catches list of the statistics window (spec 036): a bucket's items in the order the player
-- chose, Quality (the default), Price per piece or Rarity, with no junk; the order and the bucket (All time, Session)
-- are saved for the account and changed only through SetOrder / SetBucket. The full list and the compact view's icon
-- row both draw List's rows. Layer 2 (research R1): reads ns.Stats and ns.Catalog, names no frame.
local _, ns = ...
local L = ns.L

local BestCatches = {}
ns.BestCatches = BestCatches

BestCatches.ORDERS = { "quality", "price", "rarity" } -- the menu's order; "quality" is the default
BestCatches.BUCKETS = { "total", "session" } -- the menu's order; "total" (All time) is the default

local POOR = 0 -- Enum.ItemQuality.Poor: junk, left out of every order (FR-008)

local function Known(list)
    local known = {}
    for _, value in ipairs(list) do
        known[value] = true
    end
    return known
end
local KNOWN_ORDER, KNOWN_BUCKET = Known(BestCatches.ORDERS), Known(BestCatches.BUCKETS)

-- The saved order; a saved value that is no order reads as "quality".
function BestCatches.GetOrder()
    local order = ns.db and ns.db.settings.bestCatchesOrder
    return KNOWN_ORDER[order] and order or "quality"
end

-- The one way to change the order (CLAUDE.md): fires SETTINGS_CHANGED("bestCatchesOrder") when it changed.
function BestCatches.SetOrder(order)
    if not KNOWN_ORDER[order] or not ns.db or BestCatches.GetOrder() == order then
        return
    end
    ns.db.settings.bestCatchesOrder = order
    ns.Fire("SETTINGS_CHANGED", "bestCatchesOrder")
end

-- The saved bucket; a saved value that is no bucket reads as "total".
function BestCatches.GetBucket()
    local bucket = ns.db and ns.db.settings.bestCatchesBucket
    return KNOWN_BUCKET[bucket] and bucket or "total"
end

-- The one way to change the bucket (CLAUDE.md): fires SETTINGS_CHANGED("bestCatchesBucket") when it changed.
function BestCatches.SetBucket(bucket)
    if not KNOWN_BUCKET[bucket] or not ns.db or BestCatches.GetBucket() == bucket then
        return
    end
    ns.db.settings.bestCatchesBucket = bucket
    ns.Fire("SETTINGS_CHANGED", "bestCatchesBucket")
end

-- The texts, in the addon's language, looked up when drawn.
function BestCatches.OrderText(order)
    if order == "price" then
        return L["Price"]
    elseif order == "rarity" then
        return L["Rarity"]
    end
    return L["Quality"]
end

function BestCatches.BucketText(bucket)
    return bucket == "session" and L["Session"] or L["All time"]
end

-- The list's title names the bucket it shows (FR-001).
function BestCatches.Title(bucket)
    return bucket == "session" and L["Best catches (this session)"] or L["Best catches (all time)"]
end

-- The statistics bucket of a choice.
function BestCatches.Bucket(bucket)
    return bucket == "session" and ns.Stats.GetSession() or ns.Stats.GetTotal()
end

---------------------------------------------------------------------------
-- The orders (research R3): every key is computed once per row, never in a comparator
---------------------------------------------------------------------------
-- Ties: the item's name in the client's language, an item without a name yet after the named ones, then the ID.
local function ByName(a, b)
    if a.name ~= b.name then
        if a.name == nil or b.name == nil then
            return b.name == nil
        end
        if ns.CompareText(a.name, b.name) then
            return true
        elseif ns.CompareText(b.name, a.name) then
            return false
        end
    end
    return a.itemID < b.itemID
end

-- Quality: the higher quality first, an unknown one after every known one (FR-003); inside it the higher price per
-- piece first.
local function ByQuality(a, b)
    local qa, qb = a.quality or -1, b.quality or -1
    if qa ~= qb then
        return qa > qb
    end
    if a.perPiece ~= b.perPiece then
        return a.perPiece > b.perPiece
    end
    return ByName(a, b)
end

-- Price: the higher price per piece first (FR-004).
local function ByPrice(a, b)
    if a.perPiece ~= b.perPiece then
        return a.perPiece > b.perPiece
    end
    return ByName(a, b)
end

-- Rarity (FR-005): the reliable chances, lower first; then the little-data items, lower chance first; then the items
-- without a place in the catalog's default index.
local function ByRarity(a, b)
    if a.group ~= b.group then
        return a.group < b.group
    end
    if a.rank ~= b.rank then
        return a.rank < b.rank
    end
    return ByName(a, b)
end

local COMPARE = { quality = ByQuality, price = ByPrice, rarity = ByRarity }

-- A row's Rarity keys from the catalog's best place (Catalog.BestChance).
local function RarityKeys(row)
    row.chance, row.littleData, row.players = ns.Catalog.BestChance(row.itemID)
    if row.littleData == nil then
        row.group, row.rank = 3, 0 -- no place in the index
    elseif row.littleData or row.chance == nil then
        row.group, row.rank = 2, row.chance or math.huge
    else
        row.group, row.rank = 1, row.chance
    end
end

-- The bucket's items as rows ({ itemID, count, value, perPiece, quality, name; under Rarity also chance, littleData,
-- players }), in the order's sequence, and a state: "building" under Rarity while the catalog's default index is not
-- ready (the rows then come in the Quality order, research R5), else "ready". No junk; the value is the one recorded
-- at the catches (Stats.GetItemValue, spec 035). The catalog is read only under Rarity; no request, no message.
function BestCatches.List(bucket, order)
    local state = "ready"
    local sort = KNOWN_ORDER[order] and order or "quality"
    if sort == "rarity" and ns.Catalog.State(ns.Catalog.DefaultFilter()) ~= "ready" then
        state, sort = "building", "quality"
    end
    local rows = {}
    for itemID, count in pairs(bucket and bucket.items or {}) do
        local quality = C_Item.GetItemQualityByID(itemID)
        if count > 0 and quality ~= POOR then
            local value = ns.Stats.GetItemValue(bucket, itemID)
            local row = { itemID = itemID, count = count, value = value, perPiece = value / count,
                quality = quality, name = C_Item.GetItemNameByID(itemID) }
            if sort == "rarity" then
                RarityKeys(row)
            end
            table.insert(rows, row)
        end
    end
    table.sort(rows, COMPARE[sort])
    return rows, state
end
