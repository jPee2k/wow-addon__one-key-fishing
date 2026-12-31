-- How fast collection mode gathers, and what it leaves alone (specs/045-collection-mode, SC-003, research R10, R13):
-- one collecting node among ordinary ones in the simulated public channel (tests/exchange/channel/sim_net.lua).
-- - rate: every node holds records nobody else has, so each session has something to give.
-- - another realm: the collecting node holds 500 records the others lack, and the whispers go out at Comm's pace; with
--   a short own record and with one of 25 KB, which everybody lacks too.

OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
load_addon_with_collect()
math.randomseed(2026)

local Net = assert(loadfile(ADDON_DIR .. "/../tests/exchange/channel/sim_net.lua"))()
local NODES = 30 -- players in the channel
local HOUR, MINUTE = 3600, 60
local BUDGET = ns.Comm.BUDGET -- the ordinary one

-- The rules as the mode gives them to the game's node.
ns.Collect.Start()
local RULES = ns.Share.SessionRules()
ns.Collect.Stop()

local collector
local starts, mixed, foreign -- the collector's session starts, messages of two sessions at once, records not its own
local lastSid, over

function Net.onSend(from, to, text)
    if from ~= collector then
        return
    end
    local kind, sid = text:sub(1, 1), text:sub(2, 3) .. to.name -- the short number alone repeats by chance
    if kind == "S" then
        table.insert(starts, { at = Net.Now(), to = to, sent = Net.BusiestHour(collector) })
    elseif kind == "R" and ns.Share.Decode(text:sub(5)).id ~= collector.id then
        foreign = foreign + 1
    end
    if kind == "S" or kind == "D" or kind == "W" or kind == "R" then
        if sid ~= lastSid then
            mixed = mixed + (over[sid] and 1 or 0)
            if lastSid then
                over[lastSid] = true
            end
            lastSid = sid
        end
    end
end

local function Count(info)
    local count = 0
    for _ in pairs(info.store.records) do
        count = count + 1
    end
    return count
end

-- Gives a node `count` records of other players; `from` keeps the IDs of two nodes apart.
local function Hold(info, from, count)
    for k = 1, count do
        local id = Net.NewID(from + k)
        local record = Net.OwnRecord(id, 3, nil, 8)
        record.seen = 0
        info.store.records[id .. "@0"] = record
    end
end

-- One hour of a fresh network whose first node collects. prepare(info, i) fills the stores. Returns what the collecting
-- node gained and an ordinary one on average.
local function RunHour(paced, prepare)
    starts, mixed, foreign, lastSid, over = {}, 0, 0, nil, {}
    Net.New(NODES, false, function(i) return i == 1 and RULES or nil end, paced)
    collector = Net.nodes[1]
    local before = {}
    for i, info in ipairs(Net.nodes) do
        prepare(info, i)
        before[i] = Count(info)
    end
    local clock = os.clock()
    Net.RunUntil(HOUR)
    local gained, ordinary = Count(collector) - before[1], 0
    for i = 2, NODES do
        ordinary = ordinary + (Count(Net.nodes[i]) - before[i]) / (NODES - 1)
    end
    print(("  rate: gained %d records in %d sessions with %d bytes sent, an ordinary node %.1f; %.1f s"):format(gained,
        #starts, Net.BusiestHour(collector), ordinary, os.clock() - clock))
    return gained, ordinary
end

local function OrdinaryWithinBudget()
    for i = 2, NODES do
        local bytes = Net.BusiestHour(Net.nodes[i])
        assert(bytes <= BUDGET, ("node %d sent %d bytes"):format(i, bytes))
    end
end

test("in one hour it gains at least 2.5 times the records of an ordinary client", function()
    local gained, ordinary = RunHour(false, function(info, i) Hold(info, 100000 + i * 100, 12) end)
    assert(gained >= 2.5 * ordinary, ("%d records against %.1f"):format(gained, ordinary))
end)

test("it starts one session at a time, 25 s apart, and no player twice within 30 minutes", function()
    assert(#starts > 10)
    eq(mixed, 0, "messages of a session after the next one began")
    local last, lastWith = nil, {}
    for _, start in ipairs(starts) do
        assert(not last or start.at - last >= 25, "two starts too close")
        assert(not lastWith[start.to] or start.at - lastWith[start.to] >= 30 * MINUTE, "the same player too soon")
        last, lastWith[start.to] = start.at, start.at
    end
end)

test("it sends only its own record, and no client passes its hourly budget", function()
    eq(foreign, 0)
    assert(Net.BusiestHour(collector) <= RULES.budget, Net.BusiestHour(collector) .. " bytes")
    OrdinaryWithinBudget()
end)

-- The hour on another realm, with an own record of `places` places.
local function AnotherRealm(places)
    local own = Net.OwnRecord(Net.NewID(1037), places)
    local gained = RunHour(true, function(info, i)
        if i == 1 then
            eq(info.id, own.id, "the collecting node's ID")
            info.store.records[own.id] = own
        end
        Hold(info, 100000 + i * 1000, i == 1 and 500 or 3)
    end)
    assert(gained > 0, "gathers")
    eq(foreign, 0, "only the own record")
    eq(collector.dropped, 0, "messages dropped for the budget")
    eq(collector.node.env.canSend(1024), true, "room for a whole session more")
    assert(starts[#starts].at > HOUR - 10 * MINUTE, "the last session at " .. starts[#starts].at)
    for i = 2, NODES do
        local peer = Net.nodes[i].node.peers["w:" .. collector.name]
        assert(not (peer and peer.ignored), "ignored by node " .. i)
    end
    OrdinaryWithinBudget()
    return own
end

test("with 500 records the others lack it gathers for the whole hour", function()
    AnotherRealm(3)
    -- The list of what it holds is not sent: 500 units would be 8 KB a session.
    assert(Net.BusiestHour(collector) <= BUDGET, "within even the ordinary budget")
end)

test("also with an own record of 25 KB the others lack: past the ordinary budget, within the raised one", function()
    local own = AnotherRealm(300)
    local size = #ns.Share.Encode(own)
    assert(size >= 25 * 1024 and size <= ns.Share.private.MAX_RECORD_BYTES, size .. " bytes")
    local holding = 0
    for i = 2, NODES do
        holding = holding + (Net.nodes[i].store.records[own.id .. "@0"] and 1 or 0)
    end
    assert(holding >= 1, "nobody got it")
    local sent = Net.BusiestHour(collector)
    assert(sent > BUDGET and sent <= RULES.budget, sent .. " bytes sent")
    assert(starts[#starts].sent > BUDGET, "a session starts after the ordinary budget is used up")
end)
