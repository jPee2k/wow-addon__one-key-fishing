-- The hidden public channel at scale (specs/004-public-channel-sync, SC-001, SC-002, SC-003, SC-011): SIM_NODES (or
-- 60, which keeps npm test under 30 s) protocol nodes (Share.NewNode) connected only through one fake channel, with
-- whispers for the sessions. Every node really receives every channel HELLO, so the chance to start is the real
-- code.
-- Full sizes run by hand: OKF_SIM_NODES=500 npm test -- channel_sim (docs/development.md).
--
-- Two starts (research R5):
-- - cold: nobody holds anybody's record, so every hash differs and the channel is as busy as it gets. One hour of it
--   measures the requests per announcement (SC-002) and the hourly bytes (SC-003). Spreading every record to every
--   client takes far longer than 3 hours at 500 clients: it needs about N^2 records sent, and the budget lets each
--   client send about 130 an hour.
-- - warm: every client holds every other one's record (a network some time after a release, whose bundled data
--   absorbed the rest), and one contribution changes at minute 30; it must reach 90% within 3 hours (SC-001). Then a
--   lock moves everybody to the first fallback (SC-011).
--
-- The network itself (its clock, nodes and channel) is sim_net.lua, shared with tests/collect/rate_test.lua.

load_addon()
math.randomseed(2026)

local N = rawget(_G, "SIM_NODES") or 60
local Net = assert(loadfile(ADDON_DIR .. "/../tests/exchange/channel/sim_net.lua"))()
local BUDGET = ns.Comm.BUDGET
local HOUR, MINUTE = 3600, 60
local started = os.clock()

---------------------------------------------------------------------------
-- The runs
---------------------------------------------------------------------------
test(("%d nodes, cold start, one hour: <= 5 SUMs per channel HELLO, no node over the budget"):format(N), function()
    Net.New(N, false)
    Net.RunUntil(HOUR)
    local perHello = Net.stats.sums / math.max(1, Net.stats.hellos)
    local worst = Net.BusiestHour()
    print(("  sim cold: %d nodes, %d channel HELLOs, %d SUMs (%.2f per HELLO), busiest hour %d bytes (BYE aside), "
        .. "%d messages held back by the budget, %.1f s"):format(N, Net.stats.hellos, Net.stats.sums, perHello, worst,
        Net.stats.dropped, os.clock() - started))
    assert(perHello <= 5, ("SC-002: %.2f SUMs per channel HELLO"):format(perHello))
    assert(worst <= BUDGET, ("SC-003: %d bytes in one hour"):format(worst))
end)

local NEW, newSeq -- the node whose contribution changes at minute 30, and that version's seq

test(("%d nodes, warm start, 3 hours: a contribution changed at minute 30 reaches 90%%"):format(N), function()
    Net.New(N, true)
    Net.Schedule(30 * MINUTE, function()
        NEW = Net.nodes[1]
        local old = NEW.store.records[NEW.id]
        local record = Net.OwnRecord(NEW.id, 5, old.seq + 1)
        NEW.store.records[NEW.id] = record
        newSeq = record.seq
    end)
    Net.RunUntil(3 * HOUR)
    local holding = 0
    for _, info in ipairs(Net.nodes) do
        local held = info == NEW and info.store.records[NEW.id] or info.store.records[NEW.id .. "@0"]
        if held and held.seq >= newSeq then
            holding = holding + 1
        end
    end
    print(("  sim warm: %d nodes, %d channel HELLOs, %d SUMs (%.2f per HELLO), the new version at %d nodes (%.0f%%), "
        .. "busiest hour %d bytes, %.1f s"):format(N, Net.stats.hellos, Net.stats.sums,
        Net.stats.sums / math.max(1, Net.stats.hellos), holding, 100 * holding / N, Net.BusiestHour(),
        os.clock() - started))
    assert(holding >= 0.9 * N, ("SC-001: the new version reached %d of %d nodes"):format(holding, N))
    assert(Net.BusiestHour() <= BUDGET, "SC-003 in the warm network")
end)

test("the channel locked at hour 3: within 15 minutes at least 90% meet again in the first fallback", function()
    local lockedAt = Net.Now()
    for _, info in ipairs(Net.nodes) do
        if info.joined then
            -- Channel.lua: a password by a player not heard announcing, nobody undoes it within the 10-20 s wait.
            Net.Schedule(Net.Now() + Net.Uniform(10, 20), function()
                info.joined = false
                info.index = 2
                Net.Schedule(Net.Now() + Net.Uniform(0, 5), function() -- the join and its confirmation
                    info.joined = true
                    Net.StartRounds(info, Net.Uniform(5, 30))
                end)
            end)
        end
    end
    Net.RunUntil(lockedAt + 15 * MINUTE)
    local met = 0
    for _, info in ipairs(Net.nodes) do
        if info.joined and info.index == 2 and info.metAfterLock then
            met = met + 1
        end
    end
    print(("  sim lock: %d of %d nodes met again in the fallback within 15 minutes (%.0f%%), %.1f s"):format(met, N,
        100 * met / N, os.clock() - started))
    assert(met >= 0.9 * N, ("SC-011: %d of %d nodes"):format(met, N))
end)
