-- GameData/Pools: the fishing pools by object ID (docs/architecture/game-data.md, specs/040-fishing-pools research R6
-- and data-model). Data only: no logic and no L lookup.
-- ORDER: the pool object IDs in a fixed order; a spot's mask (GameData/PoolSpots.lua, the exchange's points) has bit
-- 2^(index - 1) per kind, so the order never changes (a new kind is appended).
-- KINDS[objectID]: items, the pool's loot table by item ID; max, its largest number of catches; zones, the uiMapIDs it
-- spawns in; sign, the item whose icon marks it on the maps; partial, true when its table is not fully known (any base
-- loot without a grey item fits it). Facts by ID from the emulators' loot tables (read, not copied), the client cache's
-- answers for six pools and the seed of epoch 24; Riverglades 2548 from Forever Nodes' points (research R6's table).
-- ONLY: the pool-only items: a base loot slot holding one proves a pool cast where a kind of its zone holds it.
-- NOT_POOLS[locale]: names never taken for a pool, as string values (empty at first; the seed's blocklist adds more).
local _, ns = ...
local GameData = ns.GameData or {}
ns.GameData = GameData

GameData.Pools = {
    ORDER = {
        180184, 180248, 180369, 180582, 180655, 180656, 180657, 180658, 180661, 180662, 180663, 180664, 180682, 180683,
        180684, 180685, 180712, 180750, 180751, 180752, 180753, 180900, 180901, 180902, 572928,
    },
    -- In Forever a pool's loot holds only items of its table (V127, accepted 2026-12-18)
    KINDS = {
        -- School of Fish (its table is not known)
        [180184] = { items = {}, max = 6, zones = { 1429 }, partial = true },
        -- School of Tastyfish (the Extravaganza)
        [180248] = {
            items = {
                [19807] = true, [19803] = true, [19805] = true, [19806] = true, [19808] = true,
                [6358] = true, [6359] = true, [13422] = true,
            },
            max = 5,
            zones = { 1434 },
            sign = 19807,
        },
        -- Muddy Churning Waters (Zul'Gurub, an instance: no map)
        [180369] = { items = { [19975] = true }, max = 3, zones = {}, sign = 19975 },
        -- Oily Blackmouth School
        [180582] = {
            items = { [6358] = true, [3820] = true, [20708] = true, [20709] = true },
            max = 6,
            zones = { 1413, 1421, 1436, 1439 },
            sign = 6358,
        },
        -- Floating Debris
        [180655] = {
            items = { [20708] = true, [20709] = true, [3820] = true, [6643] = true, [6645] = true, [21162] = true },
            max = 6,
            zones = { 1413, 1421, 1432, 1436, 1439 },
            sign = 20708,
        },
        -- Sagefish School
        [180656] = {
            items = { [21071] = true, [3820] = true, [20708] = true, [20709] = true },
            max = 6,
            zones = { 1421, 1432 },
            sign = 21071,
        },
        -- Firefin Snapper School
        [180657] = {
            items = { [6359] = true, [3820] = true, [21113] = true, [21114] = true },
            max = 6,
            zones = { 1424, 1437 },
            sign = 6359,
        },
        -- School of Deviate Fish
        [180658] = {
            items = { [6522] = true, [3820] = true, [20708] = true, [21114] = true },
            max = 6,
            zones = { 1413 },
            sign = 6522,
        },
        -- Oil Spill (the emulators give it Firefin Snapper's table)
        [180661] = {
            items = { [6359] = true, [3820] = true, [21113] = true, [21114] = true },
            max = 6,
            zones = { 1442 },
            sign = 6359,
        },
        -- Floating Wreckage
        [180662] = {
            items = { [21113] = true, [21114] = true, [3820] = true, [6647] = true, [13881] = true },
            max = 4,
            zones = { 1424, 1437, 1442 },
            sign = 21113,
        },
        -- Sagefish School
        [180663] = {
            items = { [21071] = true, [3820] = true, [21113] = true, [21114] = true },
            max = 8,
            zones = { 1416, 1424, 1440, 1442 },
            sign = 21071,
        },
        -- Oily Blackmouth School
        [180664] = {
            items = { [6358] = true, [3820] = true, [21113] = true, [21114] = true },
            max = 6,
            zones = { 1424, 1437 },
            sign = 6358,
        },
        -- Oily Blackmouth School
        [180682] = {
            items = { [6358] = true, [3820] = true, [21150] = true, [21151] = true },
            max = 6,
            zones = { 1413, 1417, 1434, 1443, 1445 },
            sign = 6358,
        },
        -- Firefin Snapper School
        [180683] = {
            items = { [6359] = true, [3820] = true, [21150] = true, [21151] = true },
            max = 6,
            zones = { 1413, 1417, 1434, 1443, 1445 },
            sign = 6359,
        },
        -- Greater Sagefish School
        [180684] = {
            items = { [21153] = true, [3820] = true, [21150] = true, [21151] = true },
            max = 6,
            zones = { 1416, 1434, 2548 },
            sign = 21153,
        },
        -- Floating Wreckage
        [180685] = {
            items = { [21150] = true, [21151] = true, [3820] = true, [8366] = true, [21164] = true },
            max = 4,
            zones = { 1413, 1416, 1417, 1434, 1443, 1445 },
            sign = 21150,
        },
        -- Stonescale Eel Swarm
        [180712] = {
            items = { [13422] = true, [3820] = true, [21151] = true, [21228] = true },
            max = 6,
            zones = { 1434, 1444, 1446, 1447, 2548 },
            sign = 13422,
        },
        -- Oily Blackmouth School
        [180750] = {
            items = { [6358] = true, [3820] = true, [21151] = true, [21228] = true },
            max = 6,
            zones = { 1444, 1446, 1447 },
            sign = 6358,
        },
        -- Floating Wreckage
        [180751] = {
            items = { [21228] = true, [21151] = true, [3820] = true, [13881] = true, [13891] = true, [21243] = true },
            max = 4,
            zones = { 1444, 1446, 1447 },
            sign = 21228,
        },
        -- Firefin Snapper School
        [180752] = {
            items = { [6359] = true, [3820] = true, [21151] = true, [21228] = true },
            max = 6,
            zones = { 1444, 1446, 1447 },
            sign = 6359,
        },
        -- Patch of Elemental Water
        [180753] = { items = { [7070] = true, [7079] = true, [7080] = true }, max = 4, zones = { 1447 }, sign = 7070 },
        -- Oily Blackmouth School
        [180900] = {
            items = { [6358] = true, [3820] = true, [21151] = true, [21228] = true },
            max = 6,
            zones = { 1434 },
            sign = 6358,
        },
        -- Floating Wreckage
        [180901] = {
            items = { [21228] = true, [21151] = true, [3820] = true, [13881] = true, [13891] = true, [21243] = true },
            max = 4,
            zones = { 1434 },
            sign = 21228,
        },
        -- Firefin Snapper School
        [180902] = {
            items = { [6359] = true, [3820] = true, [21151] = true, [21228] = true },
            max = 6,
            zones = { 1434 },
            sign = 6359,
        },
        -- School of Whimsyfin (new in Forever; its table is not fully known)
        [572928] = { items = { [251524] = true }, max = 6, zones = { 1433 }, sign = 251524, partial = true },
    },
    ONLY = {
        [21071] = true, -- Raw Sagefish
        [21153] = true, -- Raw Greater Sagefish
        [7070] = true, -- Elemental Water
        [7080] = true, -- Essence of Water
        [7079] = true, -- Globe of Water
        [20708] = true, [21113] = true, [21150] = true, [21228] = true, -- the trunks
        [20709] = true, [21114] = true, [21151] = true, -- the rums
        [3820] = true, -- Stranglekelp (fished; a Fishing Hut's herb is a camp extra, never a base slot)
        [19807] = true, -- Speckled Tastyfish
        [251524] = true, -- School of Whimsyfin's fish
    },
    NOT_POOLS = {},
    -- The locales a name of the pool knowledge may be in (the record's k.n.l, spec 040 data-model): the ten of
    -- PoolNames and itIT, whose client learns its names (ns.ClientLocale writes enGB and ptPT as enUS and ptBR).
    LOCALES = {
        enUS = true, deDE = true, esES = true, esMX = true, frFR = true, itIT = true, koKR = true, ptBR = true,
        ruRU = true, zhCN = true, zhTW = true,
    },
    TAG_ITEM = 6358, -- Oily Blackmouth: the icon of the best places' pools tag
}
