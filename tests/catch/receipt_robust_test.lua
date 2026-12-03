-- Receipt.lua (spec 035, the review of the final fix): the receipt never costs the counts of a catch, keeps one rule
-- for a group of an item that was unknown, and tells two sessions apart.

local FISH, EEL, HIDDEN = 6291, 6303, 19808
local DAY = 86400
local wall = 1800000000
time = function() return wall end

item_prices[FISH], item_prices[EEL], item_prices[HIDDEN] = 10, 30, 40
player_map_id = 1415
load_addon()
advance(3)

local Stats, Prices = ns.Stats, ns.Prices

local function open()
    return ns.charDB.receipt.open
end

test("an error while a catch is valued leaves its counts whole and logs the error once", function()
    local Get = Prices.Get
    Prices.Get = function(itemID)
        if itemID == FISH then
            error("a broken price")
        end
        return Get(itemID)
    end
    local version = Stats.GetVersion()
    fish_cast({ { FISH, 2 }, { EEL, 1 } })
    Prices.Get = Get
    local errors = take_errors()
    eq(#errors, 1, "one error")
    assert(tostring(errors[1]):find("a broken price", 1, true), tostring(errors[1]))
    eq(Stats.GetTotal().items[FISH], 2, "the first slot counted")
    eq(Stats.GetTotal().items[EEL], 1, "the second slot counted")
    assert(Stats.GetVersion() > version, "the window learns of the catch")
end)

-- Third review of the final fix: with Receipt.lua loaded a nil snapshot state (its login handler failed) must not
-- read every piece at today's prices on top of the recorded value.
test("the receipt loaded with its state nil: a catch is counted once", function()
    Stats.ResetAll()
    wipe(ns.db.prices)
    fish_cast({ { FISH, 2 } })
    local state = ns.charDB.receipt.snapshot
    ns.charDB.receipt.snapshot = nil
    eq(Stats.GetValue(Stats.GetTotal()), 20, "the recorded value only")
    eq(Stats.GetItemValue(Stats.GetTotal(), FISH), 20, "the item's too")
    ns.charDB.receipt.snapshot = state
end)

test("a known catch of an item whose earlier catch was unknown values that earlier one too", function()
    Stats.ResetAll()
    item_info_missing[HIDDEN] = true
    fish_cast({ { HIDDEN, 1 } }) -- no data: recorded at 0, open, waiting for the data
    eq(open()[1].u, true, "waiting for its data")
    eq(Stats.OpenPieces(), 0, "not counted as waiting for a price")
    item_info_missing[HIDDEN] = nil -- the data is there, its event was missed
    fish_cast({ { HIDDEN, 2 } })
    eq(#open(), 1, "one group for the key")
    eq(open()[1].u, nil, "no longer waiting for the data")
    eq(open()[1].n, 3, "all three pieces")
    eq(Stats.GetValue(Stats.GetTotal()), 3 * 40, "the earlier piece took the vendor price with the later ones")
    eq(Stats.OpenPieces(), 3, "all three wait for a fresh auction price")
end)

test("a session reset in the second of a catch still starts a session of its own", function()
    Stats.ResetAll()
    ns.db.prices[FISH] = { price = 50, quantity = 10, lots = 5, time = wall - 2 * DAY }
    fish_cast({ { FISH, 2 } }) -- an old price: open
    local before = ns.charDB.session.started
    Stats.ResetSession() -- the same second
    assert(ns.charDB.session.started ~= before, "a session key of its own")
    wall = wall + 600
    ns.db.prices[FISH] = { price = 80, quantity = 10, lots = 5, time = wall }
    ns.Fire("PRICES_CHANGED")
    eq(#open(), 0, "re-priced")
    eq(Stats.GetValue(Stats.GetTotal()), 160, "the total")
    eq(Stats.GetValue(Stats.GetSession()), 0, "the new session made no catch")
end)

test("past its 7 days an unknown item's last wait closes it even when its timer runs a moment early", function()
    Stats.ResetAll()
    item_info_missing[HIDDEN] = true
    fish_cast({ { HIDDEN, 1 } })
    wall = wall + 7 * DAY + 1
    local After = C_Timer.After
    C_Timer.After = function(delay, fn) -- a timer that runs a hair before its time
        After(delay - 0.01, fn)
    end
    ns.Fire("PRICES_CHANGED") -- starts the last wait
    C_Timer.After = After
    advance(31)
    eq(#open(), 0, "closed by the wait, without another price change")
    item_info_missing[HIDDEN] = nil
end)

-- Second review of the final fix: a catch closed at once (here: a fresh price) of an item whose earlier catch still
-- waits for its data, with the data's event missed, values that earlier catch too.
test("a catch closed at once values the earlier catch of the item that waited for its data", function()
    Stats.ResetAll()
    wipe(ns.db.prices)
    item_info_missing[HIDDEN] = true
    fish_cast({ { HIDDEN, 1 } })
    eq(open()[1].u, true, "the earlier catch waits for its data")
    item_info_missing[HIDDEN] = nil -- the data is there, its event was missed
    ns.db.prices[HIDDEN] = { price = 300, quantity = 10, lots = 5, time = wall } -- a fresh scan
    fish_cast({ { HIDDEN, 1 } }) -- closed at once
    eq(#open(), 0, "the earlier catch is closed too: the price it takes is newer than it")
    eq(Stats.GetValue(Stats.GetTotal()), 600, "both at the fresh price")
end)

-- Second review of the final fix: the Forever client may lack an item cache call; the receipt then works on with
-- what it has.
test("without C_Item.IsItemDataCachedByID or RequestLoadItemDataByID a catch is recorded without an error", function()
    Stats.ResetAll()
    wipe(ns.db.prices)
    local logged = #ns.GetErrors() -- the error log of /okf debug (the game's handler hears only the first error)
    with({ { C_Item, "IsItemDataCachedByID", nil }, { C_Item, "RequestLoadItemDataByID", nil } }, function()
        fish_cast({ { FISH, 2 } })
        eq(Stats.GetValue(Stats.GetTotal()), 20, "recorded")
        eq(#open(), 1, "open: no auction price")
        eq(open()[1].u, nil, "the item counts as known by its data (C_Item.GetItemInfo), not as unknown")
        ns.Fire("PRICES_CHANGED")
    end)
    take_errors()
    eq(#ns.GetErrors(), logged, "no error was logged")
end)
