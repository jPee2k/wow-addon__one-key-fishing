-- Pools/Hover.lua: the tip once per session (also in the chat) and the "pool nearby" notice once per spot and
-- session (spec 040, research R19), only with settings.poolNotices and out of a fight; the judgments do not depend on
-- them.

player_map_id = 1446
map_world_sizes[1446] = { 1000, 1000 }
player_map_position = { 0.5, 0.5 }
player_facing = 0 -- north: 15 yards ahead is 0.5, 0.485
fishing_rank = 300
load_addon()

local P = ns.Pools.private
local TIP = "Hover a fishing pool with the mouse before you cast: its catches are then counted apart."
ns.GameData.PoolSpots[1446] = { 500, 450, 2 ^ 17, 500, 300, 2 ^ 17 } -- 50 and 200 yards north
P.MarkPoint = function() end
P.Changed()

local notices, long = {}, {}
ns.On("POOL_NOTICE", function(text, isTip)
    table.insert(notices, text)
    table.insert(long, isTip == true)
end)

local function Hover(name)
    world_cursor = { type = 4, lines = { { leftText = name } } }
    P.Read()
    world_cursor = nil
end

local function Reset()
    notices, long = {}, {}
    P.ClearHover()
    if ns.Mode.IsActive() then
        ns.Mode.Exit()
    end
end

test("the tip shows once per session at the first fishing mode with a spot within 60 yards, and in the chat", function()
    Reset()
    player_map_position = { 0.5, 0.7 } -- 250 yards from the nearest spot
    enter_fishing_mode()
    eq(#notices, 0, "no spot near")
    Reset()
    local printed = {}
    player_map_position = { 0.5, 0.5 }
    with({ { ns, "Print", function(text) table.insert(printed, text) end } }, enter_fishing_mode)
    eq(notices[1], ns.L[TIP], "the tip")
    eq(long[1], true, "a tip: the long toast")
    eq(printed[#printed], ns.L[TIP], "the tip in the chat, once")
    eq(printed[#printed - 1] ~= ns.L[TIP], true)
    eq(ns.db.pools.tipShown, nil, "nothing saved: the next session shows it again")
    Reset()
    enter_fishing_mode()
    eq(#notices, 0, "once per session")
end)

test("the notice shows once per spot and session with the hovered name", function()
    Reset()
    enter_fishing_mode()
    Hover("Oily Blackmouth School")
    eq(notices[1], ns.L["Fishing pool nearby: %s"]:format("Oily Blackmouth School"))
    P.ClearHover()
    Hover("Oily Blackmouth School")
    eq(#notices, 1, "the same spot again")
    -- Far from any spot the 30-yard square is the key: one notice for it, none again there.
    P.ClearHover()
    player_map_position = { 0.1, 0.9 }
    Hover("Oily Blackmouth School")
    eq(#notices, 2, "a square of its own")
    P.ClearHover()
    Hover("Oily Blackmouth School")
    eq(#notices, 2, "the same square")
    player_map_position = { 0.5, 0.5 }
end)

test("nothing in a fight or with the switch off, and the judgments stay the same", function()
    Reset()
    P.ResetTip()
    ns.db.settings.poolNotices = false
    player_map_position = { 0.3, 0.3 }
    enter_fishing_mode()
    Hover("Oily Blackmouth School")
    eq(#notices, 0, "switch off")
    fish_cast({ { 6358, 1 } })
    eq(ns.Pools.CastJudgment(ns.GetFishingCastID()).how, "hover", "judged all the same")
    ns.db.settings.poolNotices = true
    in_combat = true
    P.CheckTip()
    eq(#notices, 0, "in a fight")
    in_combat = false
end)
