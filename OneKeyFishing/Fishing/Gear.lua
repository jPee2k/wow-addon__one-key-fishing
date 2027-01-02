-- Gear: equip a fishing pole and the player's chosen fishing items, then put back only what was replaced.
--   pole:  the pole chosen in settings, otherwise the best pole in bags (by fishing bonus, then item level)
--   items: extra fishing items (hat, boots...) added in settings, stored by itemID
-- For every slot it changes, the previous item is remembered in the character DB (survives /reload and
-- crashes). On exit a slot is restored only if it still holds what the addon put there.
local _, ns = ...
local L = ns.L

local Gear = {}
ns.Gear = Gear

-- The slots, the equip locations and the pole's item class are game data (GameData/EquipSlots.lua,
-- GameData/FishingPoles.lua).
local EQUIP_SLOTS = ns.GameData.EquipSlots
local FIRST_SLOT, LAST_SLOT = EQUIP_SLOTS.first, EQUIP_SLOTS.last
local MAINHAND_SLOT, OFFHAND_SLOT = EQUIP_SLOTS.mainHand, EQUIP_SLOTS.offHand
local WEAPON_SLOTS = {
    [EQUIP_SLOTS.mainHand] = true,
    [EQUIP_SLOTS.offHand] = true,
    [EQUIP_SLOTS.ranged] = true,
}
-- Slots an extra item can go to, by its equip location. Weapons are left out: the pole takes both hands.
local BY_EQUIP_LOC = EQUIP_SLOTS.byEquipLoc
local POLE_CLASS = ns.GameData.FishingPoleClass

local GetItemCount = (C_Item and C_Item.GetItemCount) or GetItemCount

local function GetEquipLoc(itemID)
    local _, _, _, equipLoc = C_Item.GetItemInfoInstant(itemID)
    return equipLoc
end

function ns.IsFishingPole(itemID)
    if not itemID then
        return false
    end
    local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
    return classID == POLE_CLASS.classID and subclassID == POLE_CLASS.subclassID
end

-- Whether the item is a lure hat (GameData/LureHats.lua, spec 037). That file came with an update, and the game loads
-- a new file only after a restart: until then there is none, and nothing breaks.
function ns.IsLureHat(itemID)
    local hats = ns.GameData.LureHats
    return itemID ~= nil and hats ~= nil and hats[itemID] ~= nil
end

function ns.IsFishingPoleEquipped()
    return ns.IsFishingPole(GetInventoryItemID("player", MAINHAND_SLOT))
end

