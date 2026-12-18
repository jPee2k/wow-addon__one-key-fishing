-- UI/Settings.lua and UI/Toast.lua: the fishing pools' notices (spec 040, research R19): the group "Fishing pools"
-- on the Notifications page with its switch, and POOL_NOTICE shown as a default toast, also with catch notifications
-- off.

load_addon()
local L = ns.L
local YELLOW = "1 0.82 0"
local page = settings_pages[L["Notifications"]]

test("the Notifications page has the group Fishing pools with its switch", function()
    page:Hide()
    page:Show()
    assert(find_frame(L["Fishing pools"], page), "the group's header")
    local box = assert(find_frame(L["Fishing pool notices"], page), "the switch").parent
    eq(ns.db.settings.poolNotices, true, "on by default")
    box:SetChecked(false)
    box.scripts.OnClick(box)
    eq(ns.db.settings.poolNotices, false, "written")
    ns.db.settings.poolNotices = true
end)

test("the tip's toast stays 10 s, a notice 3 s", function()
    ns.Fire("POOL_NOTICE", "the tip", true)
    ns.Fire("POOL_NOTICE", "a notice")
    local tip, notice = find_frame("the tip"), find_frame("a notice")
    now = now + 5
    tick(tip.parent, 5)
    eq(notice.shown, false, "the notice gone after 3 s")
    eq(tip.shown, true, "the tip still up at 5 s")
    now = now + 5
    tick(tip.parent, 5)
    eq(tip.shown, false, "the tip gone at 10 s")
end)

test("POOL_NOTICE shows a default toast, also with catch notifications off", function()
    ns.db.settings.toasts = false
    ns.Fire("POOL_NOTICE", "Fishing pool nearby: Sagefish School")
    local line = assert(find_frame("Fishing pool nearby: Sagefish School"), "the toast")
    eq(table.concat({ line.textColor[1], line.textColor[2], line.textColor[3] }, " "), YELLOW)
    ns.db.settings.toasts = true
end)
