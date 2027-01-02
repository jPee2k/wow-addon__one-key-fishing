-- Stats: casts, catches, misses, caught items and time, per session, per zone and in total (per character).
-- Time is counted in segments: a segment runs while fishing mode is on (and the player is not AFK, if
-- that option is on) and is added to the buckets when it ends, on zone change and on logout.
-- A session lasts until the next login (not /reload) or until it is reset.
-- The money (spec 035): a catch keeps the value it had when it was caught. This file reads it (GetValue,
-- GetTalentValue, GetItemValue, OpenPieces); the module's second file, Catch/Receipt.lua, records it. Receipt.lua is
-- a file added by an update, and the game loads a new file only after a restart: until then this file works without
-- it (the values read at today's prices, as they did before the receipt).
local _, ns = ...
local L = ns.L

local Stats = {}
ns.Stats = Stats

local zoneKey, zoneName
local segmentStart -- GetTime() when the running time segment began
local castStart -- GetTime() when the current cast began
local castChannelStart -- channel start time (ms) of the current cast, which identifies it across a /reload

local OPEN_SECONDS = 7 * 86400 -- a catch without a fresh auction price waits this long for one (Receipt.lua)

-- bonusCasts, bonusCatches (spec 020): casts with a camp bonus, and those of them that caught a known bonus item
-- (Fishing/Camp.lua); a bucket saved before them reads them as 0 (Add). talentProcs, talentItems (spec 028): catches
-- with a Luremaster extra and the extra pieces per item (items keeps every piece); missing in an older bucket.
-- cut (spec 032): the casts the player cut short (Catch.IsCut); misses holds only the game's misses since then (a
-- bucket of 1.8.0 keeps its old count); missing in an older bucket, read as 0.
-- worth, worthItems, talentWorth (spec 035): the recorded value of the catches, per item, and of the Luremaster
-- extras, in copper; written only by Catch/Receipt.lua; missing in an older bucket, read as 0.
local function NewBucket()
    return { casts = 0, catches = 0, misses = 0, cut = 0, modeTime = 0, castTime = 0, items = {}, bonusCasts = 0,
        bonusCatches = 0, talentProcs = 0, talentItems = {}, worth = 0, worthItems = {}, talentWorth = 0 }
end

local function NewSession()
    local session = NewBucket()
    -- Its start is also the session's key in the receipt's open catches (Receipt.lua): a session made in the second
    -- of the one before it (a reset right after a catch) starts a second later, so the two stay apart.
    local previous = ns.charDB and ns.charDB.session
    session.started = math.max(time(), (previous and tonumber(previous.started) or 0) + 1)
    session.skillStart = ns.Skill.Get()
    return session
end

---------------------------------------------------------------------------
-- Zones
---------------------------------------------------------------------------
-- "Zone - Subzone" (or just the zone) in the client's language, for the player on map mapID.
function Stats.PlaceName(mapID)
    local info = mapID and C_Map.GetMapInfo(mapID)
    local zone = info and info.name or GetZoneText() or "?"
    local subZone = GetSubZoneText() or ""
    return (subZone ~= "" and subZone ~= zone) and (zone .. " - " .. subZone) or zone
end

local function ReadZone()
    local mapID = C_Map.GetBestMapForUnit("player")
    return tostring(mapID or 0) .. ":" .. (GetSubZoneText() or ""), Stats.PlaceName(mapID)
end

local function CurrentZoneBucket()
    if not zoneKey then
        zoneKey, zoneName = ReadZone()
    end
    local zones = ns.charDB.stats.zones
    local bucket = zones[zoneKey]
    if not bucket then
        bucket = NewBucket()
        zones[zoneKey] = bucket
    end
    bucket.name = zoneName
    return bucket
end

local function ForEachLiveBucket(fn)
    fn(ns.charDB.session)
    fn(ns.charDB.stats.total)
    fn(CurrentZoneBucket())
end

-- Bumped on every change of the statistics; the statistics window redraws when it changed.
local version = 0

function Stats.GetVersion()
    return version
end

local function Changed()
    version = version + 1
end

-- What Catch/Receipt.lua shares with this file (no file of another folder reads it): the three live buckets, the
-- key of the zone bucket a catch is counted in, the version bump, how long a catch stays open; Receipt.lua adds
-- Record.
Stats.private = {
    ForEachLiveBucket = ForEachLiveBucket,
    Changed = Changed,
    OPEN_SECONDS = OPEN_SECONDS,
    ZoneKey = function()
        CurrentZoneBucket()
        return zoneKey
    end,
}

-- A field a saved bucket does not have yet counts from 0.
local function Add(field, amount)
    ForEachLiveBucket(function(bucket) bucket[field] = (bucket[field] or 0) + amount end)
    Changed()
end

---------------------------------------------------------------------------
-- Time
---------------------------------------------------------------------------
-- Whether the game marks the player away. In the chat lockdown (a battleground, a boss fight in an instance) the answer
-- is a secret value, which cannot be tested: it counts as not away.
local function IsAway()
    local away = UnitIsAFK("player")
    return not ns.IsSecret(away) and away
end

