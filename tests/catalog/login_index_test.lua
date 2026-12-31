-- Catalog.lua (specs/044-performance, FR-012): the default index is prepared at the login only for the tooltips that
-- show chances; with them off, the first reader builds it, and switching them on prepares it.

local FISH = 6291

local function Login(chances)
    forget_addon()
    OneKeyFishingCharDB = {}
    OneKeyFishingDB = { shareNotice = true, shareNoticeChannel = true, settings = { tooltipChances = chances } }
    load_addon(function()
        ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {
            ["1415:3:47"] = catch_cell(100, 0, { [FISH] = { 30, 30 } }) } }
    end)
end

local function Runs()
    local numbers = ns.Work.Numbers("catalog")
    return numbers and numbers.runs or 0
end

test("with the chances on, the index is ready before the first hover, once a session", function()
    Login(true)
    advance(9)
    eq(Runs(), 0, "not in the first seconds")
    advance(1)
    eq(Runs(), 1)
    enter_world(false, false)
    advance(20)
    eq(Runs(), 1, "a later loading screen starts nothing")
    eq(#ns.Catalog.TooltipLines(FISH), 1)
end)

test("with the chances off, nothing is built until a reader asks", function()
    Login(false)
    advance(60)
    eq(Runs(), 0)
    eq(select(2, ns.Catalog.Items(ns.Catalog.DefaultFilter())), "building")
    advance(0)
    eq(select(2, ns.Catalog.Items(ns.Catalog.DefaultFilter())), "ready", "a window")
    Login(false)
    eq(ns.Catalog.TooltipLines(FISH), nil, "a tooltip")
    advance(0)
    eq(#ns.Catalog.TooltipLines(FISH), 1)
end)

test("switching the chances on starts the build", function()
    Login(false)
    advance(60)
    ns.Fire("SETTINGS_CHANGED", "tooltipChances")
    eq(Runs(), 0, "still off")
    ns.db.settings.tooltipChances = true
    ns.Fire("SETTINGS_CHANGED", "tooltipChances")
    eq(Runs(), 1)
    advance(0)
    ns.Fire("SETTINGS_CHANGED", "tooltipChances")
    eq(Runs(), 1, "ready already")
end)
