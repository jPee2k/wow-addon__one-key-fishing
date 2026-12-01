-- Fishing/Action.lua: the toggle key in a fight (specs/033-weapons-interrupted US2, contracts/weapons-key.md A1-A5).
-- While fishing mode is on, the toggle keys click a hidden secure button (OneKeyFishingWeaponsButton) under an owner of
-- their own, which the fight's [combat] handler does not clear; its macro text, written out of combat from the gear
-- record, ends a Fishing channel and equips the recorded weapons, each line only in a fight; PostClick runs the
-- toggle. The game runs the macro text itself, so these tests check what the addon sets up. The tests run in order
-- and share one login.

load_addon()

local L = ns.L
local LEAVING = L["Leaving fishing mode after combat."]
local BUTTON = OneKeyFishingWeaponsButton
local TOGGLE_OWNER = OneKeyFishingToggleOwner
local FISHING_OWNER = OneKeyFishingBindingOwner
local CLICK = "CLICK OneKeyFishingWeaponsButton:LeftButton"
local MACE, SHIELD, POLE = 1415, 2212, 6256
local FULL = "/stopcasting [combat,channeling:Fishing]\n/equipslot [combat] 16 item:1415\n"
    .. "/equipslot [combat] 17 item:2212"

spell_names[7620] = "Fishing"
bag_items[MACE], bag_items[SHIELD] = 1, 1 -- the weapons wait in the bags

local function Bound(owner, key)
    return (override_bindings[owner] or {})[key]
end

local function Macro()
    return BUTTON:GetAttribute("macrotext")
end

-- The gear record of a mace and a shield the two-handed pole replaced (the pole in hand, the off hand empty), and its
-- answer.
local function RecordMaceAndShield()
    inventory[16], inventory[17] = POLE, nil
    ns.charDB.gearSwap = {
        [16] = { previous = "|cffffffff|Hitem:1415::::::::10:::::::::|h[Mace]|h|r", equipped = POLE },
        [17] = { previous = "|cffffffff|Hitem:2212::::::::10:::::::::|h[Shield]|h|r", equipped = false },
    }
    fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
end

-- No gear owed (the gear setting off, as enter_fishing_mode leaves it): the toggle keys are free once the mode is off.
local function NoWeaponsOwed()
    ns.charDB.gearSwap = nil
    fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
end

-- Runs the fishing key owner's combat snippet as the restricted environment would (see key_combat_test.lua).
local function RunCombatSnippet(newstate)
    local snippet = FISHING_OWNER:GetAttribute("_onstate-combat")
    local handle = {
        ClearBindings = function()
            ClearOverrideBindings(FISHING_OWNER)
        end,
    }
    local chunk = assert(loadstring("local self, stateid, newstate = ...; " .. snippet, "=snippet", "t",
        { tonumber = tonumber }))
    chunk(handle, "combat", newstate)
end

test("the button: a secure macro button acting on the key's down edge", function()
    assert(BUTTON, "OneKeyFishingWeaponsButton exists")
    assert(TOGGLE_OWNER, "OneKeyFishingToggleOwner exists")
    eq(BUTTON.template, "SecureActionButtonTemplate", "a secure action button")
    eq(BUTTON:GetAttribute("type"), "macro", "a macro button")
    eq(BUTTON:GetAttribute("useOnKeyDown"), true, "acts on the down edge")
end)

test("fishing mode off: the toggle keys run their own binding", function()
    bindings["ONEKEYFISHING_TOGGLE"] = { "SHIFT-`", "F8" }
    eq(Bound(TOGGLE_OWNER, "SHIFT-`"), nil, "no override")
end)

test("fishing mode on: both toggle keys click the weapons button", function()
    enter_fishing_mode()
    eq(Bound(TOGGLE_OWNER, "SHIFT-`"), CLICK, "the first key")
    eq(Bound(TOGGLE_OWNER, "F8"), CLICK, "the second key")
    eq(Macro(), nil, "no gear record yet: nothing to bring back")
end)

test("the macro text from the record of a mace and a shield", function()
    RecordMaceAndShield()
    eq(Macro(), FULL, "stop the Fishing channel, then each hand")
end)

test("the macro text for a two-hander (one hand), an empty hand, no record", function()
    inventory[16], inventory[17] = POLE, nil
    ns.charDB.gearSwap = { [16] = { previous = "|Hitem:1415|h", equipped = POLE } }
    fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
    eq(Macro(), "/stopcasting [combat,channeling:Fishing]\n/equipslot [combat] 16 item:1415", "the main hand only")
    ns.charDB.gearSwap = {
        [16] = { previous = false, equipped = POLE },
        [17] = { previous = "|Hitem:2212|h", equipped = false },
    }
    fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
    eq(Macro(), nil, "an empty main hand: nothing, not even the off hand")
    ns.charDB.gearSwap = nil
    fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
    eq(Macro(), nil, "no record: nothing")
end)

test("in the lockdown the macro text is not touched; after the fight it catches up", function()
    RecordMaceAndShield()
    in_combat = true
    ns.charDB.gearSwap = nil
    fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
    eq(Macro(), FULL, "unchanged in the lockdown")
    in_combat = false
    fire("PLAYER_REGEN_ENABLED")
    eq(Macro(), nil, "rebuilt after the fight")
end)

