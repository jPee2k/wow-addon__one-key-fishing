-- Fishing mode and the compact statistics (specs/036-stats-window User Story 4, FR-022 to FR-024, research R14): with
-- the switch on (the default) the mode's start opens a closed window folded without changing the saved state, and its
-- end closes only a window it opened and the player has not unfolded; the resume after a /reload opens it too; with
-- the switch off nothing opens or closes. The tests run in order and share one login.

-- The resume after a /reload (with fishing mode on before it) is this file's login: a second login in one file would
-- leave the first load's handlers to take the resume flag.
fishing_ready()
login_with({ schema = 1, settings = { gear = false, camera = false } }, { schema = 1, resumeMode = true }, false, true)

local StatsFrame = ns.StatsFrame
local NAME = "OneKeyFishingStatsFrame"

local function window()
    return _G[NAME]
end

local function shown()
    return window() ~= nil and window():IsShown()
end

local function mode(active)
    ns.Fire("MODE_CHANGED", active)
end

local function fold()
    window().fold.scripts.OnClick(window().fold, "LeftButton")
end

test("the switch is on by default", function()
    eq(ns.db.settings.compactWithMode, true, "on")
end)

test("the resume after a /reload opens it folded; the mode's exit hides it", function()
    eq(ns.Mode.IsActive(), true, "resumed")
    eq(shown(), true, "opened")
    eq(StatsFrame.IsFolded(), true, "folded")
    eq(ns.db.statsFolded, false, "the saved state untouched")
    ns.Mode.Exit()
    eq(shown(), false, "hidden")
end)

test("the mode's start opens a closed window folded; its end hides it; Toggle then opens it full", function()
    eq(shown(), false, "closed")
    mode(true)
    eq(shown(), true, "opened")
    eq(StatsFrame.IsFolded(), true, "folded")
    eq(ns.db.statsFolded, false, "the saved state untouched")
    mode(false)
    eq(shown(), false, "hidden")
    StatsFrame.Toggle()
    eq(StatsFrame.IsFolded(), false, "the player's own open: full, as saved")
    StatsFrame.Toggle()
end)

test("a window the player opened stays after the mode's end, full or folded", function()
    StatsFrame.Toggle()
    mode(true)
    eq(StatsFrame.IsFolded(), false, "still full: the mode changes nothing")
    mode(false)
    eq(shown(), true, "stays")
    fold()
    mode(true)
    mode(false)
    eq(shown(), true, "folded by the player: stays")
    fold()
    StatsFrame.Toggle()
end)

test("unfolded by the button or by a named tab after the mode opened it: it stays", function()
    mode(true)
    fold()
    eq(StatsFrame.IsFolded(), false, "unfolded by the button")
    mode(false)
    eq(shown(), true, "stays")
    StatsFrame.Toggle()
    mode(true)
    StatsFrame.OpenCatalog()
    assert(window().catalogPage:IsShown(), "on the catalog")
    mode(false)
    eq(shown(), true, "stays")
    StatsFrame.Toggle()
end)

test("closed by the player while fishing: the end changes nothing, the next start opens it again", function()
    mode(true)
    window().CloseButton.scripts.OnClick(window().CloseButton)
    eq(shown(), false, "closed by the player")
    mode(false)
    eq(shown(), false, "still closed")
    mode(true)
    eq(shown(), true, "opened again")
    eq(StatsFrame.IsFolded(), true, "folded")
end)

test("a second start while it is open opens nothing more and keeps it the mode's", function()
    mode(true)
    eq(StatsFrame.IsFolded(), true, "as it was")
    mode(false)
    eq(shown(), false, "the mode's: hidden at the end")
end)

-- Hiding the UI (Alt+Z, a cinematic) hides UIParent: the window's OnHide runs while the window itself stays shown.
test("a hidden UI is no close: the mode's end still hides the window it opened", function()
    mode(true)
    window().scripts.OnHide(window())
    window().scripts.OnShow(window())
    eq(shown(), true, "still shown")
    mode(false)
    eq(shown(), false, "the mode's: hidden at the end")
end)

test("with the switch off neither message opens or closes it", function()
    ns.db.settings.compactWithMode = false
    mode(true)
    eq(shown(), false, "nothing opens")
    StatsFrame.Toggle()
    mode(false)
    eq(shown(), true, "the player's stays")
    StatsFrame.Toggle()
    ns.db.settings.compactWithMode = true
    mode(true)
    ns.db.settings.compactWithMode = false
    mode(false)
    eq(shown(), true, "switched off while fishing: the end leaves it")
    StatsFrame.Toggle()
    ns.db.settings.compactWithMode = true
end)

test("a window left open by a switched-off end is the player's: a later end with the switch on leaves it", function()
    mode(true)
    ns.db.settings.compactWithMode = false
    mode(false)
    eq(shown(), true, "left open")
    ns.db.settings.compactWithMode = true
    mode(true)
    mode(false)
    eq(shown(), true, "the player's now: stays")
    StatsFrame.Toggle()
    eq(shown(), false, "closed")
end)

test("in a fight the start opens it folded with no error and no blocked action", function()
    local logged = #(ns.db.errors or {})
    in_combat = true
    mode(true)
    eq(StatsFrame.IsFolded(), true, "folded")
    mode(false)
    eq(shown(), false, "hidden")
    in_combat = false
    eq(#take_errors(), 0, "no error")
    eq(#(ns.db.errors or {}), logged, "nothing in the error log")
end)

