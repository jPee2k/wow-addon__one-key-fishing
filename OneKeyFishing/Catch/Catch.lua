-- Catch: turns casts and fishing loot into FISH_CAUGHT / FISH_MISSED messages, and the game's fish lines into
-- FISH_ESCAPED (castID: the fish got away or none was hooked, the answer of a hook press without a catch).
-- FISH_CAUGHT items are { link, itemID, quantity, quality, sourceQuantity }; quality is the loot slot's (or the
-- item's) quality; sourceQuantity is what the slot's loot source gives (GetLootSourceInfo), nil when it gives none: a
-- Luremaster merge shows as a slot quantity above it (spec 028, research P6).
-- Casts are numbered: FISH_CAUGHT (items, castID) and FISH_MISSED (castID) name the cast they settle, and every
-- earlier cast is settled with it (no message comes for those). Whether a catch came from a pool is not known: in
-- Forever a pool catch has the bobber (35591) as its loot source, like open water (V3, seen 2026-11-06).
-- A cast without loot is judged before its FISH_MISSED (specs/032-honest-misses, research R1): a miss when the game
-- ended it (a fish line, or the channel ran out), cut short when the player did (a recast, a step, another spell).
-- FISH_MISSED fires for both; its listeners ask Catch.IsCut(castID), as they ask Camp.CastMask (spec 020).
local _, ns = ...

local Catch = {}
ns.Catch = Catch

-- The quantity the slot's loot sources give: GetLootSourceInfo returns GUID, quantity pairs (seen in the spike of
-- 2026-11-27/28: a Luremaster merge reads 2 in the slot and 1 from the bobber, a stack by nature the same in both).
-- nil when the call is missing or gives no quantity.
local function SourceQuantity(slot)
    if not GetLootSourceInfo then
        return nil
    end
    local values = { GetLootSourceInfo(slot) }
    local total
    for i = 2, #values, 2 do
        local quantity = values[i]
        if type(quantity) == "number" and not ns.IsSecret(quantity) then
            total = (total or 0) + quantity
        end
    end
    return total
end

-- How long after the channel ends fishing loot may still arrive.
local LOOT_GRACE = 1
-- A stop no earlier than this before the channel's end is a channel that ran out (research R1: the spike's early
-- stops came 11 to 26 s before the end, the stops of a channel that ran out 1.7 s after it).
local END_MARGIN_MS = 1000
local KEEP_CASTS = 10 -- casts whose state and judgment are kept (Camp.CastMask keeps as many)
local RECENT = 5 -- judged casts listed by Catch.Describe (/okf debug)

local castID = 0
local caughtCastID = 0 -- the last cast settled as caught or missed; casts up to it take no more loot
local casts = {} -- castID -> { endMS, stopMS, line }: the channel's end (nil: unknown), its stop, a fish line came
local judged = {} -- castID -> "catch" | "miss" | "cut"
local recent = {} -- the last RECENT judged casts, newest first: { castID, result, offsetMS, line }

local function Forget(map)
    for id in pairs(map) do
        if id <= castID - KEEP_CASTS then
            map[id] = nil
        end
    end
end

-- The channel's end in ms on the GetTime clock (UnitChannelInfo's 5th value), or nil when it is not known: no
-- channel, or a secret value (in an instance).
local function ChannelEnd()
    local endMS = select(5, UnitChannelInfo("player"))
    if type(endMS) ~= "number" or ns.IsSecret(endMS) then
        return nil
    end
    return endMS
end

local function Note(id, result, atMS)
    local cast = casts[id] or {}
    judged[id] = result
    Forget(judged)
    table.insert(recent, 1, { castID = id, result = result, line = cast.line,
        offsetMS = cast.endMS and atMS and math.floor(atMS - cast.endMS + 0.5) or nil })
    recent[RECENT + 1] = nil
end

ns.On("FISHING_CAST_START", function()
    castID = castID + 1
    casts[castID] = { endMS = ChannelEnd() }
    Forget(casts)
end)

-- The game may move the channel's end while the line is out (pushback from a hit: UNIT_SPELLCAST_CHANNEL_UPDATE); a
-- channel that then runs out at its new end is the game's end, a miss (review of spec 032, round 1). The player's
-- only: the game sends the event for every channeling unit around.
ns.RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", "player", function(_, unit, _, spellID)
    local cast = casts[castID]
    if unit ~= "player" or not cast or cast.stopMS or not ns.IsFishingSpell(spellID) then
        return
    end
    -- V88, accepted 2026-11-30: in game a mob's hits sent no UNIT_SPELLCAST_CHANNEL_UPDATE and the channel ran out at
    -- its first end (a miss); kept should the game ever move the end
    cast.endMS = ChannelEnd() or cast.endMS
end)

-- The number of the current (or last) cast. Catch.lua handles FISHING_CAST_START before later modules, so they
-- see the new number there.
function ns.GetFishingCastID()
    return castID
end

-- True when the cast ended without loot and was judged cut short (the player ended it before the game did). False
-- for a catch, a miss, a cast not judged yet, or one older than the last KEEP_CASTS.
function Catch.IsCut(id)
    return id ~= nil and judged[id] == "cut"
end

