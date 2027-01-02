-- CatchDB/CatchDB.lua WriteReport (specs/044-performance, research R8): the own record's problem report is built again
-- only when one of its inputs changed: the record, the error log, the unanswered auction items.

local FISH = 6291
OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
player_map_id, player_map_position, fishing_rank = 1415, { 0.43, 0.78 }, 230
load_addon()

local P = ns.CatchDB.private
local shared = ns.db.shared
local builds, build = 0, P.BuildReport
P.BuildReport = function()
    builds = builds + 1
    return build()
end

local STACK = "[Interface/AddOns/OneKeyFishing/Catch/Catch.lua]:10: in function 'x'"

-- The number of builds a settled cast makes, and the record's report after it.
local function Cast()
    builds = 0
    fish_cast({ { FISH, 1 } })
    advance(5)
    return builds, shared.records[shared.myID].r
end

local function Guard(...)
    local items = {}
    for _, itemID in ipairs({ ... }) do
        items[itemID] = 1
    end
    ns.db.scanGuard = { version = ns.version, items = items }
end

test("with nothing new the second cast builds nothing", function()
    eq((Cast()), 1, "the session's first")
    eq((Cast()), 0)
    eq((Cast()), 0)
end)

test("a new error and a repeated one build it again", function()
    ns.RecordEntry("ADDON_ACTION_BLOCKED", "Something()", STACK)
    local count, r = Cast()
    eq(count, 1)
    eq(r.e[1].n, 1)
    eq((Cast()), 0)
    ns.RecordEntry("ADDON_ACTION_BLOCKED", "Something()", STACK)
    count, r = Cast()
    eq(count, 1)
    eq(r.e[1].n, 2, "counted")
    ns.Safe("Context", error, "a Lua error")
    take_errors()
    eq((Cast()), 1)
    eq((Cast()), 0)
end)

test("a new unanswered item, and one item replaced by another, build it again", function()
    Guard(5)
    local count, r = Cast()
    eq(count, 1)
    same(r.u, { 5 })
    eq((Cast()), 0)
    Guard(6)
    count, r = Cast()
    eq(count, 1, "as many items, another one")
    same(r.u, { 6 })
    Guard(6)
    eq((Cast()), 0, "the same items in a new table")
end)

test("a roll builds it for the new record", function()
    local before = shared.records[shared.myID]
    P.Roll()
    local count, r = Cast()
    eq(count, 1)
    assert(shared.records[shared.myID] ~= before)
    same(r.u, { 6 })
end)
