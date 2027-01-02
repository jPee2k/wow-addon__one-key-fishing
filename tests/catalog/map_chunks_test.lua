-- Catalog.lua (spec 044): the view of a map with many catches is made in several chunks of the job "catalog"; a tooltip
-- meanwhile shows the lines it had, a window gets the whole answer at once. The tests share one login, in order.

local FISH, TROUT = 6291, 6303
item_names[FISH], item_names[TROUT] = "Fish", "Trout"

player_map_id, player_map_position, fishing_rank = 1415, { 0.43, 0.78 }, 230
load_addon(function()
    local cells = {}
    for n = 0, 99 do
        cells[("1415:3:%02d"):format(n)] = catch_cell(30, 1, { [FISH] = { 20, 20 }, [TROUT] = { 10, 10 } })
    end
    cells["1416:3:47"] = catch_cell(60, 0, { [FISH] = { 60, 60 } })
    ns.SeedData = { epoch = 1, absorbed = {}, resets = {}, cells = cells }
end)
fish_cast({ { FISH, 1 }, { TROUT, 1 } }) -- later catches of these move one map only

local Catalog, CatchDB, Work = ns.Catalog, ns.CatchDB, ns.Work
local ALL = Catalog.DefaultFilter()
Catalog.Items(ALL)
advance(0)

local function Lines(itemID)
    local out = {}
    for _, line in ipairs(Catalog.TooltipLines(itemID) or {}) do
        table.insert(out, line.zone .. " " .. line.right)
    end
    return table.concat(out, "; ")
end

-- The catches of the item on the map in the index, as it stands for a window.
local function Catches(itemID)
    for _, place in ipairs(Catalog.Places(itemID, ALL)) do
        if place.mapID == 1415 then
            return place.catches
        end
    end
end

-- Many catches at once, so the chance in the tooltip moves.
local function Haul()
    for _ = 1, 60 do
        fish_cast({ { TROUT, 1 } })
    end
end

test("after a catch the map is renewed in several chunks, the old lines stand until the last", function()
    local before = Lines(TROUT)
    Haul()
    eq(Lines(TROUT), before, "the lines from before")
    local queryMap, views, frames = CatchDB.QueryMap, 0, 0
    with({ { CatchDB, "QueryMap", function(...)
        views = views + 1
        return queryMap(...)
    end } }, function()
        while Work.IsActive("catalog") do
            eq(Lines(TROUT), before, "still, in frame " .. frames)
            eq(views, 0, "no view before the walk's end")
            run_frame()
            frames = frames + 1
            assert(frames < 50, "the job never ends")
        end
    end)
    assert(frames >= 3, "cut into chunks: " .. frames)
    eq(views, 1, "one view")
    assert(Lines(TROUT) ~= before, "the fresh lines")
    eq(Work.IsActive("catalog"), false, "nothing more to do")
end)

test("a window's read in the middle of the walk is whole at once", function()
    local before = Catches(TROUT)
    fish_cast({ { TROUT, 1 } })
    Lines(TROUT)
    run_frame()
    eq(Work.IsActive("catalog"), true, "in the middle")
    eq(Catches(TROUT), before + 1)
    eq(Work.IsActive("catalog"), false)
end)

test("a catch in the middle of the walk is in its result", function()
    local before = Catches(TROUT)
    fish_cast({ { TROUT, 1 } })
    Lines(TROUT)
    run_frame()
    fish_cast({ { TROUT, 1 } })
    for _ = 1, 50 do
        run_frame()
    end
    eq(Work.IsActive("catalog"), false)
    eq(Catches(TROUT), before + 2)
end)

test("data that changes every frame does not keep the job going", function()
    fish_cast({ { TROUT, 1 } })
    Lines(TROUT)
    local frames = 0
    while Work.IsActive("catalog") do
        run_frame()
        ns.Fire("SHARED_DATA_CHANGED")
        frames = frames + 1
        assert(frames < 20, "it never ends")
    end
    eq(Catalog.State(ALL), "ready")
end)

test("an error in the middle of a walk leaves nothing waiting", function()
    local before = Catches(TROUT)
    fish_cast({ { TROUT, 1 } })
    Lines(TROUT)
    run_frame()
    with({ { CatchDB, "StepWalk", function() error("not foreseen") end } }, function()
        run_frame()
        eq(#take_errors(), 1)
    end)
    eq(Work.IsActive("catalog"), false)
    Lines(TROUT)
    eq(Work.IsActive("catalog"), true, "the next request builds it")
    advance(0)
    eq(Catches(TROUT), before + 1)
end)
