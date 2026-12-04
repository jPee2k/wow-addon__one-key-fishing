-- GameData/LureHats: the lure hats, head items whose use puts a lure on the equipped fishing pole
-- (docs/architecture/game-data.md, specs/037-simple-batch research R2). The lure replaces one already on the pole;
-- it never adds to it. The fishing key uses a lure hat only while it is worn, through its slot, and never equips one.
-- bonus: the Fishing bonus of the lure; enchant: the pole's temporary enchant (as GameData/LureEnchants.lua); spell:
-- the hat's use. Source: the game's tables, wago.tools product wowf build 1.60.1.71139 (ItemXItemEffect, ItemEffect,
-- SpellEffect, SpellCooldowns, SpellMisc): spell 1265220 has effect 54 (enchant 263, "Fishing Lure +25", 10 minutes),
-- an item target restricted to fishing poles, a 5 second cast and a 10 minute cooldown. Data only: no logic and no L
-- lookup.
local _, ns = ...
local GameData = ns.GameData or {}
ns.GameData = GameData

GameData.LureHats = {
    [259846] = { bonus = 25, enchant = 263, spell = 1265220 }, -- Wide-Brimmed Fishing Hat
}
