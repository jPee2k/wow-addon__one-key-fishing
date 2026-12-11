-- Luremaster: the Legacy talent that gives an extra fish with a lure on the pole (spec 028). It reads the talent's
-- rank by ID (GameData/Luremaster.lua) and the pole's temporary enchant against the lure enchants
-- (GameData/LureEnchants.lua), keeps each cast's state from its start to its settle, and sorts a catch's loot slots
-- into the base, the camp bonus's extras and the talent's extras (research P1 to P5), for Catch/Stats.lua and
-- CatchDB, which ask it for the cast they settle as they ask Camp.CastMask. It only reads: nothing is cast, used or
-- applied, and no frame is made.
local _, ns = ...

local Luremaster = { private = {} }
ns.Luremaster = Luremaster

local TALENT = ns.GameData.Luremaster
local LURES = ns.GameData.LureEnchants
local KEEP_CASTS = 8 -- a cast's state is kept until it is more than this many casts old

local rank -- 0, 1, 2 or nil
local source = "none" -- "traits" (the talent tree answered), "spell" (the spell is known, the tree is not readable)

---------------------------------------------------------------------------
-- The rank (research P2)
---------------------------------------------------------------------------
local function SpellKnown()
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        return C_SpellBook.IsSpellKnown(TALENT.spell) == true
    end
    return false
end

-- Reads the rank out of combat; returns whether a read happened. The tree is readable a few seconds after a login
-- (TRAIT_CONFIG_LIST_UPDATED) and at once after a /reload (seen in the spike of 2026-11-27). Once the tree answered,
-- a later read that finds nothing keeps the last rank.
function Luremaster.Read()
    if InCombatLockdown() then
        return false
    end
    local info
    if C_Traits and C_Traits.GetConfigIDByTreeID and C_Traits.GetNodeInfo then
        local configID = C_Traits.GetConfigIDByTreeID(TALENT.tree)
        info = configID and C_Traits.GetNodeInfo(configID, TALENT.node)
    end
    local active = type(info) == "table" and not ns.IsSecret(info.activeRank) and info.activeRank
    if type(active) == "number" then
        rank, source = math.max(0, math.min(TALENT.maxRank, math.floor(active))), "traits"
    elseif source ~= "traits" then
        rank, source = nil, SpellKnown() and "spell" or "none"
    end
    return true
end

-- The rank (0, 1, 2, or nil unless the tree answered) and its source ("traits", "spell", "none").
function Luremaster.Rank()
    return rank, source
end

-- For the tests: forget the rank read, as at a fresh login.
function Luremaster.private.Forget()
    rank, source = nil, "none"
end

---------------------------------------------------------------------------
-- The lure on the pole (research P3)
---------------------------------------------------------------------------
-- The main hand's temporary enchant ID when a fishing pole is equipped; false when the pole has none or no pole is
-- equipped; nil when it cannot be read. The time left is not read: it read 0 for lures the key applied (spike). An
-- empty answer of C_PaperDollInfo is taken as "none" only on GetWeaponEnchantInfo's explicit answer.
function Luremaster.LureEnchant()
    if not ns.IsFishingPoleEquipped() then
        return false
    end
    if C_PaperDollInfo and C_PaperDollInfo.GetTemporaryEnchantmentInfo then
        local info = C_PaperDollInfo.GetTemporaryEnchantmentInfo(ns.GameData.EquipSlots.mainHand)
        local enchantID = type(info) == "table" and not ns.IsSecret(info.enchantID) and info.enchantID
        if type(enchantID) == "number" then
            return enchantID
        end
    end
    if GetWeaponEnchantInfo then
        local has, _, _, enchantID = GetWeaponEnchantInfo()
        if not has then
            return false
        end
        return type(enchantID) == "number" and enchantID or nil
    end
    return nil
end

function Luremaster.IsLure(enchantID)
    return enchantID ~= nil and LURES[enchantID] ~= nil
end

---------------------------------------------------------------------------
-- A cast's state (research P4)
---------------------------------------------------------------------------
local casts = {} -- castID -> { rank, enchant (number, false, or nil when not readable), state (once asked) }

-- Whether the enchant (a number, false or nil) is a lure: true, false, or nil when unknown.
local function LureOf(enchant)
    if enchant == nil then
        return nil
    end
    return Luremaster.IsLure(enchant or nil)
end

