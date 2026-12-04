-- tests/fishing/gear_bonus_data.lua: test data for tests/fishing/gear_bonus_test.lua (specs/037-simple-batch
-- research R1, SC-001). Per client locale, the client's texts a fishing item's tooltip is built from. Data only, not a
-- test or addon data. Source: wago.tools product wowf, build 1.60.1.71139, fetched 2026-12-03: GlobalStrings
-- TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE (the constant bonus line) and ITEM_SPELL_TRIGGER_ONUSE (the "Use:" word);
-- SpellName 7620 (Fishing); Spell 1265220's description (the Wide-Brimmed Fishing Hat's use). All ten locales of
-- SC-001 are here; none is translated by hand. The files are plain ASCII: a byte above 127 is written as \ddd.
local locales = {
    enUS = {
        bonusLine = "Equip: Increased Fishing +%1$d.",
        onUse = "Use:",
        fishing = "Fishing",
        hatUse = "Attach a lure to your equipped fishing pole, increasing Fishing by 25 for 10 min.",
    },
    deDE = {
        bonusLine = "Anlegen: Angeln +%1$d.",
        onUse = "Benutzen:",
        fishing = "Angeln",
        hatUse = "Bringt einen K\195\182der an Eurer ausger\195\188steten Angelrute an, der Eure"
            .. " Angelfertigkeit 10 Min. lang um 25 erh\195\182ht.",
    },
    esES = {
        bonusLine = "Equipar: Pesca +%1$d.",
        onUse = "Usar:",
        fishing = "Pesca",
        hatUse = "Pone un cebo a tu ca\195\177a de pescar equipada, lo que aumenta 25 p. la"
            .. " habilidad en pesca durante 10 min.",
    },
    esMX = {
        bonusLine = "Equipar: Pesca +%1$d.",
        onUse = "Uso:",
        fishing = "Pesca",
        hatUse = "Pones un cebo en tu ca\195\177a de pescar para aumentar 25 p. en pesca durante 10 min.",
    },
    frFR = {
        bonusLine = "\195\137quiper\194\160: p\195\170che augment\195\169e de %1$d.",
        onUse = "Utiliser :",
        fishing = "P\195\170che",
        hatUse = "Attache un app\195\162t sur votre canne \195\160 p\195\170che \195\169quip\195\169e, qui augmente"
            .. " votre comp\195\169tence de p\195\170che de 25 pendant 10\194\160min.",
    },
    koKR = {
        bonusLine = "\236\176\169\236\154\169 \237\154\168\234\179\188: \235\130\154\236\139\156 \236\136\153"
            .. "\235\160\168\235\143\132\234\176\128 %1$d\235\167\140\237\129\188 \236\166\157\234\176\128"
            .. "\237\149\169\235\139\136\235\139\164.",
        onUse = "\236\130\172\236\154\169 \237\154\168\234\179\188:",
        fishing = "\235\130\154\236\139\156",
        hatUse = "\236\158\165\236\176\169\237\149\156 \235\130\154\236\139\175\235\140\128\236\151\144 10"
            .. "\235\182\132 \235\143\153\236\149\136 \235\130\154\236\139\156 \236\136\153\235\160\168\235\143\132"
            .. "\234\176\128 25\235\167\140\237\129\188 \236\166\157\234\176\128\237\149\152\235\138\148 \235\175\184"
            .. "\235\129\188\235\165\188 \235\139\181\235\139\136\235\139\164.",
    },
    ptBR = {
        bonusLine = "Equipar: Per\195\173cia em Pesca aumentada em +%1$d.",
        onUse = "Usar:",
        fishing = "Pesca",
        hatUse = "Prende uma isca na vara de pescar equipada em voc\195\170, aumentando em 25 a"
            .. " habilidade de Pesca por 10 min.",
    },
    ruRU = {
        bonusLine = "\208\149\209\129\208\187\208\184 \208\189\208\176 \208\191\208\181\209\128\209\129\208\190"
            .. "\208\189\208\176\208\182\208\181: \209\128\209\139\208\177\208\189\208\176\209\143 \208\187\208\190"
            .. "\208\178\208\187\209\143 +%1$d.",
        onUse = "\208\152\209\129\208\191\208\190\208\187\209\140\208\183\208\190\208\178\208\176\208\189\208\184"
            .. "\208\181:",
        fishing = "\208\160\209\139\208\177\208\189\208\176\209\143 \208\187\208\190\208\178\208\187\209\143",
        hatUse = "\208\157\208\176\209\129\208\176\208\180\208\184\209\130\209\140 \208\189\208\176 \208\186\209\128"
            .. "\209\142\209\135\208\190\208\186 \208\191\209\128\208\184\208\188\208\176\208\189\208\186\209\131, "
            .. "\208\191\208\190\208\178\209\139\209\136\208\176\209\142\209\137\209\131\209\142 \208\189\208\176"
            .. "\208\178\209\139\208\186 \209\128\209\139\208\177\208\189\208\190\208\185 \208\187\208\190\208\178"
            .. "\208\187\208\184 \208\189\208\176 25 \208\189\208\176 10 \208\188\208\184\208\189.",
    },
    zhCN = {
        bonusLine = "\232\163\133\229\164\135\239\188\154\233\146\147\233\177\188\230\138\128\232\131\189\230\143\144"
            .. "\233\171\152%1$d\227\128\130",
        onUse = "\228\189\191\231\148\168\239\188\154",
        fishing = "\233\146\147\233\177\188",
        hatUse = "\229\156\168\232\163\133\229\164\135\231\154\132\233\177\188\231\171\191\228\184\138\233\153\132"
            .. "\229\138\160\228\184\128\228\184\170\233\177\188\233\165\181\239\188\140\228\189\191\233\146\147"
            .. "\233\177\188\230\138\128\232\131\189\230\143\144\233\171\15225\231\130\185\239\188\140\230\140\129"
            .. "\231\187\17310\229\136\134\233\146\159\227\128\130",
    },
    zhTW = {
        bonusLine = "\232\163\157\229\130\153\239\188\154\233\135\163\233\173\154\230\138\128\232\131\189\230\143\144"
            .. "\233\171\152%1$d\233\187\158\227\128\130",
        onUse = "\228\189\191\231\148\168\239\188\154",
        fishing = "\233\135\163\233\173\154",
        hatUse = "\229\176\135\232\170\152\233\164\140\232\163\157\229\156\168\232\163\157\229\130\153\231\154\132"
            .. "\233\173\154\231\171\191\228\184\138\239\188\140\229\143\175\228\189\191\233\135\163\233\173\154"
            .. "\230\138\128\232\131\189\230\143\144\233\171\15225\233\187\158\239\188\140\230\140\129\231\186\14010"
            .. "\229\136\134\233\144\152\227\128\130",
    },
}
return { locales = locales, order = { "enUS", "deDE", "esES", "esMX", "frFR", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" } }
