-- UI/CatchHere.lua, UI/CatalogTab.lua and UI/BestPlacesTab.lua (spec 040, the author's check of 2026-12-18): the filter
-- buttons of the three tabs stand in three rows by meaning (A whose data and how much skill, B the water, the items
-- and their order or region, C the bonuses), and in every interface language, with the longest text each button can
-- show, every row ends inside the window (580 wide, its border about 16 from the right). The text widths are an
-- estimate of the game's font, a little wide on purpose: Latin and Cyrillic by letter, CJK and Hangul 13 a character
-- (calibrated on "Water: Everywhere", about 115 in game). Each language's texts are read from its file
-- (load_translation): ns.SetLanguage keeps only the first language it builds.

load_addon()

local RIGHT_EDGE = 564

local function CharWidth(code)
    if (code >= 0x1100 and code <= 0x11FF) or (code >= 0xAC00 and code <= 0xD7AF) or (code >= 0x3000 and code <= 0x9FFF)
        or (code >= 0xFF00 and code <= 0xFFEF) then
        return 13
    end
    if code >= 0x0400 and code <= 0x04FF then
        return (code < 0x0430) and 9 or 7.4
    end
    local char = code < 128 and string.char(code) or ""
    if char:match("[0-9]") then
        return 7
    elseif char:match("[ %.:,%(%)'%-]") or char:match("[il]") then
        return 3.6
    elseif char:match("[mwMW]") then
        return 10
    elseif char:match("%u") then
        return 8.5
    end
    return 7
end

string_widths = setmetatable({}, { __index = function(_, text)
    if type(text) ~= "string" then
        return nil
    end
    local width, i = 0, 1
    while i <= #text do -- UTF-8 by hand: the test runner has no utf8 library
        local byte, code, size = text:byte(i), nil, 1
        if byte < 0x80 then
            code = byte
        elseif byte >= 0xF0 then
            size = 4
        elseif byte >= 0xE0 then
            size, code = 3, ((byte % 16) * 64 + text:byte(i + 1) % 64) * 64 + text:byte(i + 2) % 64
        else
            size, code = 2, (byte % 32) * 64 + text:byte(i + 1) % 64
        end
        width = width + CharWidth(code or 0x4E00)
        i = i + size
    end
    return width
end })

-- The right edge of a button, following its anchors: TOPLEFT at an x of the page, or LEFT of another button's RIGHT.
local function Right(button)
    local point = button.points[1]
    if point[1] == "TOPLEFT" and type(point[2]) == "number" then
        return point[2] + button:GetWidth()
    end
    assert(point[1] == "LEFT" and point[3] == "RIGHT", "an anchor the test does not follow: " .. tostring(point[1]))
    return Right(point[2]) + point[4] + button:GetWidth()
end

-- The row of a button: the y of the button its row starts with.
local function RowY(button)
    local point = button.points[1]
    if point[1] == "TOPLEFT" and type(point[2]) == "number" then
        return point[3]
    end
    return RowY(point[2])
end

-- The widest of the texts.
local function Longest(texts)
    local best
    for _, text in ipairs(texts) do
        if not best or string_widths[text] > string_widths[best] then
            best = text
        end
    end
    return best
end

-- The continent's name comes from the game in the client's language: the Eastern Kingdoms (the longer of the two) in
-- the client languages a player of each addon language runs (Ukrainian: a Russian or an English client).
local EASTERN_KINGDOMS = {
    enUS = { "Eastern Kingdoms" },
    deDE = { "\195\150stliche K\195\182nigreiche" },
    frFR = { "Royaumes de l'Est" },
    esES = { "Reinos del Este" },
    esMX = { "Reinos del Este" },
    ptBR = { "Reinos do Leste" },
    ukUA = { "Eastern Kingdoms", "\208\146\208\190\209\129\209\130\208\190\209\135\208\189\209\139\208\181 "
        .. "\208\186\208\190\209\128\208\190\208\187\208\181\208\178\209\129\209\130\208\178\208\176" },
    koKR = { "\235\143\153\235\182\128 \236\153\149\234\181\173" },
    zhCN = { "\228\184\156\233\131\168\231\142\139\229\155\189" },
    zhTW = { "\230\157\177\233\131\168\231\142\139\229\156\139" },
}

-- The longest text of each button in a language (L: its texts, English where a key has none).
local function Texts(L, code)
    local function each(format, values)
        local list = {}
        for _, value in ipairs(values) do
            table.insert(list, (format):format(value))
        end
        return list
    end
    return {
        skillButton = Longest({ L["Skill: All"], (L["Skill: Up to %d"]):format(225) }),
        sourceButton = Longest(each(L["Source: %s"], { L["All"], L["Only mine"] })),
        safeButton = Longest(each(L["Safe for me: %s"], { L["On"], L["Off"] })),
        waterButton = Longest(each(L["Water: %s"], { L["Everywhere"], L["Pools"], L["Open water"] })),
        kindButton = Longest({ L["Kinds: All"], (L["Kinds: %d of %d"]):format(6, 7) }),
        sortButton = Longest(each(L["Sort: %s"], { L["Price"], L["Chance"], L["Name"] })),
        continentButton = Longest(each(L["Continent: %s"], { L["All"], unpack(EASTERN_KINGDOMS[code]) })),
        talentButton = Longest({ L["Luremaster: Off"], L["Luremaster: Rank 1"], L["Luremaster: Rank 2"] }),
        bonusButton = Longest({ L["Camp bonus: All"], L["Camp bonus: No bonus"], L["Camp bonus: Bonus only"],
            L["Camp bonus: Rack"], L["Camp bonus: Hut"] }),
    }
end

-- The rows of each tab, top to bottom.
local ROWS = {
    here = { { "skillButton", "sourceButton" }, { "waterButton", "kindButton" }, { "talentButton", "bonusButton" } },
    catalog = { { "skillButton", "sourceButton" }, { "waterButton", "kindButton", "sortButton" },
        { "talentButton", "bonusButton" } },
    best = { { "skillButton", "sourceButton", "safeButton" }, { "waterButton", "kindButton", "continentButton" },
        { "talentButton", "bonusButton" } },
}

local function Pages()
    local window = _G.OneKeyFishingStatsFrame
    return { here = window.herePage, catalog = window.catalogPage, best = window.bestPage }
end

-- Pool, camp and Luremaster data: every button shows, each after the one before it.
local function WithEveryButton(fn)
    local yes = function() return true end
    with({ { ns.CatchDB, "HasPoolData", yes }, { ns.CatchDB, "HasBonusData", yes },
        { ns.CatchDB, "HasTalentData", yes } }, function()
        ns.StatsFrame.OpenBest()
        ns.StatsFrame.OpenCatalog()
        flush_timers()
        tick(_G.OneKeyFishingStatsFrame)
        _G.OneKeyFishingStatsFrame.herePage:Show()
        ns.CatchHere.Refresh()
        fn(Pages())
    end)
end

test("the filter buttons of each tab stand in three rows by meaning", function()
    WithEveryButton(function(pages)
        for tab, rows in pairs(ROWS) do
            local page, above = pages[tab], nil
            for index, row in ipairs(rows) do
                local y = RowY(page[row[1]])
                for _, key in ipairs(row) do
                    assert(page[key]:IsShown(), tab .. ": " .. key .. " shown")
                    eq(RowY(page[key]), y, tab .. ": " .. key .. " in row " .. index)
                end
                assert(not above or y < above, tab .. ": row " .. index .. " below the one before")
                above = y
            end
        end
    end)
end)

test("every row of filter buttons fits in the window in every language, with the longest texts", function()
    local codes = { "enUS" }
    for _, language in ipairs(ns.GetLanguages()) do
        if language.code ~= "enUS" then
            table.insert(codes, language.code)
        end
    end
    eq(#codes, 10, "ten languages")
    WithEveryButton(function(pages)
        for _, code in ipairs(codes) do
            local texts = code == "enUS" and {} or select(2, load_translation(code))
            local L = setmetatable(texts, { __index = function(_, key) return key end })
            local longest = Texts(L, code)
            for tab, rows in pairs(ROWS) do
                local page = pages[tab]
                for _, row in ipairs(rows) do
                    for _, key in ipairs(row) do
                        page[key]:SetText(longest[key])
                    end
                end
                for _, row in ipairs(rows) do
                    local last = page[row[#row]]
                    local right = Right(last)
                    assert(right <= RIGHT_EDGE, ("%s, %s: the row of %s ends at %d, past %d (%q)"):format(code, tab,
                        row[1], math.ceil(right), RIGHT_EDGE, longest[row[#row]]))
                end
            end
        end
    end)
end)
