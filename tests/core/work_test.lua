-- The shared frame limit of the background work (Core.lua: ns.Work, specs/044-performance,
-- contracts/background-work.md): the turn between the jobs, the limit by the clock, errors, Finish and the report's
-- lines. The timer mock has no frames, so one frame is one pending timer run by hand.

load_addon()
flush_timers()
local Work = ns.Work

-- Runs the driver's next frame: the one pending timer of the chain, which must be due now.
local function Frame()
    eq(#timers, 1, "one timer: the driver's")
    eq(timers[1].at, GetTime(), "due at the next frame")
    table.remove(timers, 1).fn()
end

-- A job of `chunks` chunks that logs its name at each and takes `ms` of the clock.
local function Job(log, name, chunks, ms)
    return function()
        chunks = chunks - 1
        table.insert(log, name)
        if ms then
            profile_ms = profile_ms + ms
        end
        return chunks > 0
    end
end

local function With(ms, fn)
    profile_ms = ms
    local ok, err = pcall(fn)
    profile_ms, profile_step = nil, nil
    if not ok then
        error(err, 0)
    end
end

test("Run starts no chunk inside the call; an idle driver arms no timer", function()
    local log = {}
    eq(#timers, 0, "idle")
    Work.Run("t1", Job(log, "a", 2))
    eq(#log, 0, "nothing ran in the call")
    eq(Work.IsActive("t1"), true)
    Frame()
    eq(#log, 1)
    Frame()
    eq(#log, 2)
    eq(Work.IsActive("t1"), false, "done")
    eq(#timers, 0, "no timer once no job is active")
    eq(Work.IsActive("never"), false)
end)

test("without a clock every active job gets one chunk a frame", function()
    local log = {}
    Work.Run("a", Job(log, "a", 3))
    Work.Run("b", Job(log, "b", 1))
    Work.Run("c", Job(log, "c", 2))
    Frame()
    eq(table.concat(log), "abc")
    Frame()
    eq(table.concat(log), "abcac")
    Frame()
    eq(table.concat(log), "abcaca")
    eq(#timers, 0)
end)

test("a frame takes chunks in turn until 3 ms are spent; the next one goes on after the last job served", function()
    With(100, function()
        eq(Work.FRAME_MS, 3)
        local log = {}
        Work.Run("a", Job(log, "a", 4, 1))
        Work.Run("b", Job(log, "b", 4, 1))
        Frame()
        eq(table.concat(log), "aba", "three chunks of 1 ms")
        Frame()
        eq(table.concat(log), "ababab", "the turn goes on with b")
        Frame()
        eq(table.concat(log), "abababab")
        eq(#timers, 0)
    end)
end)

test("a chunk longer than the limit still runs, alone in its frame", function()
    With(100, function()
        local log = {}
        Work.Run("a", Job(log, "a", 2, 5))
        Work.Run("b", Job(log, "b", 1, 1))
        Frame()
        eq(table.concat(log), "a", "at least one chunk, no more after the limit")
        Frame()
        eq(table.concat(log), "aba")
        eq(#timers, 0)
    end)
end)

test("a job started inside a chunk gets its first chunk in the same frame if the limit allows", function()
    With(100, function()
        local log = {}
        Work.Run("outer", function()
            table.insert(log, "outer")
            profile_ms = profile_ms + 1
            Work.Run("inner", Job(log, "inner", 1, 1))
            eq(#log, 1, "not inside the call")
        end)
        Frame()
        eq(table.concat(log, " "), "outer inner")
        Work.Run("outer", function()
            profile_ms = profile_ms + 4
            Work.Run("inner", Job(log, "late", 1, 1))
        end)
        Frame()
        eq(#log, 2, "the frame was spent")
        Frame()
        eq(log[3], "late")
    end)
end)

test("a Run of an active name replaces its step, also from inside its own chunk", function()
    local log = {}
    Work.Run("a", Job(log, "old", 9))
    Work.Run("a", Job(log, "new", 1))
    Frame()
    eq(table.concat(log, " "), "new")
    eq(Work.IsActive("a"), false)
    Work.Run("a", function()
        table.insert(log, "first")
        Work.Run("a", Job(log, "second", 1))
        return false -- the old walk's end must not end the new one
    end)
    flush_timers()
    eq(table.concat(log, " "), "new first second")
end)

test("an error ends only its job and reaches the error log under the job's name", function()
    wipe(ns.GetErrors())
    local log = {}
    Work.Run("bad", function()
        error("chunk fails", 0)
    end)
    Work.Run("good", Job(log, "g", 2))
    Frame()
    eq(Work.IsActive("bad"), false)
    eq(Work.IsActive("good"), true)
    eq(#take_errors(), 1)
    eq(ns.GetErrors()[1].context, "bad")
    eq(ns.GetErrors()[1].message, "chunk fails")
    flush_timers()
    eq(#log, 2)
end)

test("Finish runs a job to its end at once and counts its work; of an idle job it does nothing", function()
    With(100, function()
        local log = {}
        Work.Run("finish me", Job(log, "f", 5, 2))
        Work.Finish("finish me")
        eq(#log, 5)
        eq(Work.IsActive("finish me"), false)
        local numbers = Work.Numbers("finish me")
        eq(numbers.runs, 1)
        eq(numbers.chunks, 5)
        eq(numbers.workMs, 10)
        eq(numbers.longestMs, 2)
        Work.Finish("finish me")
        Work.Finish("never")
        eq(#log, 5)
        flush_timers()
        eq(#timers, 0, "the frame armed for it finds nothing and ends the chain")
    end)
end)

test("Finish ends at an error, which is recorded once", function()
    Work.Run("bad", function()
        error("fails", 0)
    end)
    Work.Finish("bad")
    eq(#take_errors(), 1)
    eq(Work.IsActive("bad"), false)
    flush_timers()
end)

test("Numbers counts the runs of a job, nil for one that never ran", function()
    Work.Run("counted", Job({}, "c", 2))
    flush_timers()
    Work.Run("counted", Job({}, "c", 1))
    flush_timers()
    local numbers = Work.Numbers("counted")
    eq(numbers.runs, 2)
    eq(numbers.chunks, 3)
    eq(numbers.workMs, nil, "no clock")
    eq(Work.Numbers("nobody"), nil)
end)

local function Has(lines, text)
    for _, line in ipairs(lines) do
        if line == text then
            return true
        end
    end
    return false
end

test("Describe: a line per job, the frames over the limit; not measured without a clock", function()
    load_addon()
    flush_timers()
    Work = ns.Work
    Work.Run("plain", Job({}, "p", 2))
    flush_timers()
    local lines = Work.Describe()
    eq(lines[1], "limit: 3 ms a frame")
    assert(Has(lines, "plain: 1 runs, 2 chunks, not measured"), table.concat(lines, "\n"))
    assert(not table.concat(lines, "\n"):find("frames over"), "no clock, no line of the frames")
    With(100, function()
        assert(Has(Work.Describe(), "frames over the limit by one chunk: 0"), table.concat(Work.Describe(), "\n"))
        Work.Run("measured", Job({}, "m", 2, 1.25))
        flush_timers()
        Work.Run("long", Job({}, "l", 2, 4.5))
        flush_timers()
        lines = Work.Describe()
        assert(Has(lines, "measured: 1 runs, 2 chunks, 2.5 ms of work, longest chunk 1.25 ms"),
            table.concat(lines, "\n"))
        assert(Has(lines, "frames over the limit by one chunk: 2 (worst 4.50 ms, long)"), table.concat(lines, "\n"))
        assert(not table.concat(lines, "\n"):find("never"), "a job that never ran has no line")
    end)
end)
