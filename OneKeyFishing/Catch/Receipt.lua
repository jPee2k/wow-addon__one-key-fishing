-- Receipt: the money of the statistics (the second file of ns.Stats, specs/035-catch-receipt). A catch records what
-- it was worth at the moment it was caught: its pieces times Prices.Get, in the session, the zone and the total, per
-- item, and the Luremaster extras' part of it apart. Stats.lua's value functions read these sums, so the value rows
-- no longer move with the auction house.
-- Open catches: a catch whose item has no fresh reliable auction price (older than a day, missing, on few lots) is
-- recorded like any other and also kept in a saved group (item, zone, day, session). The first reliable price newer
-- than the group's last catch re-prices it once; after 7 days it is closed as it was recorded. A catch of an item
-- the client has no data for is open the same way until the data comes. No auction request is ever sent for this.
-- The snapshot: the catches made before the receipt have counts only. Once per character they are valued at the
-- prices of that day, when their items' data has come or after DATA_WAIT; until then they read at today's
-- prices, as they always did. An item whose data has not come by then keeps reading so and is valued when its data
-- comes, at any later login too: it is never written down without its vendor price.
local _, ns = ...

local Stats = ns.Stats
local private = Stats.private

local DAY = 86400
local OPEN_SECONDS = private.OPEN_SECONDS -- an open catch waits this long for a fresh price
local DATA_WAIT = 30 -- seconds the items' data gets to come: for the snapshot, and for a group past its time
local START_DELAY = 2 -- seconds after the first loading screen: Auctionator's prices are ready by then (Prices.lua)
local DATA_REQUESTS_PER_STEP = 20 -- item data requests per frame step, the catalog's pace

-- Adds copper to a bucket's recorded value, to the item's part of it and to the Luremaster extras' part.
local function AddWorth(bucket, itemID, value, talentValue)
    bucket.worth = (bucket.worth or 0) + value
    local items = bucket.worthItems
    if not items then
        items = {}
        bucket.worthItems = items
    end
    items[itemID] = (items[itemID] or 0) + value
    bucket.talentWorth = (bucket.talentWorth or 0) + talentValue
end

---------------------------------------------------------------------------
-- Open or closed
---------------------------------------------------------------------------
-- The client has the item's data (so its vendor price, its quality and whether it can be sold are known). This
-- sends no request: C_Item.GetItemInfo would ask the server for every item that is not cached, and the snapshot looks
-- at all of a character's caught items at once.
local function Known(itemID)
    if type(C_Item.IsItemDataCachedByID) ~= "function" then
        return C_Item.GetItemInfo(itemID) ~= nil -- a client without the call: the data answers itself
    end
    return C_Item.IsItemDataCachedByID(itemID) == true
end

-- Asks the game for an item's data (nothing on a client without the call).
local function RequestData(itemID)
    if type(C_Item.RequestLoadItemDataByID) == "function" then
        C_Item.RequestLoadItemDataByID(itemID)
    end
end

-- Closes what is due (below). Forward declared: a catch calls it for its item's earlier catches, a group's last wait
-- calls it again.
local CheckOpen

-- The check runs from the login's own run on (START_DELAY after the first loading screen): an item data event while
-- the addons load or an early price notice comes before Auctionator's prices are ready and the session is made.
local ready = false

-- The items whose data has something to do here (OnItemData): those of `missing` and of the open groups. Read from
-- the lists when asked for after a change of theirs (awaitedOf nil) or from another receipt (Stats.ResetAll).
local awaited, awaitedOf = {}, nil

local function ListsChanged()
    awaitedOf = nil
end

local function IsAwaited(itemID)
    local receipt = ns.charDB.receipt
    if awaitedOf ~= receipt then
        wipe(awaited)
        for _, waiting in ipairs(receipt.missing) do
            awaited[waiting] = true
        end
        for _, group in ipairs(receipt.open) do
            awaited[group.i] = true
        end
        awaitedOf = receipt
    end
    return awaited[itemID] == true
end

-- An open group of the item waits for the item's data.
local function WaitsForData(itemID)
    for _, group in ipairs(ns.charDB.receipt.open) do
        if group.u and group.i == itemID then
            return true
        end
    end
    return false
end

-- A known item's catch stays open when a fresh auction price may still come for it: auction prices are on, the item
-- can be sold at auction and is no junk, and no reliable price of at most a day exists now.
local function StaysOpen(itemID)
    if not ns.db.settings.auctionPrices or not ns.Prices.CanAuction(itemID) or ns.Prices.IsJunk(itemID) then
        return false
    end
    return not ns.Prices.IsFresh(itemID)
end

