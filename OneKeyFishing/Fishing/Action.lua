-- Action: the single fishing key.
-- While fishing mode is on, the keys bound to "Fishing action" are overridden:
--   not channeling -> click the secure button (cast Fishing)
--   channeling     -> INTERACTTARGET (hook the bobber via soft-target interact)
-- Override bindings belong to a secure state handler, so they are dropped even inside combat.
local _, ns = ...
local L = ns.L

local Action = {}
ns.Action = Action

local BUTTON_NAME = "OneKeyFishingButton"
local OWNER_NAME = "OneKeyFishingBindingOwner"

local button = CreateFrame("Button", BUTTON_NAME, UIParent, "SecureActionButtonTemplate")
-- Bound clicks arrive as down and up; the template fires on the edge chosen by ActionButtonUseKeyDown.
button:RegisterForClicks("AnyUp", "AnyDown")
button:SetAttribute("type", "spell")

local owner = CreateFrame("Frame", OWNER_NAME, UIParent, "SecureHandlerStateTemplate")
-- The state driver passes the state as a number ("[combat] 1; 0" gives 1): SecureStateDriver's resolveDriver applies
-- tonumber, so a string comparison never matched (spec 009, research R1).
-- Seen in game (V45, 2026-11-07): in a fight the key's binding is ONEKEYFISHING_ACTION, so it runs its own binding.
owner:SetAttribute("_onstate-combat", [[
    if tonumber(newstate) == 1 then
        self:ClearBindings()
    end
]])
RegisterStateDriver(owner, "combat", "[combat] 1; 0")

-- The toggle key in a fight (spec 033): while fishing mode is on, the keys bound to "Toggle fishing mode" click this
-- hidden secure button. Its macro text, written out of combat from the gear record, ends a Fishing channel and puts the
-- weapons back, each line only in a fight ([combat]); out of combat a click equips nothing, and PostClick runs the
-- toggle as the key's own binding does. Seen in game (spike of 2026-11-30): an override set before a fight stays
-- through it, the game's /equipslot from a secure click equips in the lockdown, and /stopcasting before it ends the
-- channel in the same press. The overrides have their own owner: the [combat] handler above clears only the fishing
-- key's. The addon never ends a cast itself (SpellStopCasting is blocked for addon code).
local WEAPONS_BUTTON_NAME = "OneKeyFishingWeaponsButton"
local weaponsButton = CreateFrame("Button", WEAPONS_BUTTON_NAME, UIParent, "SecureActionButtonTemplate")
-- One action and one PostClick per press, on the down edge like the key's own binding (seen in game, spike W2).
weaponsButton:RegisterForClicks("AnyDown")
weaponsButton:SetAttribute("useOnKeyDown", true)
weaponsButton:SetAttribute("type", "macro")
weaponsButton:SetScript("PostClick", function()
    -- With the mode off the key is here only to bring the owed weapons back (an exit with the line out, a death): in a
    -- fight that is all it does, as an entry is refused there anyway ("Cannot enter fishing mode in combat." would
    -- follow a press that worked).
    if InCombatLockdown() and not ns.Mode.IsActive() then
        return
    end
    ns.Mode.Toggle()
end)
local toggleOwner = CreateFrame("Frame", "OneKeyFishingToggleOwner", UIParent)

local enabled = false
local paused = false -- in a fight the secure handler has dropped the key's overrides (spec 009)
local channeling = false
local fishingSpellID
local keys = {}
local toggleKeys = {} -- the keys of "Toggle fishing mode" bound to the weapons button (empty: none bound)
local weaponsText -- the weapons button's macro text as last set (nil: nothing to bring back)
local weaponsStop -- the spell name its /stopcasting line names, for the report
local weaponsMain, weaponsOff -- the item IDs its /equipslot lines name, for the report

-- What the next press should do, by priority: put the worn lure hat's lure on the pole, apply a lure from the bags,
-- open a fished container, cast (specs/037-simple-batch R5: the hat first, it costs nothing).
-- Returns kind ("hat" | "lure" | "open" | "cast") and its arguments: "hat", slot, itemID; "lure", itemID;
-- "open", bag, slot.
function Action.Resolve()
    local settings = ns.db.settings
    if settings.lure and ns.Bags.NeedsLure() then
        local slot, hatID, waitForHat = ns.Bags.FindWornLureHat()
        if slot then
            return "hat", slot, hatID
        end
        -- The hat just put on: its lure comes within 30 s, so no bag lure is spent (Bags.FindWornLureHat).
        local lureID = not waitForHat and ns.Bags.FindLure()
        if lureID then
            return "lure", lureID
        end
    end
    if settings.openContainers then
        local bag, slot = ns.Bags.FindContainer()
        if bag then
            return "open", bag, slot
        end
    end
    return "cast"
end

local function SetAttribute(name, value)
    if button:GetAttribute(name) ~= value then
        button:SetAttribute(name, value)
    end
