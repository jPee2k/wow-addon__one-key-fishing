-- GameData/LureEnchants: the temporary enchant every lure puts on the fishing pole, and the items whose use puts it
-- on (docs/architecture/game-data.md). Data only: no logic and no L lookup. A lure enchant is what "a lure is on"
-- means for the Luremaster talent (spec 028, research P3); other temporary enchants (oils, stones) fit a pole too and
-- are no lure. The items are the lures of GameData/Lures.lua and the lure hats of GameData/LureHats.lua (the fishing
-- key applies both; a hat while it is worn, through its slot: specs/037-simple-batch). Source: the game's tables,
-- wago.tools product wowf build 1.60.1.71139 (docs/research/luremaster-research.md section 3), and the spike of
-- 2026-11-27/28 (265 and 8773 seen in game).
local _, ns = ...
local GameData = ns.GameData or {}
ns.GameData = GameData

GameData.LureEnchants = { -- enchant ID -> the item IDs whose use puts it on
    [263] = { 6529, 268880, 259846 }, -- Shiny Bauble, "Secret" Bait, the Wide-Brimmed Fishing Hat
    [264] = { 6530, 6811 }, -- Nightcrawlers, Aquadynamic Fish Lens
    [265] = { 6532, 7307 }, -- Bright Baubles, Flesh Eating Worm
    [266] = { 6533 }, -- Aquadynamic Fish Attractor
    [8773] = { 291005 }, -- Camper's Lure
}
