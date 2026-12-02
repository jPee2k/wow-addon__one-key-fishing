-- UI/Toast.lua: each notice of the catches follows its own switch (specs/034-notification-settings US1, FR-003,
-- FR-004; contract T2): the catch line `toasts`, "Nothing caught" `missToasts`, a new trophy `trophyToasts` (off: the
-- trophy is in the catch line). The tests share one login and run in order.

local FISH, T1, T2, T3 = 6291, 6292, 6294, 13917
player_map_id = 1415
player_map_position = { 0.43, 0.78 }
fishing_rank = 230
load_addon()

local L = ns.L
local total = select(2, ns.Catalog.TrophyCount())

local function link(itemID)
    return ("|cffffffff|Hitem:%d::::::::|h[Item %d]|h|r"):format(itemID, itemID)
end

local function shown(text)
    local line = find_frame(text)
    return line ~= nil and line:IsShown() == true
end

local function switches(catch, miss, trophy)
    ns.db.settings.toasts, ns.db.settings.missToasts, ns.db.settings.trophyToasts = catch, miss, trophy
end

test("the catch on, the miss off: the catch shows, the miss does not", function()
    switches(true, false, true)
    fish_cast({ { FISH, 1 } })
    assert(shown(L["Caught: %s"]:format(link(FISH))), "the catch line")
    fish_cast(nil)
    eq(shown(L["Nothing caught"]), false, "no miss notice")
end)

test("the catch off, the miss on: the other way round", function()
    switches(false, true, true)
    fish_cast({ { FISH, 2 } })
    eq(shown(L["Caught: %s"]:format(("%s x%d"):format(link(FISH), 2))), false, "no catch line")
    fish_cast(nil)
    eq(shown(L["Nothing caught"]), true, "the miss notice")
end)

test("the trophy switch on: the notice, also with the catch line off", function()
    switches(false, true, true)
    fish_cast({ { T1, 1 } })
    assert(shown(L["New trophy: %s (%d/%d)"]:format(link(T1), 1, total)), "the trophy notice")
end)

test("the trophy switch off: no notice, the trophy is in the catch line", function()
    switches(true, true, false)
    fish_cast({ { FISH, 1 }, { T2, 1 } })
    eq(shown(L["New trophy: %s (%d/%d)"]:format(link(T2), 2, total)), false, "no trophy notice")
    assert(shown(L["Caught: %s"]:format(link(FISH) .. ", " .. link(T2))), "the trophy in the catch line")
end)

test("the trophy switch and the catch line off: nothing", function()
    switches(false, true, false)
    fish_cast({ { T3, 1 } })
    eq(shown(L["New trophy: %s (%d/%d)"]:format(link(T3), 3, total)), false, "no trophy notice")
    eq(shown(L["Caught: %s"]:format(link(T3))), false, "no catch line")
end)
