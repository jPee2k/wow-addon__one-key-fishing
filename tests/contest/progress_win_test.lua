-- Contest/Notices.lua and Progress.lua (spec 025, research R12, FR-013, FR-014): a rare contest fish gives the loud
-- toast with the fish, Fishbot 5000 and the reward (catch notifications off too), the rare sound only below Uncommon
-- or without a quality; the Master Angler quest's turn-in sets won and gives the win toast with the warning sound;
-- the title's end comes from its aura out of combat only; the main switch off: no toast.

fishing_rank = 150
set_realm_clock(realm_epoch(2026, 12, 13, 14, 30))
local notices = {}
load_addon(function()
    ns.On("CONTEST_NOTICE", function(text, kind, sound, castID)
        table.insert(notices, { text = text, kind = kind, sound = sound, castID = castID })
    end)
end)
local L, X = ns.L, ns.GameData.Extravaganza

local function catch(itemID, quality)
    notices = {}
    local item = { link = "[Fish " .. itemID .. "]", itemID = itemID, quantity = 1, quality = quality }
    ns.Fire("FISH_CAUGHT", { item }, 1)
end

test("Keefer's Angelfish: the toast with Fishbot's reward and the cast's rare sound", function()
    ns.db.settings.toasts = false
    catch(19805, 2)
    eq(#notices, 1, "a toast, catch notifications off")
    local _, reward = C_Item.GetItemInfo(19972)
    eq(notices[1].text, L["Rare fish: %s! Fishbot 5000 gives %s for it. Expires in 4 h"]:format("[Fish 19805]", reward),
        "the fish, Fishbot and the reward's link")
    eq(notices[1].kind, "gain", "green")
    eq(notices[1].sound, "rare", "asked with the cast (Sound plays it once a cast)")
    ns.db.settings.toasts = true
end)

test("Rockhide Strongfish: no reward; the rare sound without a quality or below Uncommon", function()
    catch(19808, nil)
    eq(notices[1].text, L["Rare fish: %s! Expires in 4 h"]:format("[Fish 19808]"), "no reward")
    eq(notices[1].sound, "rare", "no quality: the rare sound")
    catch(19808, 1)
    eq(notices[1].sound, "rare", "Common: the rare sound")
    catch(X.TASTYFISH, 1)
    eq(#notices, 0, "a Tastyfish is no rare fish")
end)

test("one rare sound a loot: the first rare fish asks with its cast; one for two rare fish (review 2026-12-11)",
    function()
    notices = {}
    ns.Fire("FISH_CAUGHT", { { link = "[Fish 19808]", itemID = 19808, quantity = 1, quality = 1 },
        { link = "[Ring]", itemID = 8350, quantity = 1, quality = 2 } }, 7)
    eq(notices[1].castID, 7, "with the cast's ID")
    notices = {}
    ns.Fire("FISH_CAUGHT", { { link = "[Fish 19808]", itemID = 19808, quantity = 1, quality = 1 },
        { link = "[Fish 19806]", itemID = 19806, quantity = 1, quality = 1 } }, 8)
    eq(#notices, 2, "two toasts")
    eq(notices[1].sound, "rare", "the first asks for it")
    eq(notices[2].sound, nil, "the second does not")
end)

test("a reward the client has not loaded: its name, else item:<id>", function()
    item_info_missing[19972] = true
    catch(19805, 2)
    eq(notices[1].text:find(item_names[19972] or "Item 19972", 1, true) ~= nil, true, notices[1].text)
    unknown_items[19972] = true
    catch(19805, 2)
    eq(notices[1].text:find("item:19972", 1, true) ~= nil, true, notices[1].text)
    item_info_missing[19972], unknown_items[19972] = nil, nil
end)

test("the win: won set, the toast with the warning sound; another quest nothing", function()
    notices = {}
    fire("QUEST_TURNED_IN", 1234)
    eq(#notices, 0, "another quest")
    eq(ns.charDB.contest and ns.charDB.contest.won, nil, "not won")
    fire("QUEST_TURNED_IN", X.QUEST)
    eq(ns.charDB.contest.won, true, "won")
    eq(notices[1].text, L["You are this week's Master Angler!"], "the toast")
    eq(notices[1].kind, "gain", "green")
    eq(notices[1].sound, "warning", "the warning sound")
    eq(ns.Contest.CounterLines(), L["Master Angler"], "the counter gives way")
end)

test("the title's end from the aura, out of combat only", function()
    auras[X.AURA] = { expirationTime = GetTime() + 3600, duration = 604800 }
    in_combat = true
    fire("KNOWN_TITLES_UPDATE")
    eq(ns.charDB.contest.titleUntil, nil, "not in a fight")
    in_combat = false
    fire("KNOWN_TITLES_UPDATE")
    eq(ns.charDB.contest.titleUntil, nil, "the title not known yet")
    titles_known[37] = true
    fire("PLAYER_REGEN_ENABLED")
    eq(ns.charDB.contest.titleUntil, realm_epoch(2026, 12, 13, 15, 30), "the aura's end on the realm's clock")
    eq(ns.Contest.TitleUntil(), realm_epoch(2026, 12, 13, 15, 30), "TitleUntil")
end)

test("the aura after the turn-in's events: read again seconds later (review 2026-12-11)", function()
    set_realm_clock(realm_epoch(2026, 12, 20, 14, 30))
    auras[X.AURA] = nil
    fire("QUEST_TURNED_IN", X.QUEST)
    eq(ns.charDB.contest.titleUntil, nil, "no aura yet")
    auras[X.AURA] = { expirationTime = GetTime() + 3600, duration = 604800 }
    advance(1)
    eq(ns.charDB.contest.titleUntil, realm_epoch(2026, 12, 20, 15, 30), "read when it came")
    advance(10)
    eq(ns.charDB.contest.titleUntil, realm_epoch(2026, 12, 20, 15, 30), "the later reads change nothing")
end)

test("a later read of the same aura changes nothing (review 2026-12-11)", function()
    local changes = 0
    ns.On("CONTEST_CHANGED", function(what) changes = changes + (what == "progress" and 1 or 0) end)
    local before = ns.charDB.contest.titleUntil
    advance(0.5) -- the server's whole seconds against GetTime's fractions
    fire("KNOWN_TITLES_UPDATE")
    advance(0.7)
    fire("PLAYER_REGEN_ENABLED")
    eq(ns.charDB.contest.titleUntil, before, "the same end")
    eq(changes, 0, "no redraw for nothing")
end)

test("the main switch off: no toast", function()
    ns.db.settings.contestHelper = false
    catch(19805, 2)
    eq(#notices, 0, "no rare fish toast")
    fire("QUEST_TURNED_IN", X.QUEST)
    eq(#notices, 0, "no win toast")
    ns.db.settings.contestHelper = true
end)
