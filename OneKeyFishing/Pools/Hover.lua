-- Pools/Hover.lua: the object under the mouse while fishing (docs/architecture/pools.md, specs/040-fishing-pools
-- research R3, R4, R19). Layer 1 (Game). While fishing mode is on and the player is out of a fight, a poll reads the
-- world cursor's tooltip data: a world object whose name is in the name tables (Pools/Knowledge.lua) is a hover of
-- those pool kinds. The hover lives HOVER_SECONDS while the player stays within HOVER_YARDS and does not turn more
-- than STICKY_TURN; the name is kept only for the notice and the learning, never stored. Passive only: nothing is
-- cast, clicked, targeted or turned (constitution I). Also the one-time tip and the "pool nearby" notice
-- (POOL_NOTICE), each only with settings.poolNotices and out of a fight.
local _, ns = ...
local L = ns.L
local Pools = ns.Pools
local P = Pools.private

P.HOVER_POLL = 0.2 -- seconds between two reads (the event alone does not fire again over the same object)
P.HOVER_SECONDS = 60
P.HOVER_YARDS = 5
P.STICKY_TURN = 20 -- degrees; the hover and the sticky pool end on a larger turn
P.TIP_YARDS = 60 -- the one-time tip: a spot of the current map this near when fishing mode is on
P.NOTICE_YARDS = 30 -- the notice's spot: the nearest within this of the point ESTIMATE_YARDS ahead, else a square
P.MAX_UNKNOWN_NAMES = 32 -- names read this session that no table holds (the learning's candidates)

local hover -- { ids, time, mapID, x, y, facing, name }
local unknownHover -- the same for a name no table holds: { name, folded, time, mapID, x, y, facing } (the learning)
local noticed = {} -- spot key -> true: the "pool nearby" notice given this session
P.unknownNames = {} -- folded name -> { name, time }: names this session read that no table holds

-- The world object's name under the mouse, or nil: only over the 3D world (the mouse on no frame of the UI, not
-- mouselooking), an Object tooltip, a plain text that is not the bobber's.
local bobberNames = {} -- the names the own bobber had under the soft target this session (the client's language)

local function WorldObjectName()
    -- GetMouseFoci() gives no frame over the 3D world (WorldFrame alone is taken too) and the frame under the mouse
    -- over the UI, so the filter takes world objects only (V126, confirmed 2026-12-18)
    local foci = GetMouseFoci()
    if type(foci) ~= "table" or #foci > 1 or (foci[1] ~= nil and foci[1] ~= WorldFrame) or IsMouselooking() then
        return nil
    end
    local data = C_TooltipInfo.GetWorldCursor()
    if type(data) ~= "table" or ns.IsSecret(data) or data.type ~= Enum.TooltipDataType.Object then
        return nil
    end
    local line = type(data.lines) == "table" and data.lines[1]
    local text = type(line) == "table" and line.leftText
    if type(text) ~= "string" or ns.IsSecret(text) or text == "" then
        return nil
    end
    local bobber = UnitName("softinteract")
    if bobber ~= nil and not ns.IsSecret(bobber) then
        if ns.IsBobberTargeted() then
            bobberNames[bobber] = true -- the own bobber: its name is any player's bobber's
        end
        if bobber == text then
            return nil
        end
    end
    if bobberNames[text] then
        return nil -- another player's bobber, the own soft target elsewhere
    end
    return text
end

-- Keeps a name no table holds for the debug report, at most MAX_UNKNOWN_NAMES this session; the folded name, or nil
-- for a name never taken for a pool.
local function KeepUnknown(text)
    local folded = ns.FoldCase(text)
    if P.IsBlockedName(ns.ClientLocale(), folded) then
        return nil
    end
    if P.unknownNames[folded] then
        P.unknownNames[folded].time = GetTime()
    elseif ns.CountKeys(P.unknownNames) < P.MAX_UNKNOWN_NAMES then
        P.unknownNames[folded] = { name = text, time = GetTime() }
    end
    return folded
end

-- True while a hover holds: its time not run out, the player on its map, within HOVER_YARDS and not turned more than
-- STICKY_TURN (on a map without a size the move is not measured). place: the player's, asked when not given.
local function StillValid(h, place)
    if GetTime() - h.time > P.HOVER_SECONDS then
        return false
    end
    place = place or P.PlayerPlace()
    local yards = h.x and place.x and place.mapID == h.mapID and P.Yards(h.mapID, h, place)
    if place.mapID ~= h.mapID or (yards and yards > P.HOVER_YARDS) then
        return false
    end
    return not (h.facing and place.facing and P.Turn(h.facing, place.facing) > P.STICKY_TURN)
end

-- The valid hover, or nil (cleared when its time ran out, the player moved or turned). place: as in StillValid.
function P.Hover(place)
    if hover and not StillValid(hover, place) then
        hover = nil
    end
    return hover
end

-- The valid hover of a name no table holds, or nil: the learning's (Judge.lua, research R7).
function P.UnknownHover()
    if unknownHover and not StillValid(unknownHover) then
        unknownHover = nil
    end
    return unknownHover
end

function P.ClearHover()
    hover, unknownHover = nil, nil
end

-- The notices may show: the switch on and out of a fight.
local function MayNotify()
    return ns.db.settings.poolNotices and not InCombatLockdown() and not ns.Mode.InFight()
end

-- The key of the spot a place points at (a hover's, for the notice): the nearest
-- spot within NOTICE_YARDS of the point ESTIMATE_YARDS ahead, else the NOTICE_YARDS square of that point; nil without
-- a position.
function P.SpotKey(place)
    local x, y = P.Ahead(place)
    if not x then
        return nil
    end
    local width, height = P.MapYards(place.mapID)
    local spot, yards = Pools.NearestSpot(place.mapID, x, y)
    if spot and yards <= P.NOTICE_YARDS then
        return ("%d:%d:%d"):format(place.mapID, math.floor(spot.x * 1000 + 0.5), math.floor(spot.y * 1000 + 0.5))
    end
    return ("%d:sq:%d:%d"):format(place.mapID, math.floor(x * width / P.NOTICE_YARDS),
        math.floor(y * height / P.NOTICE_YARDS))
end

-- The "pool nearby" notice for a new hover, once per spot and session.
local function Notice(newHover, place)
    local key = P.SpotKey(place)
    if not key or noticed[key] or not MayNotify() then
        return
    end
    noticed[key] = true
    ns.Fire("POOL_NOTICE", L["Fishing pool nearby: %s"]:format(newHover.name))
end

local tipShown = false -- the tip of this session

-- The tests' way to a new session.
function P.ResetTip()
    tipShown = false
end

-- The tip, once per session: the first time fishing mode is on with a spot of the current map within TIP_YARDS; a long
-- toast (POOL_NOTICE's second value) and a chat line, so it can be read.
function P.CheckTip()
    if tipShown or not MayNotify() then
        return
    end
    local place = P.PlayerPlace()
    if not (place.mapID and place.x) then
        return
    end
    local _, yards = Pools.NearestSpot(place.mapID, place.x, place.y)
    if yards and yards <= P.TIP_YARDS then
        tipShown = true
        local tip = L["Hover a fishing pool with the mouse before you cast: its catches are then counted apart."]
        ns.Print(tip)
        ns.Fire("POOL_NOTICE", tip, true)
    end
end

local lastRead = {} -- { text, mapID, stamp, ids }: the last name read, its kinds on that map (nil for no pool's name)

local function KindsOf(text, mapID)
    local stamp = Pools.Stamp()
    if lastRead.text ~= text or lastRead.mapID ~= mapID or lastRead.stamp ~= stamp then
        local ids = P.LookupName(text)
        lastRead.text, lastRead.mapID, lastRead.stamp = text, mapID, stamp
        lastRead.ids = ids and P.NarrowToZone(ids, mapID)
    end
    return lastRead.ids
end

-- Writes a read of `text` at `place` into a hover's table.
local function Renew(h, text, place)
    h.name, h.time, h.mapID, h.x, h.y, h.facing = text, place.time, place.mapID, place.x, place.y, place.facing
end

-- One read of the object under the mouse (the poll's step). A known pool name makes the hover, narrowed to the kinds
-- of the current zone; the same hover again renews its table.
function P.Read()
    if not ns.Mode.IsActive() or InCombatLockdown() or ns.Mode.InFight() or UnitIsDeadOrGhost("player") then
        return
    end
    local text = WorldObjectName()
    if not text then
        return
    end
    local place = P.PlayerPlace()
    local ids = KindsOf(text, place.mapID)
    if not ids then
        local folded = KeepUnknown(text)
        if folded then
            unknownHover = unknownHover or {}
            unknownHover.folded = folded
            Renew(unknownHover, text, place)
        end
        return
    end
    local fresh = not P.Hover(place)
    hover = hover or {}
    hover.ids = ids
    Renew(hover, text, place)
    if fresh then
        Notice(hover, place)
    end
end

local TIP_EVERY = 5 -- seconds between two checks of the tip

-- The poll: a hidden frame's OnUpdate, shown only while fishing mode is on (a timer chain would keep running in the
-- tests' long waits). It reads every HOVER_POLL seconds and checks the tip every TIP_EVERY.
local poller = CreateFrame("Frame")
poller:Hide()
local sinceRead, sinceTip = 0, 0
poller:SetScript("OnUpdate", function(_, elapsed)
    sinceRead, sinceTip = sinceRead + elapsed, sinceTip + elapsed
    if sinceRead < P.HOVER_POLL then
        return
    end
    sinceRead = 0
    ns.Safe("Pools.Read", P.Read)
    if sinceTip >= TIP_EVERY then
        sinceTip = 0
        ns.Safe("Pools.CheckTip", P.CheckTip)
    end
end)
P.poller = poller

ns.On("MODE_CHANGED", function(on)
    if on then
        sinceRead, sinceTip = 0, 0
        poller:Show()
        P.Read()
        P.CheckTip()
    else
        poller:Hide()
        hover, unknownHover = nil, nil
    end
end)
