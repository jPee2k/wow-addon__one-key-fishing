-- The sound settings collection mode holds (specs/045-collection-mode, data-model.md "Sound settings"): the player's
-- values come back after a call, at every end, a logout and a /reload, also with fishing mode
-- holding "Sound in Background" too.

local BACKGROUND, ALL, MASTER = "Sound_EnableSoundWhenGameIsInBG", "Sound_EnableAllSound", "Sound_MasterVolume"
local Get, Set = C_CVar.GetCVar, C_CVar.SetCVar

OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true, gear = false, camera = false } }
load_addon_with_collect()

local function Expect(background, all, master, what)
    eq(Get(BACKGROUND), background, what .. ": background")
    eq(Get(ALL), all, what .. ": all sound")
    eq(Get(MASTER), master, what .. ": master volume")
end

-- The player's own values, both modes off.
local function Fresh()
    ns.Collect.Stop()
    ns.Mode.Exit()
    advance(60)
    Set(BACKGROUND, "0")
    Set(ALL, "0")
    Set(MASTER, "0.3")
    ns.db.settings.backgroundSound = true
    fishing_ready()
end

local function Login(isReload, crash)
    if not crash then
        fire("PLAYER_LOGOUT")
        Expect("0", "0", "0.3", "after the logout")
    end
    forget_addon()
    login_with(OneKeyFishingDB, OneKeyFishingCharDB, not isReload, isReload, true)
end

test("a call raises the volume for 8 seconds; the values are saved before the first change", function()
    Fresh()
    local unsaved
    with({ { C_CVar, "SetCVar", function(name, value)
        local db = OneKeyFishingDB.collect
        if not (db.background == "0" and (name == BACKGROUND or db.loud and db.loud[name])) then
            unsaved = name
        end
        Set(name, value)
    end } }, function()
        ns.Collect.Start(60)
        Expect("1", "0", "0.3", "the mode on")
        fire("PLAYER_CAMPING")
    end)
    eq(unsaved, nil)
    Expect("1", "1", "1", "during the call")
    same(OneKeyFishingDB.collect.loud, { [ALL] = "0", [MASTER] = "0.3" })
    advance(7)
    Expect("1", "1", "1", "still ringing out")
    advance(1)
    Expect("1", "0", "0.3", "after the call")
    eq(OneKeyFishingDB.collect.loud, nil)
end)

test("a second call keeps the first saved values and moves the end", function()
    Fresh()
    ns.Collect.Start(60)
    fire("PLAYER_CAMPING")
    advance(5)
    fire("PLAYER_CAMPING")
    advance(5)
    Expect("1", "1", "1", "the second call")
    advance(3)
    Expect("1", "0", "0.3", "after both")
end)

