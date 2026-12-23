-- CatchDB/Report.lua: the own record's problem report r (docs/architecture/catch-db.md, specs/041-author-reports
-- research R2-R5 and R10). Part of the module ns.CatchDB, layer 2. P.BuildReport makes the report from the scan
-- guard's unanswered auction items (Catch/Auction.lua) and the addon's own entries of the error log (Core/Core.lua),
-- cleaned and cut by Share.CleanReport (Exchange/Share.lua, with ns.ReportText of Core/Data.lua), the rules every
-- receiver applies too. CatchDB.lua's Settle writes it into the own record at a settled cast (only while this file is
-- loaded: it is new in 041, loaded only after a game restart); it goes wherever the record goes while sharing is on.
-- Reads, never writes, the error log and the guard.
local _, ns = ...
local CatchDB = ns.CatchDB
local P = CatchDB.private

local REPORT_FORMAT = 1
local MAX_REPORT_COUNT = 1000000000

-- The entries the game names this addon for (Core.lua's blocked actions): the addon's own even when no line of its
-- folder is on the stack the event came with (research R3).
local BLOCKED_CONTEXTS = { ADDON_ACTION_FORBIDDEN = true, ADDON_ACTION_BLOCKED = true, INTERFACE_ACTION_BLOCKED = true }

-- True for an entry of the addon's own code: a block the game named it for, or one whose first stack line in an
-- addon's folder is in this addon's folder (code loaded after the addon fails in its own folder first: not reported).
local function IsOwnEntry(entry)
    if BLOCKED_CONTEXTS[entry.context] then
        return true
    end
    return type(entry.stack) == "string" and ns.AddonStackLine ~= nil and ns.AddonStackLine(entry.stack) ~= nil
end

-- The places of a stack's lines in the addon's own folder (a blocked action's state line gives none).
local function StackLines(stack)
    local lines = {}
    for line in (type(stack) == "string" and stack or ""):gmatch("[^\n]+") do
        local place = ns.ReportStackLine(line)
        if place then
            table.insert(lines, place)
        end
    end
    return lines
end

-- The report of data-model.md, or nil when it would hold neither unanswered items nor errors. The log's own entries
-- go newest first as they are; Share.CleanReport cleans the texts and applies every limit (10 entries, 2,048 bytes of
-- strings, 4 stack lines, 16 items), the same rules a receiver applies.
function P.BuildReport()
    local entries, log = {}, ns.GetErrors()
    for i = #log, 1, -1 do
        local entry = log[i]
        if type(entry) == "table" and IsOwnEntry(entry) and tonumber(entry.count) then
            table.insert(entries, { x = entry.context, m = entry.message, s = StackLines(entry.stack),
                n = math.min(math.floor(tonumber(entry.count)), MAX_REPORT_COUNT) })
        end
    end
    local items = ns.Auction and ns.Auction.UnansweredItems and ns.Auction.UnansweredItems() or {}
    return ns.Share.CleanReport({ v = REPORT_FORMAT, a = ns.version, u = items, e = entries })
end

-- One English line for /okf debug (research R10): what the own record carries and whether it leaves the client.
function CatchDB.DescribeReport()
    local shared = ns.db and ns.db.shared
    local own = shared and shared.records and shared.records[shared.myID]
    local r = own and own.r
    if type(r) ~= "table" then
        return "report: none"
    end
    return ("report: %d error(s), %d auction item(s) in the own record; sent: %s"):format(
        type(r.e) == "table" and #r.e or 0, type(r.u) == "table" and #r.u or 0,
        ns.Share.IsEnabled() and "yes" or "no (sharing off)")
end
