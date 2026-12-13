-- UI/Toast.lua: one style, three colours (specs/034-notification-settings US3, FR-009; contract T1, T2): yellow the
-- default, green a gain, red a warning. The colour is read back from the shown line (the stub's textColor).

local FISH, T1 = 6291, 6292
player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon()

local L = ns.L
local total = select(2, ns.Catalog.TrophyCount())
ns.db.settings.missToasts, ns.db.settings.trophyToasts = true, true -- every notice shown
local YELLOW, GREEN, RED = "1 0.82 0", "0.1 1 0.1", "1 0.125 0.125"

local function link(itemID)
    return ("|cffffffff|Hitem:%d::::::::|h[Item %d]|h|r"):format(itemID, itemID)
end

local function color(text)
    local line = assert(find_frame(text), "a toast line: " .. text)
    local c = line.textColor
    return c[1] .. " " .. c[2] .. " " .. c[3]
end

test("yellow: the catch, the miss and the map pin set", function()
    fish_cast({ { FISH, 1 } })
    eq(color(L["Caught: %s"]:format(link(FISH))), YELLOW, "the catch")
    fish_cast(nil)
    eq(color(L["Nothing caught"]), YELLOW, "the miss")
    ns.Fire("MAP_PIN_SET", "Here")
    eq(color(L["Map pin: %s. Open the world map to see it."]:format("Here")), YELLOW, "the pin set")
end)

test("green: a new trophy and a rank that can be learned", function()
    fish_cast({ { T1, 1 } })
    eq(color(L["New trophy: %s (%d/%d)"]:format(link(T1), 1, total)), GREEN, "the trophy")
    ns.Fire("SKILL_WARNING", "can learn", false)
    eq(color("can learn"), GREEN, "the rank")
end)

test("red: the cap, the camp bonus, Luremaster and the refused pin", function()
    ns.Fire("SKILL_WARNING", "capped", true)
    eq(color("capped"), RED, "the cap")
    ns.Fire("CAMP_BONUS_WARNING", L["The Fishing Rack bonus ends in 5 minutes."])
    eq(color(L["The Fishing Rack bonus ends in 5 minutes."]), RED, "the camp bonus ends")
    ns.Fire("CAMP_BONUS_WARNING", L["The Fishing Hut bonus has ended."])
    eq(color(L["The Fishing Hut bonus has ended."]), RED, "the camp bonus ended")
    local lure = L["Luremaster works only with a lure on the pole, and there is none in your bags."]
    ns.Fire("LURE_WARNING", lure)
    eq(color(lure), RED, "Luremaster")
    ns.Fire("MAP_PIN_SET", nil)
    eq(color(L["The game did not accept the map pin."]), RED, "the refused pin")
end)

test("a warning stays 10 s, a notice 3 s (the author's check of 2026-12-13)", function()
    ns.Fire("CAMP_BONUS_WARNING", "a long warning")
    local container = find_frame("a long warning").parent
    now = now + 11
    tick(container, 11) -- the earlier tests' lines are gone
    ns.Fire("MAP_PIN_SET", "There")
    ns.Fire("CAMP_BONUS_WARNING", "a long warning")
    local notice = find_frame(L["Map pin: %s. Open the world map to see it."]:format("There"))
    local warning = find_frame("a long warning")
    now = now + 5
    tick(container, 5)
    eq(notice.shown, false, "the notice gone after 3 s")
    eq(warning.shown, true, "the warning still up at 5 s")
    now = now + 5
    tick(container, 5)
    eq(warning.shown, false, "the warning gone at 10 s")
end)

-- The line's height above the container's bottom, from its last anchor.
local function height(line)
    return line.points[#line.points][5]
end

test("lines rise at one speed and stay apart; a warning keeps within the pool's height (review 2026-12-13)", function()
    ns.Fire("CAMP_BONUS_WARNING", "clear the pool")
    local container = find_frame("clear the pool").parent
    now = now + 11
    tick(container, 11)
    ns.Fire("CAMP_BONUS_WARNING", "a warning to read")
    local warning = find_frame("a warning to read")
    now = now + 1
    tick(container, 1)
    ns.Fire("MAP_PIN_SET", "Below")
    local notice = find_frame(L["Map pin: %s. Open the world map to see it."]:format("Below"))
    now = now + 2.5
    tick(container, 2.5)
    assert(height(warning) - height(notice) >= 18, "the newer line never catches up with the warning")
    for i = 1, 6 do
        ns.Fire("MAP_PIN_SET", "Spot " .. i)
        now = now + 1
        tick(container, 1)
    end
    eq(warning.shown, true, "the warning still up")
    assert(warning.offset <= 3 * 18, "at most three lines up, not pushed by every notice: " .. warning.offset)
end)