test("the values are back at each end of the mode, also in the middle of a call", function()
    for name, finish in pairs({
        player = function() ns.Collect.Stop() end,
        time = function() advance(4) end,
        sharing = function() ns.Share.SetEnabled(false) end,
    }) do
        Fresh()
        ns.Collect.Start(30)
        advance(30 * 60 - 3)
        fire("PLAYER_CAMPING")
        finish()
        Expect("0", "0", "0.3", name)
        local rings = #sound_kits
        advance(10)
        eq(#sound_kits, rings, name .. ": no ring after the end")
        eq(OneKeyFishingDB.collect.background, nil, name)
        eq(OneKeyFishingDB.collect.loud, nil, name)
        ns.Share.SetEnabled(true)
    end
end)

test("a /reload in a call gives them back and the mode takes the background again; a logout gives all back", function()
    Fresh()
    ns.Collect.Start(60)
    fire("PLAYER_CAMPING")
    Login(true)
    Expect("1", "0", "0.3", "the reload")
    ns.Collect.Stop()
    Expect("0", "0", "0.3", "the end after it")
    ns.Collect.Start(60)
    Login(false)
    Expect("0", "0", "0.3", "the login")
end)

test("a login with values still saved gives them back", function()
    Fresh()
    ns.Collect.Start(60)
    fire("PLAYER_CAMPING")
    Expect("1", "1", "1", "without a logout")
    Login(false, true)
    Expect("0", "0", "0.3", "the login")
    eq(OneKeyFishingDB.collect.background, nil)
    eq(OneKeyFishingDB.collect.loud, nil)
end)

test("a value changed by hand stays; 1 and 1.0 are the same value", function()
    Fresh()
    ns.Collect.Start(60)
    fire("PLAYER_CAMPING")
    Set(MASTER, "0.7")
    Set(ALL, "1.0") -- as the game may write it
    advance(10)
    Expect("1", "0", "0.7", "after the call")
    Set(BACKGROUND, "1.0")
    ns.Collect.Stop()
    eq(Get(BACKGROUND), "0")
    Set(BACKGROUND, "1")
    ns.Collect.Start(60)
    Set(BACKGROUND, "0")
    ns.Collect.Stop()
    eq(Get(BACKGROUND), "0")
    Set(BACKGROUND, "1")
    ns.Collect.Start(60)
    ns.Collect.Stop()
    eq(Get(BACKGROUND), "1", "the player's own 1")
end)

-- Fishing mode and the collection in each order of start and end: the background is on while either needs it, the
-- player's value is back after both.
test("fishing mode before or after, ended before or after", function()
    local function Fish(on)
        if on then ns.Mode.Enter() else ns.Mode.Exit() end
        eq(ns.Mode.IsActive(), on)
    end
    local function Collect(on)
        if on then ns.Collect.Start(60) else ns.Collect.Stop() end
    end
    for _, value in ipairs({ "0", "1" }) do
        for _, first in ipairs({ Fish, Collect }) do
            for _, firstOut in ipairs({ Fish, Collect }) do
                Fresh()
                Set(BACKGROUND, value)
                local second = first == Fish and Collect or Fish
                local lastOut = firstOut == Fish and Collect or Fish
                first(true)
                second(true)
                eq(Get(BACKGROUND), "1", "both on")
                firstOut(false)
                eq(Get(BACKGROUND), "1", "one still on")
                lastOut(false)
                eq(Get(BACKGROUND), value, "both off")
            end
        end
    end
end)

test("both on at a logout and at a /reload", function()
    for _, isReload in ipairs({ true, false }) do
        for _, fishingFirst in ipairs({ true, false }) do
            Fresh()
            if fishingFirst then
                ns.Mode.Enter()
            end
            ns.Collect.Start(60)
            if not fishingFirst then
                ns.Mode.Enter()
            end
            Login(isReload)
            eq(ns.Mode.IsActive(), isReload)
            eq(ns.Collect.IsActive(), isReload)
            eq(Get(BACKGROUND), isReload and "1" or "0")
            ns.Mode.Exit()
            ns.Collect.Stop()
            eq(Get(BACKGROUND), "0", "both off")
        end
    end
end)

test("the collection ended before fishing mode, then a logout", function()
    Fresh()
    ns.Collect.Start(60)
    ns.Mode.Enter()
    ns.Collect.Stop()
    eq(Get(BACKGROUND), "1", "fishing mode needs it")
    Login(false)
    eq(Get(BACKGROUND), "0")
end)

test("fishing mode's switch turned off meanwhile", function()
    for _, fishingFirst in ipairs({ true, false }) do
        for _, collecting in ipairs({ true, false }) do
            Fresh()
            if fishingFirst then
                ns.Mode.Enter()
            end
            ns.Collect.Start(60)
            if not fishingFirst then
                ns.Mode.Enter()
            end
            if not collecting then
                ns.Collect.Stop()
            end
            ns.db.settings.backgroundSound = false
            ns.Fire("SETTINGS_CHANGED", "backgroundSound")
            eq(Get(BACKGROUND), collecting and "1" or "0")
            ns.Collect.Stop()
            ns.Mode.Exit()
            eq(Get(BACKGROUND), "0")
        end
    end
end)

test("a hand change outlives the end of a fishing mode that did not hold the setting", function()
    Fresh()
    ns.db.settings.backgroundSound = false
    ns.Collect.Start(60)
    ns.Mode.Enter()
    Set(BACKGROUND, "0")
    ns.Mode.Exit()
    eq(Get(BACKGROUND), "0")
end)

test("the background turned off by hand stays off through a /reload and fishing mode, until a new start", function()
    for name, meanwhile in pairs({
        reload = function() Login(true) end,
        ["two reloads"] = function() Login(true) Login(true) end,
        ["fishing mode"] = function() ns.Mode.Enter() Set(BACKGROUND, "0") ns.Mode.Exit() end,
    }) do
        Fresh()
        ns.Collect.Start(60)
        Set(BACKGROUND, "0")
        meanwhile()
        eq(ns.Collect.IsActive(), true, name)
        eq(Get(BACKGROUND), "0", name .. ": the player's choice")
        ns.Collect.Stop()
        eq(Get(BACKGROUND), "0", name .. ": after the end")
        ns.Collect.Start(60)
        eq(Get(BACKGROUND), "1", name .. ": the next collection")
        ns.Collect.Stop()
        eq(Get(BACKGROUND), "0", name .. ": given back")
    end
end)

test("the same when fishing mode held the setting first", function()
    for name, meanwhile in pairs({
        exit = function() ns.Mode.Exit() end,
        ["a /reload"] = function() Login(true) ns.Mode.Exit() end,
        ["the switch"] = function()
            advance(10) -- the mode's check
            ns.db.settings.backgroundSound = false
            ns.Fire("SETTINGS_CHANGED", "backgroundSound")
        end,
    }) do
        Fresh()
        ns.Mode.Enter()
        ns.Collect.Start(60)
        Set(BACKGROUND, "0")
        meanwhile()
        eq(ns.Collect.IsActive(), true, name)
        eq(Get(BACKGROUND), "0", name .. ": the player's choice")
        ns.Collect.Stop()
    end
end)

test("a collection started after the hand change keeps the setting past fishing mode's own restore", function()
    for name, meanwhile in pairs({
        exit = function() ns.Mode.Exit() end,
        ["a /reload"] = function() Login(true) ns.Mode.Exit() end,
    }) do
        Fresh()
        ns.Mode.Enter()
        Set(BACKGROUND, "0")
        ns.Collect.Start(60)
        eq(Get(BACKGROUND), "1", name .. ": a new start holds it")
        meanwhile()
        eq(ns.Collect.IsActive(), true, name)
        eq(Get(BACKGROUND), "1", name .. ": still held")
        ns.Collect.Stop()
        eq(Get(BACKGROUND), "0", name .. ": given back")
    end
end)
