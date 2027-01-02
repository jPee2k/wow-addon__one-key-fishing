-- Collection mode costs nothing while it is off (specs/045-collection-mode, FR-020): no timer, no hook on the game's
-- logout before the first start, no question to the game, no widget before the page's first show.

local hooks, asked, armed, creates = {}, 0, 0, 0
local function FromCollect()
    return debugstack(3):find("Collect/", 1, true) ~= nil
end
local hook, isAway, after, create = hooksecurefunc, UnitIsAFK, C_Timer.After, CreateFrame
function hooksecurefunc(target, ...)
    if target == "Logout" or target == "Quit" then
        table.insert(hooks, target)
    end
    return hook(target, ...)
end
function UnitIsAFK(...)
    asked = asked + (FromCollect() and 1 or 0)
    return isAway(...)
end
function C_Timer.After(...)
    armed = armed + (FromCollect() and 1 or 0)
    return after(...)
end
function CreateFrame(...)
    local stack = debugstack(2)
    -- The empty page itself is made by SettingsUI.CreatePage at the login, as every page of the addon.
    if stack:find("Collect/", 1, true) and not stack:find("in field 'CreatePage'", 1, true) then
        creates = creates + 1
    end
    return create(...)
end
OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
load_addon_with_collect()

-- What happens around a player who does not use the mode.
local function Live()
    asked, armed = 0, 0
    fire("PLAYER_FLAGS_CHANGED", "player")
    fire("PLAYER_CAMPING")
    enter_world(false, false)
    ns.Fire("MODE_CHANGED", false)
    ns.Fire("SETTINGS_CHANGED", "backgroundSound")
    advance(600)
end

test("never turned on: no timer, no hook, no question, no widget, nothing saved", function()
    Live()
    eq(asked, 0)
    eq(armed, 0)
    eq(#hooks, 0)
    eq(creates, 0, "no widget of the page")
    eq(OneKeyFishingDB.collect, nil)
end)

test("on: one check every 10 seconds, the hooks once", function()
    ns.Collect.Start(30)
    asked, armed = 0, 0
    advance(600)
    eq(armed, 60)
    eq(asked, 60)
    ns.Collect.Stop()
    ns.Collect.Start(30)
    same(hooks, { "Logout", "Quit" })
    ns.Collect.Stop()
end)

test("after its end: the last check runs out and nothing follows", function()
    advance(10)
    Live()
    eq(asked, 0)
    eq(armed, 0)
end)

test("the page's widgets come with its first show", function()
    eq(creates, 0)
    settings_pages["Collection mode"]:Show()
    assert(creates > 0)
end)
