-- Spec 037 adds two files (GameData/LureHats.lua, GameData/TownFactions.lua), and the game loads a new file only after
-- a restart. A player who updates while the game runs and only reloads the interface has every other file new and
-- those two missing. Nothing may break then: the key casts and applies bag lures, the worn hat is only an item, the
-- gear page and the best places draw, and no spot is a town.

local HAT, NIGHTCRAWLERS = 259846, 6530

local files = {}
for _, file in ipairs(TOC_FILES) do
    if not (file:find("LureHats.lua", 1, true) or file:find("TownFactions.lua", 1, true)) then
        table.insert(files, file)
    end
end
assert(#files == #TOC_FILES - 2, "the TOC lists both new files")
fishing_rank = 100
load_files(files)
ns.SeedData = { epoch = 0, built = "", build = "", absorbed = {}, resets = {}, cells = {} }
fire("ADDON_LOADED", "OneKeyFishing")
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD", false, true) -- a /reload
check_no_errors()
ns.IsFishingPoleEquipped = function() return true end
local L = ns.L

test("the key applies a bag lure with the hat worn, and its report holds no hat line", function()
    eq(ns.GameData.LureHats, nil, "the file is missing")
    inventory[1], worn_items[HAT] = HAT, true
    bag_items[NIGHTCRAWLERS] = 1
    ns.db.settings.lure = true
    eq(select(2, ns.Action.Resolve()), NIGHTCRAWLERS, "the bag lure")
    OneKeyFishingButton.scripts.PreClick(OneKeyFishingButton, "LeftButton", true)
    local report = table.concat(ns.Bags.DescribeLures(), "\n")
    assert(not report:find("worn lure hat", 1, true), report)
    check_no_errors()
end)

test("the gear page, Your items and the tooltip draw without the hat table", function()
    local page = assert(settings_pages[L["Fishing gear"]], "the gear page")
    ns.charDB.gear.items = { HAT }
    page:Show()
    ns.Fire("GEAR_LIST_CHANGED")
    list_rows(page.gearList)
    list_rows(page.ownList)
    show_item_tooltip(GameTooltip, HAT)
    page:Hide()
    check_no_errors()
end)

test("the best places' spots carry no town", function()
    eq(ns.GameData.TownFactions, nil, "the file is missing")
    eq(ns.BestPlaces.TownFaction(272), nil, "Tarren Mill is no town yet")
    eq(ns.BestPlaces.HostileTown(272), nil, "nor hostile")
end)