-- Values a group at today's price and puts the difference into the buckets that hold its pieces: the total, its
-- zone, and the session when it is still the running one.
local function Revalue(group)
    local price = ns.Prices.Get(group.i)
    local value, talentValue = group.n * price, group.tn * price
    local difference, talentDifference = value - group.v, talentValue - group.tv
    group.v, group.tv = value, talentValue
    if difference == 0 and talentDifference == 0 then
        return
    end
    AddWorth(ns.charDB.stats.total, group.i, difference, talentDifference)
    local zone = ns.charDB.stats.zones[group.z]
    if zone then
        AddWorth(zone, group.i, difference, talentDifference)
    end
    local session = ns.charDB.session
    if session and session.started == group.s then
        AddWorth(session, group.i, difference, talentDifference)
    end
end

-- The open group of an item caught now: the same item, zone bucket, day and session (a re-pricing changes the
-- session's sums only for the catches of the running session).
local function GroupFor(itemID)
    local open = ns.charDB.receipt.open
    local zone, day, session = private.ZoneKey(), math.floor(time() / DAY), ns.charDB.session.started
    for _, group in ipairs(open) do
        if group.i == itemID and group.z == zone and group.d == day and group.s == session then
            return group
        end
    end
    local group = { i = itemID, z = zone, d = day, s = session, n = 0, v = 0, tn = 0, tv = 0 }
    table.insert(open, group)
    ListsChanged()
    return group
end

-- One item of a catch: `pieces` of it, `talentPieces` of them the Luremaster talent's extras. Called by Stats.lua's
-- FISH_CAUGHT handler, which bumps the version.
function private.Record(itemID, pieces, talentPieces)
    talentPieces = talentPieces or 0
    local unknown = not Known(itemID)
    if ready and not unknown and WaitsForData(itemID) then
        -- An earlier catch waited for the item's data, which is there now (its event was missed): the check values
        -- it as the event would have, before this catch joins or closes. Before the login's run that run does it.
        CheckOpen()
    end
    local price = ns.Prices.Get(itemID)
    local value, talentValue = pieces * price, talentPieces * price
    private.ForEachLiveBucket(function(bucket)
        AddWorth(bucket, itemID, value, talentValue)
    end)
    if unknown then
        -- An item may have no data in the client at the catch (its vendor price then reads 0); the request brings
        -- it, and GET_ITEM_INFO_RECEIVED or ITEM_DATA_LOAD_RESULT names the item when it has come (V96, accepted)
        RequestData(itemID)
    elseif not StaysOpen(itemID) then
        return -- closed: only in the sums, never changed again
    end
    local group = GroupFor(itemID)
    group.n, group.v = group.n + pieces, group.v + value
    group.tn, group.tv = group.tn + talentPieces, group.tv + talentValue
    group.t = time()
    group.a, group.p = ns.Prices.Age(itemID) -- Auctionator's age of the price and the price now, for Prices.IsNewer
    if unknown then
        group.u = true -- the whole group is valued again when the item's data has come
    end
end

---------------------------------------------------------------------------
-- The check of the open groups
---------------------------------------------------------------------------

local asked = {} -- item ID -> true: the check asked for its data this session
-- group -> GetTime() of its first check past OPEN_SECONDS while its item's data was still missing (this session)
local lastWait = setmetatable({}, { __mode = "k" })

local function AskOnce(itemID)
    if not asked[itemID] then
        asked[itemID] = true
        RequestData(itemID)
    end
end

-- A group of an item the client did not know at the catch (u) was recorded without the vendor price, so it waits
-- for the item's data. Past its OPEN_SECONDS the data still gets DATA_WAIT from the first check of the session (after
-- a long absence it comes seconds after the login); then the group is closed as it is, so one whose data never comes
-- does not stay for good. With the data it is valued at the price of now, which is final when its time is over,
-- when nothing fresher can come, or when it already is a price newer than the catch; else it waits on like any
-- group, with the age and price read at its catch.
-- Any other group: older than OPEN_SECONDS it is closed as it was recorded; with a reliable auction price newer
-- than its last catch it is re-priced and closed. A price on few lots or a search with nothing on sale is no such
-- price (Prices.IsNewer), so the group waits on. While the client has not loaded the item's data (early in a
-- session) it waits too: without the data the vendor price reads 0, and a fresh auction price below the vendor
-- price would be written down for good.
function CheckOpen()
    local open = ns.charDB.receipt.open
    local now, changed = time(), false
    for index = #open, 1, -1 do
        local group = open[index]
        local expired, known = now - group.t > OPEN_SECONDS, Known(group.i)
        local close = false
        if group.u and not known then
            AskOnce(group.i)
            if expired then
                if not lastWait[group] then
                    lastWait[group] = GetTime()
                    -- a second late, so a timer that runs a hair early still finds the wait over
                    C_Timer.After(DATA_WAIT + 1, function() ns.Safe("Receipt", CheckOpen) end)
                end
                close = GetTime() - lastWait[group] >= DATA_WAIT
            end
        elseif group.u then
            Revalue(group)
            group.u = nil
            changed = true
            close = expired or not StaysOpen(group.i) or ns.Prices.IsNewer(group.i, group.t, group.a, group.p)
        elseif expired then
            close = true
        elseif not known then
            AskOnce(group.i)
        elseif ns.Prices.IsNewer(group.i, group.t, group.a, group.p) then
            Revalue(group)
            close = true
        end
        if close then
            table.remove(open, index)
            ListsChanged()
            changed = true
        end
    end
    if changed then
        private.Changed()
    end
