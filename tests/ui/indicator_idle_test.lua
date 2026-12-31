-- UI/Indicator.lua and Contest/Schedule.lua (specs/044-performance, research R6, R9, R10): one update for a frame's
-- events, the cast bar without a question per frame, the contest worked out once a second, and nothing outside fishing
-- mode.

set_realm_clock(realm_epoch(2026, 12, 13, 14, 30))
fishing_rank = 150
load_addon()
advance(5)
local SPELL = 7620
local settings = ns.db.settings
settings.indicator, settings.sessionTimer = true, true

local updates = 0
local icon -- the indicator's frame
for _, frame in ipairs(frames) do
    if frame.contest1 then
        icon = frame
    end
end

-- Every full update asks the key what it does next.
local resolve = ns.Action.Resolve
ns.Action.Resolve = function(...)
    updates = updates + 1
    return resolve(...)
end

local function Events()
    fire("BAG_UPDATE_DELAYED")
    fire("LOOT_READY")
    fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
    fire("UNIT_INVENTORY_CHANGED", "player")
    fire("SKILL_LINES_CHANGED")
    ns.Fire("ACTION_STATE")
    ns.Fire("LURE_READY")
end

test("outside fishing mode the events arm no timer and look at nothing", function()
    local before = #timers
    updates = 0
    fire("BAG_UPDATE_DELAYED")
    fire("LOOT_READY")
    fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
    fire("UNIT_INVENTORY_CHANGED", "player")
    ns.Fire("ACTION_STATE")
    ns.Fire("LURE_READY")
    eq(#timers, before)
    eq(updates, 0)
    eq(icon:IsShown(), false)
end)

test("in fishing mode a frame's events are one update; the mode and a setting update at once", function()
    enter_fishing_mode()
    eq(icon:IsShown(), true, "at once")
    advance(5)
    updates = 0
    Events()
    eq(updates, 0)
    run_frame()
    eq(updates, 1)
    advance(2)
    Events()
    updates = 0
    ns.Fire("SETTINGS_CHANGED", "indicator")
    eq(updates, 1, "at once")
    run_frame()
    eq(updates, 1, "the waiting one has nothing left")
    advance(2)
end)

test("the cast bar asks for the channel at its start and its update only", function()
    local bar
    for _, frame in ipairs(frames) do
        if frame.parent == icon and frame.text and type(frame.text) == "table" and frame.scripts.OnUpdate then
            bar = frame
        end
    end
    assert(bar, "the bar")
    local now = GetTime() * 1000
    channel_info = { "Fishing", nil, nil, now, now + 30000, nil, nil, SPELL }
    fire("UNIT_SPELLCAST_CHANNEL_START", "player", "cast-1", SPELL)
    run_frame()
    eq(bar:IsShown(), true)
    tick(bar, 0.02)
    eq(bar.text.text, "30")
    local asked, info = 0, UnitChannelInfo
    UnitChannelInfo = function(...)
        asked = asked + 1
        return info(...)
    end
    local written, set = 0, bar.text.SetFormattedText
    bar.text.SetFormattedText = function(...)
        written = written + 1
        return set(...)
    end
    for _ = 1, 10 do
        tick(bar, 0.02)
    end
    eq(asked, 0)
    eq(written, 0, "the same second")
    channel_info[5] = now + 20000
    fire("UNIT_SPELLCAST_CHANNEL_UPDATE", "player", "cast-1", SPELL)
    tick(bar, 0.02)
    eq(bar.text.text, "20")
    eq(written, 1)
    UnitChannelInfo = info
    channel_info = nil
    fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "cast-1", SPELL)
    run_frame()
    eq(bar:IsShown(), false)
    now = GetTime() * 1000
    channel_info = { "Fishing", nil, nil, now, now + 25000, nil, nil, SPELL }
    fire("UNIT_SPELLCAST_CHANNEL_START", "player", "cast-2", SPELL)
    run_frame()
    tick(bar, 0.02)
    eq(bar.text.text, "25", "the next cast's")
    channel_info = nil
    fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "cast-2", SPELL)
end)

test("the contest is one table a second; another moment, offset or second gives its own", function()
    local contest = ns.Contest.Current()
    assert(ns.Contest.Current() == contest)
    assert(ns.Contest.Current(contest.now) ~= contest, "an explicit moment")
    eq(ns.Contest.Current(contest.start - 60).phase, "before")
    assert(ns.Contest.Current() == contest)
    local calendar = C_DateAndTime.GetCurrentCalendarTime
    with({ { C_DateAndTime, "GetCurrentCalendarTime", function()
        local wall = calendar()
        wall.hour = wall.hour - 1
        return wall
    end } }, function()
        assert(ns.Contest.Current() ~= contest, "another offset")
        eq(ns.Contest.Current().start, contest.start + 3600)
    end)
end)

test("leaving fishing mode hides the indicator", function()
    OneKeyFishing_ToggleMode()
    eq(icon:IsShown(), false)
    local before = #timers
    Events()
    eq(icon:IsShown(), false)
    eq(#timers, before)
end)

-- Review round 1 of spec 044: outside the mode a closed loot window arms no update, so the mode's start owes one for
-- the container Bags.lua has not decided about yet (it waits a second after the window closed).
test("fishing mode turned on right after a loot window closed: the label follows the container's end", function()
    local current = ns.Action.Resolve
    local kind = "open"
    ns.Action.Resolve = function() return kind end
    fire("LOOT_CLOSED")
    enter_fishing_mode()
    local opening = icon.label.text
    kind = "cast"
    advance(1.5)
    local after = icon.label.text
    ns.Action.Resolve = current
    OneKeyFishing_ToggleMode()
    assert(opening ~= after, "still " .. tostring(opening))
end)
