-- UI/Toast.lua and Fishing/Sound.lua hear CONTEST_NOTICE (spec 025, research R12): the toast in the kind's colour,
-- the warning sound for the warning kind or sound == "warning" (by its switch), the rare sound for sound == "rare"
-- only in fishing mode with the fishing sounds on; shown with catch notifications off; and the automatic pin
-- (MAP_PIN_SET with true) shows no "pin set" toast.

load_addon()
local L = ns.L
local YELLOW, GREEN, RED = "1 0.82 0", "0.1 1 0.1", "1 0.125 0.125"

local function color(text)
    local line = assert(find_frame(text), "a toast line: " .. text)
    local c = line.textColor
    return c[1] .. " " .. c[2] .. " " .. c[3]
end

local function rare_played()
    for _, name in ipairs(sounds_played()) do
        if name == "rare.ogg" then
            return true
        end
    end
    return false
end

test("each kind in its colour", function()
    ns.Fire("CONTEST_NOTICE", "contest default", "default")
    eq(color("contest default"), YELLOW, "default")
    ns.Fire("CONTEST_NOTICE", "contest gain", "gain")
    eq(color("contest gain"), GREEN, "gain")
    ns.Fire("CONTEST_NOTICE", "contest warning", "warning")
    eq(color("contest warning"), RED, "warning")
end)

test("shown with catch notifications off (FR-013)", function()
    ns.db.settings.toasts, ns.db.settings.missToasts, ns.db.settings.trophyToasts = false, false, false
    ns.Fire("CONTEST_NOTICE", "rare fish", "gain")
    eq(color("rare fish"), GREEN, "the toast")
    ns.Fire("CONTEST_NOTICE", "threshold", "warning")
    eq(color("threshold"), RED, "the warning")
    ns.db.settings.toasts, ns.db.settings.missToasts, ns.db.settings.trophyToasts = true, true, true
end)

test("the warning sound: the warning kind and sound == warning, by its switch", function()
    ns.Sound.SetWarningEnabled(true)
    sound_kits = {}
    ns.Fire("CONTEST_NOTICE", "five minutes", "warning")
    eq(#sound_kits, 1, "the warning kind plays it")
    advance(2) -- the warning sound plays once a second at most
    ns.Fire("CONTEST_NOTICE", "you won", "gain", "warning")
    eq(#sound_kits, 2, "a gain asking for the warning sound plays it")
    advance(2)
    ns.Fire("CONTEST_NOTICE", "plain", "default")
    ns.Fire("CONTEST_NOTICE", "good", "gain")
    eq(#sound_kits, 2, "nothing for the others")
    ns.Sound.SetWarningEnabled(false)
    ns.Fire("CONTEST_NOTICE", "silent", "warning")
    eq(#sound_kits, 2, "silent with the switch off")
end)

test("the rare sound: only in fishing mode with the fishing sounds on", function()
    ns.Fire("CONTEST_NOTICE", "forty", "gain", "rare")
    advance(1)
    eq(rare_played(), false, "fishing sounds off")
    ns.Sound.SetEnabled(true)
    ns.Fire("CONTEST_NOTICE", "forty", "gain", "rare")
    advance(1)
    eq(rare_played(), false, "not in fishing mode")
    enter_fishing_mode()
    ns.Fire("CONTEST_NOTICE", "forty", "gain", "rare")
    advance(1)
    eq(rare_played(), true, "in fishing mode")
    sound_calls = {}
    ns.Fire("CONTEST_NOTICE", "no sound asked", "gain")
    advance(1)
    eq(rare_played(), false, "nothing without the sound")
    ns.Mode.Exit()
    ns.Sound.SetEnabled(false)
end)

test("a rare fish's notice and its catch's own rare sound play once a cast (review 2026-12-11)", function()
    ns.Sound.SetEnabled(true)
    enter_fishing_mode()
    sound_calls = {}
    local trophy = { link = "[Trophy]", itemID = 6295, quantity = 1, quality = 2 }
    ns.Fire("FISH_CAUGHT", { trophy }, 41) -- the catch's own rare sound (Uncommon)
    ns.Fire("CONTEST_NOTICE", "rare fish", "gain", "rare", 41)
    advance(1)
    local count = 0
    for _, name in ipairs(sounds_played()) do
        count = count + (name == "rare.ogg" and 1 or 0)
    end
    eq(count, 1, "one rare sound")
    ns.Mode.Exit()
    ns.Sound.SetEnabled(false)
end)

test("the automatic pin shows no toast; a click's pin and a refusal still do", function()
    ns.Fire("MAP_PIN_SET", "Riggle Bassbait", true)
    eq(find_frame(L["Map pin: %s. Open the world map to see it."]:format("Riggle Bassbait")), nil, "no toast")
    ns.Fire("MAP_PIN_SET", "A spot")
    eq(color(L["Map pin: %s. Open the world map to see it."]:format("A spot")), YELLOW, "a click's pin")
    ns.Fire("MAP_PIN_SET", nil)
    eq(color(L["The game did not accept the map pin."]), RED, "a refusal")
end)
