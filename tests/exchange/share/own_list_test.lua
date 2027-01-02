-- ShareProtocol.lua and ShareNode.lua: a node whose session rules say offerOthers = false (specs/045-collection-mode,
-- contracts/session-rules.md). Its DIFF names the units of the own ID only, and an own record goes only while half of
-- the budget stays free after it. Two nodes: A with those rules, B an ordinary one.

load_addon()
math.randomseed(45)

local Share = ns.Share
local Store = Share.Store
local FISH = 6291
local A_ID, B_ID, C_ID, D_ID, E_ID = "aaaaaaaa", "bbbbbbbb", "cccccccc", "dddddddd", "eeeeeeee"
local BUDGET = 1000 -- of A: small, so a record's few hundred bytes matter

local a, b, log

local function Record(id, epoch, seq)
    return prove({ id = id, epoch = epoch, seq = seq or 2,
        builds = { ["1.60.1"] = { ["1415:3:47"] = catch_cell(10, 0, { [FISH] = { 10, 10 } }) } } })
end

-- free: the bytes canSend lets out (a node's whole budget minus what it sent; the test moves it by hand).
local function NewNode(name, id, epoch, others)
    local info = { name = name, free = math.huge }
    local store = { myID = id, mine = {}, records = { [id] = Record(id, epoch) } }
    for _, record in ipairs(others) do
        record.seen = 0
        store.records[record.id .. "@" .. record.epoch] = record
    end
    info.store = store
    local function Deliver(to, via, text)
        table.insert(log, { from = name, text = text })
        C_Timer.After(0.1, function() to.node:Receive("w:" .. name, via, text) end)
    end
    info.node = Share.NewNode(store, { now = GetTime, time = GetTime, after = C_Timer.After, work = work_runner(),
        send = function(_, text) Deliver(info.other, "whisper", text) end,
        broadcast = function(text) Deliver(info.other, "group", text) end,
        forEachFriend = function() end,
        canSend = function(bytes) return (bytes or 0) <= info.free end,
        absorbed = function() return {} end,
        seedEpoch = function() return 0 end,
        encode = Share.Encode, decode = Share.Decode })
    return info
end

-- A holds its record of two epochs and C's and D's, B its own and `others`. offerOthers: A's rule.
local function NewPair(offerOthers, others)
    log = {}
    a = NewNode("A", A_ID, 1, { Record(A_ID, 0), Record(C_ID, 0), Record(D_ID, 0) })
    b = NewNode("B", B_ID, 0, others or { Record(E_ID, 0) })
    a.other, b.other = b, a
    a.node.rules.offerOthers, a.node.rules.budget = offerOthers, BUDGET
end

-- `greeter` says HELLO, so the other one starts the session; then past the group's pause of 10 minutes.
local function Round(greeter)
    greeter.node:Hello()
    advance(660)
end

local function Texts(from, kind)
    local out = {}
    for _, entry in ipairs(log) do
        if entry.from == from and entry.text:sub(1, 1) == kind then
            table.insert(out, entry.text)
        end
    end
    return out
end

-- The units a DIFF names, sorted, and its first word (the letters of the differing parts).
local function Listed(text)
    local letters, rest = text:match("^D%w%w (%S+) ?(.*)$")
    local units = {}
    for unit in rest:gmatch("%S+") do
        table.insert(units, unit)
    end
    table.sort(units)
    return table.concat(units, " "), letters
end

local function Holds(info, id, epoch)
    return info.store.records[id .. "@" .. (epoch or 0)] ~= nil
end

for _, role in ipairs({ "initiator", "responder" }) do
    test("offerOthers false, as the " .. role .. ": the DIFF names the own units only", function()
        NewPair(false)
        Round(role == "initiator" and b or a)
        local starter = role == "initiator" and "A" or "B"
        eq(#Texts(starter, "S"), 1, "one session")
        eq(#Texts(starter == "A" and "B" or "A", "S"), 0, "started by " .. starter)
        local units, letters = Listed(Texts("A", "D")[1])
        eq(units, "aaaaaaaa.0.2 aaaaaaaa.1.2", "both epochs of the own record, no other player's")
        eq(letters, "abcde", "all differing parts, as with every unit listed")
        eq(Listed(Texts("B", "D")[1]), "bbbbbbbb.0.2 eeeeeeee.0.2", "B's list")
        assert(Holds(a, B_ID) and Holds(a, E_ID), "B's records arrived")
        assert(Holds(b, A_ID, 0) and Holds(b, A_ID, 1), "A's own went")
        assert(not Holds(b, C_ID) and not Holds(b, D_ID), "the others' did not")
        for _, text in ipairs(Texts("B", "W")) do
            assert(not text:find(C_ID, 1, true) and not text:find(D_ID, 1, true), "asked for: " .. text)
        end
    end)
end

test("offerOthers true: the DIFF is every unit of the differing parts, records go up to the whole budget", function()
    NewPair(true)
    a.free = #Share.Encode(Record(A_ID, 0)) + 20 -- room for any one record, not for half of the budget on top
    assert(a.free < BUDGET / 2 + 100, "half of the budget does not fit beside it")
    Round(b)
    eq((Texts("A", "D")[1]:gsub("^D%w%w ", "")),
        "abcde aaaaaaaa.0.2 aaaaaaaa.1.2 cccccccc.0.2 dddddddd.0.2", "the text")
    eq(#Texts("A", "R"), 4, "every record")
end)

test("an own record goes only while half of the budget stays free after it, the peer's come anyway", function()
    NewPair(false)
    a.store.records[A_ID .. "@0"] = nil -- one own unit
    local size = #("Rxx " .. Share.Encode(Record(A_ID, 1)))
    a.free = size + BUDGET / 2 - 1
    Round(b)
    eq(#Texts("A", "R"), 0, "held back")
    local byes = Texts("A", "B")
    eq(byes[#byes]:sub(5), "done", "the session ends as usual")
    assert(Holds(a, B_ID) and Holds(a, E_ID), "B's records are kept")
    a.free = size + BUDGET / 2
    Round(b)
    eq(#Texts("A", "R"), 1, "goes once half stays free")
    assert(Holds(b, A_ID, 1), "and arrives")
end)

-- A has everything of B, B lacks A's own record, for which there is no room.
local function NewHeldBack()
    NewPair(false, {})
    a.store.records[A_ID .. "@0"] = nil
    eq(Store.Accept(a.store, b.store.records[B_ID], GetTime(), {}), "new", "B's record already at A")
    local size = #("Rxx " .. Share.Encode(Record(A_ID, 1)))
    a.free = size + BUDGET / 2 - 1 -- the record alone would fit
    Round(b)
    eq(#Texts("A", "S"), 1, "one session")
    eq(#Texts("A", "R"), 0, "held back")
    return size
end

test("a peer that lacks only the held back record gets no session until there is room or data changed", function()
    local size = NewHeldBack()
    for _ = 1, 3 do
        Round(b)
    end
    eq(#Texts("A", "S"), 1, "nothing changed: no session")
    eq(Store.Accept(a.store, Record(E_ID, 0), GetTime(), {}), "new", "a third player's record")
    for _ = 1, 3 do
        Round(b)
    end
    eq(#Texts("A", "S"), 2, "A's data changed: one more")
    eq(#Texts("A", "R"), 0, "held back again")
    a.free = size + BUDGET / 2
    Round(b)
    assert(Holds(b, A_ID, 1), "gets it once there is room")
end)

test("the held back record goes with the ordinary rules back, without more room", function()
    NewHeldBack()
    a.node.rules.offerOthers = true
    Round(b)
    eq(#Texts("A", "S"), 2, "a session")
    assert(Holds(b, A_ID, 1), "B has it")
end)

test("with the ordinary rules back a peer gets the others' records at once, though nobody's data changed", function()
    NewPair(false)
    for _ = 1, 3 do
        Round(b)
    end
    local sessions = #Texts("A", "S")
    Round(b)
    eq(#Texts("A", "S"), sessions, "nothing left to move under the rule")
    assert(not Holds(b, C_ID) and not Holds(b, D_ID), "B lacks them")
    a.node.rules.offerOthers = true
    Round(b)
    eq(#Texts("A", "S"), sessions + 1, "a session")
    assert(Holds(b, C_ID) and Holds(b, D_ID), "B has them")
end)

test("the same when the rule ends inside a session, after the DIFF that named the own units only", function()
    NewPair(false)
    for _ = 1, 3 do
        Round(b)
    end
    eq(Store.Accept(a.store, Record("ffffffff", 0), GetTime(), {}), "new", "a third player's record: one more session")
    local diffs = #Texts("A", "D")
    b.node:Hello()
    for _ = 1, 600 do
        if #Texts("A", "D") > diffs then
            break
        end
        advance(0.05)
    end
    eq(#Texts("A", "D"), diffs + 1, "A named its own units")
    assert(a.node.session, "the session still runs")
    a.node.rules.offerOthers = true
    advance(660)
    Round(b)
    assert(Holds(b, C_ID) and Holds(b, D_ID) and Holds(b, "ffffffff"), "B gets the others' records")
end)

test("a held back record does not refuse a peer that got new data since its last HELLO", function()
    NewHeldBack()
    Round(a) -- B's SUM with the data A knows of
    eq(Texts("A", "B")[#Texts("A", "B")]:sub(5), "limit", "nothing new: refused, for want of room")
    eq(Store.Accept(b.store, Record(E_ID, 0), GetTime(), {}), "new", "B gained a record")
    advance(1200) -- past B's pause
    Round(a)
    assert(Holds(a, E_ID), "A takes it")
    eq(#Texts("A", "R"), 0, "its own is still held back")
end)
