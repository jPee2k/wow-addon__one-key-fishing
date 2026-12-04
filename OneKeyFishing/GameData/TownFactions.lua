-- GameData/TownFactions: the faction whose town an area is, for the best places' Safe for me (specs/037-simple-batch
-- research R12). A town's side is the faction of its flight master: the area data marks no town's side (a town's
-- AreaTable flags are the same as a neutral one's). The source is wago.tools product wowf, build 1.60.1.71139:
-- TaxiNodes.Flags (0x1 Alliance, 0x2 Horde; both bits neutral) of every flight master whose town's area lies in a
-- contested zone (AreaTable.FactionGroupMask 0 for the zone). Alterac Valley's nodes are left out (a battleground).
-- The three subzones at the end hold catches in the seed inside a listed town; the area data gives them no town
-- parent, so they are named by hand. Windstead 16731 is left out: no flight master, its side not known. An area listed
-- here is never inside a zone of GameData.ZoneFactions (a whole zone's side is that table's rule). The values are
-- UnitFactionGroup's untranslated tags. Data only: no logic and no L lookup.
local _, ns = ...
local GameData = ns.GameData or {}
ns.GameData = GameData

GameData.TownFactions = {
    -- AreaTable ID = "Alliance" | "Horde"
    -- Alliance
    [320] = "Alliance", -- Refuge Pointe
    [415] = "Alliance", -- Astranaar
    [3137] = "Alliance", -- Talrendis Point
    [1438] = "Alliance", -- Nethergarde Keep
    [2418] = "Alliance", -- Morgan's Vigil
    [608] = "Alliance", -- Nijel's Point
    [42] = "Alliance", -- Darkshire
    [513] = "Alliance", -- Theramore Isle
    [1998] = "Alliance", -- Talonbranch Glade
    [489] = "Alliance", -- Thalanaar
    [1116] = "Alliance", -- Feathermoon Stronghold
    [271] = "Alliance", -- Southshore
    [69] = "Alliance", -- Lakeshire
    [16724] = "Alliance", -- Farholde Keep
    [467] = "Alliance", -- Stonetalon Peak
    [348] = "Alliance", -- Aerie Peak
    [3197] = "Alliance", -- Chillwind Camp
    [150] = "Alliance", -- Menethil Harbor
    -- Horde
    [321] = "Horde", -- Hammerfall
    [2897] = "Horde", -- Zoram'gar Outpost
    [431] = "Horde", -- Splintertree Post
    [1237] = "Horde", -- Valormok
    [340] = "Horde", -- Kargath
    [251] = "Horde", -- Flame Crest
    [2408] = "Horde", -- Shadowprey Village
    [496] = "Horde", -- Brackenwall Village
    [1997] = "Horde", -- Bloodvenom Post
    [1099] = "Horde", -- Camp Mojache
    [272] = "Horde", -- Tarren Mill
    [16743] = "Horde", -- Rog'mar
    [460] = "Horde", -- Sun Rock Retreat
    [117] = "Horde", -- Grom'gol Base Camp
    [75] = "Horde", -- Stonard
    [3317] = "Horde", -- Revantusk Village
    [484] = "Horde", -- Freewind Post
    -- Subzones of a listed town, named by hand
    [2103] = "Alliance", -- Menethil Keep (Menethil Harbor)
    [2104] = "Alliance", -- Deepwater Tavern (Menethil Harbor)
    [514] = "Alliance", -- Foothold Citadel (Theramore)
}