end

ns.On("PRICES_CHANGED", function()
    if ready then
        CheckOpen()
    end
end)
ns.On("SETTINGS_CHANGED", function(key)
    if ready and (key == "auctionPrices" or key == "auctionatorPrices") then
        CheckOpen()
    end
end)

---------------------------------------------------------------------------
-- The snapshot of the catches made before the receipt
---------------------------------------------------------------------------
local function EachSavedBucket(fn)
    fn(ns.charDB.stats.total)
    for _, bucket in pairs(ns.charDB.stats.zones) do
        fn(bucket)
    end
    if ns.charDB.session then
        fn(ns.charDB.session)
    end
end

local function Copy(counts)
    local copy = {}
    for key, value in pairs(counts) do
        copy[key] = value
    end
    return copy
end

-- The first login with the receipt: every piece counted so far is one the receipt does not hold. The copies are
-- taken before any catch of this code, so a catch made while the snapshot waits is never valued twice. (Stats.lua's
-- own PLAYER_LOGIN handler runs first, in TOC order, and has made the tables.)
ns.RegisterEvent("PLAYER_LOGIN", function()
    local receipt = ns.charDB.receipt
    if receipt.snapshot ~= nil then
        return
    end
    local pending = false
    EachSavedBucket(function(bucket)
        if type(bucket.items) == "table" and next(bucket.items) then
            bucket.unpriced = Copy(bucket.items)
            if type(bucket.talentItems) == "table" and next(bucket.talentItems) then
                bucket.unpricedTalent = Copy(bucket.talentItems)
            end
            pending = true
        end
    end)
    receipt.snapshot = pending and "pending" or "none"
end)

-- The unpriced items the client has no data for, sorted.
local function UnknownOldItems()
    local seen, list = {}, {}
    EachSavedBucket(function(bucket)
        for itemID in pairs(bucket.unpriced or {}) do
            if not seen[itemID] and not Known(itemID) then
                seen[itemID] = true
                table.insert(list, itemID)
            end
        end
    end)
    table.sort(list)
    return list
end

-- Values the old pieces of the items `which` accepts in every bucket, at the price of now, and takes them out of the
-- tables they were kept apart in; an emptied table is removed.
local function ValueOld(which)
    EachSavedBucket(function(bucket)
        for itemID, pieces in pairs(bucket.unpriced or {}) do
            if which(itemID) then
                AddWorth(bucket, itemID, pieces * ns.Prices.Get(itemID), 0)
                bucket.unpriced[itemID] = nil
            end
        end
        for itemID, pieces in pairs(bucket.unpricedTalent or {}) do
            if which(itemID) then
                bucket.talentWorth = (bucket.talentWorth or 0) + pieces * ns.Prices.Get(itemID)
                bucket.unpricedTalent[itemID] = nil
            end
        end
        if bucket.unpriced and next(bucket.unpriced) == nil then
            bucket.unpriced = nil
        end
        if bucket.unpricedTalent and next(bucket.unpricedTalent) == nil then
            bucket.unpricedTalent = nil
        end
    end)
end

-- The run's end: every item with its data is valued; the others keep their old pieces apart (they read at today's
-- prices, as before the receipt) and are listed in `missing` until their data comes (ValueWaiting).
local function FinishSnapshot(unknown)
    local waiting = {}
    for _, itemID in ipairs(unknown) do
        waiting[itemID] = true
    end
    ValueOld(function(itemID) return not waiting[itemID] end)
    local receipt = ns.charDB.receipt
    receipt.missing = unknown
    ListsChanged()
    receipt.snapshot = time()
    private.Changed()
end

-- The items of `missing` whose data is there now: their old pieces are valued with the vendor price known, and they
-- leave the list.
local function ValueWaiting()
    local receipt = ns.charDB.receipt
    if type(receipt.snapshot) ~= "number" or #receipt.missing == 0 then
        return
    end
    local known, still = {}, {}
    for _, itemID in ipairs(receipt.missing) do
        if Known(itemID) then
            known[itemID] = true
        else
            table.insert(still, itemID)
        end
    end
    if #still == #receipt.missing then
        return
    end
    ValueOld(function(itemID) return known[itemID] == true end)
    receipt.missing = still
    ListsChanged()
    private.Changed()
