-- Debug.lua, /okf debug: every section completes when a value is missing (spec 007, User Story 2).
-- The stubs' defaults: no lure in the bags, no fishing pole, no Fishing profession.

load_addon()

local function made()
    local _, report = ns.Debug.Report()
    return assert(report, "the report was made")
end

test("no section fails on a character without lure, pole or Fishing", function()
    local text = made()
    assert(not text:find("!! failed", 1, true), "a section failed:\n" .. text)
end)

test("the Gear section is complete without a lure", function()
    local text = made()
    assert(text:find("next lure: nil", 1, true), "the next lure line:\n" .. text)
    assert(text:find("best pole: none", 1, true), "the best pole line:\n" .. text)
    assert(text:find("pending restore: none", 1, true), "the pending restore line:\n" .. text)
end)

test("the Fishing section shows the missing skill plainly", function()
    local text = made()
    assert(text:find("spell: nil (nil)", 1, true), "the spell line:\n" .. text)
    assert(text:find("next rank: none", 1, true), "the next rank line:\n" .. text)
end)

test("the report lists the L lookups made before the language was set", function()
    local text = made()
    assert(text:find("early L lookups: none", 1, true), "none after a clean load:\n" .. text)
    table.insert(ns.earlyLookups, "Apprentice")
    text = made()
    table.remove(ns.earlyLookups)
    assert(text:find("early L lookups: Apprentice", 1, true), "the early key:\n" .. text)
end)

test("a table setting is listed by its keys, not as a memory address (spec 014 hiddenKinds)", function()
    local text = made()
    assert(text:find("hiddenKinds = {}", 1, true), "an empty set:\n" .. text)
    ns.db.settings.hiddenKinds = { other = true, containers = true }
    text = made()
    assert(text:find("hiddenKinds = { containers, other }", 1, true), "the hidden kinds, sorted:\n" .. text)
    assert(not text:find("table: ", 1, true), "no address:\n" .. text)
    ns.db.settings.hiddenKinds = {}
end)

test("the Auction scan section holds the scan's lines; the Catch database section no longer does", function()
    local text = made()
    local section = text:match("%-%- Auction scan %-%-\n(.-)\n\n")
    assert(section, "an Auction scan section:\n" .. text)
    assert(section:find("auction: closed", 1, true), section)
    assert(section:find("auction guard", 1, true), section)
    assert(section:find("last price scan:", 1, true), section)
    local catchDB = assert(text:match("%-%- Catch database %-%-\n(.-)\n\n"), "the Catch database section")
    assert(not catchDB:find("last price scan", 1, true), catchDB)
end)

-- The "Auction prices" section (specs/019-auctionator-prices, FR-022). The stub is set after load_addon().
local function prices_section()
    local text = made()
    assert(text:find("%-%- Auction prices %-%-\n.-%-%- Auction scan %-%-"), "right before Auction scan:\n" .. text)
    return assert(text:match("%-%- Auction prices %-%-\n(.-)\n\n"), "an Auction prices section:\n" .. text)
end

test("the Auction prices section without Auctionator: the own scan, both functions missing", function()
    local section = prices_section()
    assert(section:find("source own scan", 1, true), section)
    assert(section:find("auctionPrices on, auctionatorPrices on", 1, true), section)
    assert(section:find("GetAuctionPriceByItemID missing", 1, true), section)
    assert(section:find("RegisterForDBUpdate missing", 1, true), section)
    assert(section:find("Auctionator: missing;", 1, true), "the status, as the settings page names it (spec 031)")
    assert(section:find("oldest Auctionator price: unknown", 1, true), section)
end)

local stub = { prices = { [6291] = 500, [6303] = 40 }, ages = { [6291] = 3, [6303] = 12 } }
stub.API = { v1 = {
    GetAuctionPriceByItemID = function(_, itemID) return stub.prices[itemID] end,
    GetAuctionAgeByItemID = function(_, itemID) return stub.ages[itemID] end,
    RegisterForDBUpdate = function() end,
} }

