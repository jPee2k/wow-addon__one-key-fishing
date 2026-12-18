-- Pools/Hover.lua: the object under the mouse while fishing becomes a hover of pool kinds (spec 040, research R3, R4).

player_map_id = 1446 -- Tanaris
player_map_position = { 0.6747, 0.2111 }
map_world_sizes[1446] = { 6900, 4600 }
player_facing = 5.130
load_addon()

local P = ns.Pools.private
local OILY = "Oily Blackmouth School"

local function Cursor(text, kind)
    world_cursor = { type = kind or 4, lines = { { leftText = text } } }
end

local function Clear()
    P.ClearHover()
    world_cursor, mouse_foci, mouselooking, soft_target_name = nil, nil, nil, nil
    player_map_position = { 0.6747, 0.2111 }
    player_facing = 5.130
    in_combat = false
end

enter_fishing_mode()

test("a pool name under the mouse makes a hover of the zone's kinds", function()
    Clear()
    Cursor(OILY)
    P.Read()
    local hover = P.Hover()
    assert(hover, "a hover")
    eq(#hover.ids, 1, "Tanaris has one Oily Blackmouth School")
    eq(hover.ids[1], 180750)
    eq(hover.mapID, 1446)
    eq(hover.time, GetTime())
    eq(hover.name, OILY)
end)

test("the world under the mouse: GetMouseFoci gives no frame (the game, 2026-12-18) or WorldFrame alone", function()
    Clear()
    Cursor(OILY)
    mouse_foci = {}
    P.Read()
    assert(P.Hover(), "no frame")
    Clear()
    Cursor(OILY)
    mouse_foci = { WorldFrame }
    P.Read()
    assert(P.Hover(), "WorldFrame")
end)

test("the name is matched folded", function()
    Clear()
    Cursor("oily BLACKMOUTH school")
    P.Read()
    assert(P.Hover(), "a hover")
end)

test("a name outside the zone's kinds keeps every kind", function()
    Clear()
    Cursor("Sagefish School") -- 180656, 180663: neither in Tanaris
    P.Read()
    same(P.Hover().ids, { 180656, 180663 })
end)

test("no hover over a frame of the UI, while mouselooking, for another tooltip type or a secret text", function()
    Clear()
    Cursor(OILY)
    mouse_foci = { { name = "SomeFrame" } }
    P.Read()
    eq(P.Hover(), nil, "a frame")
    mouse_foci = nil
    mouselooking = true
    P.Read()
    eq(P.Hover(), nil, "mouselooking")
    mouselooking = nil
    Cursor(OILY, 0)
    P.Read()
    eq(P.Hover(), nil, "an item tooltip")
    Cursor(OILY)
    secret_values[OILY] = true
    P.Read()
    secret_values[OILY] = nil
    eq(P.Hover(), nil, "a secret text")
end)

test("the bobber's name is no hover", function()
    Clear()
    Cursor(OILY)
    soft_target_name = OILY
    P.Read()
    eq(P.Hover(), nil)
end)

test("no hover in a fight or with fishing mode off", function()
    Clear()
    Cursor(OILY)
    in_combat = true
    P.Read()
    eq(P.Hover(), nil, "a fight")
    in_combat = false
    ns.Mode.Exit()
    P.Read()
    eq(P.Hover(), nil, "fishing mode off")
    enter_fishing_mode()
end)

test("the hover ends after 60 seconds", function()
    Clear()
    Cursor(OILY)
    P.Read()
    world_cursor = nil
    advance(59)
    assert(P.Hover(), "still there")
    advance(2)
    eq(P.Hover(), nil)
end)

test("the hover ends on a move of more than 5 yards and a turn of more than 20 degrees", function()
    Clear()
    Cursor(OILY)
    P.Read()
    world_cursor = nil
    player_map_position = { 0.6747 + 4 / 6900, 0.2111 }
    assert(P.Hover(), "4 yards")
    player_map_position = { 0.6747 + 6 / 6900, 0.2111 }
    eq(P.Hover(), nil, "6 yards")
    Clear()
    Cursor(OILY)
    P.Read()
    world_cursor = nil
    player_facing = 5.130 + math.rad(19)
    assert(P.Hover(), "19 degrees")
    player_facing = 5.130 - math.rad(21)
    eq(P.Hover(), nil, "21 degrees")
end)

test("without a facing the turn is not checked", function()
    Clear()
    player_facing = nil
    Cursor(OILY)
    P.Read()
    player_facing = 1
    assert(P.Hover())
end)

test("a new pool read replaces the hover", function()
    Clear()
    Cursor(OILY)
    P.Read()
    Cursor("Stonescale Eel Swarm")
    P.Read()
    same(P.Hover().ids, { 180712 })
end)

test("an unknown name is kept as a candidate", function()
    Clear()
    Cursor("Rickety Crate")
    P.Read()
    eq(P.Hover(), nil)
    eq(P.unknownNames[ns.FoldCase("Rickety Crate")].name, "Rickety Crate")
end)

test("an enGB client finds the enUS name, a ptPT client the ptBR one", function()
    Clear()
    with({ { _G, "CLIENT_LOCALE", "enGB" } }, function()
        Cursor(OILY)
        P.Read()
        assert(P.Hover(), "enGB")
    end)
    Clear()
    local name = ns.GameData.PoolNames[180750].ptBR
    with({ { _G, "CLIENT_LOCALE", "ptPT" } }, function()
        Cursor(name)
        P.Read()
        assert(P.Hover(), "ptPT")
    end)
end)

test("the poll runs only while fishing mode is on", function()
    Clear()
    Cursor(OILY)
    tick(P.poller, 0.3)
    assert(P.Hover(), "polled")
    ns.Mode.Exit()
    eq(P.poller.shown, false)
    enter_fishing_mode()
    eq(P.poller.shown, true)
end)

test("a fishing bobber's name, once seen as the own bobber, is never a candidate (another player's bobber)", function()
    Clear()
    P.ClearHover()
    soft_target_guid, soft_target_name = "GameObject-0-1-2-3-35591-0", "Fishing Bobber"
    Cursor("Something Else")
    P.Read() -- the own bobber under the soft target: its name is learned as the bobber's
    soft_target_guid, soft_target_name = nil, nil
    Cursor("Fishing Bobber") -- another player's bobber, the own soft target elsewhere
    P.Read()
    eq(P.unknownNames[ns.FoldCase("Fishing Bobber")], nil, "no candidate")
    eq(P.UnknownHover() and P.UnknownHover().name, "Something Else", "no unknown hover of it")
end)
