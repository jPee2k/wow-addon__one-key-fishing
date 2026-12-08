-- Catalog/BestCatches.lua: the two choices of the Best catches list (specs/036-stats-window FR-010, SC-005): the
-- defaults, the setters (a known value that differs is saved and announced once), a saved value that is no choice,
-- and both kept for the account (another character reads them).

load_addon()

local BestCatches = ns.BestCatches

-- The SETTINGS_CHANGED keys fired while fn runs.
local function fired(fn)
    local keys = {}
    ns.On("SETTINGS_CHANGED", function(key)
        if keys then
            table.insert(keys, key)
        end
    end)
    fn()
    local out = keys
    keys = nil -- the handler stays registered; later calls are not recorded here
    return table.concat(out, " ")
end

test("the defaults: Quality and All time", function()
    eq(ns.db.settings.bestCatchesOrder, "quality", "saved default")
    eq(ns.db.settings.bestCatchesBucket, "total", "saved default")
    eq(BestCatches.GetOrder(), "quality", "the order")
    eq(BestCatches.GetBucket(), "total", "the bucket")
end)

test("SetOrder saves a known order and fires SETTINGS_CHANGED once; the same, unknown or nil: nothing", function()
    eq(fired(function() BestCatches.SetOrder("price") end), "bestCatchesOrder", "one message")
    eq(ns.db.settings.bestCatchesOrder, "price", "saved")
    eq(fired(function()
        BestCatches.SetOrder("price")
        BestCatches.SetOrder("count")
        BestCatches.SetOrder(nil)
    end), "", "no message")
    eq(BestCatches.GetOrder(), "price", "unchanged")
end)

test("SetBucket likewise", function()
    eq(fired(function() BestCatches.SetBucket("session") end), "bestCatchesBucket", "one message")
    eq(ns.db.settings.bestCatchesBucket, "session", "saved")
    eq(fired(function()
        BestCatches.SetBucket("session")
        BestCatches.SetBucket("zone")
        BestCatches.SetBucket(nil)
    end), "", "no message")
    eq(BestCatches.GetBucket(), "session", "unchanged")
end)

test("a saved value that is no choice reads as the default", function()
    local order, bucket = ns.db.settings.bestCatchesOrder, ns.db.settings.bestCatchesBucket
    ns.db.settings.bestCatchesOrder, ns.db.settings.bestCatchesBucket = "count", 7
    eq(BestCatches.GetOrder(), "quality", "the order")
    eq(BestCatches.GetBucket(), "total", "the bucket")
    ns.db.settings.bestCatchesOrder, ns.db.settings.bestCatchesBucket = order, bucket
end)

test("the texts", function()
    local L = ns.L
    eq(BestCatches.OrderText("quality"), L["Quality"], "Quality")
    eq(BestCatches.OrderText("price"), L["Price"], "Price")
    eq(BestCatches.OrderText("rarity"), L["Rarity"], "Rarity")
    eq(BestCatches.BucketText("total"), L["All time"], "All time")
    eq(BestCatches.BucketText("session"), L["Session"], "Session")
    eq(BestCatches.Title("total"), L["Best catches (all time)"], "the title of All time")
    eq(BestCatches.Title("session"), L["Best catches (this session)"], "the title of Session")
    eq(BestCatches.Bucket("total"), ns.Stats.GetTotal(), "the total")
    eq(BestCatches.Bucket("session"), ns.Stats.GetSession(), "the session")
end)

test("both choices are the account's: another character reads them", function()
    local db = OneKeyFishingDB
    login_with(db, nil, true, false)
    eq(ns.BestCatches.GetOrder(), "price", "the order")
    eq(ns.BestCatches.GetBucket(), "session", "the bucket")
end)