end

-- Attributes can only change outside combat; in combat the bindings are dropped anyway.
button:SetScript("PreClick", function()
    if InCombatLockdown() then
        return
    end
    local kind, arg1, arg2 = Action.Resolve()
    if kind == "hat" then
        -- The hat is used from its slot, never by "item:<ID>": the game's item command finds a bag copy first.
        -- Type "item" with a slot number uses the item worn there (V101, seen 2026-12-04 with a trinket)
        SetAttribute("type", "item")
        SetAttribute("item", tostring(arg1))
        -- Assumed (V102, accepted): the hat's use (spell 1265220) takes the pole from target-slot, as a lure's does
        SetAttribute("target-slot", ns.GameData.EquipSlots.mainHand)
        ns.Bags.NoteLureAttempt(arg2)
    elseif kind == "lure" then
        SetAttribute("type", "item")
        SetAttribute("item", "item:" .. arg1)
        SetAttribute("target-slot", ns.GameData.EquipSlots.mainHand)
        ns.Bags.NoteLureAttempt(arg1)
    elseif kind == "open" then
        SetAttribute("type", "item")
        SetAttribute("item", arg1 .. " " .. arg2) -- "bag slot"
        SetAttribute("target-slot", nil)
        ns.Bags.NoteOpenAttempt(arg1, arg2)
    else
        SetAttribute("type", "spell")
        SetAttribute("spell", fishingSpellID)
        SetAttribute("item", nil)
        SetAttribute("target-slot", nil)
    end
end)

local function BoundKeys(binding)
    local list = {}
    local key1, key2 = GetBindingKey(binding or "ONEKEYFISHING_ACTION")
    if key1 then
        table.insert(list, key1)
    end
    if key2 then
        table.insert(list, key2)
    end
    return list
end

local function ReadKeys()
    keys = BoundKeys()
    return #keys > 0
end

local function BindCast()
    ClearOverrideBindings(owner)
    for _, key in ipairs(keys) do
        SetOverrideBindingClick(owner, true, key, BUTTON_NAME, "LeftButton")
    end
    ns.Fire("ACTION_STATE", "cast")
end

local function BindInteract()
    ClearOverrideBindings(owner)
    for _, key in ipairs(keys) do
        SetOverrideBinding(owner, true, key, "INTERACTTARGET")
    end
    ns.Fire("ACTION_STATE", "hook")
end

-- The binding that fits the cast state: the hook while channeling, the cast otherwise.
local function Bind()
    if channeling then
        BindInteract()
    else
        BindCast()
    end
end

-- The keys of "Toggle fishing mode" (one or two; none: an empty list).
function Action.ToggleKeys()
    return BoundKeys("ONEKEYFISHING_TOGGLE")
end

