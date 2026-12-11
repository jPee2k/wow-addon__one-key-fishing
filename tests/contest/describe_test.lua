-- Contest.Describe and /okf debug's "Contest" section (spec 025, contracts/contest.md "Debug"): the clock, the
-- contest's epochs and source, the phase, the calendar's answer, the switches, the saved state, the bags and the map.

fishing_rank = 150
local TASTY = 19807
set_realm_clock(realm_epoch(2026, 12, 13, 14, 30))
load_addon(function()
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = {}, contest = { map = 1434, grid = 50, squares = {
        [757] = { t = 80, p = 3 }, [758] = { t = 30, p = 1 },
    } } }
end)

local function find(lines, prefix)
    for _, line in ipairs(lines) do
        if line:sub(1, #prefix) == prefix then
            return line
        end
    end
end

test("the lines", function()
    bag_items[TASTY] = 12
    ns.Contest.Check()
    ns.charDB.contest.winners = 2
    local lines = ns.Contest.Describe()
    assert(find(lines, "clock: epoch "), "the clock")
    local contest = find(lines, "contest: id ")
    assert(contest and contest:find("from clock, phase on", 1, true), contest)
    assert(find(lines, "calendar: "), "the calendar's answer")
    eq(find(lines, "switches: "), nil, "the switches are the settings section's (Core/Debug.lua)")
    local char = find(lines, "character: ")
    assert(char and char:find("winners 2", 1, true), char)
    eq(find(lines, "tastyfish in the bags: "), "tastyfish in the bags: 12", "the bags")
    eq(find(lines, "map: "), "map: 2 squares, best 80", "the map")
end)

test("Describe reads the state and resets nothing", function()
    ns.charDB.contest.id = 1
    ns.Contest.Describe()
    eq(ns.charDB.contest.id, 1, "kept")
end)

test("the section in the report", function()
    local _, report = ns.Debug.Report()
    assert(report:find("-- Contest --", 1, true), "the section")
    assert(report:find("contest: id ", 1, true), "its lines")
end)

test("no clock: the line says so", function()
    realm_clock = nil
    eq(ns.Contest.Describe()[1], "clock: none", "no clock")
end)