test("the fishing key's combat handler leaves the toggle keys' overrides", function()
    RecordMaceAndShield()
    RunCombatSnippet(1)
    eq(Bound(TOGGLE_OWNER, "SHIFT-`"), CLICK, "still bound in the fight")
    eq(Bound(FISHING_OWNER, "`"), nil, "the fishing key's own overrides cleared")
    RunCombatSnippet(0)
end)

test("a press in a fight: the mode leaves after the fight, the line once (setting on and off)", function()
    for _, setting in ipairs({ true, false }) do
        ns.db.settings.exitOnCombat = setting
        if not ns.Mode.IsActive() then
            enter_fishing_mode()
        end
        NoWeaponsOwed()
        chat = {}
        in_combat = true
        BUTTON.scripts.PostClick(BUTTON, "LeftButton", true)
        eq(ns.Mode.IsActive(), true, "still on in the lockdown")
        eq(ns.Mode.IsExiting(), true, "leaving after the fight")
        eq(chat_count(LEAVING), 1, "the line once")
        in_combat = false
        fire("PLAYER_REGEN_ENABLED")
        eq(ns.Mode.IsActive(), false, "off after the fight")
        eq(Bound(TOGGLE_OWNER, "SHIFT-`"), nil, "the toggle keys free again")
    end
    ns.db.settings.exitOnCombat = true
end)

test("a press out of combat leaves the mode as the key does today", function()
    enter_fishing_mode()
    NoWeaponsOwed()
    BUTTON.scripts.PostClick(BUTTON, "LeftButton", true)
    eq(ns.Mode.IsActive(), false, "off")
    eq(Bound(TOGGLE_OWNER, "SHIFT-`"), nil, "no override")
    eq(Bound(TOGGLE_OWNER, "F8"), nil, "no override")
end)

test("the toggle keys rebound while the mode is on", function()
    enter_fishing_mode()
    bindings["ONEKEYFISHING_TOGGLE"] = { "F7" }
    fire("UPDATE_BINDINGS")
    eq(Bound(TOGGLE_OWNER, "F7"), CLICK, "the new key")
    eq(Bound(TOGGLE_OWNER, "SHIFT-`"), nil, "the old key free")
    eq(Bound(TOGGLE_OWNER, "F8"), nil, "the old second key free")
    in_combat = true
    bindings["ONEKEYFISHING_TOGGLE"] = { "F6" }
    fire("UPDATE_BINDINGS")
    eq(Bound(TOGGLE_OWNER, "F7"), CLICK, "nothing changes in the lockdown")
    in_combat = false
    ns.Mode.Exit()
end)

test("the report: the toggle keys and what a press brings back", function()
    bindings["ONEKEYFISHING_TOGGLE"] = { "SHIFT-`", "F8" }
    enter_fishing_mode()
    RecordMaceAndShield()
    local text = ns.Action.DescribeWeapons()
    assert(text:find("SHIFT-`, F8", 1, true), "the keys: " .. text)
    assert(text:find("main 1415, off 2212, stops Fishing", 1, true), "what a press brings: " .. text)
    ns.charDB.gearSwap = nil
    fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
    assert(ns.Action.DescribeWeapons():find("nothing", 1, true), "nothing to bring back")
    ns.Mode.Exit()
    assert(ns.Action.DescribeWeapons():find("not bound", 1, true), "the mode off: the keys are not bound")
end)

test("a weapon the player put on by hand is theirs: the press brings nothing back", function()
    enter_fishing_mode()
    RecordMaceAndShield()
    eq(Macro(), FULL, "the recorded weapons")
    inventory[16] = 777 -- a weapon of the player's choice in place of the pole
    fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
    eq(Macro(), nil, "nothing over the player's weapon")
    ns.Mode.Exit()
end)

test("an exit with the line out keeps the toggle keys on the button until the weapons are back", function()
    bindings["ONEKEYFISHING_TOGGLE"] = { "SHIFT-`" }
    enter_fishing_mode()
    RecordMaceAndShield()
    channel_info = { "Fishing", "", 0, GetTime() * 1000, GetTime() * 1000 + 30000, false, false, 7620 }
    ns.Mode.Exit() -- the restore waits for the cast's end
    eq(ns.Mode.IsActive(), false, "the mode is off")
    eq(Bound(TOGGLE_OWNER, "SHIFT-`"), CLICK, "the toggle key still clicks the weapons button")
    eq(Macro(), FULL, "and still brings the weapons")
    in_combat = true -- a fight before the channel ends: a press brings the weapons (the game runs the macro text)
    chat = {}
    BUTTON.scripts.PostClick(BUTTON, "LeftButton", true)
    eq(ns.Mode.IsActive(), false, "the press does not try to enter fishing mode in the fight")
    eq(chat_count(L["Cannot enter fishing mode in combat."]), 0, "no refusal line after a press that worked")
    channel_info = nil
    fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, 7620)
    advance(0.3)
    in_combat = false
    fire("PLAYER_REGEN_ENABLED") -- the restore after the fight, answered by the game
    inventory[16], inventory[17] = MACE, SHIELD
    fire("PLAYER_EQUIPMENT_CHANGED", 16, false)
    fire("PLAYER_EQUIPMENT_CHANGED", 17, false)
    eq(Macro(), nil, "nothing owed any more")
    eq(Bound(TOGGLE_OWNER, "SHIFT-`"), nil, "the toggle key runs its own binding again")
end)
