-- The check of a received record's cut counts (specs/032-honest-misses FR-012, research R5, data-model.md): u is a
-- count within the cell's misses; a part's u within its misses; the parts' u within the cell's; the rest's u within
-- the rest's misses.

local FISH = 6291

player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon()
local CatchDB = ns.CatchDB

-- A record of one cell at 1415:3:47: 10 catches, 6 misses, u and q.
local function check(u, q)
    local cell = catch_cell(10, 6, { [FISH] = { 10, 10 } })
    cell.u, cell.q = u, q
    return CatchDB.CheckRecord(prove({ id = "rrrrrrrr", epoch = 0, seq = 1,
        builds = { ["1.60.1"] = { ["1415:3:47"] = cell } } }))
end

local function part(c, m, u)
    return { c = c, m = m, u = u, i = c > 0 and { [FISH] = { c, c } } or {} }
end

test("valid cut counts pass; a cell without u passes", function()
    eq((check(nil)), true, "no u")
    eq((check(0)), true, "u = 0")
    eq((check(6)), true, "every miss cut")
    eq((check(3, { ["1"] = part(2, 4, 2) })), true, "a part with u")
    eq((check(nil, { ["1"] = part(2, 4) })), true, "a part without u")
end)

test("each broken rule is refused with its reason", function()
    local cases = {
        { -1, nil, "the cut casts do not fit the misses" },
        { 1.5, nil, "the cut casts do not fit the misses" },
        { "1", nil, "the cut casts do not fit the misses" },
        { 7, nil, "the cut casts do not fit the misses" },
        { 3, { ["1"] = part(2, 4, -1) }, "bonus part 1: the cut casts do not fit" },
        { 3, { ["1"] = part(2, 4, 5) }, "bonus part 1: the cut casts do not fit" },
        { 1, { ["1"] = part(2, 4, 2) }, "the bonus parts' cut casts do not fit the totals" },
        { nil, { ["1"] = part(2, 4, 1) }, "the bonus parts' cut casts do not fit the totals" },
        -- The rest: 6 - 4 = 2 misses outside the part, but 5 - 1 = 4 cut casts there.
        { 5, { ["1"] = part(2, 4, 1) }, "no bonus: the cut casts do not fit" },
    }
    for i, case in ipairs(cases) do
        local ok, reason = check(case[1], case[2])
        eq(ok, false, "case " .. i)
        eq(reason, "1415:3:47: " .. case[3], "reason " .. i)
    end
end)
