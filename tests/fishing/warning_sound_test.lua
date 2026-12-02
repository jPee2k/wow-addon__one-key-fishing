-- Fishing/Sound.lua and UI/Toast.lua: the warning sound (specs/034-notification-settings US3, FR-011 to FR-013;
-- contract S1-S3, G1): the game's sound kit 8959 with a red notice of an event, behind its own switch (off by
-- default), silent in a fight, once a second, in fishing mode or not, whatever the fishing sounds say.

load_addon()

local L = ns.L
local WARNING = 8959

local function warn()
    ns.Fire("CAMP_BONUS_WARNING", L["The Fishing Rack bonus ends in 5 minutes."])
end

test("the switch off (the default): no sound", function()
    eq(ns.Sound.IsWarningEnabled(), false, "off by default")
    sound_kits = {}
    warn()
    eq(#sound_kits, 0, "silent")
end)

test("the switch fires SETTINGS_CHANGED with its key", function()
    local changed
    ns.On("SETTINGS_CHANGED", function(key) changed = key end)
    ns.Sound.SetWarningEnabled(true)
    eq(changed, "warningSound", "the key")
    eq(ns.db.settings.warningSound, true, "written")
end)

test("on: the cap, the camp bonus and Luremaster each sound, out of fishing mode too", function()
    eq(ns.Mode.IsActive(), false, "fishing mode off")
    sound_kits = {}
    warn()
    advance(1.1)
    ns.Fire("LURE_WARNING", L["Luremaster works only with a lure on the pole, and there is none in your bags."])
    advance(1.1)
    ns.Fire("SKILL_WARNING", "capped", true)
    eq(#sound_kits, 3, "three sounds")
    for _, kit in ipairs(sound_kits) do
        eq(kit, ns.GameData.SoundKits.warning, "the warning kit")
    end
    eq(ns.GameData.SoundKits.warning, WARNING, "8959, the game's raid warning sound")
    advance(1.1)
end)

test("two warnings in the same second: one sound", function()
    sound_kits = {}
    warn()
    ns.Fire("CAMP_BONUS_WARNING", L["The Fishing Hut bonus ends in 5 minutes."])
    eq(#sound_kits, 1, "one")
    advance(1.1)
end)

test("silent in a fight; the sound again after it", function()
    in_combat = true
    fire("PLAYER_REGEN_DISABLED")
    sound_kits = {}
    warn()
    eq(#sound_kits, 0, "silent in the fight")
    in_combat = false
    fire("PLAYER_REGEN_ENABLED")
    advance(1.1)
    warn()
    eq(#sound_kits, 1, "after the fight")
    advance(1.1)
end)

test("no sound for gains, defaults and the refused pin", function()
    sound_kits = {}
    ns.Fire("SKILL_WARNING", "can learn", false)
    ns.Fire("MAP_PIN_SET", nil)
    ns.Fire("MAP_PIN_SET", "Here")
    fish_cast({ { 6291, 1 } })
    fish_cast(nil)
    eq(#sound_kits, 0, "none")
end)

test("the fishing sounds off and their volume at 0 do not silence it", function()
    ns.Sound.SetEnabled(false)
    ns.Sound.SetVolume(0)
    advance(1.1)
    sound_kits = {}
    warn()
    eq(#sound_kits, 1, "still sounds")
    ns.Sound.SetVolume(100)
end)
