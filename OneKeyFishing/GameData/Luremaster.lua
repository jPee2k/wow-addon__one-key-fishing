-- GameData/Luremaster: the Luremaster talent of the account's Legacy professions tree (docs/architecture/game-data.md,
-- specs/028-luremaster). Data only: no logic and no L lookup. tree: the Legacy professions tree
-- (Constants.LegacyConsts.LEGACY_TREE_PROFESSIONS_ID); node: the talent's node in it; spell: the talent's spell, one
-- for both ranks (25 % at rank 1, 50 % at rank 2); maxRank: its ranks; iconItem: the item whose icon stands for the
-- talent when the game gives the spell none (Bright Baubles, a lure of GameData/Lures.lua). Source: the game's
-- tables, wago.tools product wowf build 1.60.1.71139, and the spike of 2026-11-27/28
-- (docs/research/luremaster-research.md sections 1 and 6).
local _, ns = ...
local GameData = ns.GameData or {}
ns.GameData = GameData

GameData.Luremaster = { tree = 1187, node = 110293, spell = 1225455, maxRank = 2, iconItem = 6532 }
