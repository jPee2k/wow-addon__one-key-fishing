-- Receipt.lua (spec 035, FR-017, FR-021): a character without catches has nothing to value; "Reset session" empties
-- the session's recorded sums; "Reset all" empties every sum and every open catch.

local FISH = 6291
local wall = 1800000000
time = function() return wall end

item_prices[FISH] = 10
player_map_id = 1415
load_addon()
local askedAtLogin = #item_load_requests

local Stats = ns.Stats

local function receipt()
    return ns.charDB.receipt
end

test("a character without catches is marked at the login, with no request and nothing set apart", function()
    eq(receipt().snapshot, "none", "nothing to value")
    advance(3) -- the receipt's start, 2 s after the first loading screen
    eq(#item_load_requests, askedAtLogin, "the receipt asked for no item data")
    advance(60)
    eq(receipt().snapshot, "none", "and no run starts")
    eq(Stats.GetTotal().unpriced, nil, "no old pieces")
    eq(#receipt().open, 0, "no open catch")
end)

test("Reset session empties the session's sums and leaves the zone, the total and the open catches", function()
    ns.db.prices[FISH] = { price = 50, quantity = 10, lots = 5, time = wall - 2 * 86400 }
    fish_cast({ { FISH, 2 } }) -- an old price: recorded at 50 a piece, and open
    eq(Stats.GetValue(Stats.GetSession()), 100, "the session before")
    eq(#receipt().open, 1, "one open catch")
    wall = wall + 5
    Stats.ResetSession()
    eq(Stats.GetValue(Stats.GetSession()), 0, "the session's value")
    eq(Stats.GetItemValue(Stats.GetSession(), FISH), 0, "the session's item value")
    eq(Stats.GetTalentValue(Stats.GetSession()), 0, "the session's talent value")
    eq(Stats.GetValue(Stats.GetCurrentZone()), 100, "the zone stays")
    eq(Stats.GetValue(Stats.GetTotal()), 100, "the total stays")
    eq(#receipt().open, 1, "the open catch stays")
end)

test("an open catch of the reset session changes its zone and the total only", function()
    wall = wall + 600
    ns.db.prices[FISH] = { price = 80, quantity = 10, lots = 5, time = wall }
    ns.Fire("PRICES_CHANGED")
    eq(#receipt().open, 0, "closed")
    eq(Stats.GetValue(Stats.GetCurrentZone()), 160, "the zone")
    eq(Stats.GetValue(Stats.GetTotal()), 160, "the total")
    eq(Stats.GetValue(Stats.GetSession()), 0, "the session made after the reset does not hold the catch")
end)

test("Reset all empties every sum and every open catch and leaves nothing to value", function()
    ns.db.prices[FISH] = { price = 50, quantity = 10, lots = 5, time = wall - 2 * 86400 }
    fish_cast({ { FISH, 3 } })
    eq(#receipt().open, 1, "an open catch before")
    receipt().missing = { 123 }
    Stats.ResetAll()
    eq(Stats.GetValue(Stats.GetTotal()), 0, "the total")
    eq(Stats.GetValue(Stats.GetSession()), 0, "the session")
    eq(Stats.GetValue(Stats.GetCurrentZone()), 0, "the zone")
    eq(#receipt().open, 0, "no open catch")
    eq(#receipt().missing, 0, "no list of the snapshot")
    eq(receipt().snapshot, "none", "nothing old is left to value")
    fire("PLAYER_LOGIN")
    eq(Stats.GetTotal().unpriced, nil, "a later login sets nothing apart")
    eq(Stats.OpenPieces(), 0, "no piece waits")
end)