local function ShouldTimerRun()
    return ns.Mode.IsActive() and not (ns.db.settings.pauseOnAFK and IsAway())
end

local function FlushTime()
    local now = GetTime()
    if segmentStart then
        Add("modeTime", now - segmentStart)
        segmentStart = nil
    end
    if castStart then
        Add("castTime", now - castStart)
        castStart = now
    end
end

local function UpdateTimer()
    FlushTime()
    if ShouldTimerRun() then
        segmentStart = GetTime()
    end
end

-- Seconds not yet added to the session / current zone / total buckets.
function Stats.GetLiveTime()
    local now = GetTime()
    return segmentStart and (now - segmentStart) or 0, castStart and (now - castStart) or 0
end

local function OnZoneChanged()
    local key, name = ReadZone()
    if key == zoneKey then
        return
    end
    FlushTime() -- into the zone we are leaving
    zoneKey, zoneName = key, name
    UpdateTimer()
    Changed()
end

---------------------------------------------------------------------------
-- Access for the UI
---------------------------------------------------------------------------
function Stats.GetSession()
    return ns.charDB.session
end

-- Fishing mode time of this session, including the running segment.
function Stats.GetSessionTime()
    local session = ns.charDB.session
    return session and (session.modeTime + Stats.GetLiveTime()) or 0
end

-- Seconds -> "H:MM:SS".
function Stats.FormatTime(seconds)
    seconds = math.floor(seconds or 0)
    return ("%d:%02d:%02d"):format(math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60)
end

-- An amount per hour of `seconds` of fishing time, or nil under a minute (too short to say): the statistics table's
-- rates and the compact view's gold per hour (spec 036) share it.
function Stats.PerHour(amount, seconds)
    if seconds < 60 then
        return nil
    end
    return amount / (seconds / 3600)
end

-- Seconds -> "45m" or "1h 23m", for totals where seconds would only add noise.
function Stats.FormatShortTime(seconds)
    local minutes = math.floor((seconds or 0) / 60)
    if minutes < 60 then
        return (L["%dm"]):format(minutes)
    end
    return (L["%dh %02dm"]):format(math.floor(minutes / 60), minutes % 60)
end

function Stats.GetTotal()
    return ns.charDB.stats.total
end

function Stats.GetCurrentZone()
    return CurrentZoneBucket()
end

function Stats.GetZones()
    return ns.charDB.stats.zones
end

---------------------------------------------------------------------------
-- The value of the catches (spec 035): what Receipt.lua recorded when they were made
---------------------------------------------------------------------------
-- The pieces of a bucket the receipt does not hold, by item, or nil: the copies Receipt.lua set apart while its
-- snapshot of the older catches is pending (or an item waits for its data); every piece while Receipt.lua is not
-- loaded (an update without a game restart) and has never looked at the character. With Receipt.lua loaded a nil
-- state reads no piece: it records every catch, so reading them too would count them twice.
local function Unpriced(bucket, copies, counts)
    if bucket[copies] then
        return bucket[copies]
    end
    if ns.charDB.receipt.snapshot == nil and not Stats.private.Record then
        return bucket[counts]
    end
    return nil
end

local function AtTodaysPrices(pieces)
    local value = 0
    for itemID, count in pairs(pieces or {}) do
        value = value + count * ns.Prices.Get(itemID)
    end
    return value
end

-- The recorded value of a bucket's catches, in copper; the pieces the receipt does not hold at today's prices. A
-- bucket without the fields (older data, a table of a test) reads 0 for them.
function Stats.GetValue(bucket)
    return (bucket.worth or 0) + AtTodaysPrices(Unpriced(bucket, "unpriced", "items"))
end

-- The value of a bucket's Luremaster extras (spec 028), as GetValue; it is also inside GetValue.
function Stats.GetTalentValue(bucket)
    return (bucket.talentWorth or 0) + AtTodaysPrices(Unpriced(bucket, "unpricedTalent", "talentItems"))
end

-- The value of one item in a bucket; the items of a bucket add up to GetValue.
function Stats.GetItemValue(bucket, itemID)
    local value = bucket.worthItems and bucket.worthItems[itemID] or 0
    local old = Unpriced(bucket, "unpriced", "items")
    if old and old[itemID] then
        value = value + old[itemID] * ns.Prices.Get(itemID)
    end
    return value
end