end

-- Asks the game for the data of the items of `list`, DATA_REQUESTS_PER_STEP per frame step.
local function AskPaced(list)
    local sent = 0
    local function Ask()
        for _ = 1, DATA_REQUESTS_PER_STEP do
            sent = sent + 1
            if not list[sent] then
                return
            end
            RequestData(list[sent])
        end
        if list[sent + 1] then
            C_Timer.After(0, function() ns.Safe("Receipt", Ask) end)
        end
    end
    Ask()
end

-- The data of an item has come: old pieces that wait for it, or an open group of that item, have something to do.
-- The event can come before the saved data exists (another addon asked for an item while the addons load).
local function OnItemData(_, itemID)
    if not (ready and IsAwaited(itemID)) then
        return
    end
    for _, waiting in ipairs(ns.charDB.receipt.missing) do
        if waiting == itemID then
            ValueWaiting()
            break
        end
    end
    for _, group in ipairs(ns.charDB.receipt.open) do
        if group.i == itemID then
            CheckOpen()
            return
        end
    end
end
ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", OnItemData)
ns.RegisterEvent("ITEM_DATA_LOAD_RESULT", OnItemData)

local snapshotStart -- GetTime() when this session's run began

-- Looks once a second until every old item is known, then values the old catches; after DATA_WAIT with what is
-- known.
local function SnapshotStep()
    if ns.charDB.receipt.snapshot ~= "pending" then
        return -- "Reset all" ended it
    end
    local unknown = UnknownOldItems()
    -- The data of a character's caught items comes within the wait, and Auctionator's prices are ready START_DELAY
    -- after the first loading screen (V98, seen 2026-12-02 on two characters)
    if #unknown == 0 or GetTime() - snapshotStart >= DATA_WAIT then
        FinishSnapshot(unknown)
    else
        C_Timer.After(1, function() ns.Safe("Receipt", SnapshotStep) end)
    end
end

local function StartSnapshot()
    if ns.charDB.receipt.snapshot ~= "pending" or snapshotStart then
        return
    end
    snapshotStart = GetTime()
    AskPaced(UnknownOldItems())
    SnapshotStep()
end

-- After the session's first loading screen: the open groups are checked (a price learned on another character, the
-- 7 days, the data of the items the client has not loaded), the snapshot runs when one is pending, and the old
-- pieces that still wait for their item's data are valued when the client has it by now, else it is asked for.
local entered = false
ns.RegisterEvent("PLAYER_ENTERING_WORLD", function()
    if entered then
        return
    end
    entered = true
    C_Timer.After(START_DELAY, function()
        ready = true
        -- each step on its own, so an error in one (logged) does not keep the others from running
        ns.Safe("Receipt", CheckOpen)
        ns.Safe("Receipt", StartSnapshot)
        ns.Safe("Receipt", ValueWaiting)
        ns.Safe("Receipt", function()
            if type(ns.charDB.receipt.snapshot) == "number" then
                AskPaced(ns.charDB.receipt.missing)
            end
        end)
    end)
end)

---------------------------------------------------------------------------
-- The debug report (English, not localized)
---------------------------------------------------------------------------
function Stats.DescribeReceipt()
    local receipt = ns.charDB.receipt
    local lines = {}
    if receipt.snapshot == "pending" then
        table.insert(lines, ("snapshot: pending, %d items wait for their data"):format(#UnknownOldItems()))
    elseif type(receipt.snapshot) == "number" then
        table.insert(lines, "snapshot: done " .. date("%Y-%m-%d %H:%M", receipt.snapshot))
    else
        table.insert(lines, "snapshot: not needed")
    end
    if #receipt.missing > 0 then
        table.insert(lines, "waiting for item data: " .. table.concat(receipt.missing, ", "))
    end
    local pieces, unknown, oldest = 0, 0, nil
    for _, group in ipairs(receipt.open) do
        pieces = pieces + group.n
        unknown = unknown + (group.u and 1 or 0)
        oldest = math.min(oldest or group.t, group.t)
    end
    if #receipt.open == 0 then
        table.insert(lines, "open: none")
    else
        local hours = math.floor(math.max(0, time() - oldest) / 3600)
        table.insert(lines, ("open: %d groups, %d pieces, oldest %d d %d h"):format(#receipt.open, pieces,
            math.floor(hours / 24), hours % 24))
    end
    if unknown > 0 then
        table.insert(lines, ("of them unknown items: %d"):format(unknown))
    end
    return lines
end
