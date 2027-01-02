-- tests/exchange/channel/sim_net.lua: a simulated network of protocol nodes (Share.NewNode) in one public channel, for
-- sim_test.lua (its scale) and tests/collect/rate_test.lua (collection mode's rate, spec 045). Loaded after the addon;
-- returns the table Net. The run uses its own clock and event queue (the shared advance() scans its timers and is too
-- slow for thousands of events), and encodes each record version once: Share.Encode / Decode take about 2 ms each in
-- fengari (the format has its own tests).
--
-- What the game node and Channel.lua do around the protocol node is modelled with their constants (research R4, R5):
-- a join 30-60 s after the login, the first channel HELLO 30-90 s after the join, then one every 30-50 min, and after
-- a lock a move 10-20 s later with a HELLO 5-30 s after it. Comm's budget rule is modelled too: a message other than
-- BYE does not go out when the last hour's bytes and 255 more would pass the budget. A network may ask for more of
-- Comm (Net.New, `paced`): whispers in parts, one every 0.5 s, and the room for a message counted as Comm.CanSend does.

local Net = {} -- nodes, stats (of the last Net.New), onSend (optional: every message that goes out)

local Share = ns.Share
local BUDGET = ns.Comm.BUDGET
local MAX_MESSAGE = 255
local PART, PART_PACE = 240, 0.5 -- a paced whisper: bytes of the text in one part, seconds between two parts
local FISH = 6291
local MINUTE = 60

---------------------------------------------------------------------------
-- The clock and the event queue (a binary heap on time, then order of scheduling)
---------------------------------------------------------------------------
local clock, order, heap = 0, 0, {}

local function Before(a, b)
    return a.at < b.at or (a.at == b.at and a.order < b.order)
end

function Net.Now()
    return clock
end

local function Schedule(at, fn)
    order = order + 1
    local event = { at = at, order = order, fn = fn }
    table.insert(heap, event)
    local i = #heap
    while i > 1 do
        local parent = math.floor(i / 2)
        if not Before(heap[i], heap[parent]) then
            break
        end
        heap[i], heap[parent] = heap[parent], heap[i]
        i = parent
    end
end

local function Pop()
    local top, last = heap[1], table.remove(heap)
    if #heap > 0 then
        heap[1] = last
        local i = 1
        while true do
            local left, right, smallest = 2 * i, 2 * i + 1, i
            if heap[left] and Before(heap[left], heap[smallest]) then
                smallest = left
            end
            if heap[right] and Before(heap[right], heap[smallest]) then
                smallest = right
            end
            if smallest == i then
                break
            end
            heap[i], heap[smallest] = heap[smallest], heap[i]
            i = smallest
        end
    end
    return top
end

function Net.RunUntil(at)
    while heap[1] and heap[1].at <= at do
        local event = Pop()
        clock = event.at
        event.fn()
    end
    clock = at
end

local function Uniform(a, b)
    return a + math.random() * (b - a)
end
Net.Schedule, Net.Uniform = Schedule, Uniform

---------------------------------------------------------------------------
-- Records and their encoding
---------------------------------------------------------------------------
-- chain: the links of its version chain (nil: prove's 256); a short one is made faster, for a record that never
-- changes.
local function OwnRecord(id, places, seq, chain)
    local cells, seconds = {}, 0
    for i = 1, places do
        local cell = catch_cell(10, 1, { [FISH] = { 10, 10 } })
        local n = (id:byte(1) * 7 + id:byte(2) * 3 + id:byte(3) * 11 + i) % 900
        cells[("%d:3:%02d"):format(1400 + math.floor(n / 100), n % 100)] = cell
        seconds = seconds + cell.t
    end
    local record = { id = id, epoch = 0, seq = math.max(seq or 1, math.ceil(seconds / ns.CatchDB.private.STEP_SECONDS)),
        builds = { ["1.60.1"] = cells } }
    return prove(record, nil, chain)
end

-- A contribution ID from a number, the least significant digit first (IDs differ from their first character on).
local function NewID(i)
    return ns.Base32(i, 8):reverse()
end
Net.OwnRecord, Net.NewID = OwnRecord, NewID

local function Copy(value)
    if type(value) ~= "table" then
        return value
    end
    local out = {}
    for key, inner in pairs(value) do
        out[key] = Copy(inner)
    end
    return out
end

-- Share.Encode once per record version (id, epoch, seq and proof name one content); Decode as a fresh copy of it.
local encoded, pristine = {}, {}

local function SimEncode(record)
    local key = ("%s@%s.%s.%s"):format(tostring(record.id), tostring(record.epoch), tostring(record.seq),
        tostring(record.proof))
    local text = encoded[key]
    if not text then
        text = Share.Encode(record)
        encoded[key] = text
        pristine[text] = text and Share.Decode(text)
    end
    return text
end

local function SimDecode(text)
    local record = pristine[text]
    if record then
        return Copy(record)
    end
    return Share.Decode(text)
end

---------------------------------------------------------------------------
-- A network: nodes, the channel and whispers
---------------------------------------------------------------------------
local nodes, byName, stats

local function LastHour(info)
    return ns.CountRecent(info.bytes, clock, 0, 60)
end

-- Comm's rule: over the budget only BYE goes out. False when the message is dropped.
local function Allowed(info, bye)
    if not bye and LastHour(info) + MAX_MESSAGE > info.budget then
        stats.dropped, info.dropped = stats.dropped + 1, info.dropped + 1
        return false
    end
    return true
end

local function CountSent(info, bytes, bye)
    ns.CountRecent(info.bytes, clock, bytes, 60)
    if not bye then
        ns.CountRecent(info.dataBytes, clock, bytes, 60)
        local minute = math.floor(clock / MINUTE)
        info.dataByMinute[minute] = (info.dataByMinute[minute] or 0) + bytes
    end
end

-- Counts a message that goes out at once; false when it is dropped.
local function Transmit(info, text)
    local bye = text:sub(1, 1) == "B"
    if not Allowed(info, bye) then
        return false
    end
    CountSent(info, #text, bye)
    return true
end

local function Deliver(from, to, via, text)
    Schedule(clock + Uniform(0.1, 0.5), function()
        if to.online and (via ~= "channel" or (to.joined and to.index == from.index)) then
            if via == "channel" and to.index == 2 and from ~= to then
                to.metAfterLock = true
            end
            if via == "whisper" and text:sub(1, 1) == "S" then
                stats.sums = stats.sums + 1
            end
            to.node:Receive("w:" .. from.name, via, text)
        end
    end)
end

-- The whisper queue of a paced network: the next part of info.queue goes out, the rest 0.5 s apart. As in Comm, the
-- budget decides at a message's first part, and a part counts when it goes out.
local function Pump(info)
    local part = table.remove(info.queue, 1)
    if not part then
        info.pumping = false
        return
    end
    local message = part.message
    info.queuedBytes = info.queuedBytes - part.bytes
    message.left = message.left - 1
    info.sending[message.address] = info.sending[message.address] - 1
    if message.allowed == nil then
        message.allowed = Allowed(info, message.bye)
        if message.allowed and Net.onSend then
            Net.onSend(info, message.to, message.text)
        end
    end
    if not message.allowed then
        return Pump(info) -- dropped: takes no slot
    end
    CountSent(info, part.bytes, message.bye)
    if message.left == 0 then
        Deliver(info, message.to, "whisper", message.text)
    else
        Schedule(clock + Uniform(0.1, 0.5), function()
            if message.to.online then
                message.to.node:Heard("w:" .. info.name)
            end
        end)
    end
    Schedule(clock + PART_PACE, function() Pump(info) end)
end

local function QueueWhisper(info, address, to, text)
    local count = #text <= MAX_MESSAGE and 1 or math.ceil(#text / PART)
    local message = { address = address, to = to, text = text, bye = text:sub(1, 1) == "B", left = count }
    for i = 1, count do
        local bytes = #text
        if count > 1 then -- a full part is 255 bytes, its header included
            bytes = math.min(PART, #text - (i - 1) * PART) + MAX_MESSAGE - PART
        end
        table.insert(info.queue, { message = message, bytes = bytes })
        info.queuedBytes = info.queuedBytes + bytes
    end
    info.sending[address] = (info.sending[address] or 0) + count
    if not info.pumping then
        info.pumping = true
        Pump(info)
    end
end

local function NewSimNode(i, rules, paced)
    local info = { name = "N" .. i, id = NewID(1000 + i * 37), bytes = {}, dataBytes = {}, dataByMinute = {},
        index = 1, budget = rules and rules.budget or BUDGET, dropped = 0, queue = {}, queuedBytes = 0, sending = {} }
    local store = { myID = info.id, mine = {}, records = {} }
    store.records[info.id] = OwnRecord(info.id, 3)
    info.store = store
    info.node = Share.NewNode(store, {
        now = function() return clock end,
        time = function() return clock end,
        after = function(delay, fn) Schedule(clock + delay, fn) end,
        work = work_runner(function(fn) Schedule(clock, fn) end),
        send = function(address, text)
            local to = byName[address:match("^w:(.+)$") or ""]
            if paced then
                return QueueWhisper(info, address, to, text)
            end
            local sent = Transmit(info, text)
            if sent and Net.onSend then
                Net.onSend(info, to, text)
            end
            if sent and to then
                Deliver(info, to, "whisper", text)
            end
        end,
        broadcast = function() end, -- no guild, no group: only the channel connects them
        channelBroadcast = function(text)
            if not info.joined or not Transmit(info, text) then
                return
            end
            stats.hellos = stats.hellos + 1
            for _, other in ipairs(nodes) do
                Deliver(info, other, "channel", text) -- the sender hears its own echo too
            end
        end,
        forEachFriend = function() end,
        canSend = function(bytes)
            if paced then -- the sum of Comm.CanSend
                return LastHour(info) + info.queuedBytes + math.ceil((bytes or 0) * 1.1) + MAX_MESSAGE <= info.budget
            end
            return LastHour(info) + (bytes or 0) <= info.budget
        end,
        busy = paced and function(address) return (info.sending[address] or 0) > 0 end or nil,
        absorbed = function() return {} end,
        seedEpoch = function() return 0 end,
        encode = SimEncode,
        decode = SimDecode,
        rules = rules, -- nil: the ordinary session rules
    })
    nodes[i], byName[info.name] = info, info
    return info
end

-- The channel HELLO rounds of the game node: the first after `first` seconds, then every 30-50 minutes.
function Net.StartRounds(info, first)
    local token = {}
    info.round = token
    local function Round()
        if info.round ~= token then
            return
        end
        if info.joined then
            info.node:ChannelHello()
        end
        Schedule(clock + Uniform(30 * MINUTE, 50 * MINUTE), Round)
    end
    Schedule(clock + first, Round)
end

-- A fresh network of `count` nodes logging in over the first 10 minutes. warm: each holds every other one's record;
-- rulesOf(i): the session rules of node i (nil: the ordinary ones), its budget among them; paced: whispers go out in
-- parts at Comm's pace (above), else whole and at once.
function Net.New(count, warm, rulesOf, paced)
    clock, order, heap = 0, 0, {}
    nodes, byName, stats = {}, {}, { hellos = 0, sums = 0, dropped = 0 }
    Net.nodes, Net.stats = nodes, stats
    for i = 1, count do
        local info = NewSimNode(i, rulesOf and rulesOf(i), paced)
        Schedule(Uniform(0, 10 * MINUTE), function()
            info.online = true
            Schedule(clock + Uniform(30, 60), function()
                info.joined = true
                Net.StartRounds(info, Uniform(30, 90))
            end)
        end)
    end
    if warm then
        -- One copy of each record, shared by every store that holds it (a store only replaces whole records).
        for _, owner in ipairs(nodes) do
            local held = Copy(owner.store.records[owner.id])
            held.seen = 0
            for _, info in ipairs(nodes) do
                if info ~= owner then
                    info.store.records[owner.id .. "@0"] = held
                end
            end
        end
    end
end

-- The most bytes other than BYE one node sent in any 60 minutes of the run so far: the node `only`, or any of them.
function Net.BusiestHour(only)
    local worst = 0
    for _, info in ipairs(only and { only } or nodes) do
        local window = 0
        local last = math.floor(clock / MINUTE)
        for minute = 0, last do
            window = window + (info.dataByMinute[minute] or 0) - (info.dataByMinute[minute - 60] or 0)
            worst = math.max(worst, window)
        end
    end
    return worst
end

return Net
