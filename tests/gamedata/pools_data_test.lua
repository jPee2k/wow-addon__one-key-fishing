-- GameData/Pools.lua, GameData/PoolNames.lua, GameData/PoolSpots.lua: the fishing pools' data by ID (spec 040,
-- research R6, R14, R15).

load_addon()

local GameData = ns.GameData
local Pools = GameData.Pools
local LOCALES = { enUS = true, deDE = true, esES = true, esMX = true, frFR = true, koKR = true, ptBR = true,
    ruRU = true, zhCN = true, zhTW = true }

local function InOrder(id)
    for _, objectID in ipairs(Pools.ORDER) do
        if objectID == id then
            return true
        end
    end
    return false
end

test("every pool kind has its loot table, catches, zones and map icon", function()
    eq(#Pools.ORDER, 25, "25 pool objects")
    for _, id in ipairs(Pools.ORDER) do
        local kind = Pools.KINDS[id]
        assert(kind, "a kind for " .. id)
        assert(type(kind.items) == "table", "items of " .. id)
        assert(kind.max >= 2 and kind.max <= 8, "max of " .. id)
        assert(type(kind.zones) == "table", "zones of " .. id)
        if id ~= 180369 then
            assert(#kind.zones > 0, "zones of " .. id)
        end
        if kind.sign then
            assert(kind.items[kind.sign], "the sign of " .. id .. " is one of its items")
        else
            assert(kind.partial, id .. " has no sign, so it is partial")
        end
    end
    eq(#Pools.KINDS[180369].zones, 0, "Zul'Gurub's pool has no map")
end)

test("every pool-only item is in some kind's table", function()
    for itemID in pairs(Pools.ONLY) do
        local found = false
        for _, kind in pairs(Pools.KINDS) do
            found = found or kind.items[itemID] == true
        end
        assert(found, "pool-only item " .. itemID)
    end
end)

test("the names are by object ID and locale, and the runtime lookup finds each folded", function()
    for id, names in pairs(GameData.PoolNames) do
        assert(InOrder(id), "a name of " .. id .. " in ORDER")
        for locale, name in pairs(names) do
            assert(LOCALES[locale], "locale " .. locale .. " of " .. id)
            assert(type(name) == "string" and name ~= "", "name of " .. id .. " in " .. locale)
            local ids = ns.Pools.private.BundledNames(locale)[ns.FoldCase(name)]
            local listed = false
            for _, found in ipairs(ids or {}) do
                listed = listed or found == id
            end
            assert(listed, "the lookup of " .. id .. " in " .. locale)
        end
    end
    eq(GameData.PoolNames[180369].esMX, nil, "a placeholder name left out")
end)

test("a name two kinds share lists both IDs", function()
    local ids = ns.Pools.private.BundledNames("enUS")[ns.FoldCase("Oily Blackmouth School")]
    eq(#ids, 5, "five Oily Blackmouth School objects")
end)

test("the bundled spots are triples on maps their kinds spawn on", function()
    local maps = 0
    for mapID, flat in pairs(GameData.PoolSpots) do
        maps = maps + 1
        eq(#flat % 3, 0, "triples on " .. mapID)
        for i = 1, #flat, 3 do
            local x, y, mask = flat[i], flat[i + 1], flat[i + 2]
            assert(x >= 0 and x <= 1000 and y >= 0 and y <= 1000, "x, y on " .. mapID)
            local ids = ns.Pools.KindIDs(mask)
            assert(#ids > 0, "a kind at a spot of " .. mapID)
            for _, id in ipairs(ids) do
                local listed = false
                for _, zone in ipairs(Pools.KINDS[id].zones) do
                    listed = listed or zone == mapID
                end
                assert(listed, id .. " spawns on " .. mapID)
            end
        end
    end
    assert(maps >= 15, "the pool zones have spots")
end)
