-- Fishing/, Catch/Stats.lua and UI/Indicator.lua (specs/044-performance, research R9): the events of the units around
-- the player are not heard; the player's act as before, also on a client whose frames know no unit events.

local EVENTS = { "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_STOP",
    "UNIT_SPELLCAST_INTERRUPTED", "UNIT_INVENTORY_CHANGED", "PLAYER_FLAGS_CHANGED" }
local SPELL = 7620

local starts, stops = 0, 0

local function Login()
    forget_addon()
    load_addon()
    enter_fishing_mode()
    advance(3)
    starts, stops = 0, 0
    ns.On("FISHING_CAST_START", function() starts = starts + 1 end)
    ns.On("FISHING_CAST_STOP", function() stops = stops + 1 end)
end

local function Cast(unit)
    channel_info = { "Fishing", nil, nil, GetTime() * 1000, GetTime() * 1000 + 30000, nil, nil, SPELL }
    fire("UNIT_SPELLCAST_CHANNEL_START", unit, "cast-1", SPELL)
    channel_info = nil
    fire("UNIT_SPELLCAST_CHANNEL_STOP", unit, "cast-1", SPELL)
end

local function CheckPlayer()
    Cast("target")
    eq(starts + stops, 0, "another unit's channel")
    Cast("player")
    eq(starts, 1)
    eq(stops, 1)
    local live = ns.Stats.GetLiveTime()
    advance(2)
    eq(ns.Stats.GetLiveTime(), live + 2, "the mode's time runs")
    with({ { _G, "UnitIsAFK", function() return true end } }, function()
        fire("PLAYER_FLAGS_CHANGED", "target")
        eq(ns.Stats.GetLiveTime(), live + 2)
        fire("PLAYER_FLAGS_CHANGED", "player")
        eq(ns.Stats.GetLiveTime(), 0, "away")
    end)
end

test("the events are registered for the player only", function()
    Login()
    for _, event in ipairs(EVENTS) do
        local heard = 0
        for _, frame in ipairs(frames) do
            local units = frame.events[event]
            if units then
                assert(type(units) == "table", event .. " is heard for every unit")
                same(units, { player = true }, event)
                heard = heard + 1
            end
        end
        eq(heard, 1, event)
    end
    CheckPlayer()
end)

test("on a client without unit events the handlers drop the other units", function()
    no_unit_events = true
    Login()
    CheckPlayer()
    no_unit_events = nil
end)
