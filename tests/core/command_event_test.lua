-- Core/Commands.lua /okf event (spec 025, research R23): prints Contest.StatusLine() and opens the window on Contest,
-- also with the main switch off.

fishing_rank = 150
set_realm_clock(realm_epoch(2026, 12, 12, 14, 0))
load_addon()

test("prints the status line and opens the window", function()
    chat = {}
    SlashCmdList.ONEKEYFISHING("event")
    eq(chat[#chat]:find(ns.Contest.StatusLine(), 1, true) ~= nil, true, "the status line")
    eq(_G.OneKeyFishingContestFrame:IsShown(), true, "the window")
    _G.OneKeyFishingContestFrame:Hide()
end)

test("also with the main switch off", function()
    ns.db.settings.contestHelper = false
    chat = {}
    SlashCmdList.ONEKEYFISHING("event")
    eq(#chat >= 1, true, "a line")
    eq(_G.OneKeyFishingContestFrame:IsShown(), true, "the window")
end)

test("files an update added are not loaded yet: a line asks for a restart (review 2026-12-11)", function()
    local contest = ns.Contest
    ns.Contest = nil
    chat = {}
    SlashCmdList.ONEKEYFISHING("event")
    ns.Contest = contest
    eq(chat[#chat] and chat[#chat]:find(ns.L["Restart the game to finish the update."], 1, true) ~= nil, true,
        "the restart line")
end)
