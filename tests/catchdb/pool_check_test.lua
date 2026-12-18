-- The check of a received record's pool part with misses (spec 040, data-model.md, research R16): p.m within the
-- cell's misses, p.u within p.m and the cell's cut casts, open water's cut casts within its misses; an older part
-- without m passes.

local FISH = 6291

player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon()
local CatchDB = ns.CatchDB

-- A record of one cell at 1415:3:47: 10 catches, 6 misses (2 cut), and the pool part p.
local function check(p)
    local cell = catch_cell(10, 6, { [FISH] = { 10, 10 } })
    cell.u, cell.p = 2, p
    return CatchDB.CheckRecord(prove({ id = "rrrrrrrr", epoch = 0, seq = 1,
        builds = { ["1.60.1"] = { ["1415:3:47"] = cell } } }))
end

local function pool(m, u)
    return { c = 4, m = m, u = u, i = { [FISH] = { 4, 4 } } }
end

test("valid pool misses pass; an older part without m passes", function()
    eq((check(pool(nil))), true, "no m")
    eq((check(pool(0))), true, "m = 0")
    eq((check(pool(6, 2))), true, "every miss in the pool")
    eq((check(pool(3, 1))), true, "some")
    eq((check(pool(4, 0))), true, "open water: 2 misses, 2 cut")
end)

test("each broken rule is refused with its reason", function()
    local MISSES = "the pool part's misses do not fit the totals"
    local CUT = "the pool part's cut casts do not fit its misses"
    local cases = {
        { pool(7), MISSES }, -- p.m > m
        { pool(-1), MISSES },
        { pool(1.5), MISSES },
        { pool(2, 3), CUT }, -- p.u > p.m
        { pool(5, 3), CUT }, -- p.u > u
        { pool(5, 0), CUT }, -- open water: 1 miss, 2 cut casts
        { pool(nil, 1), CUT }, -- cut casts without misses
        { pool(6), CUT }, -- open water: no miss, 2 cut casts (an absent p.u counts as 0)
    }
    for i, case in ipairs(cases) do
        local ok, reason = check(case[1])
        eq(ok, false, "case " .. i)
        eq(reason, "1415:3:47: " .. case[2], "reason " .. i)
    end
end)
