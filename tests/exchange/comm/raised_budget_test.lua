-- Comm.lua: the hourly budget in force (Comm.SetBudget, specs/045-collection-mode, contracts/session-rules.md). Only
-- the sending side follows it: the receiving limits stay derived from the ordinary Comm.BUDGET. The exchange itself is
-- not started (the notice is never closed), so only the tests send.

load_addon()

local Comm, Share = ns.Comm, ns.Share
local KB = 1024
local PART = "Rab " .. ("z"):rep(251) -- one full message

-- Queues `count` full messages and lets them all go out.
local function SendFull(count)
    for _ = 1, count do
        Comm.Send("w:Big", PART)
    end
    advance(count / 2 + 1)
end

test("the budget is the ordinary one until it is set, and stays between it and four times as much", function()
    eq(Comm.BUDGET, 50 * KB)
    eq(Comm.GetBudget(), 50 * KB, "at first")
    eq(Comm.SetBudget(100 * KB), 100 * KB, "within")
    eq(Comm.GetBudget(), 100 * KB)
    eq(Comm.SetBudget(1), 50 * KB, "raised to the ordinary one")
    eq(Comm.SetBudget(10 ^ 9), 200 * KB, "cut to 204,800")
    eq(Comm.SetBudget(60000.7), 60000, "whole bytes")
    for _, wrong in ipairs({ "100000", {}, true }) do
        eq(Comm.SetBudget(wrong), 60000, "no number changes nothing")
    end
    eq(Comm.SetBudget(nil), 50 * KB, "nil: the ordinary one")
    eq(Comm.GetBudget(), 50 * KB)
end)

test("CanSend and a message's first part follow a raised budget at once, at the same pace", function()
    SendFull(205)
    eq(Comm.CanSend(), false, "the ordinary hour is used up")
    local before = #addon_sent
    SendFull(1)
    eq(#addon_sent, before, "a message is dropped")
    Comm.SetBudget(200 * KB)
    eq(Comm.CanSend(), true, "room at once")
    eq(Comm.CanSend(130 * KB), true, "the rest of 200 KB")
    eq(Comm.CanSend(140 * KB), false, "not more, the part headers counted")
    SendFull(40)
    local sent = addon_sent_since(before)
    eq(#sent, 40, "messages go")
    for i = 2, #sent do
        assert(sent[i].at - sent[i - 1].at >= 0.5, "0.5 s between whispers")
    end
    assert(table.concat(Comm.Describe(), "\n"):find("of 204800 bytes in the last hour", 1, true), "Describe names it")
end)

test("back at the ordinary budget with more than that sent, only BYE goes out until the hour has rolled on", function()
    assert(Comm.GetTraffic() > 50 * KB, "sent: " .. Comm.GetTraffic())
    Comm.SetBudget(nil)
    eq(Comm.CanSend(), false)
    local before = #addon_sent
    Comm.Send("w:Big", "Wab x")
    Comm.Send("w:Big", "Bab done", "bye")
    advance(5)
    local sent = addon_sent_since(before)
    eq(#sent, 1, "one message")
    eq(sent[1].text, "Bab done")
    assert(table.concat(Comm.Describe(), "\n"):find("of 51200 bytes in the last hour", 1, true), "Describe")
    advance(3600)
    eq(Comm.CanSend(), true, "an hour later")
end)

test("the receiving limits do not move with the budget", function()
    Comm.SetBudget(200 * KB)
    eq(Comm.BUDGET, 50 * KB, "Comm.BUDGET")
    eq(Share.MESSAGE_LIMIT, 1160, "units an hour from one sender")
    local reported = 0
    Comm.OnFlood(function() reported = reported + 1 end)
    Comm.SetPartFilter(function() return false end)
    local limit = math.ceil(2 * 50 * KB / 255) -- refused parts within 10 minutes (CommReceive.lua)
    for part = 1, limit + 1 do
        eq(reported, 0, "not before part " .. part)
        receive_addon("OKF1", ("Rab#q.%d.999 x"):format(part), "WHISPER", "Flood")
    end
    eq(reported, 1, "a sender of one part more is reported")
    Comm.SetPartFilter(nil)
    Comm.SetBudget(nil)
end)