-- The toggle keys click the weapons button while fishing mode is on, and after it while its weapons are still owed (an
-- exit with the line out waits for the cast's end, a death for the revival): a fight that starts then is met by the
-- same press. Out of combat a click is the key's own toggle (PostClick), so nothing changes for the player. Out of
-- combat only; rebound only when the keys or the need changed.
local function UpdateToggleBinding()
    if InCombatLockdown() then
        return
    end
    local fresh = (enabled or weaponsText) and Action.ToggleKeys() or {}
    local same = #fresh == #toggleKeys
    for i, key in ipairs(fresh) do
        same = same and toggleKeys[i] == key
    end
    if same then
        return
    end
    toggleKeys = fresh
    ClearOverrideBindings(toggleOwner)
    for _, key in ipairs(toggleKeys) do
        SetOverrideBindingClick(toggleOwner, true, key, WEAPONS_BUTTON_NAME, "LeftButton")
    end
end

-- Writes the weapons button's macro text from the gear record (contract A2), out of combat only: in the lockdown the
-- text of the fight's start stays, and PLAYER_REGEN_ENABLED catches up. The main-hand line only with a main hand to
-- bring back (an empty hand brings nothing, D9), the off hand's only with it, the /stopcasting line only with them.
function Action.RefreshWeapons()
    if InCombatLockdown() then
        return
    end
    local main, off = ns.Gear.WeaponsToReturn()
    local text, stop
    if main then
        local lines = {}
        local spellID = fishingSpellID or ns.GetFishingSpellID()
        stop = spellID and C_Spell.GetSpellName(spellID)
        if stop then
            -- The condition takes a name: the client's own, read by the spell's ID (Principle II).
            -- [channeling:<spellID>] does nothing (seen 2026-12-01); the name matched 7620 in English (V91, accepted
            -- for the other ranks and languages).
            table.insert(lines, ("/stopcasting [combat,channeling:%s]"):format(stop))
        end
        -- item:<ID>: a bare number would be read as an inventory slot (SecureCmdItemParse).
        table.insert(lines, ("/equipslot [combat] %d item:%d"):format(ns.GameData.EquipSlots.mainHand, main))
        if off then
            -- Two identical one-handed weapons are assumed to fill both hands in one press (V89, accepted).
            table.insert(lines, ("/equipslot [combat] %d item:%d"):format(ns.GameData.EquipSlots.offHand, off))
        end
        text = table.concat(lines, "\n")
    end
    weaponsStop, weaponsMain, weaponsOff = stop, main, off
    if text ~= weaponsText then
        weaponsText = text
        weaponsButton:SetAttribute("macrotext", text)
    end
    UpdateToggleBinding()
end

-- For /okf debug: the toggle keys bound to the weapons button and what a press in a fight brings back.
function Action.DescribeWeapons()
    if #toggleKeys == 0 then
        return "not bound"
    end
    -- What the press runs: the macro text as last written (fixed in a fight), not the record as it is now.
    local what = "nothing"
    if weaponsText then
        what = ("main %d, off %s%s"):format(weaponsMain, tostring(weaponsOff),
            weaponsStop and (", stops " .. weaponsStop) or "")
    end
    return ("%s -> %s"):format(table.concat(toggleKeys, ", "), what)
end

-- Returns false (with a chat hint) when the key cannot work yet.
function Action.Enable()
    local spellID = ns.GetFishingSpellID()
    if not spellID then
        ns.Print(L["You have not learned Fishing."])
        return false
    end
    if not ReadKeys() then
        ns.Print(
            L["No key is bound to 'Fishing action'. Bind one in Options -> Keybindings -> OneKeyFishing."])
        return false
    end
    fishingSpellID = spellID
    button:SetAttribute("spell", spellID)
    enabled = true
    -- No CHANNEL_START comes for a cast that began before a /reload or before the mode was switched on.
    if not channeling then
        local _, _, _, startMS, _, _, _, channelSpellID = UnitChannelInfo("player")
        if startMS and ns.IsFishingSpell(channelSpellID) then
            channeling = true
            ns.Fire("FISHING_CAST_START", channelSpellID)
        end
    end
    -- `channeling` is left to CHANNEL_STOP: re-entering during a cast must still bind the hook.
    Bind()
    Action.RefreshWeapons() -- and the toggle keys
    return true
end

-- `channeling` is not reset here: CHANNEL_STOP of a cast that is still running must still fire FISHING_CAST_STOP.
function Action.Disable()
    enabled = false
    paused = false
    if not InCombatLockdown() then
        ClearOverrideBindings(owner)
    end
    UpdateToggleBinding() -- kept while the weapons are still owed
    ns.Fire("ACTION_STATE", nil)
end

-- Re-reads the keys after the player changed the binding while the mode is on. Returns true if they changed.
-- With every key unbound the old ones are kept until the mode is left.
local function RefreshKeys()
    local fresh = BoundKeys()
    if #fresh == 0 or (fresh[1] == keys[1] and fresh[2] == keys[2]) then
        return false
    end
    keys = fresh
    return true
end

-- Restores the right binding after combat dropped it or the keys changed.
function Action.Rebind()
    if not enabled or InCombatLockdown() then
        return
    end
    RefreshKeys()
    Bind()
end

-- Our own overrides fire this event too, so rebind only when the keys really changed.
ns.RegisterEvent("UPDATE_BINDINGS", function()
    if InCombatLockdown() then
        return
    end
    if enabled and RefreshKeys() then
        Bind()
    end
    UpdateToggleBinding()
end)

-- The gear record changes with every answered swap (an entry, a restore, a slot the player changed by hand).
ns.RegisterEvent("PLAYER_EQUIPMENT_CHANGED", function()
    Action.RefreshWeapons()
end)

function Action.IsChanneling()
    return channeling
end

-- True while a fight keeps the key paused: the secure [combat] handler cleared its overrides, so the key runs its own
-- binding (OneKeyFishing_ActionKeyIdle) until the fight ends.
function Action.IsPaused()
    return paused
end

ns.RegisterEvent("PLAYER_REGEN_DISABLED", function()
    Action.RefreshWeapons() -- the last moment before the lockdown
    if enabled then
        paused = true
        ns.Fire("ACTION_STATE", "paused")
    end
end)

-- Runs before Mode's handler (TOC order), which rebinds the key or leaves the mode; both fire ACTION_STATE again.
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
    paused = false
    Action.RefreshWeapons() -- a record changed in the fight
end)

ns.RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player", function(_, unit, _, spellID)
    if unit ~= "player" or not enabled or not ns.IsFishingSpell(spellID) then
        return
    end
    channeling = true
    if not InCombatLockdown() then
        BindInteract()
    end
    ns.Fire("FISHING_CAST_START", spellID)
end)

ns.RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", function(_, unit, _, spellID)
    if unit ~= "player" or not channeling then
        return
    end
    channeling = false
    if enabled and not InCombatLockdown() then
        BindCast()
    end
    ns.Fire("FISHING_CAST_STOP", spellID)
end)
