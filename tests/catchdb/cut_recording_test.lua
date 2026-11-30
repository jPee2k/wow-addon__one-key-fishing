-- A cast cut short is written like a miss plus its cut count u (specs/032-honest-misses FR-009, data-model.md): m + 1
-- and u + 1, its time, position and subzone as a miss; under a camp bonus the part of its mask too. A miss writes no u.

local RACK = 1280341

player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon()

local KEY = "1415:3:47"

local function mine()
    return ns.db.shared.mine[KEY]
end

local function own()
    local shared = ns.db.shared
    return shared.records[shared.myID].builds["1.60.1"][KEY]
end

test("a miss writes no u", function()
    fish_cast(nil) -- no channel info: the end is unknown, a miss
    for name, cell in pairs({ mine = mine(), record = own() }) do
        eq(cell.m, 1, name .. " misses")
        eq(cell.u, nil, name .. " no u")
    end
end)

test("a cut cast: m + 1, u + 1, its time and position as a miss", function()
    local before = { t = own().t, px = own().px, n = own().c + own().m }
    cut_cast(5)
    for name, cell in pairs({ mine = mine(), record = own() }) do
        eq(cell.m, 2, name .. " misses")
        eq(cell.u, 1, name .. " cut casts")
    end
    eq(own().t, before.t + 5, "its 5 seconds")
    eq(own().px, before.px + 430, "its position")
    eq(own().c + own().m, before.n + 1, "one more cast")
end)

test("under the Rack the part of its mask gets m + 1 and u + 1", function()
    auras[RACK] = { expirationTime = GetTime() + 3000, duration = 3600 }
    fire("UNIT_AURA", "player")
    cut_cast()
    fish_cast(nil)
    for name, cell in pairs({ mine = mine(), record = own() }) do
        local part = assert(cell.q and cell.q["1"], name .. " has the part")
        eq(part.m, 2, name .. " part misses")
        eq(part.u, 1, name .. " part cut casts")
        eq(cell.u, 2, name .. " cell cut casts")
    end
    auras[RACK] = nil
    fire("UNIT_AURA", "player")
end)

test("the own record with u passes the record check", function()
    local shared = ns.db.shared
    local ok, reason = ns.CatchDB.CheckRecord(shared.records[shared.myID])
    eq(ok, true, tostring(reason))
end)
