-- UI/Widgets.lua: ns.PlaceFrame and ns.FramePosition, the saved places of the indicator and the toasts (spec 034
-- review: one copy for both). A saved place of another shape gives the default, for the indicator too.

OneKeyFishingDB = { schema = 1, settings = {}, indicatorPos = { "CENTRE", "CENTER", 0, 0 } }
load_addon()

test("a bad saved indicator place gives the default", function()
    local p, relativeTo, relativePoint, x, y = _G.OneKeyFishingIndicator:GetPoint()
    eq(p .. " " .. relativePoint .. " " .. x .. " " .. y, "CENTER CENTER 0 -180", "the indicator's default")
    eq(relativeTo, UIParent, "on UIParent")
end)

test("PlaceFrame takes a valid place and refuses others", function()
    local frame = CreateFrame("Frame")
    ns.PlaceFrame(frame, { "TOP", "TOP", 10, -20 }, { "CENTER", "CENTER", 0, 0 })
    eq(select(4, frame:GetPoint()), 10, "the saved place")
    for _, bad in ipairs({ "x", {}, { "TOP", "TOP", "a", 1 }, { "TOP", "MIDDLE", 1, 1 } }) do
        ns.PlaceFrame(frame, bad, { "CENTER", "CENTER", 0, 0 })
        eq(frame:GetPoint(), "CENTER", "the default")
    end
end)

test("FramePosition gives the four values of the frame's anchor, or nil without one", function()
    local frame = CreateFrame("Frame")
    eq(ns.FramePosition(frame), nil, "no anchor")
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", 300, 700)
    local position = ns.FramePosition(frame)
    eq(table.concat(position, " "), "TOPLEFT BOTTOMLEFT 300 700", "the four values")
end)