test("the Auction prices section with Auctionator: the source, the functions, the counts, the oldest age", function()
    Auctionator = stub
    local items = ns.Stats.GetTotal().items
    items[6291], items[6303], items[7974] = 1, 1, 1
    local section = prices_section()
    assert(section:find("source auctionator", 1, true), section)
    assert(section:find("GetAuctionPriceByItemID present", 1, true), section)
    assert(section:find("RegisterForDBUpdate present", 1, true), section)
    assert(section:find("Auctionator: ready;", 1, true), section)
    assert(section:find("own catches: 2 Auctionator, 0 own, 0 vendor, 1 none", 1, true), section)
    assert(section:find("oldest Auctionator price: 12 days", 1, true), section)
    stub.ages = {}
    assert(prices_section():find("oldest Auctionator price: unknown", 1, true), "past its history limit")
end)

test("the Auction prices section names a missing function and a failed call", function()
    local register = stub.API.v1.RegisterForDBUpdate
    stub.API.v1.RegisterForDBUpdate = nil
    local section = prices_section()
    assert(section:find("RegisterForDBUpdate missing", 1, true), section)
    assert(section:find("Auctionator: unsupported;", 1, true), "loaded, of another shape (spec 031)")
    assert(section:find("source own scan", 1, true), section)
    stub.API.v1.RegisterForDBUpdate = register
    stub.API.v1.GetAuctionPriceByItemID = function() error("broken") end
    ns.Prices.Get(6291)
    eq(#take_errors(), 1, "the failure, handed on once")
    section = prices_section()
    assert(section:find("failed: ", 1, true), section)
    assert(section:find("broken", 1, true), section)
    assert(section:find("source own scan", 1, true), section)
    advance(0.1)
end)

-- The camp bonus (specs/020-camp-buffs FR-038, research R14): a section with each bonus's state, whether aura reads are
-- restricted, the last cast's mask and the setting; the catch database section names the current place's parts.
test("the Camp bonus section and the current place's bonus parts", function()
    local text = made()
    assert(text:find("-- Camp bonus --", 1, true), "the section:\n" .. text)
    assert(text:find("rack: aura 1280341, not active", 1, true), "the Rack:\n" .. text)
    assert(text:find("hut: aura 1280342, not active", 1, true), "the Hut:\n" .. text)
    assert(text:find("aura reads restricted: false", 1, true), "restricted:\n" .. text)
    assert(text:find("last cast mask: none", 1, true), "the mask:\n" .. text)
    assert(text:find("setting campBonusWarning: true", 1, true), "the setting:\n" .. text)
    assert(text:find("bonus parts here: none", 1, true), "the place's parts:\n" .. text)
    auras[1280341] = { expirationTime = GetTime() + 1234, duration = 3600 }
    fire("UNIT_AURA", "player")
    text = made()
    assert(text:find("rack: aura 1280341, active, 1234 s left", 1, true), "active:\n" .. text)
    auras_restricted = true
    text = made()
    assert(text:find("aura reads restricted: true", 1, true), "restricted now:\n" .. text)
    auras_restricted = false
end)

test("DescribeBonusParts: the own counts of each part of a place, by mask", function()
    local cell = catch_cell(20, 5, { [6291] = { 20, 20 } })
    cell.q = { ["3"] = { c = 1, m = 0, i = { [6291] = { 1, 1 } } },
        ["1"] = { c = 12, m = 3, i = { [6291] = { 12, 12 } } } }
    ns.db.shared.mine["1415:3:47"] = cell
    eq(ns.CatchDB.DescribeBonusParts("1415:3:47"),
        "bonus parts here: 1 = 12 catches / 3 misses, 3 = 1 catches / 0 misses", "two parts")
    eq(ns.CatchDB.DescribeBonusParts("1415:3:11"), "bonus parts here: none", "a place without")
    eq(ns.CatchDB.DescribeBonusParts(nil), "bonus parts here: none", "no place")
end)

-- Spec 028 (FR-021, research P15): the Luremaster section: the rank and its source, the deprecation CVar, the pole's
-- enchant, the last sorted catches with each slot's side, the setting, and the own talent part.
test("the Luremaster section", function()
    local text = made()
    assert(text:find("-- Luremaster --", 1, true), "the section:\n" .. text)
    assert(text:find("rank: unknown (source none)", 1, true), "no rank:\n" .. text)
    assert(text:find("setting luremasterWarning: true", 1, true), "the setting:\n" .. text)
    assert(text:find("talent part (own): none", 1, true), "the own part:\n" .. text)
    local equipped = ns.IsFishingPoleEquipped
    ns.IsFishingPoleEquipped = function() return true end
    traits = { configs = { [1187] = 4711 }, nodes = { [110293] = { activeRank = 1 } } }
    fire("TRAIT_CONFIG_LIST_UPDATED")
    temp_enchant = { enchantID = 265 }
    fish_cast({ { 13758, 2 } }, nil, nil, { 1 }) -- the talent has one extra at most: a merge here
    fish_cast({ { 13758, 1 }, { 8365, 1 } }, nil, nil, { 1, 1 }) -- and a later slot here
    text = made()
    assert(text:find("rank: 1 (source traits)", 1, true), "rank 1:\n" .. text)
    assert(text:find("pole enchant: 265, a lure", 1, true), "the lure:\n" .. text)
    assert(text:find("13758 x2 (source 1): base 1, talent 1", 1, true), "a merge:\n" .. text)
    assert(text:find("8365 x1 (source 1): talent", 1, true), "a talent slot:\n" .. text)
    local cell = catch_cell(5, 0, { [13758] = { 5, 5 } })
    cell.l = { ["1"] = { c = 4, i = { [8365] = { 1, 1 }, [13758] = { 0, 1 } } } }
    ns.db.shared.mine["1415:4:47"] = cell
    eq(ns.CatchDB.DescribeTalentData(), "talent part (own): rank 1 = 1 cells, 4 catches, 2 extra pieces", "the part")
    ns.db.shared.mine["1415:4:47"] = nil
    temp_enchant, ns.IsFishingPoleEquipped = nil, equipped
end)

-- The "Casts" section (specs/032-honest-misses FR-016): how Catch judged the last casts. Earlier tests of this file
-- cast already, so "none" (no judged cast yet) is not seen here.
test("the Casts section lists the judged casts, newest first", function()
    cut_cast()
    local section = assert(made():match("%-%- Casts %-%-\n(.-)\n\n"), "a Casts section")
    assert(section:find(("cast %d: cut, stop -25000 ms to the end"):format(ns.GetFishingCastID()), 1, true), section)
end)

test("the toggle key in a fight and what an owed restore waits for (spec 033)", function()
    local text = made()
    assert(text:find("toggle key in a fight: not bound", 1, true), "the mode off:\n" .. text)
    assert(not text:find("restore waits for", 1, true), "nothing owed, no wait line:\n" .. text)
    owe_gear()
    player_dead = true
    ns.Gear.Restore()
    text = made()
    assert(text:find("restore waits for: revival", 1, true), "the death's wait:\n" .. text)
    player_dead = false
    fire("PLAYER_UNGHOST")
    text = made()
    assert(not text:find("restore waits for", 1, true), "after the revival:\n" .. text)
end)

test("the toasts' place and the notice switches (spec 034)", function()
    local text = made()
    assert(text:find("toasts place: default", 1, true), "the default place:\n" .. text)
    for _, key in ipairs({ "toasts", "missToasts", "trophyToasts", "warningSound" }) do
        assert(text:find("\n  " .. key .. " = ", 1, true), "the switch " .. key .. ":\n" .. text)
    end
    ns.db.toastPos = { "TOP", "TOP", 10, -200 }
    text = made()
    ns.db.toastPos = nil
    assert(text:find("toasts place: TOP TOP 10 -200", 1, true), "the saved place:\n" .. text)
    ns.db.toastPos = "x" -- a value of another shape is shown as it is (review round 1), not as "default"
    text = made()
    ns.db.toastPos = nil
    assert(text:find("toasts place: x", 1, true), "the saved value:\n" .. text)
end)

test("the auction house's Fish tab: on, off, hidden by Auctionator's prices, made (spec 038)", function()
    local function line()
        return assert(made():match("\n  (auction tab: [^\n]*)"), "the line in the report")
    end
    eq(line(), "auction tab: on", "on by default, not made before the auction house opens")
    ns.db.settings.auctionTab = false
    eq(line(), "auction tab: off", "off")
    ns.db.settings.auctionTab = true
    open_auction_house()
    advance(0)
    eq(line(), "auction tab: on, made", "made at the first opening")
    local usesAuctionator = ns.Prices.UsesAuctionator
    ns.Prices.UsesAuctionator = function() return true end
    local text = line()
    ns.Prices.UsesAuctionator = usesAuctionator
    eq(text, "auction tab: hidden (Auctionator), made", "hidden by Auctionator's prices")
    close_auction_house()
    eq(made():find("auction button place", 1, true), nil, "no line of the first design")
end)

-- The "Catch value" section (specs/035-catch-receipt, FR-019): the snapshot of the old catches and the open catches.
local function receipt_section()
    local text = made()
    assert(text:find("%-%- Auction prices %-%-\n.-%-%- Catch value %-%-\n.-%-%- Auction scan %-%-"),
        "between Auction prices and Auction scan:\n" .. text)
    return assert(text:match("%-%- Catch value %-%-\n(.-)\n\n"), "a Catch value section:\n" .. text)
end

test("the Catch value section of a character without catches: nothing to value, nothing open", function()
    local receipt = ns.charDB.receipt
    local open = receipt.open -- the casts of the tests above left open catches
    receipt.open = {}
    local section = receipt_section()
    receipt.open = open
    assert(section:find("snapshot: not needed", 1, true), section)
    assert(section:find("open: none", 1, true), section)
    assert(not section:find("waiting for item data", 1, true), section)
    assert(not section:find("unknown items", 1, true), section)
end)

test("the Catch value section: the open groups, the unknown items among them, the snapshot's states", function()
    local receipt = ns.charDB.receipt
    local saved = { snapshot = receipt.snapshot, open = receipt.open, missing = receipt.missing }
    receipt.open = {
        { i = 6291, z = "1:", d = 0, s = 0, n = 2, v = 20, tn = 0, tv = 0, t = time() - 25 * 3600 },
        { i = 19808, z = "1:", d = 0, s = 0, n = 3, v = 0, tn = 0, tv = 0, t = time(), u = true },
    }
    receipt.missing = { 19808, 19809 }
    receipt.snapshot = os.time({ year = 2026, month = 12, day = 2, hour = 10, min = 30 })
    local section = receipt_section()
    assert(section:find("snapshot: done 2026-12-02 10:30", 1, true), section)
    assert(section:find("waiting for item data: 19808, 19809", 1, true), section)
    assert(section:find("open: 2 groups, 5 pieces, oldest 1 d 1 h", 1, true), section)
    assert(section:find("of them unknown items: 1", 1, true), section)

    receipt.snapshot = "pending"
    local total = ns.Stats.GetTotal()
    total.unpriced = { [6291] = 4, [19808] = 1 }
    item_info_missing[19808] = true
    section = receipt_section()
    item_info_missing[19808] = nil
    total.unpriced = nil
    receipt.snapshot, receipt.open, receipt.missing = saved.snapshot, saved.open, saved.missing
    assert(section:find("snapshot: pending, 1 items wait for their data", 1, true), section)
end)

-- Spec 044 (FR-031): what the background jobs and the longest event cost. The jobs of this file's login and casts are
-- in it, so the test adds its own.
test("the Background work section: the jobs' numbers and nothing of the player's", function()
    local function section()
        return assert(made():match("%-%- Background work %-%-\n(.-)\n\n"), "a Background work section")
    end
    local text = section()
    assert(text:find("limit: 3 ms a frame", 1, true), text)
    assert(not text:find("test job", 1, true), "a job that never ran has no line")
    assert(not text:find("over the limit", 1, true), "no clock, no line of the frames")
    ns.Work.Run("test job", function() return false end)
    advance(0)
    text = section()
    assert(text:find("  test job: 1 runs, 1 chunks, not measured", 1, true), text)
    profile_ms = 0
    ns.Work.Run("test job", function() profile_ms = profile_ms + 4.5 end)
    advance(0)
    fire("ZONE_CHANGED")
    text = section()
    profile_ms = nil
    assert(text:find("  test job: 2 runs, 2 chunks, 4.5 ms of work, longest chunk 4.50 ms", 1, true), text)
    assert(text:find("  frames over the limit by one chunk: 1 (worst 4.50 ms, test job)", 1, true), text)
    for line in text:gmatch("[^\n]+") do
        assert(line:find("^  limit: 3 ms a frame$") or line:find("^  [%l%d ]+: %d+ runs, %d+ chunks, ")
            or line:find("^  frames over the limit by one chunk: %d+")
            or line:find("^  longest event: [%u_]+ [%d.]+ ms$"),
            "a line of its kinds only: " .. line)
    end
end)
