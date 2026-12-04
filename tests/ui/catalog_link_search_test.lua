-- UI/CatalogTab.lua: Shift+Click on an item (in the bags, a chat link) while the catalog's search box has the focus
-- puts the item's name into the search, as the game does for its auction house (specs/037-simple-batch FR-032). The
-- game hands such a click's link to ChatFrameUtil.InsertLink; the addon hooks after it.

local FISH, HIDDEN = 6291, 99301
item_names[FISH] = "Deviate Fish"

-- The game's hooksecurefunc, both forms: (name, hook) for a global, (table, name, hook) for a table's function.
function hooksecurefunc(target, name, hook)
    if type(target) == "string" then
        target, name, hook = _G, target, name
    end
    local original = rawget(target, name) or function() end
    target[name] = function(...)
        local result = original(...)
        hook(...)
        return result
    end
end

load_addon()
local L = ns.L
ns.StatsFrame.Toggle()
local window = _G.OneKeyFishingStatsFrame
local tab = window.catalogPage
click(L["Catch catalog"], window)

local function Link(itemID, name)
    return ("|cffffffff|Hitem:%d::::::::50:::::::::|h[%s]|h|r"):format(itemID, name)
end

test("with the search box focused, a Shift+Click puts the item's name into it", function()
    tab.search:SetFocus()
    inserted_links = {}
    eq(ChatFrameUtil.InsertLink(Link(FISH, "Deviate Fish")), true, "the game's answer is kept")
    eq(#inserted_links, 1, "the game's own call ran")
    eq(tab.search:GetText(), "Deviate Fish", "the search")
end)

test("the client's name first, the link's text for an item it has not loaded", function()
    tab.search:SetFocus()
    item_names[FISH] = "Poisson d\195\169viant"
    ChatFrameUtil.InsertLink(Link(FISH, "Deviate Fish"))
    eq(tab.search:GetText(), "Poisson d\195\169viant", "the client's own name")
    unknown_items[HIDDEN] = true
    ChatFrameUtil.InsertLink(Link(HIDDEN, "Secret Fish"))
    eq(tab.search:GetText(), "Secret Fish", "the name in the link")
    item_names[FISH], unknown_items[HIDDEN] = "Deviate Fish", nil
end)

test("without the focus, or for a link that is no item, the search stays", function()
    tab.search:SetFocus()
    ns.CatalogTab.SetSearch("Trout")
    tab.search:ClearFocus()
    ChatFrameUtil.InsertLink(Link(FISH, "Deviate Fish"))
    eq(tab.search:GetText(), "Trout", "not focused")
    tab.search:SetFocus()
    ChatFrameUtil.InsertLink("|cff71d5ff|Hspell:18248:0|h[Fishing]|h|r")
    eq(tab.search:GetText(), "Trout", "a spell link")
    window:Hide()
    ChatFrameUtil.InsertLink(Link(FISH, "Deviate Fish"))
    eq(tab.search:GetText(), "Trout", "the window closed")
    tab.search:ClearFocus()
end)
