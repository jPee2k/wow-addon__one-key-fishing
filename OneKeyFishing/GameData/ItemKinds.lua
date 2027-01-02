-- GameData/ItemKinds: the kind of each item the addon knows, and class rules for the rest (specs/014-catch-filters,
-- docs/architecture/game-data.md). Data only: no logic and no L lookup; ns.ItemKind (Core/Data.lua) reads it.
-- Kinds: "fish", "containers", "trophies", "potions", "reagents", "quest", "other" (specs 014 and 023). The classes in
-- brackets were read in game on 2026-11-16 (class / subclass of C_Item.GetItemInfoInstant): the class cannot tell a
-- fish from a clam (both 7 / 11) nor a weighed fish from a chest (both 15 / 0), so every item of the bundled seed and
-- every fished container is listed here by ID (a test fails for a missing one).
local _, ns = ...
local GameData = ns.GameData or {}
ns.GameData = GameData

GameData.ItemKinds = {
    -- itemID -> kind
    byItem = {
        -- Fish (the weighed "N Pound" fish are trophies and the quest fish are quest items since spec 023)
        [4603] = "fish", -- Raw Spotted Yellowtail
        [6289] = "fish", -- Raw Longjaw Mud Snapper
        [6291] = "fish", -- Raw Brilliant Smallfish (7 / 8)
        [6303] = "fish", -- Raw Slitherskin Mackerel
        [6308] = "fish", -- Raw Bristle Whisker Catfish
        [6358] = "fish", -- Oily Blackmouth (7 / 11)
        [6359] = "fish", -- Firefin Snapper
        [6361] = "fish", -- Raw Rainbow Fin Albacore
        [6362] = "fish", -- Raw Rockscale Cod
        [6458] = "fish", -- Oil Covered Fish
        [6522] = "fish", -- Deviate Fish
        [8365] = "fish", -- Raw Mithril Head Trout
        [21071] = "fish", -- Raw Sagefish
        [13422] = "fish", -- Stonescale Eel (a fish the class rule would call a reagent)
        -- Fish of the seed of epoch 2 (names and classes read in game on 2026-11-17)
        [13754] = "fish", -- Raw Glossy Mightfish (7 / 8)
        [13755] = "fish", -- Winter Squid (0 / 5: the class rule would call it a drink)
        [13757] = "fish", -- Lightning Eel (7 / 11)
        [13758] = "fish", -- Raw Redgill
        [13759] = "fish", -- Raw Nightfin Snapper
        [13760] = "fish", -- Raw Sunscale Salmon
        [21153] = "fish", -- Raw Greater Sagefish (7 / 8)
        -- Fish of the seed of epoch 4 (names and classes read in game on 2026-11-17 with /okf debug)
        [6299] = "fish", -- Sickly Looking Fish (0 / 5: the class rule would call it a drink)
        [12238] = "fish", -- Darkshore Grouper (0 / 5)
        [251524] = "fish", -- Whimsyfin (7 / 11: a fish of Forever; the class rule would call it a reagent)
        -- Fish of the seed of epoch 5 (names and classes read in game on 2026-11-18 with /okf debug)
        [6317] = "fish", -- Raw Loch Frenzy (7 / 8)
        [13889] = "fish", -- Raw Whitescale Salmon (7 / 8)
        [13890] = "fish", -- Raw Plated Armorfish (12 / 0)
        -- Fish of the seed of epoch 7 (2026-11-20; the names of this epoch's items are read from Wowhead's classic
        -- database, and the eight with a class in brackets were checked in game the same day)
        [13888] = "fish", -- Darkclaw Lobster (7 / 8)
        [13893] = "fish", -- Large Raw Mightfish
        -- Trophies (spec 023): the 36 weighed "N Pound" fish, all 15 / 0 like the chests, so listed by ID; the
        -- names and classes are from the game's item tables (build 1.60.1.71037). Lobster and Yellowtail cannot be
        -- held in the off hand, the others can; all are trophies.
        [6292] = "trophies", -- 10 Pound Mud Snapper (15 / 0)
        [6294] = "trophies", -- 12 Pound Mud Snapper (15 / 0)
        [6295] = "trophies", -- 15 Pound Mud Snapper (15 / 0)
        [6309] = "trophies", -- 17 Pound Catfish
        [6310] = "trophies", -- 19 Pound Catfish (15 / 0)
        [6311] = "trophies", -- 22 Pound Catfish (15 / 0)
        [6363] = "trophies", -- 26 Pound Catfish (15 / 0)
        [6364] = "trophies", -- 32 Pound Catfish
        [13876] = "trophies", -- 40 Pound Yellowtail (15 / 0)
        [13877] = "trophies", -- 47 Pound Yellowtail
        [13878] = "trophies", -- 53 Pound Yellowtail (15 / 0)
        [13879] = "trophies", -- 59 Pound Yellowtail (15 / 0)
        [13880] = "trophies", -- 68 Pound Yellowtail
        [13882] = "trophies", -- 42 Pound Redgill (15 / 0)
        [13883] = "trophies", -- 45 Pound Redgill
        [13884] = "trophies", -- 49 Pound Redgill
        [13885] = "trophies", -- 34 Pound Redgill (15 / 0)
        [13886] = "trophies", -- 37 Pound Redgill
        [13887] = "trophies", -- 52 Pound Redgill
        [13901] = "trophies", -- 15 Pound Salmon (15 / 0)
        [13902] = "trophies", -- 18 Pound Salmon
        [13903] = "trophies", -- 22 Pound Salmon
        [13904] = "trophies", -- 25 Pound Salmon
        [13905] = "trophies", -- 29 Pound Salmon
        [13906] = "trophies", -- 32 Pound Salmon
        [13907] = "trophies", -- 7 Pound Lobster (15 / 0)
        [13908] = "trophies", -- 9 Pound Lobster (15 / 0)
        [13909] = "trophies", -- 12 Pound Lobster
        [13910] = "trophies", -- 15 Pound Lobster
        [13911] = "trophies", -- 19 Pound Lobster
        [13912] = "trophies", -- 21 Pound Lobster
        [13913] = "trophies", -- 22 Pound Lobster
        [13914] = "trophies", -- 70 Pound Mightfish (15 / 0)
        [13915] = "trophies", -- 85 Pound Mightfish
        [13916] = "trophies", -- 92 Pound Mightfish
        [13917] = "trophies", -- 103 Pound Mightfish
        -- Quest items (spec 023): handed in for a quest or the Stranglethorn Fishing Extravaganza; any other item
        -- of the quest class gets the kind by byClass
        [1467] = "quest", -- Spotted Sunfish (12 / 0: a quest fish of Redridge)
        [6717] = "quest", -- Gaffer Jack (12 / 0: a quest item fished in Darkshore)
        [6718] = "quest", -- Electropeller
        [16967] = "quest", -- Feralas Ahi (15 / 0)
        [16968] = "quest", -- Sar'theris Striker (12 / 0)
        [16969] = "quest", -- Savage Coast Blue Sailfin (12 / 0)
        [16970] = "quest", -- Misty Reed Mahi Mahi (12 / 0)
        [19803] = "quest", -- Brownell's Blue Striped Racer
        [19804] = "quest", -- Pale Ghoulfish
        [19805] = "quest", -- Keefer's Angelfish (15 / 0)
        [19806] = "quest", -- Dezian Queenfish (15 / 0)
        [19807] = "quest", -- Speckled Tastyfish (15 / 4)
        -- Containers: chests, crates, trunks, clams
        [5523] = "containers", -- Small Barnacled Clam (7 / 11)
        [5524] = "containers", -- Thick-shelled Clam
        [6353] = "containers", -- Small Chest
        [6355] = "containers", -- Sturdy Locked Chest (15 / 0)
        [6357] = "containers", -- Sealed Crate
        [7973] = "containers", -- Big-mouth Clam
        [15874] = "containers", -- Soft-shelled Clam
        [20708] = "containers", -- Tightly Sealed Trunk
        [21113] = "containers", -- Watertight Trunk (15 / 0)
        [21150] = "containers", -- Iron Bound Trunk
        [21228] = "containers", -- Mithril Bound Trunk (15 / 0)
        -- Bloated fish of the seed of epoch 4: opened like a clam for what is inside (15 / 4)
        [6643] = "containers", -- Bloated Brilliant Smallfish
        [8366] = "containers", -- Bloated Mithril Head Trout
        [13881] = "containers", -- Bloated Redgill
        [21162] = "containers", -- Bloated Oily Blackmouth
        -- Bloated fish of the seed of epoch 5 (15 / 4)
        [6645] = "containers", -- Bloated Mud Snapper
        [21163] = "containers", -- Bloated Firefin Snapper
        [21164] = "containers", -- Bloated Rockscale Cod
        [21243] = "containers", -- Bloated Glossy Mightfish
        -- The rest of the camp bonuses' Bloated fish (GameData/CampBonuses.lua), not in the seed yet: 6647 was caught
        -- under the Fishing Hut on 2026-11-20 and listed under "other"
        [6644] = "containers", -- Bloated Mackerel
        [6646] = "containers", -- Bloated Albacore
        [6647] = "containers", -- Bloated Bristle Whisker Catfish
        [13891] = "containers", -- Bloated Whitescale Salmon
        -- Fished containers of higher waters, not in the seed yet (their class, like the chests above, is no help)
        [6351] = "containers", -- Dented Crate
        [6352] = "containers", -- Waterlogged Crate
        [6354] = "containers", -- Small Locked Chest
        [6356] = "containers", -- Battered Chest
        [13874] = "containers", -- Heavy Crate
        [13875] = "containers", -- Ironbound Locked Chest
        [13918] = "containers", -- Reinforced Locked Chest
        -- Potions & drinks
        [858] = "potions", -- Lesser Healing Potion (0 / 1)
        [2455] = "potions", -- Minor Mana Potion
        [20709] = "potions", -- Rumsey Rum Light (0 / 5)
        [21114] = "potions", -- Rumsey Rum Dark
        [1710] = "potions", -- Greater Healing Potion (0 / 1)
        [3385] = "potions", -- Lesser Mana Potion (0 / 1)
        [3928] = "potions", -- Superior Healing Potion (0 / 1)
        [21151] = "potions", -- Rumsey Rum Black Label (0 / 5)
        [118] = "potions", -- Minor Healing Potion (0 / 1)
        [929] = "potions", -- Healing Potion (0 / 1)
        [3827] = "potions", -- Mana Potion (0 / 1)
        [6149] = "potions", -- Greater Mana Potion (0 / 1)
        -- Potions of the seed of epoch 7 (2026-11-20)
        [13443] = "potions", -- Superior Mana Potion
        [13446] = "potions", -- Major Healing Potion
        -- Reagents & herbs
        [3820] = "reagents", -- Stranglekelp (7 / 9)
        [6470] = "reagents", -- Deviate Scale (7 / 6)
        [4363] = "reagents", -- Copper Modulator (7 / 1: an Engineering part)
        -- Reagents of the seed of epoch 5 (2026-11-18)
        [3858] = "reagents", -- Mithril Ore (7 / 7)
        [4234] = "reagents", -- Heavy Leather (7 / 6)
        [4235] = "reagents", -- Heavy Hide (7 / 6)
        [4304] = "reagents", -- Thick Leather (7 / 6)
        [4377] = "reagents", -- Heavy Blasting Powder (7 / 1)
        [6371] = "reagents", -- Fire Oil (7 / 11)
        [8839] = "reagents", -- Blindweed (7 / 9)
        [8925] = "reagents", -- Crystal Vial (7 / 11)
        [10285] = "reagents", -- Shadow Silk (7 / 5)
        [10286] = "reagents", -- Heart of the Wild (7 / 10)
        [13466] = "reagents", -- Plaguebloom (7 / 9)
        [14047] = "reagents", -- Runecloth (7 / 5)
        [16204] = "reagents", -- Illusion Dust (7 / 12; seed of epoch 9, 2026-11-23)
        [8165] = "reagents", -- Worn Dragonscale (a Leatherworking leather; seed of epoch 25, 2026-12-18)
        -- Reagents of the seed of epoch 26 (2026-12-23; names and classes from the client's data on wago.tools, wowf
        -- 1.60.1.71619, read in game the same day, all as here): a gem and two enchanting shards
        [7909] = "reagents", -- Aquamarine (7 / 11)
        [11139] = "reagents", -- Large Glowing Shard (7 / 12)
        [14343] = "reagents", -- Small Brilliant Shard (7 / 12)
        [14344] = "reagents", -- Large Brilliant Shard (7 / 12; seed of epoch 27, 2027-01-02)
        [11137] = "reagents", -- Vision Dust (7 / 12; seed of epoch 10, 2026-11-23)
        -- Reagents of the seed of epoch 7 (2026-11-20): ore, bars, hides, cloth, herbs, dust and elemental water; some
        -- are the Fishing Hut's bonus catches
        [2772] = "reagents", -- Iron Ore
        [2776] = "reagents", -- Gold Ore
        [3860] = "reagents", -- Mithril Bar
        [4338] = "reagents", -- Mageweave Cloth
        [7070] = "reagents", -- Elemental Water (7 / 10)
        [7079] = "reagents", -- Globe of Water
        [7080] = "reagents", -- Essence of Water
        [7911] = "reagents", -- Truesilver Ore
        [8169] = "reagents", -- Thick Hide
        [10620] = "reagents", -- Thorium Ore
        [11176] = "reagents", -- Dream Dust
        [13465] = "reagents", -- Mountain Silversage
        [13467] = "reagents", -- Icecap
        -- Reagents of the seed of epoch 12 (2026-11-26; names and classes from the game's item tables, build
        -- 1.60.1.71139)
        [774] = "reagents", -- Malachite (7 / 11)
        [1705] = "reagents", -- Lesser Moonstone (7 / 11)
        [3372] = "reagents", -- Leaded Vial (7 / 11)
        [3577] = "reagents", -- Gold Bar (7 / 7)
        [3821] = "reagents", -- Goldthorn (7 / 9)
        [4364] = "reagents", -- Coarse Blasting Powder (7 / 1)
        [6037] = "reagents", -- Truesilver Bar (7 / 7)
        [6370] = "reagents", -- Blackmouth Oil (7 / 11)
        [7067] = "reagents", -- Elemental Earth (7 / 10)
        [7068] = "reagents", -- Elemental Fire (7 / 10)
        [7912] = "reagents", -- Solid Stone (7 / 7)
        -- Reagents of the seed of epoch 15 (2026-11-29; names and classes from the game's item tables, build
        -- 1.60.1.71139)
        [4337] = "reagents", -- Thick Spider's Silk (7 / 5)
        [11138] = "reagents", -- Small Glowing Shard (7 / 12)
        [13423] = "reagents", -- Stonescale Oil (7 / 11)
        [14227] = "reagents", -- Ironweb Spider Silk (7 / 5)
        -- Reagents of the seed of epoch 16 (2026-11-30; names and classes read in game with /okf debug)
        [2838] = "reagents", -- Heavy Stone (7 / 7)
        [4359] = "reagents", -- Handful of Copper Bolts (7 / 1)

        [8836] = "reagents", -- Arthas' Tears (7 / 9)
        [8845] = "reagents", -- Ghost Mushroom (7 / 9)
        [11134] = "reagents", -- Lesser Mystic Essence (7 / 12)
        [12359] = "reagents", -- Thorium Bar (7 / 7)
        [12365] = "reagents", -- Dense Stone (7 / 7)
        [13463] = "reagents", -- Dreamfoil (7 / 9)
        [13464] = "reagents", -- Golden Sansam (7 / 9)
        -- Reagents of the seed of epoch 13 (2026-11-27; name and class from the game's item tables, build 1.60.1.71139)
        [818] = "reagents", -- Tigerseye (7 / 11)
        -- Reagents of the seed of epoch 14 (2026-11-27; classes from the game's item tables, build 1.60.1.71139; no
        -- name row there, the names from Wowhead's classic database)
        [3371] = "reagents", -- Empty Vial (7 / 11)
        [8170] = "reagents", -- Rugged Leather (7 / 6)
        [8171] = "reagents", -- Rugged Hide (7 / 6)
        [8838] = "reagents", -- Sungrass (7 / 9)
        [16202] = "reagents", -- Lesser Eternal Essence (7 / 12)
        -- Reagents of the seed of epoch 18 (2026-12-02; names and classes read in game with /okf debug)
        [8846] = "reagents", -- Gromsblood (7 / 9)
        [11174] = "reagents", -- Lesser Nether Essence (7 / 12)
        -- Reagents of the seed of epoch 20 (2026-12-08; names and classes from the client's data on wago.tools, wowf
        -- 1.60.1.71309, the names missing there from Wowhead Classic)
        [11177] = "reagents", -- Small Radiant Shard (7 / 12)
        -- Reagents of the seed of epoch 23 (2026-12-13; names and classes from the client's data on wago.tools, wowf
        -- 1.60.1.71346)
        [3857] = "reagents", -- Coal (7 / 7)
        [7910] = "reagents", -- Star Ruby (7 / 11)
        [14256] = "reagents", -- Felcloth (7 / 5)
        [18256] = "reagents", -- Imbued Vial (7 / 11)
        -- Other
        [6457] = "other", -- Rusted Engineering Parts (15 / 0)
        [9754] = "other", -- Nomad Cloak (4 / 1)
        [2977] = "other", -- Veteran Armor (4 / 3)
        [3870] = "other", -- Plans: Green Iron Shoulders (9 / 4)
        [6297] = "other", -- Old Skull (15 / 0)
        [6301] = "other", -- Old Teamster's Skull (15 / 0)
        [6307] = "other", -- Message in a Bottle (15 / 0)
        [6456] = "other", -- Acidic Slime (15 / 0)
        -- Other of the seed of epoch 6 (2026-11-18)
        [3873] = "other", -- Plans: Golden Scale Cuirass (a recipe, like 3870)
        -- Other of the seed of epoch 5 (2026-11-18)
        [766] = "other", -- Flanged Mace (2 / 4)
        [768] = "other", -- Lumberjack Axe (2 / 0)
        [2963] = "other", -- Burnt Leather Boots (4 / 2)
        [4666] = "other", -- Burnt Leather Belt (4 / 2)
        [6539] = "other", -- Willow Belt (4 / 1)
        [6541] = "other", -- Willow Gloves (4 / 1)
        [8350] = "other", -- The 1 Ring (4 / 0)
        -- Other of the seed of epoch 7 (2026-11-20): gear, bags and recipes
        [767] = "other", -- Long Bo Staff
        [804] = "other", -- Large Blue Sack (1 / 0: a bag, not a fished container)
        [2080] = "other", -- Hillborne Axe
        [2657] = "other", -- Red Leather Bag (1 / 0: a bag)
        [2960] = "other", -- Journeyman's Gloves
        [3609] = "other", -- Plans: Copper Chain Vest
        [4347] = "other", -- Pattern: Reinforced Woolen Shoulders
        [4658] = "other", -- Warrior's Cloak
        [4707] = "other", -- Lambent Scale Girdle
        [6360] = "other", -- Steelscale Crushfish (2 / 4: a one-hand mace, not a fish)
        [6378] = "other", -- Seer's Cape
        [6520] = "other", -- Pioneer Cloak
        [6536] = "other", -- Willow Vest
        [6551] = "other", -- Soldier's Boots
        [6591] = "other", -- Battleforge Wristguards
        [7092] = "other", -- Pattern: Hands of Darkness
        [7109] = "other", -- Pioneer Buckler
        [7459] = "other", -- Knight's Pauldrons
        [8179] = "other", -- Cadet's Bow
        [8181] = "other", -- Hunting Rifle
        [8182] = "other", -- Pellet Rifle
        [10225] = "other", -- Nightshade Gloves
        [10312] = "other", -- Pattern: Red Mageweave Gloves
        [15895] = "other", -- Burnt Buckler
        -- Other items of the seed of epoch 8 (2026-11-22; names and classes from the game's item tables, build
        -- 1.60.1.71037; three have no name row there and were read in game on 2026-11-22)
        [1640] = "other", -- Monstrous War Axe (2 / 1, read in game)
        [3200] = "other", -- Burnt Leather Bracers
        [4496] = "other", -- Small Brown Pouch (1 / 0)
        [4565] = "other", -- Simple Dagger
        [5574] = "other", -- White Leather Bag (1 / 0)
        [5974] = "other", -- Pattern: Guardian Cloak
        [7490] = "other", -- Captain's Boots (4 / 3, read in game)
        [9790] = "other", -- Raider's Shield (4 / 6, read in game)
        [286266] = "other", -- Antonidas' Silver Coin (15 / 4)
        -- Other of the seed of epoch 9 (2026-11-23; classes from the game's item tables, build 1.60.1.71037; three have
        -- no name row there and were read in game the same day)
        [2073] = "other", -- Dwarven Hatchet (2 / 0, read in game)
        [2966] = "other", -- Warrior's Pants (4 / 3, read in game)
        [3207] = "other", -- Hunting Bracers (4 / 2)
        [9785] = "other", -- Raider's Bracers (4 / 3, read in game)
        -- Other of the seed of epoch 10 (2026-11-23; names and classes from the game's item tables, build 1.60.1.71037)
        [3641] = "other", -- Journeyman's Bracers (4 / 1)
        [4659] = "other", -- Warrior's Girdle (4 / 3)
        -- Other of the seed of epoch 11 (2026-11-24; classes from the game's item tables, build 1.60.1.71037; the
        -- ten without a name row there were read in game the same day)
        [2406] = "other", -- Pattern: Fine Leather Boots (9 / 1)
        [7363] = "other", -- Pattern: Pilferer's Gloves (9 / 1)
        [8390] = "other", -- Pattern: Big Voodoo Cloak (9 / 1)
        [4662] = "other", -- Journeyman's Cloak (4 / 1)
        [2970] = "other", -- Spellbinder Pants (4 / 1)
        [4738] = "other", -- Imperial Leather Belt (4 / 2)
        [9949] = "other", -- Chieftain's Bracers (4 / 2)
        [10068] = "other", -- Righteous Boots (4 / 2)
        [9789] = "other", -- Raider's Legguards (4 / 3)
        [9810] = "other", -- Fortified Boots (4 / 3)
        [9968] = "other", -- Embossed Plate Girdle (4 / 4)
        [7108] = "other", -- Infantry Shield (4 / 6)
        [5071] = "other", -- Shadow Wand (2 / 19)
        [8180] = "other", -- Hunting Bow (2 / 2)
        -- Other of the seed of epoch 12 (2026-11-26; classes from the game's item tables, build 1.60.1.71139; the
        -- eight without a name row there were read in game the same day)
        [6455] = "other", -- Old Wagonwheel (15 / 0)
        [2987] = "other", -- Inscribed Leather Boots (4 / 2, read in game)
        [3058] = "other", -- Forest Leather Gloves (4 / 2, read in game)
        [4059] = "other", -- Glyphed Bracers (4 / 2, read in game)
        [6556] = "other", -- Bard's Bracers (4 / 2, read in game)
        [10069] = "other", -- Righteous Bracers (4 / 2, read in game)
        [4998] = "other", -- Blood Ring (4 / 0, read in game)
        [3037] = "other", -- Whipwood Recurve Bow (2 / 2, read in game)
        [288206] = "other", -- Recipe: Draught of Water Walking (9 / 6, read in game)
        -- Other of the seed of epoch 14 (2026-11-27; class from the game's item tables, build 1.60.1.71139; name from
        -- Wowhead's classic database)
        [8178] = "other", -- Training Sword (2 / 8)
        -- Other of the seed of epoch 13 (2026-11-27; classes from the game's item tables, build 1.60.1.71139; the
        -- three without a name row there are named from Wowhead's classic database)
        [6347] = "other", -- Formula: Enchant Bracer - Minor Strength (9 / 8)
        [2962] = "other", -- Burnt Leather Breeches (4 / 2)
        [9848] = "other", -- Conjurer's Gloves (4 / 1)
        [15212] = "other", -- Fighter Broadsword (2 / 7)
        -- Other of the seed of epoch 15 (2026-11-29; classes from the game's item tables, build 1.60.1.71139; the five
        -- without a name row there are named from Wowhead's classic database)
        [1608] = "other", -- Skullcrusher Mace (2 / 4)
        [2958] = "other", -- Journeyman's Pants (4 / 1)
        [2979] = "other", -- Veteran Boots (4 / 3)
        [2989] = "other", -- Burnished Tunic (4 / 3)
        [4044] = "other", -- Aurora Pants (4 / 1)
        [6514] = "other", -- Disciple's Cloak (4 / 1)
        [7523] = "other", -- Gossamer Shoulderpads (4 / 1)
        [9743] = "other", -- Simple Shoes (4 / 1)
        -- Other of the seed of epoch 16 (2026-11-30; names and classes read in game with /okf debug)
        [2819] = "other", -- Cross Dagger (2 / 15)
        [6388] = "other", -- Glimmering Mail Pauldrons (4 / 3)
        [7350] = "other", -- Disciple's Bracers (4 / 1)
        [10078] = "other", -- Lord's Crest (4 / 6)
        -- Other of the seed of epoch 17 (2026-12-01; the class from the game's Item table, wago.tools build 71139)
        [6576] = "other", -- Defender Girdle (4 / 3)
        -- Other of the seed of epoch 18 (2026-12-02; names and classes read in game with /okf debug)
        [2983] = "other", -- Seer's Boots (4 / 1)
        [3196] = "other", -- Edged Bastard Sword (2 / 8)
        [7367] = "other", -- Elder's Mantle (4 / 1)
        [7369] = "other", -- Elder's Robe (4 / 1)
        [8177] = "other", -- Practice Sword (2 / 8)
        [9753] = "other", -- Nomad Buckler (4 / 6)
        [9775] = "other", -- Bandit Cinch (4 / 2)
        [15215] = "other", -- Furious Falchion (2 / 7)
        [15222] = "other", -- Barbed Club (2 / 4)
        -- Other of the seed of epoch 19 (2026-12-04; names and classes read in game with /okf debug)
        [2975] = "other", -- Hunting Boots (4 / 2)
        [2976] = "other", -- Hunting Gloves (4 / 2)
        [3866] = "other", -- Plans: Jade Serpentblade (9 / 4)
        [6381] = "other", -- Bright Cloak (4 / 1)
        [8260] = "other", -- Serpentskin Gloves (4 / 2)
        [9289] = "other", -- Field Plate Boots (4 / 4)
        [9752] = "other", -- Nomad Bands (4 / 2)
        [9786] = "other", -- Raider's Cloak (4 / 1)
        [15928] = "other", -- Silver-thread Rod (4 / 0)
        -- Other of the seed of epoch 20 (2026-12-08; names and classes from the client's data on wago.tools, wowf
        -- 1.60.1.71309, the names missing there from Wowhead Classic)
        [1725] = "other", -- Large Knapsack (1 / 0: a bag)
        [2078] = "other", -- Northern Shortsword (2 / 7)
        [2408] = "other", -- Pattern: Fine Leather Gloves (9 / 1)
        [3195] = "other", -- Barbaric Battle Axe (2 / 1)
        [4409] = "other", -- Schematic: Small Seaforium Charge (9 / 3)
        [4677] = "other", -- Veteran Cloak (4 / 1)
        [4699] = "other", -- Seer's Belt (4 / 1)
        [6558] = "other", -- Bard's Belt (4 / 2)
        [7356] = "other", -- Elder's Cloak (4 / 1)
        [7360] = "other", -- Pattern: Dark Leather Gloves (9 / 1)
        [7485] = "other", -- Ranger Cord (4 / 2)
        [7528] = "other", -- Cabalist Leggings (4 / 2)
        -- Other of the seed of epoch 21 (2026-12-09; names and classes from the client's data on wago.tools, wowf
        -- 1.60.1.71346, the three names missing there from Wowhead Classic; the five without a coin read in game the
        -- same day, all as here): gear, a recipe and coins like 286266
        [1755] = "other", -- Reinforced Chain Boots (4 / 3)
        [2555] = "other", -- Recipe: Swiftness Potion (9 / 6)
        [6336] = "other", -- Infantry Tunic (4 / 3)
        [6557] = "other", -- Bard's Boots (4 / 2)
        [9763] = "other", -- Cadet Leggings (4 / 3)
        [286264] = "other", -- Aegwynn's Silver Coin (15 / 0)
        [286288] = "other", -- Lady Jaina Proudmoore's Gold Coin (15 / 0)
        [286308] = "other", -- Attumen's Copper Coin (15 / 0)
        [286314] = "other", -- Squire Rowan's Copper Coin (15 / 0)
        -- Other of the seed of epoch 23 (2026-12-13; names and classes from the client's data on wago.tools, wowf
        -- 1.60.1.71346, the three names missing there from Wowhead Classic): gear, weapons and recipes
        [2982] = "other", -- Seer's Pants (4 / 1)
        [4293] = "other", -- Pattern: Hillman's Leather Vest (9 / 1)
        [8247] = "other", -- Imperial Red Bracers (4 / 1)
        [12694] = "other", -- Plans: Thorium Helm (9 / 4)
        [15251] = "other", -- Headstriker Sword (2 / 8)
        [15324] = "other", -- Burnside Rifle (2 / 3)
        [16220] = "other", -- Formula: Enchant Boots - Spirit (9 / 8)
        -- Other of the seed of epoch 22 (2026-12-11; classes from the client's data on wago.tools, wowf 1.60.1.71346,
        -- the name missing there from Wowhead Classic): gear
        [7351] = "other", -- Disciple's Boots (4 / 1)
        [15260] = "other", -- Stone Hammer (2 / 5)
        -- Other of the seed of epoch 24 (2026-12-14; classes from the client's data on wago.tools, wowf 1.60.1.71346,
        -- the names, missing there, from Wowhead Classic): gear
        [3645] = "other", -- Seer's Cuffs (4 / 1)
        [8118] = "other", -- Heraldic Bracers (4 / 2)
        [9832] = "other", -- Scaled Leather Gloves (4 / 2)
        [10159] = "other", -- Mercurial Cloak (4 / 1)
        -- Other of the seed of epoch 25 (2026-12-18; names from the client's data on wago.tools, wowf 1.60.1.71542,
        -- whose Item table has no rows for them, the five missing names from Wowhead Classic): gear, weapons, a recipe
        [3214] = "other", -- Warrior's Bracers
        [3608] = "other", -- Plans: Mighty Iron Hammer
        [3652] = "other", -- Hunting Buckler
        [4561] = "other", -- Scalping Tomahawk
        [4665] = "other", -- Burnt Cloak
        [6515] = "other", -- Disciple's Gloves
        [9940] = "other", -- Abjurer's Hood
        [10122] = "other", -- Ornate Girdle
        [14166] = "other", -- Buccaneer's Bracers
        -- Other of the seed of epoch 26 (2026-12-23; classes from the client's data on wago.tools, wowf 1.60.1.71619,
        -- the names missing there from Wowhead Classic; all 13 read in game the same day, as here): gear, weapons, a
        -- pattern
        [1438] = "other", -- Warrior's Shield (4 / 6)
        [2992] = "other", -- Burnished Gloves (4 / 3)
        [4292] = "other", -- Pattern: Green Woolen Bag (9 / 2)
        [4575] = "other", -- Medicine Staff (2 / 10)
        [6540] = "other", -- Willow Pants (4 / 1)
        [6605] = "other", -- Dervish Gloves (4 / 2)
        [7470] = "other", -- Regal Wizard Hat (4 / 1)
        [7522] = "other", -- Gossamer Boots (4 / 1)
        [8162] = "other", -- Jouster's Legplates (4 / 4)
        [8256] = "other", -- Serpentskin Boots (4 / 2)
        [9971] = "other", -- Embossed Plate Pauldrons (4 / 4)
        [10213] = "other", -- Elegant Bracers (4 / 1)
        [15323] = "other", -- Percussion Shotgun (2 / 3)
        -- Other of the seed of epoch 27 (2027-01-02; classes from the client's data on wago.tools, wowf 1.60.1.71619,
        -- the nine names missing there from Wowhead Classic): gear, weapons, patterns
        [3036] = "other", -- Heavy Shortbow (2 / 2)
        [3643] = "other", -- Spellbinder Bracers (4 / 1)
        [4294] = "other", -- Pattern: Hillman's Belt (9 / 1)
        [4560] = "other", -- Fine Scimitar (2 / 7)
        [5069] = "other", -- Fire Wand (2 / 19)
        [7084] = "other", -- Pattern: Crimson Silk Shoulders (9 / 2)
        [9748] = "other", -- Simple Robe (4 / 1)
        [9784] = "other", -- Raider's Boots (4 / 3)
        [9797] = "other", -- Ivycloth Pants (4 / 1)
        [9846] = "other", -- Conjurer's Bracers (4 / 1)
        [10060] = "other", -- Duskwoven Cape (4 / 1)
        [10228] = "other", -- Nightshade Spaulders (4 / 2)
        [10235] = "other", -- Engraved Helm (4 / 3)
        [14470] = "other", -- Pattern: Runecloth Tunic (9 / 2)
        [15224] = "other", -- Battlesmasher (2 / 4)

    },
    -- For an item not in byItem: "<classID>:<subClassID>" first, then "<classID>"; anything else is "other".
    byClass = {
        ["7:8"] = "fish", -- Trade Goods / Cooking: raw fish (Forever uses the Mainline classes)
        ["7"] = "reagents", -- every other Trade Goods: herbs, leather, parts
        ["0"] = "potions", -- Consumable: potions, food and drink
        ["12"] = "quest", -- Questitem (spec 023)
    },
}
