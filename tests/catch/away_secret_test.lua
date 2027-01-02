-- Catch/Stats.lua: the away mark as a secret value (a battleground, seen 2027-01-02): entering fishing mode starts the
-- time as for a player who is here; a readable mark pauses it as before.

fishing_rank = 230
load_addon()
local Mode, Stats = ns.Mode, ns.Stats

local function Enter()
    Stats.ResetSession()
    enter_fishing_mode()
    eq(Mode.IsActive(), true, "the mode is on")
end

test("a secret answer raises no error and the time counts, whatever the mark is", function()
    for _, away in ipairs({ false, true }) do
        player_away = away
        with({ { secret_values, away, true } }, function()
            Enter()
            eq(#take_errors(), 0, "no error")
            advance(30)
            eq(Stats.GetSessionTime(), 30, "the time of the entry counts")
            fire("PLAYER_FLAGS_CHANGED", "player")
            advance(10)
            eq(Stats.GetSessionTime(), 40, "also after the flags changed")
            Mode.Toggle()
        end)
    end
end)

test("a readable mark pauses the time, its end goes on with it", function()
    player_away = false
    Enter()
    advance(20)
    player_away = true
    fire("PLAYER_FLAGS_CHANGED", "player")
    advance(100)
    eq(Stats.GetSessionTime(), 20, "paused")
    player_away = false
    fire("PLAYER_FLAGS_CHANGED", "player")
    advance(5)
    eq(Stats.GetSessionTime(), 25, "on again")
    Mode.Toggle()
end)
