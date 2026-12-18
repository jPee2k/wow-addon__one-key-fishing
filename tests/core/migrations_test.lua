-- Core.lua: the saved-variable migrations.

load_files({ "Core/Localization.lua", "Locales/enUS.lua", "Core/Core.lua" })

-- Logs in with the given saved data; returns the chat lines printed while loading.
local function LoadWith(db, charDB)
    OneKeyFishingDB, OneKeyFishingCharDB = db, charDB
    chat = {}
    fire("ADDON_LOADED", "OneKeyFishing")
    return chat
end

test("migrations: a new player gets the current schema and the defaults", function()
    local printed = LoadWith(nil, nil)
    eq(OneKeyFishingDB.schema, 1, "account schema")
    eq(OneKeyFishingCharDB.schema, 1, "character schema")
    eq(OneKeyFishingDB.settings.autoLoot, true, "default setting")
    eq(OneKeyFishingDB.settings.campBonusWarning, true, "the camp bonus notices (spec 020)")
    eq(#printed, 0, "chat lines")
end)

test("migrations: data from 0.2 keeps the user's values and gets new defaults", function()
    local printed = LoadWith(
        { schema = 1, settings = { autoLoot = false }, prices = { [123] = { price = 5, time = 1 } } },
        { schema = 1, gear = { pole = 6256, items = { 1, 2 } } })
    eq(OneKeyFishingDB.settings.autoLoot, false, "user setting")
    eq(OneKeyFishingDB.settings.camera, true, "new default")
    -- The fishing pools (spec 040): two switches and the account's pool knowledge
    eq(OneKeyFishingDB.settings.poolNotices, true, "the pool notices on")
    eq(OneKeyFishingDB.settings.poolMap, true, "the pools on the maps")
    eq(type(OneKeyFishingDB.pools.names), "table", "the learned pool names")
    eq(type(OneKeyFishingDB.pools.points), "table", "the own pool points")
    eq(OneKeyFishingDB.prices[123].price, 5, "auction price")
    eq(OneKeyFishingCharDB.gear.pole, 6256, "chosen pole")
    eq(#OneKeyFishingCharDB.gear.items, 2, "fishing items")
    eq(#printed, 0, "chat lines")
end)

test("migrations: data without a schema is upgraded to the current schema", function()
    local printed = LoadWith({ settings = {} }, {})
    eq(OneKeyFishingDB.schema, 1, "schema")
    eq(OneKeyFishingDB.settings.autoLoot, true, "defaults filled")
    eq(#printed, 0, "chat lines")
end)

test("upgrade from 1.0.0: statistics and prices stay as they were, new fields are added (schema stays 1)", function()
    local zone = { casts = 3, catches = 2, misses = 1, modeTime = 90, castTime = 40, items = { [6291] = 2 },
        name = "Test Zone" }
    LoadWith({ schema = 1, settings = {}, prices = { [6291] = { price = 500, time = 1 } },
        fishedItems = { [6291] = true } },
        { schema = 1, stats = { total = { casts = 7, catches = 5, misses = 2, modeTime = 300, castTime = 120,
            items = { [6291] = 6 } }, zones = { ["1:"] = zone } },
          session = { casts = 1, catches = 1, misses = 0, modeTime = 10, castTime = 5, items = { [6291] = 1 },
            started = 100 } })
    eq(OneKeyFishingDB.schema, 1, "account schema")
    eq(OneKeyFishingCharDB.schema, 1, "character schema")
    eq(OneKeyFishingDB.prices[6291].price, 500, "auction price")
    eq(OneKeyFishingDB.prices[6291].quantity, nil, "no quantity in a 1.0.0 price")
    eq(OneKeyFishingDB.fishedItems[6291], true, "fished items")
    local total = OneKeyFishingCharDB.stats.total
    eq(total.casts .. " " .. total.catches .. " " .. total.misses .. " " .. total.modeTime .. " " .. total.castTime,
        "7 5 2 300 120", "all-time bucket")
    eq(total.items[6291], 6, "all-time items")
    eq(OneKeyFishingCharDB.stats.zones["1:"], zone, "zone bucket")
    eq(zone.catches, 2, "zone catches")
    eq(OneKeyFishingCharDB.session.catches, 1, "session")
    eq(OneKeyFishingDB.statsTab, "stats", "new field: the last open tab")
    eq(type(OneKeyFishingDB.shared.mine), "table", "new field: own catch data")
    eq(type(OneKeyFishingDB.shared.records), "table", "new field: contribution records")
end)

test("the auction scan's fields (spec 018): defaults for new and 1.3.1 data, a saved guard kept", function()
    LoadWith(nil, nil)
    eq(type(OneKeyFishingDB.priceScans), "table", "scan times")
    eq(next(OneKeyFishingDB.priceScans), nil, "no scan time yet")
    eq(OneKeyFishingDB.scanGuard.version, "", "guard version")
    eq(next(OneKeyFishingDB.scanGuard.items), nil, "nothing remembered")
    local price = { price = 5, quantity = 20, lots = 4, time = 1 }
    LoadWith({ schema = 1, settings = {}, prices = { [123] = price } }, { schema = 1 })
    eq(OneKeyFishingDB.prices[123], price, "the stored price is the same table")
    eq(OneKeyFishingDB.prices[123].price .. " " .. OneKeyFishingDB.prices[123].quantity, "5 20", "price unchanged")
    eq(type(OneKeyFishingDB.priceScans), "table", "scan times added")
    eq(OneKeyFishingDB.scanGuard.version, "", "guard added")
    eq(OneKeyFishingDB.schema, 1, "schema stays 1")
    LoadWith({ schema = 1, settings = {}, scanGuard = { version = "1.3.2", items = { [6291] = "own" } } },
        { schema = 1 })
    eq(OneKeyFishingDB.scanGuard.version, "1.3.2", "saved guard version kept")
    eq(OneKeyFishingDB.scanGuard.items[6291], "own", "saved guard item kept")
end)

test("migrations: data from a newer version is left alone, with a warning", function()
    local printed = LoadWith({ schema = 99, settings = {} }, { schema = 1 })
    eq(OneKeyFishingDB.schema, 99, "schema")
    eq(#printed, 1, "chat lines")
    assert(printed[1]:find("newer version", 1, true), printed[1])
end)

test("ADDON_LOADED of another addon is ignored", function()
    OneKeyFishingDB = { schema = 1, marker = true }
    fire("ADDON_LOADED", "SomeOtherAddon")
    eq(OneKeyFishingDB.settings, nil, "settings")
end)

test("upgrade from 1.1: sharing is on and the notice not yet shown, nothing else changes", function()
    LoadWith({ schema = 1, settings = { autoLoot = false }, statsTab = "here" }, { schema = 1 })
    eq(OneKeyFishingDB.settings.shareDB, true, "sharing on by default")
    eq(OneKeyFishingDB.shareNotice, false, "notice not shown yet")
    eq(OneKeyFishingDB.settings.autoLoot, false, "user setting")
    eq(OneKeyFishingDB.statsTab, "here", "last tab")
    eq(OneKeyFishingDB.schema, 1, "schema stays 1")
end)

test("part 3: the public channel is on and its notice not yet shown; a player's off is kept", function()
    LoadWith({ schema = 1, settings = { shareChannel = false }, shareNotice = true }, { schema = 1 })
    eq(OneKeyFishingDB.settings.shareChannel, false, "the player's choice kept")
    eq(OneKeyFishingDB.shareNotice, true, "part 2 notice kept")
    eq(OneKeyFishingDB.shareNoticeChannel, false, "the channel's notice not yet shown")
    LoadWith(nil, nil)
    eq(OneKeyFishingDB.settings.shareChannel, true, "on by default")
end)

test("a popup runs onCancel on its second button and onHide after either button", function()
    local log = {}
    ns.ShowPopup("OKF_TEST", "text", function() table.insert(log, "accept") end, "A", "B",
        function() table.insert(log, "cancel") end, function() table.insert(log, "hide") end)
    accept_popup()
    eq(table.concat(log, " "), "accept hide", "first button")
    log = {}
    ns.ShowPopup("OKF_TEST", "text", function() table.insert(log, "accept") end, "A", "B",
        function() table.insert(log, "cancel") end, function() table.insert(log, "hide") end)
    cancel_popup()
    eq(table.concat(log, " "), "cancel hide", "second button")
    eq(StaticPopupDialogs.OKF_TEST.noCancelOnEscape, true, "Escape does not press a second button that does more")
    ns.ShowPopup("OKF_TEST2", "text", function() end)
    eq(StaticPopupDialogs.OKF_TEST2.noCancelOnEscape, false, "a plain No keeps the game's Escape")
end)

test("spec 019: the Auctionator switch is on by default; a saved off and the auction price switch stay", function()
    LoadWith(nil, nil)
    eq(OneKeyFishingDB.settings.auctionatorPrices, true, "on by default")
    eq(OneKeyFishingDB.settings.auctionPrices, true, "the auction price switch's default")
    LoadWith({ schema = 1, settings = { auctionatorPrices = false, auctionPrices = false } }, { schema = 1 })
    eq(OneKeyFishingDB.settings.auctionatorPrices, false, "the player's off kept")
    eq(OneKeyFishingDB.settings.auctionPrices, false, "the auction price switch kept")
    eq(OneKeyFishingDB.schema, 1, "schema stays 1")
end)

-- specs/034-notification-settings (contract D1): the new switches and the toasts' place, filled by the defaults
-- without a schema bump; "Nothing caught" starts off for everyone (the game shows "No fish are hooked." itself).
test("spec 034: the defaults of the new fields, for a new player and after 1.8.2", function()
    LoadWith(nil, nil)
    eq(OneKeyFishingDB.settings.missToasts, false, "the miss notice starts off")
    eq(OneKeyFishingDB.settings.trophyToasts, true, "the trophy notice")
    eq(OneKeyFishingDB.settings.warningSound, false, "the warning sound starts off")
    eq(OneKeyFishingDB.toastPos, nil, "the default place")
    LoadWith({ schema = 1, settings = { toasts = true } }, { schema = 1 })
    eq(OneKeyFishingDB.settings.missToasts, false, "off after 1.8.2 too")
    eq(OneKeyFishingDB.settings.toasts, true, "the catch line kept")
    eq(OneKeyFishingDB.schema, 1, "no schema bump")
    LoadWith({ schema = 1, settings = { missToasts = true } }, { schema = 1 })
    eq(OneKeyFishingDB.settings.missToasts, true, "the player's choice kept")
end)
