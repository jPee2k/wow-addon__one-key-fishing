-- Fishing/Mode.lua and a death (specs/033-weapons-interrupted US1 and US3, contracts/weapons-key.md M1-M2): a death
-- ends fishing mode whatever "Leave fishing mode when attacked" says (in a fight at the fight's end: the death comes
-- first, still in the lockdown, spike S7), and the mode cannot be entered while dead or a ghost. The tests run in
-- order and share one login.

load_addon()

local L = ns.L
local OFF_LINE = (L["Fishing mode %s."]):format("|cffff3333" .. L["OFF"] .. "|r")

-- Fishing mode on, alive, out of combat, a fresh chat.
local function FreshMode()
    player_dead, player_ghost = false, false
    in_combat = false
    enter_fishing_mode()
end

test("a death out of a fight ends fishing mode at once and restores the game settings", function()
    ns.db.settings.exitOnCombat = true
    FreshMode()
    assert(ns.charDB.savedCVars, "the mode saved its CVars")
    player_dead = true
    fire("PLAYER_DEAD")
    eq(ns.Mode.IsActive(), false, "off")
    eq(chat_count(OFF_LINE), 1, "the OFF line")
    eq(ns.charDB.savedCVars, nil, "the saved CVars restored")
end)

test("a death in a fight: leaving set at the death, off at the fight's end", function()
    FreshMode()
    in_combat = true
    player_dead = true
    fire("PLAYER_DEAD")
    eq(ns.Mode.IsActive(), true, "still on in the lockdown")
    eq(ns.Mode.IsExiting(), true, "leaving after the fight")
    in_combat = false
    fire("PLAYER_REGEN_ENABLED")
    eq(ns.Mode.IsActive(), false, "off at the fight's end")
end)

test("a death in a fight with the setting off ends the mode too", function()
    ns.db.settings.exitOnCombat = false
    FreshMode()
    in_combat = true
    fire("PLAYER_REGEN_DISABLED")
    eq(ns.Mode.IsExiting(), false, "the setting keeps the mode in the fight")
    player_dead = true
    chat = {}
    fire("PLAYER_DEAD")
    eq(ns.Mode.IsExiting(), true, "the death sets the exit")
    eq(chat_count(L["Leaving fishing mode after combat."]), 0, "no 'after combat' line at a death")
    in_combat = false
    fire("PLAYER_REGEN_ENABLED")
    eq(ns.Mode.IsActive(), false, "off at the fight's end")
    ns.db.settings.exitOnCombat = true
end)

test("a death with fishing mode off changes nothing", function()
    player_dead, player_ghost = false, false
    chat = {}
    player_dead = true
    fire("PLAYER_DEAD")
    eq(ns.Mode.IsActive(), false, "still off")
    eq(#chat, 0, "no line")
end)

-- No entry while dead or a ghost (US3, contract M2): the game would refuse the pole and leave a record waiting.
test("the entry as a ghost is refused with a line, nothing changed", function()
    local DEAD_LINE = L["Cannot enter fishing mode while dead."]
    player_dead, player_ghost = false, true
    in_combat = false
    fishing_ready()
    bindings["ONEKEYFISHING_TOGGLE"] = { "F8" }
    ns.db.settings.gear = true
    ns.charDB.savedCVars = nil
    equip_calls, chat = {}, {}
    ns.Mode.Enter()
    eq(ns.Mode.IsActive(), false, "still off")
    eq(chat_count(DEAD_LINE), 1, "the line")
    eq(#equip_calls, 0, "no equip call")
    eq(ns.charDB.savedCVars, nil, "no CVar saved")
    eq((override_bindings[OneKeyFishingBindingOwner] or {})["`"], nil, "the fishing key not bound")
    eq((override_bindings[OneKeyFishingToggleOwner] or {})["F8"], nil, "the toggle key not bound")
    player_ghost = false
    ns.db.settings.gear = false
    ns.Mode.Enter()
    eq(ns.Mode.IsActive(), true, "alive again: it enters")
    ns.Mode.Exit()
end)

test("a /reload resume while dead does not happen, quietly", function()
    local DEAD_LINE = L["Cannot enter fishing mode while dead."]
    player_dead = true
    chat = {}
    ns.charDB.resumeMode = true
    enter_world(false, true)
    advance(1)
    eq(ns.Mode.IsActive(), false, "not resumed")
    eq(chat_count(DEAD_LINE), 0, "no line: the player pressed nothing")
    player_dead = false
end)

test("Feign Death does not keep fishing mode off", function()
    player_dead, player_feign = true, true
    in_combat = false
    ns.Mode.Enter()
    eq(ns.Mode.IsActive(), true, "entered")
    ns.Mode.Exit()
    player_dead, player_feign = false, false
end)
