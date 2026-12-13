-- Contest/Notices.lua (spec 025, research R11, R12): the first 40 Tastyfish of a contest gives the loud toast with the
-- rare sound and pins Riggle Bassbait once per contest, after a fight when 40 came in one; the automatic pin passes
-- `auto`, and UI/Toast.lua shows no "pin set" toast for it.

local TASTY = 19807
fishing_rank = 150
waypoint_maps[1434] = true
set_realm_clock(realm_epoch(2026, 12, 13, 14, 30))
local notices, pins = {}, {}
local function listen()
    ns.On("CONTEST_NOTICE", function(text, kind, sound)
        table.insert(notices, { text = text, kind = kind, sound = sound })
    end)
    ns.On("MAP_PIN_SET", function(name, auto) table.insert(pins, { name = name, auto = auto }) end)
end
load_addon(listen)
local L = ns.L

local function bags(count)
    bag_items[TASTY] = count
    fire("BAG_UPDATE_DELAYED")
end

local function reset()
    notices, pins, waypoint_sets = {}, {}, {}
    user_waypoint = nil
end

test("the first 40: the loud toast with the rare sound and the pin on Riggle", function()
    reset()
    bags(39)
    eq(#notices, 0, "nothing at 39")
    bags(40)
    eq(#notices, 1, "the toast")
    eq(notices[1].text, L["40 Speckled Tastyfish: bring them to Riggle Bassbait"], "its text")
    eq(notices[1].kind, "gain", "green")
    eq(notices[1].sound, "rare", "the rare sound")
    eq(#waypoint_sets, 1, "a pin")
    near(waypoint_sets[1].position.x, ns.GameData.Extravaganza.NPCS.riggle.x, "on Riggle")
    eq(pins[1].name, L["Riggle Bassbait"], "named")
    eq(pins[1].auto, true, "automatic")
    eq(find_frame(L["Map pin: %s. Open the world map to see it."]:format(L["Riggle Bassbait"])), nil, "no pin toast")
    eq(ns.charDB.contest.pinned, true, "pinned")
end)

test("39 then 40 again: no second pin, no second toast (FR-012: the first time)", function()
    reset()
    user_waypoint = nil -- the player removed the pin
    bags(39)
    bags(40)
    eq(#waypoint_sets, 0, "not pinned again")
    eq(#notices, 0, "not told again")
    eq(ns.charDB.contest.reached, true, "reached")
end)

test("pinned is kept across a /reload and reset by the next contest", function()
    login_with(OneKeyFishingDB, OneKeyFishingCharDB, false, true)
    listen()
    eq(ns.charDB.contest.pinned, true, "kept")
    set_realm_clock(realm_epoch(2026, 12, 20, 14, 30))
    reset()
    bag_items[TASTY] = 0
    fire("BAG_UPDATE_DELAYED")
    bags(40)
    eq(#waypoint_sets >= 1, true, "the next contest pins again")
end)

test("in a fight the pin waits for its end", function()
    set_realm_clock(realm_epoch(2026, 12, 27, 14, 30))
    reset()
    bags(0)
    in_combat = true
    bags(40)
    eq(#waypoint_sets, 0, "not in the fight")
    in_combat = false
    fire("PLAYER_REGEN_ENABLED")
    eq(#waypoint_sets >= 1, true, "after it")
end)

test("a pin owed from a fight is saved: a /reload in it still pins at the next check (review 2026-12-11)", function()
    set_realm_clock(realm_epoch(2027, 1, 10, 14, 30))
    reset()
    bags(0)
    in_combat = true
    bags(40)
    eq(ns.charDB.contest.pinOwed, true, "saved with the character")
    in_combat = false -- the /reload drops the fight's end; the login's check comes after it
    ns.Contest.Check()
    eq(#waypoint_sets >= 1, true, "pinned at the check")
    eq(ns.charDB.contest.pinOwed, nil, "paid")
end)

test("contestPin off: the toast without the pin; the main switch off: neither", function()
    local settings = ns.db.settings
    set_realm_clock(realm_epoch(2027, 1, 3, 14, 30))
    reset()
    bags(0)
    settings.contestPin = false
    notices = {}
    bags(40)
    eq(#waypoint_sets, 0, "no pin")
    eq(#notices >= 1, true, "the toast")
    settings.contestPin, settings.contestHelper = true, false
    set_realm_clock(realm_epoch(2027, 1, 10, 14, 30))
    reset()
    bags(0)
    notices = {}
    bags(40)
    eq(#notices, 0, "no toast")
    eq(#waypoint_sets, 0, "no pin")
    settings.contestHelper = true
end)

test("after the win: 40 again (fish kept for Jang) gives nothing (review 2026-12-11)", function()
    set_realm_clock(realm_epoch(2027, 1, 17, 14, 30))
    reset()
    bags(0)
    fire("QUEST_TURNED_IN", ns.GameData.Extravaganza.QUEST)
    notices = {}
    bags(40)
    eq(#notices, 0, "no toast")
    eq(#waypoint_sets, 0, "no pin")
end)

test("a refused automatic pin stays silent too (review 2026-12-11)", function()
    set_realm_clock(realm_epoch(2027, 1, 24, 14, 30))
    reset()
    bags(0)
    waypoint_result = false
    bags(40)
    eq(pins[1].name, nil, "refused")
    eq(pins[1].auto, true, "still automatic")
    eq(find_frame(L["The game did not accept the map pin."]), nil, "no refusal toast for a click never made")
    waypoint_result = nil
end)

test("40 outside a contest gives nothing", function()
    set_realm_clock(realm_epoch(2027, 1, 12, 10, 0))
    reset()
    bags(0)
    notices = {}
    bags(40)
    eq(#notices, 0, "nothing")
end)