-- { rank, lure } of the cast: rank as at its start; lure true or false when the start and now agree, nil when it was
-- not readable or changed during the cast (put on or run out). The first answer is kept, so every module settling
-- the cast hears the same. A cast it did not see answers { }.
function Luremaster.CastState(castID)
    local cast = casts[castID]
    if not cast then
        return {}
    end
    if not cast.state then
        local before, now = LureOf(cast.enchant), LureOf(Luremaster.LureEnchant())
        local lure
        if before ~= nil and now ~= nil and before == now then
            lure = before
        end
        cast.state = { rank = cast.rank, lure = lure }
    end
    return cast.state
end

-- Whether a cast in this state could have had a proc: a lure on and rank 1 or 2.
function Luremaster.CouldProc(state)
    return type(state) == "table" and state.lure == true and type(state.rank) == "number" and state.rank >= 1
end

---------------------------------------------------------------------------
-- The sort of a catch (research P5)
---------------------------------------------------------------------------
local CAMP_KINDS = { reagents = true, other = true } -- the camp bonus's own table: ores, bars, herbs, cloth, recipes
local lastSort -- { castID, items, sorted }: Stats and CatchDB settle the same cast with the same item list
local recentSorts = {} -- the last few sorted catches, for /okf debug
local RECENT_SORTS = 3

-- Whether a later slot is the camp's under a lure and a camp bonus (or a state not known): a known camp bonus item,
-- or an item of the camp's kinds; a fish, trophy, container or potion is the talent's, a roll of the water's loot.
-- An item the client does not know yet (no class, not listed; Forever reveals hidden items only when found) is the
-- talent's: a new fish of the water, never one of the camp's reagents, which every client knows.
local function CampItem(itemID)
    if ns.Camp.KnownBonuses(itemID) ~= nil then
        return true
    end
    if ns.GameData.ItemKinds.byItem[itemID] == nil and C_Item.GetItemInfoInstant(itemID) == nil then
        return false
    end
    return CAMP_KINDS[ns.ItemKind(itemID)] == true
end

-- The sorted catch of FISH_CAUGHT's items (data-model.md "Sorted catch"): base[i] = pieces (the first slot that is
-- not a fished quest item, at its loot source's quantity), camp[i] = true, talent[i] = pieces (later slots, and the
-- base slot's merge), procs (1 when the talent has any), state (Luremaster.CastState). Rules (spec 028 FR-005 to
-- FR-007, run over the spike's 667 catches without a slot on the wrong side):
--   without a lure or with rank 0 (the tree answered), nothing is the talent's: the base slot whole, a later slot the
--   camp's; with a lure and no camp bonus (known), a later slot is the talent's; with a lure and a camp bonus, or a
--   lure or camp state not known, a later slot by its kind, and the talent has one extra at most (a merge or a
--   slot): once it has one, the rest are the camp's.
function Luremaster.Sort(items, castID)
    if lastSort and lastSort.castID == castID and lastSort.items == items then
        return lastSort.sorted
    end
    local state = Luremaster.CastState(castID)
    local mask = ns.Camp.CastMask(castID)
    local noCamp = mask == 0 and ns.Camp.CastKnown(castID)
    local sorted = { base = {}, camp = {}, talent = {}, procs = 0, state = state }
    local noTalent = state.lure == false or state.rank == 0
    local hasBase = false
    for i, item in ipairs(items or {}) do
        local itemID = item.itemID
        if itemID and not ns.Camp.IsFishedQuestItem(itemID) then
            local quantity = math.max(1, item.quantity or 1)
            if not hasBase then
                hasBase = true
                local source = item.sourceQuantity
                local base = (type(source) == "number" and source >= 1 and not noTalent) and math.min(quantity, source)
                    or quantity
                sorted.base[i] = base
                if quantity > base then
                    sorted.talent[i] = quantity - base
                end
            else
                local camp
                if noTalent then
                    camp = true
                elseif state.lure == true and noCamp then
                    camp = false
                else
                    camp = next(sorted.talent) ~= nil or CampItem(itemID)
                end
                if camp then
                    sorted.camp[i] = true
                else
                    sorted.talent[i] = quantity
                end
            end
        end
    end
    if next(sorted.talent) then
        sorted.procs = 1
    end
    lastSort = { castID = castID, items = items, sorted = sorted }
    table.insert(recentSorts, 1, { items = items, sorted = sorted })
    recentSorts[RECENT_SORTS + 1] = nil
    return sorted
end