---------------------------------------------------------------------------
-- Fishing bonus, the same in every client language (specs/037-simple-batch research R1)
-- The game data gives every fishing bonus as one item stat (stat 117: poles, hats, boots), which the client names
-- with a fixed token in every language. When the stat is not given, the bonus comes from the tooltip line that the
-- client builds from its own text for a constant fishing bonus ("Equip: Increased Fishing +%1$d."). The whole line
-- is matched, so a "Use:" line (the Wide-Brimmed Fishing Hat's "increasing Fishing by 25") never counts. The search
-- for the Fishing spell's name that came before found such lines, and in Korean and Chinese its needle was a single
-- glyph. The pattern is the client's own line, letters and case included, so no case change can occur (Principle II).
---------------------------------------------------------------------------
local FISHING_STAT = "ITEM_MOD_FISHING_SHORT"

-- The client's bonus line as a Lua pattern that captures the number; nil without the text. Kept per text.
local bonusPattern, bonusPatternText
local function Escape(text)
    return (text:gsub("[%^%$%(%)%.%[%]%*%+%-%?%%]", "%%%0"))
end
local function BonusPattern()
    local text = TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE
    if type(text) ~= "string" then
        return nil
    end
    if text ~= bonusPatternText then
        bonusPatternText = text
        local before, after = text:match("^(.-)%%1%$d(.*)$")
        if not before then
            before, after = text:match("^(.-)%%d(.*)$")
        end
        bonusPattern = before and ("^" .. Escape(before) .. "(%d+)" .. Escape(after) .. "$") or nil
    end
    return bonusPattern
end

local scanTooltip
local function TooltipLines(itemID)
    local lines = {}
    if C_TooltipInfo and C_TooltipInfo.GetItemByID then
        local data = C_TooltipInfo.GetItemByID(itemID)
        for _, line in ipairs(data and data.lines or {}) do
            table.insert(lines, line.leftText)
        end
        return lines
    end
    scanTooltip = scanTooltip or CreateFrame("GameTooltip", "OneKeyFishingScanTooltip", nil, "GameTooltipTemplate")
    scanTooltip:SetOwner(UIParent, "ANCHOR_NONE")
    scanTooltip:SetItemByID(itemID)
    for i = 1, scanTooltip:NumLines() do
        local fontString = _G["OneKeyFishingScanTooltipTextLeft" .. i]
        table.insert(lines, fontString and fontString:GetText())
    end
    return lines
end

-- The bonus of the tooltip's constant bonus line, or nil. read: the tooltip had lines.
local function TooltipBonus(itemID)
    local lines = TooltipLines(itemID)
    local pattern = BonusPattern()
    if pattern then
        for _, text in ipairs(lines) do
            -- The bonus line is the client's TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE (V100, seen 2026-12-04)
            local value = type(text) == "string" and text:match(pattern)
            if value then
                return tonumber(value), true
            end
        end
    end
    return nil, #lines > 0
end

local bonusCache = {}

function ns.GetFishingBonus(itemID)
    if bonusCache[itemID] then
        return bonusCache[itemID]
    end
    local bonus, read
    -- C_Item.GetItemStats gives the bonus under ITEM_MOD_FISHING_SHORT, for "item:<ID>" too (V99, seen 2026-12-04)
    local stats = C_Item.GetItemStats and C_Item.GetItemStats("item:" .. itemID)
    if type(stats) == "table" then
        bonus, read = tonumber(stats[FISHING_STAT]), next(stats) ~= nil
    end
    if not bonus then
        local lines
        bonus, lines = TooltipBonus(itemID)
        read = read or lines
    end
    local pole = ns.GameData.FishingPoles[itemID]
    bonus = bonus or (pole and pole.bonus) or 0
    -- An uncached item gives no stats and an empty or "Retrieving item information" tooltip: not remembered.
    local cached = not C_Item.IsItemDataCachedByID or C_Item.IsItemDataCachedByID(itemID)
    if cached and read then
        bonusCache[itemID] = bonus
    end
    return bonus
end

---------------------------------------------------------------------------
-- Pole choice
---------------------------------------------------------------------------
-- Best pole in bags or in hand: itemID, fishing bonus.
function Gear.FindBestPole()
    local bestID, bestScore, bestBonus
    -- A pole above the Fishing skill cannot be equipped: passed over; an unknown skill, or a pole the addon does not
    -- list, holds nothing back.
    -- Assumed (V44, accepted): the game compares the base skill (GetProfessionInfo rank), as for lures
    local rank = ns.Skill.Get()
    local function Consider(itemID, equipped)
        if not ns.IsFishingPole(itemID) then
            return
        end
        local pole = ns.GameData.FishingPoles[itemID]
        if not equipped and rank and pole and pole.skill > rank then
            return -- a pole in the main hand is usable already
        end
        local bonus = ns.GetFishingBonus(itemID)
        local _, _, _, itemLevel = C_Item.GetItemInfo(itemID)
        local score = bonus * 1000 + (itemLevel or 0)
        if not bestScore or score > bestScore then
            bestID, bestScore, bestBonus = itemID, score, bonus
        end
    end
    Consider(GetInventoryItemID("player", MAINHAND_SLOT), true)
    ns.ForEachBagItem(function(info)
        Consider(info.itemID)
    end)
    return bestID, bestBonus
end

-- The pole to use now: the chosen one if the player still has it, otherwise the best one.
function Gear.GetPole()
    local chosen = ns.charDB.gear.pole
    if chosen and GetItemCount(chosen) > 0 then
        return chosen
    end
    return (Gear.FindBestPole())
end

---------------------------------------------------------------------------
-- Gear list (used by the settings panel)
---------------------------------------------------------------------------
-- True when the item is in the list of extra fishing gear.
local function HasItem(itemID)
    for _, existing in ipairs(ns.charDB.gear.items) do
        if existing == itemID then
            return true
        end
    end
    return false
end

function Gear.GetItems()
    return ns.charDB.gear.items
end

function Gear.GetChosenPole()
    return ns.charDB.gear.pole
end

function Gear.ClearPole()
    ns.charDB.gear.pole = nil
    ns.Fire("GEAR_LIST_CHANGED")
end

-- Returns ok, message.
function Gear.AddItem(itemID)
    if ns.IsFishingPole(itemID) then
        ns.charDB.gear.pole = itemID
        ns.Fire("GEAR_LIST_CHANGED")
        return true, L["Fishing pole set."]
    end
    if not BY_EQUIP_LOC[GetEquipLoc(itemID) or ""] then
        return false, L["This item cannot be used as fishing gear."]
    end
    if HasItem(itemID) then
        return false, L["Already in the list."]
    end
    table.insert(ns.charDB.gear.items, itemID)
    ns.Fire("GEAR_LIST_CHANGED")
    return true, L["Added."]
end

function Gear.RemoveItem(itemID)
    local items = ns.charDB.gear.items
    for i = #items, 1, -1 do
        if items[i] == itemID then
            table.remove(items, i)
        end
    end
    ns.Fire("GEAR_LIST_CHANGED")
end

function Gear.IsFishingGear(itemID)
    return itemID == ns.charDB.gear.pole or HasItem(itemID)
end

-- True when the player has the item: in the bags or worn (the game's item count holds the worn items too).
function Gear.Has(itemID)
    return GetItemCount(itemID) > 0 or (C_Item.IsEquippedItem ~= nil and C_Item.IsEquippedItem(itemID) == true)
end

-- Alt+Click: remove the item if it is fishing gear, wherever it is clicked; otherwise add it, but only an item the
-- player has. The game routes an Alt+Click on a chat link, or on another character's item in a bag addon, the same
-- way as one on a bag item (specs/037-simple-batch research R11). Returns ok, message.
function Gear.ToggleItem(itemID)
    if itemID == ns.charDB.gear.pole then
        Gear.ClearPole()
        return true, L["Fishing pole: automatic (best in bags)."]
    end
    if HasItem(itemID) then
        Gear.RemoveItem(itemID)
        return true, L["Removed from fishing gear."]
    end
    if not Gear.Has(itemID) then
        return false, L["Not in your bags."]
    end
    return Gear.AddItem(itemID)
end

-- The fishing gear the player carries or wears, for "Your items" of the gear page (specs/037-simple-batch research R7):
-- { itemID, kind = "pole" | "item" | "hat", bonus, slotName, worn }, one entry per item. The poles, the lure hats
-- (GameData/LureHats.lua) and the items with a fishing bonus that fit a slot of the gear; not the items of the list
-- or the chosen pole. Poles first, then by slot, then by bonus (highest first).
function Gear.Candidates()
    local seen, list = {}, {}
    local chosen = ns.charDB.gear.pole
    local function Consider(itemID)
        if not itemID or seen[itemID] then
            return
        end
        seen[itemID] = true
        if itemID == chosen or HasItem(itemID) then
            return
        end
        local kind, slot
        if ns.IsFishingPole(itemID) then
            kind, slot = "pole", MAINHAND_SLOT
        else
            local slots = BY_EQUIP_LOC[GetEquipLoc(itemID) or ""]
            if not slots then
                return
            end
            slot = slots[1]
            if ns.IsLureHat(itemID) then
                kind = "hat"
            elseif ns.GetFishingBonus(itemID) > 0 then
                kind = "item"
            else
                return
            end
        end
        table.insert(list, { itemID = itemID, kind = kind, slot = slot, slotName = Gear.GetSlotName(itemID),
            bonus = kind == "hat" and 0 or ns.GetFishingBonus(itemID),
            worn = C_Item.IsEquippedItem ~= nil and C_Item.IsEquippedItem(itemID) == true })
    end
    Consider(GetInventoryItemID("player", MAINHAND_SLOT))
    for slot = FIRST_SLOT, LAST_SLOT do
        if not WEAPON_SLOTS[slot] then
            Consider(GetInventoryItemID("player", slot))
        end
    end
    ns.ForEachBagItem(function(info)
        Consider(info.itemID)
    end)
    table.sort(list, function(a, b)
        if (a.kind == "pole") ~= (b.kind == "pole") then
            return a.kind == "pole"
        end
        if a.slot ~= b.slot then
            return a.slot < b.slot
        end
        if a.bonus ~= b.bonus then
            return a.bonus > b.bonus
        end
        return a.itemID < b.itemID
    end)
    return list
end

-- "Add all": every candidate but the poles (one pole can be chosen). Returns the number added.
function Gear.AddAll()
    local added = 0
    for _, candidate in ipairs(Gear.Candidates()) do
        if candidate.kind ~= "pole" then
            table.insert(ns.charDB.gear.items, candidate.itemID)
            added = added + 1
        end
    end
    if added > 0 then
        ns.Fire("GEAR_LIST_CHANGED")
    end
    return added
end

function Gear.GetSlotName(itemID)
    local equipLoc = GetEquipLoc(itemID)
    return equipLoc and _G[equipLoc] or ""
end

---------------------------------------------------------------------------
-- Swaps on their way to the server (specs/030-gear-in-flight)
---------------------------------------------------------------------------
-- The server answers a swap 150 to 250 ms after the call, and until then the slot still shows the old item (seen in
-- game on 2026-11-27): a restore judged in that window took the old weapon for the player's own choice and forgot
-- the records, leaving the pole in hand and the weapons in the bags. A slot the addon asked to change waits for its
-- PLAYER_EQUIPMENT_CHANGED, or SWAP_WAIT seconds when the game refused the swap (no event then). While one waits,
-- Equip and the restore neither judge nor change a slot; the last one asked for runs after the answers.
local SWAP_WAIT = 5
local waiting = {} -- slot -> GetTime() at which its wait ends
local queued -- nil, { kind = "equip" } or { kind = "restore", slots = nil (all) or a set of slots }
local runScheduled = false
local RestoreSlots, RunQueued -- defined below

-- True while a slot of `slots` (a set; nil: any slot) waits for the game's answer; a wait past its time (a refused
-- swap) ends here. A restore of the weapons waits only for the weapons: a hat the game refused must not keep them in
-- the bags as a fight starts.
local function IsWaiting(slots)
    local now = GetTime()
    local any = false
    for slot, untilTime in pairs(waiting) do
        if untilTime <= now then
            waiting[slot] = nil
        elseif not slots or slots[slot] then
            any = true
        end
    end
    return any
end

-- The slots the queued action judges: a restore its own, an equip every slot.
local function QueuedScope()
    return queued and queued.kind == "restore" and queued.slots or nil
end

-- Runs the queued action on the next frame once none of its slots waits: the answers for the main hand and the off
-- hand come in one frame, and the off hand's must land before anything is judged.
local function Settle()
    if queued and not runScheduled and not IsWaiting(QueuedScope()) then
        runScheduled = true
        C_Timer.After(0, RunQueued)
    end
end

local function Wait(slot)
    waiting[slot] = GetTime() + SWAP_WAIT
    -- A little past the wait's end: a timer that fires a hair before it would find the slot still waiting, and no
    -- other timer would run the queued action.
    C_Timer.After(SWAP_WAIT + 0.1, Settle)
end

local function Ask(item, slot)
    Wait(slot)
    C_Item.EquipItemByName(item, slot)
end

-- The last action asked for wins, except that a restore of the weapons keeps a full restore full: a fight that starts
-- while the exit's restore waits must not shrink it to the weapons.
local function Queue(kind, slots)
    if kind == "restore" and slots and queued and queued.kind == "restore" and not queued.slots then
        return
    end
    queued = { kind = kind, slots = slots }
end

-- Fishing mode on and not leaving: the gear it wants is the fishing gear.
local function Staying()
    return ns.Mode.IsActive() and not ns.Mode.IsExiting()
end

local function IsCasting()
    return UnitChannelInfo("player") ~= nil or UnitCastingInfo("player") ~= nil
end

RunQueued = function()
    runScheduled = false
    if not queued or IsWaiting(QueuedScope()) then
        return
    end
    -- Equipping is protected in the lockdown: a queued equip stays queued until the fight ends (PLAYER_REGEN_ENABLED
    -- below). A queued restore runs, and RestoreSlots keeps it for the fight's end. Equipping also fails silently
    -- while casting (a fishing key pressed before the answers): the equip stays queued until the cast ends (OnCastEnd).
    if queued.kind == "equip" and (InCombatLockdown() or IsCasting()) then
        return
    end
    local action = queued
    queued = nil
    if action.kind == "equip" then
        if Staying() and ns.db.settings.gear then
            -- The room check of Mode.Enter read the slots before this wait (and maybe a fight) ended: ask again. The
            -- mode stays on (only a key press ends it), without the pole, and says why.
            local room, offhand = Gear.HasRoomForPole()
            if room then
                Gear.Equip()
            else
                ns.Print(L["Fishing mode needs a free bag slot for %s."], offhand or L["an item"])
            end
        end
    elseif not Staying() then
        RestoreSlots(action.slots)
    end
end

-- For /okf debug: the waiting slots (sorted) and the queued action.
function Gear.DebugState()
    IsWaiting()
    local slots = {}
    for slot in pairs(waiting) do
        table.insert(slots, slot)
    end
    table.sort(slots)
    local action
    if queued then
        action = queued.kind == "equip" and "equip" or (queued.slots and "restore weapons" or "restore all")
    end
    return slots, action
end

---------------------------------------------------------------------------
-- Equip / restore
---------------------------------------------------------------------------

-- plan: slot -> itemID that should be worn while fishing; missing: the listed items the player does not have (or that
-- fit no slot); blocked: itemID -> the item that takes the last slot it fits, for a listed item that found no free
-- slot (specs/037-simple-batch research R9, R10). The gear page shows `blocked` (Gear.Conflicts), so it shows what the
-- equip will do.
local function BuildPlan()
    local plan = {}
    local pole = Gear.GetPole()
    if pole then
        plan[MAINHAND_SLOT] = pole
    end
    local missing, blocked = {}, {}
    for _, itemID in ipairs(ns.charDB.gear.items) do
        local slots = BY_EQUIP_LOC[GetEquipLoc(itemID) or ""]
        if not slots or GetItemCount(itemID) == 0 then
            table.insert(missing, itemID)
        else
            local target
            -- Keep a ring or trinket in the slot it is already worn in.
            for _, slot in ipairs(slots) do
                if not plan[slot] and GetInventoryItemID("player", slot) == itemID then
                    target = slot
                    break
                end
            end
            if not target then
                for _, slot in ipairs(slots) do
                    if not plan[slot] then
                        target = slot
                        break
                    end
                end
            end
            if target then
                plan[target] = itemID
            else
                blocked[itemID] = plan[slots[#slots]]
            end
        end
    end
    return plan, missing, blocked
end

-- itemID -> the item that takes its slot, for the listed items that will not be worn.
function Gear.Conflicts()
    local _, _, blocked = BuildPlan()
    return blocked
end

-- The chat line that names the listed items the player does not have (FR-009). An item neither in the bags nor worn
-- may not be loaded by the client yet (seen 2026-12-04: "item:19972" on the first entry, its link on the second): such
-- an item is asked for, and the line waits until every one has come, at most MISSING_WAIT seconds (an item the client
-- never loads, hidden in Forever until found, then shows as item:<ID>).
local MISSING_WAIT = 2
local missingLine -- the line waiting for item data: { items = { itemID, ... } }

local function ItemLink(itemID)
    local _, link = C_Item.GetItemInfo(itemID)
    return link
end

local function PrintMissing(line)
    if line.printed then
        return
    end
    line.printed = true
    if missingLine == line then
        missingLine = nil
    end
    local names = {}
    for _, itemID in ipairs(line.items) do
        table.insert(names, ItemLink(itemID) or ("item:" .. itemID))
    end
    ns.Print(L["Not in your bags: %s"], table.concat(names, ", "))
end

local function ReportMissing(items)
    local line, unloaded = { items = items }, false
    for _, itemID in ipairs(items) do
        if not ItemLink(itemID) and C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(itemID)
            unloaded = true
        end
    end
    if missingLine then
        PrintMissing(missingLine) -- an older line still waiting: out now, before the new one
    end
    if not unloaded then
        PrintMissing(line)
        return
    end
    missingLine = line
    C_Timer.After(MISSING_WAIT, function() PrintMissing(line) end)
end

local function OnItemData()
    if not missingLine then
        return
    end
    for _, itemID in ipairs(missingLine.items) do
        if not ItemLink(itemID) then
            return
        end
    end
    PrintMissing(missingLine)
end
ns.RegisterEvent("ITEM_DATA_LOAD_RESULT", OnItemData)
ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", OnItemData)

function Gear.Equip()
    -- A swap still on its way (a quick enter after an exit): the slots would show the old items. Equipping also
    -- fails silently while casting (an entry during a mount's cast): the equip waits for the cast's end (OnCastEnd).
    if IsWaiting() or IsCasting() then
        Queue("equip")
        return
    end
    queued = nil
    local plan, missing = BuildPlan()
    if not plan[MAINHAND_SLOT] then
        ns.Print(L["No fishing pole found in your bags."])
    end
    if #missing > 0 then
        ReportMissing(missing)
    end
    local swap = ns.charDB.gearSwap or {}
    -- A restore that never landed is live again: the slot still holds the fishing item.
    for _, entry in pairs(swap) do
        entry.restoring = nil
    end
    -- Ascending order: the main hand goes on before anything that depends on it.
    for slot = FIRST_SLOT, LAST_SLOT do
        local itemID = plan[slot]
        local current = GetInventoryItemID("player", slot)
        if itemID and current ~= itemID then
            -- Keep the oldest "previous": after /reload the fishing item is what is worn now.
            swap[slot] = swap[slot] or { previous = GetInventoryItemLink("player", slot) or false }
            swap[slot].equipped = itemID
            if slot == MAINHAND_SLOT and GetEquipLoc(itemID) == "INVTYPE_2HWEAPON" then
                local offhand = GetInventoryItemLink("player", OFFHAND_SLOT)
                if offhand and not swap[OFFHAND_SLOT] then
                    -- A two-handed pole pushes the off hand into the bags.
                    swap[OFFHAND_SLOT] = { previous = offhand, equipped = false }
                end
                if offhand then
                    Wait(OFFHAND_SLOT) -- the game empties it in the same answer
                end
            end
            Ask(itemID, slot)
        end
    end
    ns.charDB.gearSwap = next(swap) and swap or nil
end

-- Moves the item in an equipment slot to the first regular bag with free space.
-- `reserved` counts slots already promised this frame: free space only updates after the move lands.
local function UnequipToBags(slot, reserved)
    for bag = 0, NUM_BAG_SLOTS or 4 do
        local free, bagType = C_Container.GetContainerNumFreeSlots(bag)
        if free - (reserved[bag] or 0) > 0 and bagType == 0 then
            reserved[bag] = (reserved[bag] or 0) + 1
            -- Before the move, as in Ask: an entry right after must not see the item still in the slot.
            Wait(slot)
            PickupInventoryItem(slot)
            if bag == 0 then
                PutItemInBackpack()
            else
                PutItemInBag(C_Container.ContainerIDToInventoryID(bag))
            end
            return true
        end
    end
    ns.Print(L["No free bag space to take off %s."], GetInventoryItemLink("player", slot) or L["an item"])
    return false
end

-- Slots waiting for the current cast to end: true (all) or a set of slots.
local deferredSlots
-- A restore the combat lockdown refused: it is done when the fight ends. Only that one: gear owed for another reason
-- (full bags, an item gone) waits for the next exit or login, not for every fight (spec 009 review).
local restoreAfterCombat = false
-- A restore asked while the character was dead or a ghost: it is done once the character is alive again (spec 033).
-- Not saved: a login or a /reload while dead reaches RestoreSlots again and waits the same way.
local restoreAfterRevival = false

-- True while the slot still holds what the addon put there (`equipped == false`: the addon left it empty). A slot the
-- player changed while fishing is theirs: neither the restore nor the toggle key's press touches it.
local function StillOurs(slot, entry)
    local current = GetInventoryItemID("player", slot)
    if entry.equipped == false then
        return current == nil
    end
    return current == entry.equipped
end

-- `onlySlots` limits restoring to a subset (the weapons as a fight starts).
function RestoreSlots(onlySlots)
    local swap = ns.charDB.gearSwap
    -- The game refuses an equip while the character is dead or a ghost ("You can't do that when you're dead.",
    -- UI_ERROR_MESSAGE 174, and no PLAYER_EQUIPMENT_CHANGED: spike of 2026-11-30), so nothing is asked then: the
    -- records and any queued action stay, and the revival runs the whole restore (spec 033).
    if ns.IsPlayerDead() then
        restoreAfterRevival = restoreAfterRevival or swap ~= nil
        if not onlySlots then
            restoreAfterCombat = false -- the revival owns the whole restore now (review round 5)
        end
        return
    end
    if not onlySlots then
        restoreAfterRevival = false
    end
    -- Equipping is protected in combat, weapons too (constitution III): in the lockdown nothing is equipped, and the
    -- whole restore waits for the fight's end. Only the moment the fight starts (PLAYER_REGEN_DISABLED) comes before
    -- the lockdown.
    if InCombatLockdown() then
        restoreAfterCombat = restoreAfterCombat or swap ~= nil
        return
    end
    -- A full restore settles the wait, also when nothing is left to restore.
    if not onlySlots then
        restoreAfterCombat = false
    end
    -- Leaving cancels a put-on still waiting for the answers (spec 030 FR-004), also with nothing recorded to put back.
    if queued and queued.kind == "equip" then
        queued = nil
    end
    if not swap then
        return
    end
    -- A swap still on its way (a quick exit after an entry): the slots would show the old items, and the records
    -- would be dropped as "not ours" (spec 030, B1). The restore runs after the answers of its own slots.
    if IsWaiting(onlySlots) then
        Queue("restore", onlySlots)
        return
    end
    -- This run replaces a queued action, unless that one is a full restore and this one only the weapons.
    if not (queued and queued.kind == "restore" and not queued.slots and onlySlots) then
        queued = nil
    end
    -- Equipping fails while casting (e.g. leaving the mode with the bobber still out): retry after the cast.
    if IsCasting() then
        if deferredSlots ~= true then
            deferredSlots = onlySlots or true
        end
        return
    end
    -- A full restore under way settles any wait for a cast's end (a channel whose end never reached OnCastEnd).
    if not onlySlots then
        deferredSlots = nil
    end
    local reserved = {}
    for slot = FIRST_SLOT, LAST_SLOT do
        local entry = swap[slot]
        if entry and (not onlySlots or onlySlots[slot]) then
            local current = GetInventoryItemID("player", slot)
            if not StillOurs(slot, entry) then
                -- The player put something else here while fishing: leave it alone.
                swap[slot] = nil
            elseif entry.previous then
                -- Keep the entry until the swap lands (PLAYER_EQUIPMENT_CHANGED): equipping can fail silently.
                entry.restoring = true
                Ask(entry.previous, slot)
            elseif not current then
                swap[slot] = nil
            elseif UnequipToBags(slot, reserved) then
                swap[slot] = nil
            end
        end
    end
    ns.charDB.gearSwap = next(swap) and swap or nil
end

function Gear.RestoreWeapons()
    RestoreSlots(WEAPON_SLOTS)
end

function Gear.Restore()
    RestoreSlots(nil)
end

function Gear.HasPendingRestore()
    return ns.charDB.gearSwap ~= nil
end

-- The item ID a gear record keeps as the slot's previous item: a link (an entry) or an ID (older records, the tests).
local function PreviousID(entry)
    local previous = entry and entry.previous
    if type(previous) == "number" then
        return previous
    end
    return type(previous) == "string" and tonumber(previous:match("item:(%d+)")) or nil
end

-- The previous item of a slot whose record the press may act on: the slot still holds what the addon put there.
-- A slot whose swap is still on its way counts as the addon's: until the answer it shows the old item (spec 030), and a
-- fight that starts then must still find the weapons (review round 3). An item no longer owned (banked, destroyed) is
-- not asked for: the key then keeps its own binding instead of a press that does nothing (review round 3).
local function ReturnableID(swap, slot)
    local entry = swap and swap[slot]
    if not entry or not (StillOurs(slot, entry) or (waiting[slot] or 0) > GetTime()) then
        return nil
    end
    local id = PreviousID(entry)
    return id and GetItemCount(id) > 0 and id or nil
end

-- The weapons the toggle key's press in a fight brings back (spec 033, contract G1): the main hand's previous item from
-- the gear record, and the off hand's only with it (an empty main hand brings nothing, D9); a slot the player changed
-- by hand is theirs, as for the restore. nil without one.
function Gear.WeaponsToReturn()
    local swap = ns.charDB.gearSwap
    local main = ReturnableID(swap, MAINHAND_SLOT)
    if not main then
        return nil
    end
    return main, ReturnableID(swap, OFFHAND_SLOT)
end

-- True while a weapon slot's restore waits for the current cast's end (contract G2).
function Gear.WeaponsDeferred()
    return deferredSlots == true or (type(deferredSlots) == "table"
        and (deferredSlots[MAINHAND_SLOT] or deferredSlots[OFFHAND_SLOT])) and true or false
end

-- For /okf debug: what an owed restore waits for, or nil.
function Gear.DescribeWait()
    if restoreAfterRevival then
        return "revival"
    elseif restoreAfterCombat then
        return "the fight's end"
    elseif deferredSlots then
        return "the cast's end"
    end
end

-- False (and the off-hand item's link) when the gear swap cannot work: the two-handed pole to equip would push the
-- off-hand item into bags with no free regular slot, and the game refuses the whole swap ("Inventory is full.", seen
-- 2026-11-27; one free slot is enough). Fishing mode then stays off (spec 030, B3).
function Gear.HasRoomForPole()
    if not ns.db.settings.gear then
        return true
    end
    local pole = Gear.GetPole()
    if not pole or GetEquipLoc(pole) ~= "INVTYPE_2HWEAPON" or GetInventoryItemID("player", MAINHAND_SLOT) == pole
        or not GetInventoryItemID("player", OFFHAND_SLOT) then
        return true
    end
    -- With the main hand empty the game would take the pole (the off-hand item goes into the pole's freed bag slot,
    -- V83); the rule stays this strict on purpose: the way back would first find no bag slot for the pole.
    for bag = 0, NUM_BAG_SLOTS or 4 do
        local free, bagType = C_Container.GetContainerNumFreeSlots(bag)
        if (free or 0) > 0 and bagType == 0 then
            return true
        end
    end
    return false, GetInventoryItemLink("player", OFFHAND_SLOT)
end

ns.RegisterEvent("PLAYER_EQUIPMENT_CHANGED", function(_, slot)
    local swap = ns.charDB.gearSwap
    local entry = swap and swap[slot]
    -- `equipped == false` means we left the slot empty, so an empty slot is still ours.
    if entry and entry.restoring and (GetInventoryItemID("player", slot) or false) ~= entry.equipped then
        swap[slot] = nil
        ns.charDB.gearSwap = next(swap) and swap or nil
    end
    -- The game's answer: the slot no longer waits (spec 030).
    waiting[slot] = nil
    Settle()
end)

-- Finish a restore that waited for the cast to end.
local function OnCastEnd(_, unit)
    if unit ~= "player" then
        return
    end
    -- An equip that waited for the cast (RunQueued): the cast is still finishing on this frame.
    if queued and queued.kind == "equip" then
        C_Timer.After(0.2, Settle)
    end
    if not deferredSlots then
        return
    end
    local slots = deferredSlots
    deferredSlots = nil
    if Staying() then
        return -- back in fishing mode: nothing to restore
    end
    -- The cast is still finishing on this frame; equipping right away can still fail.
    C_Timer.After(0.2, function()
        if Staying() then
            return
        end
        RestoreSlots(slots ~= true and slots or nil) -- in the lockdown it waits for the fight's end
    end)
end
ns.RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", OnCastEnd)
ns.RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player", OnCastEnd)
ns.RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player", OnCastEnd)

-- A fight that starts while fishing mode is off and a full restore waits only for slots other than the weapons (a
-- refused hat): the weapons come back now, before the lockdown (constitution III); the rest after the answers. With
-- the mode on, Mode's own PLAYER_REGEN_DISABLED handler (it runs after this one) owns the weapons.
ns.RegisterEvent("PLAYER_REGEN_DISABLED", function()
    if queued and queued.kind == "restore" and not ns.Mode.IsActive() and not IsWaiting(WEAPON_SLOTS) then
        RestoreSlots(WEAPON_SLOTS)
    end
end)

-- The end of a fight finishes a restore the lockdown refused, unless fishing mode is on or leaving: then Mode's own
-- PLAYER_REGEN_ENABLED handler owns it (Mode.Exit, or the mode keeps its gear).
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
    if restoreAfterCombat and not ns.Mode.IsActive() then
        RestoreSlots(nil)
    end
    -- An equip queued through the fight runs now (on the next frame, after Mode's own handler).
    Settle()
end)

-- The revival finishes a restore the death held back (spec 033). The release of the spirit fires PLAYER_ALIVE with the
-- character a ghost (still waiting); the revival at the corpse fires PLAYER_UNGHOST, a resurrection before the release
-- PLAYER_ALIVE with the character alive (spike of 2026-11-30). In a fight the restore waits for its end
-- (restoreAfterCombat); with fishing mode on again, its own entry owns the gear.
-- The corpse revival and the spirit healer were seen to restore the gear; another player's resurrection is assumed
-- to fire one of these events with the character alive (V90, 2026-12-01).
-- An event that came before the state turned alive is looked at again, once a second for a few seconds (reviews); the
-- release (a ghost now) simply waits for the next event after those looks.
local REVIVAL_RETRY, REVIVAL_LOOKS = 1, 5
local OnRevival
OnRevival = function(looks)
    if not restoreAfterRevival then
        return
    end
    if ns.IsPlayerDead() then
        looks = looks or 0
        if looks < REVIVAL_LOOKS then
            C_Timer.After(REVIVAL_RETRY, function()
                OnRevival(looks + 1)
            end)
        end
        return
    end
    restoreAfterRevival = false
    if not ns.Mode.IsActive() then -- with the mode on again, its own entry owns the gear
        RestoreSlots(nil)
    end
end
ns.RegisterEvent("PLAYER_UNGHOST", function()
    OnRevival()
end)
-- A restore asked just before the death (its answer refused at the death, no PLAYER_EQUIPMENT_CHANGED) is owed as much
-- as one asked while dead: the revival tries it again (D10; final review). Only a restore under way (asked and not
-- answered, or waiting for a cast or a queue): gear owed for another reason (full bags) waits for the next exit or
-- login, not for every death. Gear loads before Mode, so this runs before Mode's own PLAYER_DEAD handler.
ns.RegisterEvent("PLAYER_DEAD", function()
    local underWay = deferredSlots ~= nil or (queued and queued.kind == "restore")
    for _, entry in pairs(ns.charDB.gearSwap or {}) do
        underWay = underWay or entry.restoring == true
    end
    if underWay then
        restoreAfterRevival = true
    end
end)
ns.RegisterEvent("PLAYER_ALIVE", function()
    OnRevival()
end)

-- Parses a link, an item ID or an item name typed by the player.
function ns.ParseItem(text)
    text = text and strtrim(text) or ""
    if text == "" then
        return nil
    end
    local itemID = ns.ItemIDFromLink(text) or tonumber(text:match("^(%d+)$"))
    if itemID then
        return itemID
    end
    local _, link = C_Item.GetItemInfo((text:gsub("^%[(.*)%]$", "%1")))
    return ns.ItemIDFromLink(link)
end
