-- UI/AuctionButton.lua (specs/038-auction-scan-button): the saved place and the switch at the first opening of the
-- auction house (after a /reload, a login, another character of the account), and "Reset position" before it.

AuctionHouseFrame = CreateFrame("Frame", "AuctionHouseFrame")
AuctionHouseFrame:SetSize(800, 538)
AuctionHouseFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 100, -100)
load_addon()

local L = ns.L

local function auctionButton()
    return find_frame(L["Scan fish prices"], AuctionHouseFrame)
end

test("Reset position works before the auction house ever opened", function()
    ns.db.auctionButtonPos = { -300, 10 }
    ns.AuctionButton.ResetPosition()
    eq(ns.db.auctionButtonPos, nil, "the place forgotten")
end)

test("a saved place and the switch off hold at the first opening", function()
    ns.db.auctionButtonPos = { -300, 10 }
    ns.db.settings.auctionButton = false
    fire("AUCTION_HOUSE_SHOW")
    local button = assert(auctionButton(), "made")
    eq(button:IsShown(), false, "hidden by the switch")
    local args = assert(anchor(button, "BOTTOMRIGHT"), "anchored")
    eq(args[2], AuctionHouseFrame, "on the window")
    eq(args[4] .. " " .. args[5], "-300 10", "at the saved place")
    ns.db.settings.auctionButton = true
    ns.Fire("SETTINGS_CHANGED", "auctionButton")
    eq(button:IsShown(), true, "shown once switched on")
end)