---------------------------------------------------------------------------
-- The debug report (research P15)
---------------------------------------------------------------------------
-- One slot of a sorted catch: "<item> x<qty> (source <n>): base <n>, talent <n>" or "...: camp" / "...: quest".
local function SlotText(item, i, sorted)
    local sides = {}
    if sorted.base[i] then
        table.insert(sides, "base " .. sorted.base[i])
    end
    if sorted.camp[i] then
        table.insert(sides, "camp")
    end
    if sorted.talent[i] then
        table.insert(sides, sorted.base[i] and ("talent " .. sorted.talent[i]) or "talent")
    end
    return ("%s x%d (source %s): %s"):format(tostring(item.itemID), math.floor(item.quantity or 1),
        tostring(item.sourceQuantity or "-"), #sides > 0 and table.concat(sides, ", ") or "outside the sort")
end

-- Lines for /okf debug, English: the rank and its source, the deprecation CVar, the pole's enchant, the last sorted
-- catches with each slot's side, the setting.
function Luremaster.Describe()
    local lines = {}
    table.insert(lines, ("rank: %s (source %s)"):format(rank and tostring(rank) or "unknown", source))
    local fallbacks = C_CVar and C_CVar.GetCVar and C_CVar.GetCVar("loadDeprecationFallbacks")
    table.insert(lines, "loadDeprecationFallbacks: " .. tostring(fallbacks))
    local enchant = Luremaster.LureEnchant()
    table.insert(lines, "pole enchant: " .. (enchant == nil and "unknown" or enchant == false and "none"
        or (tostring(enchant) .. (Luremaster.IsLure(enchant) and ", a lure" or ", not a lure"))))
    for n, entry in ipairs(recentSorts) do
        local texts = {}
        for i, item in ipairs(entry.items) do
            table.insert(texts, SlotText(item, i, entry.sorted))
        end
        table.insert(lines, ("catch %d: lure %s, rank %s; %s"):format(n, tostring(entry.sorted.state.lure),
            tostring(entry.sorted.state.rank), table.concat(texts, "; ")))
    end
    table.insert(lines, "setting luremasterWarning: " .. tostring(ns.db and ns.db.settings.luremasterWarning))
    return lines
end

---------------------------------------------------------------------------
-- The notice when no lure is at hand (research P14, spec 028 FR-020)
---------------------------------------------------------------------------
local warned = false -- the notice was decided for this entry into fishing mode

-- Whether the bags hold any item that puts a lure on (GameData.LureEnchants), on cooldown or not, or the player wears
-- one (the Wide-Brimmed Fishing Hat). The Extravaganza's checklist asks it too (spec 025).
function Luremaster.HasLureItem()
    for _, items in pairs(LURES) do
        for _, itemID in ipairs(items) do
            if ns.Gear.Has(itemID) then
                return true
            end
        end
    end
    return false
end
local LureInBags = Luremaster.HasLureItem

-- At the first cast after fishing mode starts (the pole is equipped by then): with the talent known, no lure enchant
-- on the pole and no lure in the bags, one LURE_WARNING. The text is read when it fires.
local function CheckLure()
    if warned or not ns.Mode.IsActive() or (rank == nil and source == "none") then
        return -- the rank not read yet (the tree answers a few seconds after a login): a later cast decides
    end
    local enchant = Luremaster.LureEnchant()
    if enchant == nil then
        return -- the pole's enchant not readable: a later cast decides
    end
    warned = true
    local known = (rank or 0) >= 1 or source == "spell"
    if not (known and ns.db and ns.db.settings.luremasterWarning) then
        return
    end
    if not Luremaster.IsLure(enchant or nil) and not LureInBags() then
        ns.Fire("LURE_WARNING", ns.L["Luremaster works only with a lure on the pole, and there is none in your bags."])
    end
end

ns.On("MODE_CHANGED", function()
    warned = false
end)

local function OnCastStart()
    if source ~= "traits" then
        Luremaster.Read()
    end
    CheckLure()
    local castID = ns.GetFishingCastID()
    casts[castID] = { rank = source == "traits" and rank or nil, enchant = Luremaster.LureEnchant() }
    for id in pairs(casts) do
        if id < castID - KEEP_CASTS then
            casts[id] = nil
        end
    end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local function ReadNow()
    Luremaster.Read()
end

ns.RegisterEvent("PLAYER_ENTERING_WORLD", ReadNow)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", ReadNow)
ns.RegisterEvent("TRAIT_CONFIG_LIST_UPDATED", ReadNow)
ns.RegisterEvent("TRAIT_CONFIG_UPDATED", ReadNow)
ns.RegisterEvent("TRAIT_NODE_CHANGED", function(_, nodeID)
    if nodeID == TALENT.node then
        Luremaster.Read()
    end
end)
ns.RegisterEvent("TRAIT_TREE_CHANGED", function(_, treeID)
    if treeID == TALENT.tree then
        Luremaster.Read()
    end
end)
-- Catch.lua (earlier in the TOC) has numbered the new cast when this runs.
ns.On("FISHING_CAST_START", OnCastStart)
