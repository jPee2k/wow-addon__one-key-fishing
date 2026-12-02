-- UI/Toast.lua: the toasts' place saved by an earlier session is applied at the login (specs/034-notification-settings
-- FR-015; contract T3). One login per file: a second load would keep the first one's handlers.

OneKeyFishingDB = { schema = 1, settings = {}, toastPos = { "TOP", "TOP", 10, -200 } }
load_addon()

test("a saved place is applied at the login", function()
    ns.Toast("probe")
    local p, relativeTo, relativePoint, x, y = find_frame("probe").parent:GetPoint()
    eq(p .. " " .. relativePoint .. " " .. x .. " " .. y, "TOP TOP 10 -200", "the saved place")
    eq(relativeTo, UIParent, "on UIParent")
end)
