-- UI/Toast.lua and a cast cut short (specs/032-honest-misses FR-008): no "Nothing caught" notice for a cast the
-- player ended; a miss still shows it.

load_addon()

local function shown()
    local line = find_frame(ns.L["Nothing caught"])
    return line ~= nil and line:IsShown()
end

test("a cut cast shows no Nothing caught notice", function()
    ns.db.settings.missToasts = true -- off by default since spec 034
    cut_cast()
    eq(shown(), false, "no notice")
end)

test("a miss shows it", function()
    fish_cast(nil) -- no channel info: the end is unknown, a miss
    eq(shown(), true, "the notice")
end)
