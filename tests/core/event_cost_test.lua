-- Core/Core.lua (specs/044-performance, FR-031): the longest dispatch of one game event to the addon's handlers, all
-- of them together, for the report. The tests share one login, in order.

load_addon()
flush_timers()

local spend = 0 -- ms each handler of the test's event takes
for _, event in ipairs({ "TEST_EVENT_A", "TEST_EVENT_B" }) do
    for _ = 1, 2 do
        ns.RegisterEvent(event, function() profile_ms = profile_ms and profile_ms + spend end)
    end
end

local function Fire(event, ms)
    spend = ms
    fire(event)
end

local function Line()
    for _, line in ipairs(ns.Work.Describe()) do
        if line:find("longest event", 1, true) then
            return line
        end
    end
end

test("without a clock nothing is kept and the report has no line", function()
    eq(profile_ms, nil)
    Fire("TEST_EVENT_A", 5)
    eq(Line(), nil)
end)

test("the longest event stays, its handlers counted together", function()
    profile_ms = 0
    Fire("TEST_EVENT_A", 1)
    eq(Line(), "longest event: TEST_EVENT_A 2.00 ms")
    Fire("TEST_EVENT_B", 0.5)
    eq(Line(), "longest event: TEST_EVENT_A 2.00 ms", "a shorter one")
    Fire("TEST_EVENT_B", 3.05)
    eq(Line(), "longest event: TEST_EVENT_B 6.10 ms")
    local lines = ns.Work.Describe()
    eq(lines[#lines], Line(), "the last line")
    profile_ms = nil
end)

test("an event costs two clock reads", function()
    local reads = 0
    debugprofilestop = function()
        reads = reads + 1
        return 0
    end
    Fire("TEST_EVENT_A", 0)
    debugprofilestop = nil
    eq(reads, 2)
end)

test("a handler's error does not lose the event's time", function()
    ns.RegisterEvent("TEST_EVENT_C", function()
        profile_ms = profile_ms + 50
        error("broken")
    end)
    profile_ms = 0
    fire("TEST_EVENT_C")
    profile_ms = nil
    eq(#take_errors(), 1)
    eq(Line(), "longest event: TEST_EVENT_C 50.00 ms")
end)
