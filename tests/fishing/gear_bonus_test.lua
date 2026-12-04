-- Fishing/Gear.lua: an item's fishing bonus is the same in every client language (specs/037-simple-batch research R1,
-- SC-001, User Story 1 scenarios 1-3 and 11). The bonus comes from the item stat ITEM_MOD_FISHING_SHORT, else from
-- the tooltip line built from the client's TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE; a "Use:" line, or any line with
-- the Fishing word, never counts. The client texts of the ten locales are test data (gear_bonus_data.lua).
-- The bonus is kept per item once read, so each locale and case uses item IDs of its own.

local data = assert(loadfile(ADDON_DIR .. "/../tests/fishing/gear_bonus_data.lua"))()

fishing_rank = 300
load_addon()

local Gear = ns.Gear
local POLE = ns.GameData.FishingPoleClass

-- Bag 0 holds the items of `bags`.
local bags = {}
C_Container.GetContainerNumSlots = function(bag)
    return bag == 0 and #bags or 0
end
C_Container.GetContainerItemInfo = function(bag, slot)
    return bag == 0 and bags[slot] and { itemID = bags[slot], stackCount = 1 } or nil
end

-- The constant bonus line of a locale with its number.
local function BonusLine(texts, bonus)
    return (texts.bonusLine:gsub("%%1%$d", tostring(bonus)))
end

-- Sets the client's language: its bonus format and the Fishing spell's name.
local getSpellName = C_Spell.GetSpellName
local function UseLocale(texts)
    TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE = texts.bonusLine
    C_Spell.GetSpellName = function(spellID)
        if spellID == ns.GameData.FishingSpells[1].spellID then
            return texts.fishing
        end
        return getSpellName(spellID)
    end
end

-- The items of one case: a pole (+5), a hat (+5), boots (+5), the Wide-Brimmed Fishing Hat's tooltip and stats, and
-- an item without a bonus whose lines hold the Fishing word and numbers. withStats: the item stats are given.
local function Items(texts, base, withStats)
    local ids = { pole = base + 1, hat = base + 2, boots = base + 3, lureHat = base + 4, plain = base + 5 }
    item_classes[ids.pole] = { POLE.classID, POLE.subclassID }
    for _, key in ipairs({ "pole", "hat", "boots" }) do
        item_tooltip_lines[ids[key]] = { "Item " .. ids[key], BonusLine(texts, 5) }
        item_stats[ids[key]] = withStats and { ITEM_MOD_FISHING_SHORT = 5, ITEM_MOD_STAMINA_SHORT = 3 } or nil
    end
    item_tooltip_lines[ids.lureHat] = { "Item " .. ids.lureHat, texts.onUse .. " " .. texts.hatUse }
    item_stats[ids.lureHat] = withStats and { ITEM_MOD_STAMINA_SHORT = 7, ITEM_MOD_SPIRIT_SHORT = 6 } or nil
    item_tooltip_lines[ids.plain] = { "Item " .. ids.plain, texts.fishing .. " 3",
        texts.onUse .. " " .. texts.fishing .. " +7 (30)", texts.fishing .. " +12" }
    item_stats[ids.plain] = withStats and { ITEM_MOD_STAMINA_SHORT = 2 } or nil
    return ids
end

for index, locale in ipairs(data.order) do
    local texts = assert(data.locales[locale], "the fixture holds " .. locale)
    for _, withStats in ipairs({ true, false }) do
        local how = withStats and "with the item stats" or "from the tooltip only"
        test(locale .. ", " .. how .. ": a pole, a hat and boots +5, the lure hat and a plain item 0", function()
            UseLocale(texts)
            local ids = Items(texts, 900000 + index * 100 + (withStats and 10 or 50), withStats)
            eq(ns.GetFishingBonus(ids.pole), 5, "the pole")
            eq(ns.GetFishingBonus(ids.hat), 5, "the hat")
            eq(ns.GetFishingBonus(ids.boots), 5, "the boots")
            eq(ns.GetFishingBonus(ids.lureHat), 0, "the Wide-Brimmed Fishing Hat's use is no bonus")
            eq(ns.GetFishingBonus(ids.plain), 0, "a line with the Fishing word and a number is no bonus")
        end)
    end

    test(locale .. ": the automatic pole is the one with the higher bonus (FR-011)", function()
        UseLocale(texts)
        local weak, strong = 990000 + index * 10 + 1, 990000 + index * 10 + 2
        for itemID, bonus in pairs({ [weak] = 5, [strong] = 20 }) do
            item_classes[itemID] = { POLE.classID, POLE.subclassID }
            item_stats[itemID] = { ITEM_MOD_FISHING_SHORT = bonus }
            item_tooltip_lines[itemID] = { "Item " .. itemID, BonusLine(texts, bonus) }
        end
        bags = { weak, strong }
        local best, bonus = Gear.FindBestPole()
        bags = {}
        eq(best, strong, "the +20 pole")
        eq(bonus, 20, "its bonus")
    end)
end

test("a pole without a stat or a bonus line keeps its listed bonus", function()
    UseLocale(data.locales.enUS)
    local listed = next(ns.GameData.FishingPoles)
    item_stats[listed], item_tooltip_lines[listed] = {}, { "Item " .. listed }
    eq(ns.GetFishingBonus(listed), ns.GameData.FishingPoles[listed].bonus, "GameData.FishingPoles")
end)

test("an item whose data is not cached yet is read again once it is", function()
    UseLocale(data.locales.enUS)
    local itemID = 980001
    item_info_missing[itemID] = true
    eq(ns.GetFishingBonus(itemID), 0, "nothing known yet")
    item_info_missing[itemID] = nil
    item_stats[itemID] = { ITEM_MOD_FISHING_SHORT = 15 }
    eq(ns.GetFishingBonus(itemID), 15, "the stat, once the item is cached")
end)

test("the Wide-Brimmed Fishing Hat itself: no bonus, in English", function()
    UseLocale(data.locales.enUS)
    item_stats[259846] = { ITEM_MOD_STAMINA_SHORT = 7, ITEM_MOD_SPIRIT_SHORT = 6 }
    item_tooltip_lines[259846] = { "Wide-Brimmed Fishing Hat", "Head", "Use: " .. data.locales.enUS.hatUse }
    eq(ns.GetFishingBonus(259846), 0, "its use line is not a bonus")
end)