-- The pieces that wait for a fresh auction price right now (the Value row's tooltip): the open catches of
-- Receipt.lua, without those no price can reach: none while auction prices are off, not a group past its
-- OPEN_SECONDS (it is closed at the next check), not a catch of an item the client did not know (its vendor price
-- is missing: it waits for the item's data first).
function Stats.OpenPieces()
    if not ns.db.settings.auctionPrices then
        return 0
    end
    local pieces, now = 0, time()
    for _, group in ipairs(ns.charDB.receipt.open) do
        if not group.u and now - group.t <= OPEN_SECONDS then
            pieces = pieces + group.n
        end
    end
    return pieces
end

function Stats.ResetSession()
    FlushTime()
    ns.charDB.session = NewSession()
    UpdateTimer()
    Changed()
end

function Stats.ResetAll()
    FlushTime()
    ns.charDB.stats = { total = NewBucket(), zones = {} }
    ns.charDB.session = NewSession()
    -- The receipt: no open catch is left, and nothing old is left to value (Receipt.lua's snapshot state "none").
    -- Without Receipt.lua the state stays nil, "not looked at": the catches made until it loads still read at
    -- today's prices and are valued by its snapshot then.
    ns.charDB.receipt = { open = {}, missing = {}, snapshot = Stats.private.Record and "none" or nil }
    UpdateTimer()
    Changed()
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
-- A cast picked up again after a /reload was already counted: the channel start time identifies it.
-- Its time so far was flushed on logout, so its time counts from now.
ns.On("FISHING_CAST_START", function()
    local _, _, _, startMS = UnitChannelInfo("player")
    if not (startMS and startMS == ns.charDB.countedCast) then
        Add("casts", 1)
    end
    ns.charDB.countedCast = nil
    castChannelStart = startMS
    castStart = GetTime()
end)

ns.On("FISHING_CAST_STOP", function()
    castChannelStart = nil
    if castStart then
        Add("castTime", GetTime() - castStart)
        castStart = nil
    end
end)

-- The camp bonus of the cast (spec 020): asked from Camp, which keeps a cast's mask until it settles. A catch's loot
-- is sorted by Luremaster (spec 028), so the talent's second fish is no camp bonus catch.
local function AddBonus(castID, items)
    local mask = ns.Camp.CastMask(castID)
    if mask > 0 then
        Add("bonusCasts", 1)
        if ns.Camp.IsBonusCatch(mask, items, items and ns.Luremaster.Sort(items, castID)) then
            Add("bonusCatches", 1)
        end
    end
end

-- The Luremaster extras of a catch (spec 028): counted whatever the cast's state, since the loot shows them.
local function AddTalent(castID, items)
    local sorted = ns.Luremaster.Sort(items, castID)
    if sorted.procs == 0 then
        return
    end
    Add("talentProcs", sorted.procs)
    for i, pieces in pairs(sorted.talent) do
        local itemID = items[i] and items[i].itemID
        if itemID then
            ForEachLiveBucket(function(bucket)
                bucket.talentItems = bucket.talentItems or {}
                bucket.talentItems[itemID] = (bucket.talentItems[itemID] or 0) + pieces
            end)
        end
    end
end

ns.On("FISH_CAUGHT", function(items, castID)
    Add("catches", 1)
    AddBonus(castID, items)
    AddTalent(castID, items)
    for _, item in ipairs(items) do
        local itemID = item.itemID
        if itemID then
            ForEachLiveBucket(function(bucket)
                bucket.items[itemID] = (bucket.items[itemID] or 0) + item.quantity
            end)
        end
    end
    Changed()
    -- The value of each item at this moment goes into the receipt, the talent's extra pieces among them (spec 035),
    -- after the counts and one item at a time, so an error there costs no count and no other item's value. Without
    -- Receipt.lua (an update without a game restart) nothing is recorded: its snapshot values these pieces with the
    -- older ones at the first login that loads it.
    local Record = Stats.private.Record
    if Record then
        local sorted = ns.Luremaster.Sort(items, castID)
        for i, item in ipairs(items) do
            if item.itemID then
                ns.Safe("Receipt", Record, item.itemID, item.quantity, sorted.talent[i] or 0)
            end
        end
    end
end)

-- A cast cut short (spec 032) is no miss: it counts in cut. Both are casts with a camp bonus when they had one.
ns.On("FISH_MISSED", function(castID)
    Add(ns.Catch.IsCut(castID) and "cut" or "misses", 1)
    AddBonus(castID, nil)
end)

ns.On("MODE_CHANGED", UpdateTimer)
ns.On("SETTINGS_CHANGED", UpdateTimer)

ns.RegisterUnitEvent("PLAYER_FLAGS_CHANGED", "player", function(_, unit)
    if unit == "player" then
        UpdateTimer()
    end
end)

ns.RegisterEvent("PLAYER_LOGIN", function()
    ns.charDB.stats = ns.charDB.stats or { total = NewBucket(), zones = {} }
    ns.charDB.session = ns.charDB.session or NewSession()
end)

ns.RegisterEvent("PLAYER_ENTERING_WORLD", function(_, isInitialLogin)
    if isInitialLogin then
        ns.charDB.session = NewSession()
    end
    FlushTime() -- after a loading screen: into the zone we came from
    zoneKey, zoneName = ReadZone()
    UpdateTimer()
    Changed()
end)

ns.RegisterEvent("ZONE_CHANGED", OnZoneChanged)
ns.RegisterEvent("ZONE_CHANGED_INDOORS", OnZoneChanged)
ns.RegisterEvent("ZONE_CHANGED_NEW_AREA", OnZoneChanged)
ns.RegisterEvent("PLAYER_LOGOUT", function()
    FlushTime()
    ns.charDB.countedCast = castChannelStart -- a cast still running across a /reload is not counted again
end)
-- Loading screens do not count as fishing time; PLAYER_ENTERING_WORLD restarts the timer.
ns.RegisterEvent("PLAYER_LEAVING_WORLD", FlushTime)