-- Lines for /okf debug: the last judged casts, newest first. English, not localized; the cast number is the
-- session's counter.
function Catch.Describe()
    local lines = {}
    for _, entry in ipairs(recent) do
        local stop = entry.offsetMS and ("stop %s%d ms to the end"):format(entry.offsetMS >= 0 and "+" or "",
            entry.offsetMS) or "end unknown"
        table.insert(lines, ("cast %d: %s, %s%s"):format(entry.castID, entry.result, stop,
            entry.line and ", fish line" or ""))
    end
    return lines
end

ns.RegisterEvent("LOOT_READY", function()
    if not IsFishingLoot() or caughtCastID >= castID then
        return
    end
    caughtCastID = castID
    -- In game the stop comes first and the loot right after it (the spike of 2026-11-30): the line gives the stop.
    local caught = casts[castID]
    Note(castID, "catch", caught and caught.stopMS or GetTime() * 1000)
    local items = {}
    for i = 1, GetNumLootItems() do
        local link = GetLootSlotLink(i)
        if link then
            local _, _, quantity, _, quality = GetLootSlotInfo(i)
            -- The ID comes from the link: GetItemInfoInstant has none for an item the client does not know yet.
            -- Assumed (V27, accepted): the loot link of an item the client does not know yet carries its item ID
            local itemID = ns.ItemIDFromLink(link)
            -- The slot knows the quality also for an item the client has not cached (spec 013 research R2).
            -- GetLootSlotInfo's 5th value is the item quality of fishing loot (green = 2; V51, accepted 2026-11-17)
            if quality == nil and itemID and C_Item.GetItemQualityByID then
                quality = C_Item.GetItemQualityByID(itemID)
            end
            table.insert(items, { link = link, itemID = itemID, quantity = quantity or 1, quality = quality,
                sourceQuantity = SourceQuantity(i) })
        end
    end
    ns.Fire("FISH_CAUGHT", items, castID)
end)

-- The game's own lines for a fish that got away or was not hooked, while the line is out or just after it: the
-- answer of a hook press that caught nothing. FISH_ESCAPED (castID), once per cast; the cast is still settled by
-- FISH_MISSED, and the line makes it a miss, not a cast cut short. The lines are compared with the client's own
-- strings, so every client language works (constitution Principle II).
local lineOut = false
local stoppedAt -- GetTime() of the last FISHING_CAST_STOP
local escapedCastID = 0

ns.On("FISHING_CAST_START", function()
    lineOut = true
end)

-- Seen in game 2026-11-16 (V47): "No fish are hooked." comes as UI_INFO_MESSAGE (417, the text as 2nd argument) and
-- ends the line. UI_ERROR_MESSAGE is read as well, as ForeverFishing does, in case a client sends a line that way.
-- "Your fish got away!" never came in the spike of 2026-11-30; it is still read (V87, accepted: a miss as in 1.8.0).
local function OnGameLine(_, _, message)
    if ns.IsSecret(message) or (message ~= ERR_FISH_ESCAPED and message ~= ERR_FISH_NOT_HOOKED) then
        return
    end
    local recentLine = lineOut or (stoppedAt and GetTime() - stoppedAt <= LOOT_GRACE)
    -- caughtCastID: the loot of this cast already came (within LOOT_GRACE no miss is settled yet), so the line does
    -- not answer a press without a catch.
    if recentLine and escapedCastID < castID and caughtCastID < castID then
        escapedCastID = castID
        if casts[castID] then
            casts[castID].line = true
        end
        ns.Fire("FISH_ESCAPED", castID)
    end
end
ns.RegisterEvent("UI_INFO_MESSAGE", OnGameLine)
ns.RegisterEvent("UI_ERROR_MESSAGE", OnGameLine)

-- The judgment of a cast without loot (research R1), in this order.
local function Judge(id)
    local cast = casts[id]
    if not cast or cast.line or not cast.endMS or not cast.stopMS then
        return "miss"
    end
    -- V86, seen in game 2026-11-30 (the checklist honest-misses.md): a press without a catch shows a fish line before
    -- the stop, a channel that runs out stops after its end (+1.7 to +2.6 s), any other early stop is the player's
    if cast.stopMS >= cast.endMS - END_MARGIN_MS then
        return "miss"
    end
    return "cut"
end

ns.On("FISHING_CAST_STOP", function()
    lineOut = false
    stoppedAt = GetTime()
    local stoppedID = castID
    local stopped = casts[stoppedID]
    if stopped then
        stopped.stopMS = GetTime() * 1000
        -- A catch noted at a loot that came before the stop (the tests' order): its /okf debug line gives the stop.
        local entry = recent[1]
        if entry and entry.castID == stoppedID and stopped.endMS then
            entry.offsetMS = math.floor(stopped.stopMS - stopped.endMS + 0.5)
        end
    end
    C_Timer.After(LOOT_GRACE, function()
        -- Also when the next cast already started: a quick recast must not hide the cast that ended.
        if caughtCastID < stoppedID then
            -- Settled as a miss: later fishing loot (e.g. fishing outside the mode) must not count for it.
            caughtCastID = stoppedID
            local cast = casts[stoppedID]
            Note(stoppedID, Judge(stoppedID), cast and cast.stopMS)
            ns.Fire("FISH_MISSED", stoppedID)
        end
    end)
end)
