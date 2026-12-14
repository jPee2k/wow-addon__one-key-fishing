-- ItemHooks: Alt+Click an item (bags, character panel) to add it to or remove it from the fishing gear (an item the
-- player has: specs/037-simple-batch research R11), a line in item tooltips showing its fishing gear status, and the
-- zones an item is caught in (Catalog.lua). The switch settings.gearAltClick (the "Fishing gear" page, spec 039) turns
-- the click and its tooltip hints off, for players whose other addons use Alt.
local _, ns = ...
local L = ns.L

local function IsOnlyAltDown()
    return IsAltKeyDown() and not IsShiftKeyDown() and not IsControlKeyDown()
end

-- Bag and character panel buttons pass every modified click through HandleModifiedItemClick, with the slot's item
-- location; a chat link (SetItemRef) passes the link alone.
local function OnModifiedItemClick(link, itemLocation)
    if ns.db.settings.gearAltClick ~= true then
        return
    end
    -- Only the left button on an item slot (spec 039): the handler gets no button, so it is asked of the slot's
    -- OnClick, which is running; an empty answer passes. A call without an item location (a chat link comes from
    -- OnHyperlinkClick, no OnClick) is not asked: the answer there could be an earlier click's button. V124,
    -- confirmed 2026-12-14 for a bag slot, a character panel slot and Baganator's slot.
    if itemLocation ~= nil then
        local button = GetMouseButtonClicked and GetMouseButtonClicked()
        if type(button) == "string" and button ~= "" and button ~= "LeftButton" then
            return
        end
    end
    if not IsOnlyAltDown() then
        return
    end
    local itemID = ns.ItemIDFromLink(link)
    if not itemID then
        return
    end
    local ok, message = ns.Gear.ToggleItem(itemID)
    ns.Print("%s %s", link, ok and message or ("|cffff5555" .. message .. "|r"))
end

if HandleModifiedItemClick then
    hooksecurefunc("HandleModifiedItemClick", OnModifiedItemClick)
end

-- The addon's lines carry their colour as a code in the text too (ns.AddColoredLine, UI/Widgets.lua): another addon or
-- the game may reset the tooltip's line colours (spec 020 decision 34).
local function AddColored(tooltip, text)
    local r, g, b = unpack(ns.TOOLTIP_COLOR)
    ns.AddColoredLine(tooltip, text, r, g, b)
end

-- "Caught in:" and up to three zones with the item's chance (specs/005-catch-catalog, FR-017), any item. A tagged
-- item (spec 020) gets the tag's explanation after them, unless the addon's own row tooltip already holds it.
local function AddCatchLines(tooltip, itemID)
    if not ns.db.settings.tooltipChances then
        return
    end
    local lines, bonus, talentLine = ns.Catalog.TooltipLines(itemID)
    if not lines then
        return
    end
    AddColored(tooltip, L["Caught in:"])
    for _, line in ipairs(lines) do
        tooltip:AddDoubleLine("  " .. line.zone, line.right, 1, 1, 1, 1, 1, 1)
    end
    if bonus and not ns.TooltipHasBonus(tooltip, itemID) then
        tooltip:AddLine(ns.Catalog.BonusTip(bonus.key, bonus.several), 1, 1, 1, true)
    end
    -- The best place's Luremaster line (spec 028), unless the addon's row tooltip holds its own.
    if talentLine and not ns.TooltipHasTalent(tooltip, itemID) then
        tooltip:AddLine(talentLine, 1, 1, 1, true)
    end
end

-- The item post call fires for bags, the auction house, chat links and the addon's rows (V38, seen in game)
local function OnItemTooltip(tooltip, data)
    if (tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip) or not data or not data.id or not ns.charDB then
        return
    end
    local itemID = data.id
    AddCatchLines(tooltip, itemID)
    if tooltip ~= GameTooltip then
        return
    end
    local _, _, _, equipLoc = C_Item.GetItemInfoInstant(itemID)
    if not equipLoc or equipLoc == "" then
        return
    end
    -- With Alt+Click off (spec 039) the line names the gear only, and no item gets the add hint.
    local altClick = ns.db.settings.gearAltClick == true
    if ns.Gear.IsFishingGear(itemID) then
        AddColored(tooltip, altClick and L["OneKeyFishing: fishing gear (Alt+Click to remove)"]
            or L["OneKeyFishing: fishing gear"])
    elseif altClick and ns.Gear.Has(itemID) and (ns.IsFishingPole(itemID) or ns.IsLureHat(itemID)
        or ns.GetFishingBonus(itemID) > 0) then
        -- Only for an item the player has: the Alt+Click adds nothing else (FR-010).
        AddColored(tooltip, L["OneKeyFishing: Alt+Click to add to fishing gear"])
    end
end

if TooltipDataProcessor and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItemTooltip)
end
