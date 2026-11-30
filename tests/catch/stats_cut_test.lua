-- Casts cut short in the statistics (specs/032-honest-misses FR-005, FR-006): a cut cast adds to `cut`, not to
-- `misses`, in the session, the current zone and the total; `casts` counts every cast; a saved bucket without `cut`
-- reads 0.

player_map_id = 1415
load_addon()

local Stats = ns.Stats
local RACK = 1280341

local function buckets()
    return { session = Stats.GetSession(), zone = Stats.GetCurrentZone(), total = Stats.GetTotal() }
end

local function each(field, expected, what)
    for name, bucket in pairs(buckets()) do
        eq(bucket[field] or 0, expected, what .. " (" .. name .. ")")
    end
end

test("a bucket saved before 032 has no cut: read as 0, and the first cut cast makes it 1", function()
    local total = Stats.GetTotal()
    total.cut = nil
    eq(total.cut or 0, 0, "read as 0")
    cut_cast()
    each("cut", 1, "one cut cast")
    each("misses", 0, "no miss")
    each("casts", 1, "one cast")
end)

test("a miss adds to misses, a catch to catches; every cast to casts", function()
    fish_cast(nil) -- no channel info: the end is unknown, a miss
    fish_cast({ { 6291, 1 } })
    each("cut", 1, "still one cut cast")
    each("misses", 1, "one miss")
    each("catches", 1, "one catch")
    each("casts", 3, "three casts")
end)

test("a cut cast under a camp bonus still counts as a cast with a camp bonus", function()
    auras[RACK] = { expirationTime = GetTime() + 3000, duration = 3600 }
    fire("UNIT_AURA", "player")
    cut_cast()
    each("bonusCasts", 1, "a bonus cast")
    each("cut", 2, "two cut casts")
    auras[RACK] = nil
    fire("UNIT_AURA", "player")
end)
