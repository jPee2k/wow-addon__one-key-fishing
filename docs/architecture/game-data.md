# Architecture: game data

`OneKeyFishing/GameData/` is the model of the game's entities that the addon needs: items, spells, objects, NPCs,
places, inventory slots and icons, each matched by ID (constitution Principle II). It is layer 0 beside `Core/` and
`Locales/` ([core.md](core.md), "Layers"). Every module of every layer may read it, and none writes it. The module
map is in `CLAUDE.md`; the design is in `specs/008-architecture-alignment` (research R1-R3, data-model.md).

## The rule

- One table, `ns.GameData`, and one file per entity. Each file starts with the same two lines and then holds only
  table constructors:

  ```lua
  local _, ns = ...
  local GameData = ns.GameData or {}
  ns.GameData = GameData
  ```

- Data only: no `function`, no call, no `L[...]` / `ns.L`, no other `ns.<Name>`. `npm run check` reads the code without
  its strings and comments and reports a break (`tools/addon.mjs` `gameDataProblems`, tested by
  `tests/tools/gamedata_check_test.mjs`). A table may read an earlier GameData table (`FishingRanks.lua` reads the
  spells).
- Records are keyed by ID with named fields where an entity has more than one fact, a set (`[id] = true`) where it
  has one, and an array where the order is the fact (the ranks).
- Each file names the source of its values (the original game on Wowhead Classic, or seen in game) and marks a
  value only the game can confirm with `-- VERIFY(<id>)`.
- String literals may hold UTF-8 official names per client language (constitution, Technical Constraints); code,
  keys and comments stay ASCII.
- What is not game data stays with its module:
  - addon tuning: timeouts, limits, grid sizes, delays;
  - API vocabulary that one module talks to the client in: chat types and restriction enum names (`Comm.lua`),
    popup names (`Channel.lua`), the creature GUID template (`Skill.lua`), UI textures and atlases, and the CVars
    fishing mode sets (`Mode.lua` `Mode.CVAR_NAMES`).

## Load order

The GameData files come in the TOC right after the locales and before `Core/Core.lua`, `FishingSpells.lua` first.
`Core/Data.lua` builds its spell lookup from the spells while the files load, and `GameData/FishingRanks.lua` reads
them, so a module may read `ns.GameData` at file load time. `tests/gamedata/load_order_test.lua` checks the order.

## The entities

| File | Table | Shape | Source and VERIFY | Readers |
|---|---|---|---|---|
| `FishingSpells.lua` | `GameData.FishingSpells` | array in rank order of `{ spellID, cap }`: Apprentice 7620 / 75, Journeyman 7731 / 150, Expert 7732 / 225, Artisan 18248 / 300 | seen in game | `Core/Data.lua` (`IsFishingSpell`, `GetFishingSpellID`), `Fishing/Gear.lua`, `Fishing/Skill.lua` (rank names, `SpellOfCap`), `UI/Indicator.lua`, `UI/StatsFrame.lua` (through `IsFishingSpell`) |
| `FishingRanks.lua` | `GameData.FishingRanks` | `[cap] = { next, learnAt, level, source = { kind, itemID?, questID?, npcID?, areaID, zoneAreaID, maps, x, y }, fallback }` | Wowhead Classic; R11 ([spec 001 verification](../../specs/001-interface-language/verification.md)) | `Fishing/Skill.lua`, `UI/StatsFrame.lua` |
| `NpcNames.lua` | `GameData.NpcNames` | `[npcID] = { [clientLocale] = name }` | Wowhead's localized pages; R12 | `Fishing/Skill.lua` (after the creature tooltip) |
| `Bobber.lua` | `GameData.Bobber` | `{ objectID = "35591" }`, a string compared with a GUID part | seen in game | `Core/Data.lua` (`IsBobberTargeted`), `Catch/Catch.lua` (pool loot) |
| `Lures.lua` | `GameData.Lures` | `[itemID] = { bonus, order, skill }`; `order` 1 is the best; `skill` 0 for none; Camper's Lure 291005 (+60, Fishing 50, from a placed Fishing Rack) is order 4, the three weaker lures 5 to 7 (spec 020), "Secret" Bait 268880 (+25, no skill) order 8 (spec 037) | Wowhead Classic tooltips; V43 per `skill` ([spec 008 verification](../../specs/008-architecture-alignment/verification.md)); Camper's Lure seen in game 2026-11-19; "Secret" Bait from wago.tools `ItemSparse` (`wowf` 1.60.1.71139) | `Fishing/Bags.lua` (`FindLure`, `DescribeLures`) |
| `LureEnchants.lua` | `GameData.LureEnchants` | `[enchantID] = { itemID, ... }`: the temporary enchants of every lure (263, 264, 265, 266, 8773), what "a lure is on" means for Luremaster (spec 028), and the items whose use puts each on (the lures of `Lures.lua`, "Secret" Bait 268880, the Wide-Brimmed Fishing Hat 259846) | the game's tables, wago.tools `wowf` 1.60.1.71139; 265 and 8773 seen in the spike of 2026-11-27/28 | `Fishing/Luremaster.lua` (the lure on the pole, the notice's lure at hand) |
| `LureHats.lua` | `GameData.LureHats` | `[itemID] = { bonus, enchant, spell }`: the worn hats whose use puts a lure on the pole: the Wide-Brimmed Fishing Hat 259846 (+25, enchant 263, its use spell 1265220: a 5 s cast, a 10-minute cooldown, an item target restricted to poles) | wago.tools `wowf` 1.60.1.71139 (`ItemEffect`, `SpellEffect` 54) | `Fishing/Bags.lua` (`FindWornLureHat`), `Fishing/Gear.lua` (candidates of kind "hat"), `UI/ItemHooks.lua`, `UI/Settings.lua` (spec 037) |
| `Luremaster.lua` | `GameData.Luremaster` | `{ tree = 1187, node = 110293, spell = 1225455, maxRank = 2, iconItem = 6532 }`: the Legacy professions tree, the talent's node and spell, and the item whose icon stands in when the game gives the spell none (Bright Baubles) | the game's tables; the rank read in the spike of 2026-11-27/28 ([luremaster-research.md](../research/luremaster-research.md)) | `Fishing/Luremaster.lua`, `Catalog/Catalog.lua` (`TalentIcon`), `CatchDB/Views.lua` |
| `FishedContainers.lua` | `GameData.FishedContainers` | set `[itemID] = true` (the four clams) | the original game | `Fishing/Bags.lua` |
| `AuctionUnanswered.lua` | `GameData.AuctionUnanswered` | set `[itemID] = true`; empty today (Plated Armorfish 13890 is searched and answered: V58) | items measured in game whose search is never answered and jams the auction house ([forever-api.md](../forever-api.md)); Winter Squid 13755, measured so on 2026-11-17, was answered on 2026-11-18 and left the list | `Catch/Auction.lua` (never searched) |
| `ItemKinds.lua` | `GameData.ItemKinds` | `{ byItem = { [itemID] = kind }, byClass = { ["<class>:<subclass>"] or ["<class>"] = kind } }`, kinds `fish`, `containers`, `trophies` (the 36 weighed fish), `potions`, `reagents`, `quest` (quest items; also the class rule `"12"`), `other`; every item of the bundled seed and every fished container is in `byItem` (`tests/catalog/kinds_test.lua` fails for a missing one) | classes read in game 2026-11-16 (`specs/014-catch-filters` spec, clarifications); trophies and quest items from the game's item tables, build 1.60.1.71037 (`specs/023-item-kinds`); the class rules are an accepted assumption, no VERIFY | `Core/Data.lua` (`ns.ItemKind`, since spec 028; `Catalog.ItemKind` calls it), `Fishing/Luremaster.lua` (the sort), `Fishing/Camp.lua` (the quest kind is a fished quest item) |
| `FishingPoles.lua` | `GameData.FishingPoles`, `GameData.FishingPoleClass` | `[itemID] = { bonus, skill }`; `{ classID = 2, subclassID = 20 }` | Wowhead Classic tooltips; `skill` is recorded, not used yet (`docs/tech-debt.md`) | `Fishing/Gear.lua` (`GetFishingBonus`, `IsFishingPole`) |
| `EquipSlots.lua` | `GameData.EquipSlots` | `{ first, last, head, mainHand, offHand, ranged, byEquipLoc = { INVTYPE_* = { slots } } }`; `head` 1, where a worn lure hat is used from (spec 037) | the client's `INVSLOT_*` IDs | `Fishing/Gear.lua`, `Fishing/Action.lua` (the lure's target slot), `Fishing/Bags.lua` (the worn hat), `Core/Debug.lua` |
| `CampBonuses.lua` | `GameData.CampBonuses` | array in rank order (a later entry is the higher bonus: the Hut over the Rack) of `{ key, bit, aura, item, items }`: `key` the bonus's name in filters and code (`"rack"`, `"hut"`), `bit` its bit in a cast's mask (1, 2; the next takes 4), `aura` the player aura's spell ID (1280341 "Uncommon Fishing", 1280342 "Rare Fishing"), `item` the camp feature's item ID for the tag's icon (Fishing Rack 279965, Fishing Hut 279966), `items` the known bonus items (`[itemID] = true`: the twelve Bloated fish, one local table named by both entries, spec 020 decision 32; the Hut's other extras are tagged from the data) | the client's game data and the sessions of 2026-11-19 and 2026-11-20 ([fishing-investigation.md](../fishing-investigation.md)); V60 (the Hut's aura), V61 (the Bloated fish only under a buff) ([spec 020 verification](../../specs/020-camp-buffs/verification.md)) | `Fishing/Camp.lua`, `CatchDB/Views.lua` (the filter, the tag), `Catalog/Catalog.lua` (`BonusIcon`) |
| `FishedQuestItems.lua` | `GameData.FishedQuestItems` | `{ classID = 12, items = { [itemID] = true } }`: the quest class (`Enum.ItemClass.Questitem`) and the quest items fished as a second loot slot beside an ordinary catch without any buff (Electropeller 6718, Nat Pagle's fish 16967 to 16970, Dezian Queenfish 19806, Speckled Tastyfish 19807; most are of class 15, so the class alone misses them) | Warcraft Wiki, classicdb and the bundled seed's places with more item slots than catches ([fishing-investigation.md](../fishing-investigation.md), "A second loot slot without a buff"); V68 ([spec 020 verification](../../specs/020-camp-buffs/verification.md)) | `Fishing/Camp.lua` (`IsBonusCatch` and `Luremaster.Sort` leave their slots out, and those of any item of the quest kind of `ItemKinds`) |
| `Icons.lua` | `GameData.Icons` | `{ unknownItem = 134400 }` | the client's file ID | `UI/CatchHere.lua` |
| `SoundKits.lua` | `GameData.SoundKits` | `{ warning = 8959 }` (`SOUNDKIT.RAID_WARNING`) | the client export's `SoundKitConstants.lua`; heard in game (spec 034, S2) | `Fishing/Sound.lua` (`PlayWarning`) |
| `ZoneLevels.lua` | `GameData.ZoneLevels` | `[uiMapID] = { lowest, highest }` for the zones of both continents and Forever's own (Mount Hyjal, Riverglades, Shen'dralas, Zephras Isle); the capitals and Moonglade read 1-60 | LibTouristClassicEra (bundled with FishingForever): the client has no zone levels (spec 024; V75) | `Catalog/BestPlaces.lua` |
| `ZoneFactions.lua` | `GameData.ZoneFactions` | `[uiMapID] = "Alliance" \| "Horde"` (`UnitFactionGroup`'s untranslated tags): the six Alliance and five Horde home zones and the six capitals; a map not listed is contested (Forever's new zones too) | the game's `AreaTable.FactionGroupMask` (2 Alliance, 4 Horde) through `UiMapAssignment`, wago.tools `wowf` build 1.60.1.71037: no client API gives an arbitrary zone's territory (spec 026; V77, confirmed in game 2026-11-24) | `Catalog/BestPlaces.lua` |
| `TownFactions.lua` | `GameData.TownFactions` | `[areaID] = "Alliance" \| "Horde"`: 38 areas, the 35 towns of one side inside contested zones and three of their subzones (Menethil Keep 2103, Deepwater Tavern 2104, Foothold Citadel 514); never an area inside a zone of `ZoneFactions` (a test checks the seed) | the side of the town's flight master, wago.tools `TaxiNodes.Flags` (0x1 Alliance, 0x2 Horde) and `AreaTable`, `wowf` 1.60.1.71139; Alterac Valley and Windstead 16731 left out (spec 037 research R12) | `Catalog/BestPlaces.lua` (`TownFaction`, `HostileTown`) |
| `Continents.lua` | `GameData.Continents` | `{ kalimdor = 1414, eastern = 1415 }` (UiMap IDs) | the client's UiMap table (spec 024; V76) | `Catalog/BestPlaces.lua` |
| `Extravaganza.lua` | `GameData.Extravaganza` | the Stranglethorn Fishing Extravaganza (spec 025): `HOLIDAY` 301, `QUEST` 8193 (Master Angler), `TITLE_MASK` 37, `AURA` 1299323 (the title's aura), `MAP` 1434, `TASTYFISH` 19807, `GOAL` 40; `RARE` (`[fish] = reward` or `false`: Fishbot 5000's trades), `NPCS` (`riggle`, `jang`, `fishbot`: `{ id, x, y }` on map 1434), `PRIZES`, `COIN`, `COIN_BAGS`, `POLE`; `SKILL_ADVISED` 225; `WATER_WALKING` (the Draught of Water Walking 8827, V121, and Jang's Surfer Shoes); `SCHEDULE` (Sunday 14:00 to 16:00 realm time, one hour of turn-in); the helper's own tuning (thresholds, pace, grid, free slots, the contest day's hour) stays in `Contest/` | wago.tools `wowf` 1.60.1 tables and Wowhead Classic ([extravaganza-research.md](../research/extravaganza-research.md)); V110 (the NPCs' points) ([spec 025 verification](../../specs/025-fishing-extravaganza/verification.md)) | `Contest/`, `UI/ContestWindow.lua`, `UI/ContestMapLayer.lua` |
| `Pools.lua` | `GameData.Pools` | the fishing pools (spec 040): `ORDER` (25 object IDs; a spot's mask has bit `2^(index - 1)` per kind, so the order never changes), `KINDS[objectID] = { items, max, zones, sign, partial }` (the loot table by item ID, the largest catch count, the uiMaps it spawns in, the item whose icon marks it, `partial` when the table is not fully known), `ONLY` (the pool-only items), `NOT_POOLS[locale]` (names never taken for a pool), `LOCALES` (the eleven client locales a record's name may carry), `TAG_ITEM` 6358 (the best places' tag) | the emulators' loot tables (read, not copied), the client cache's answers, the seed of epoch 24 ([fishing-pools-research.md](../research/fishing-pools-research.md)); V127 ([spec 040 verification](../../specs/040-fishing-pools/verification.md)) | `Pools/`, `CatchDB/Checks.lua`, `CatchDB/Pools.lua`, `Exchange/Share.lua`, `UI/PoolMapLayer.lua`, `UI/Widgets.lua` |
| `PoolNames.lua` | `GameData.PoolNames` | `[objectID] = { [clientLocale] = name }`: the pools' official names (UTF-8 string values) in ten locales; `itIT` none | Wowhead Forever by object ID (`specs/040-fishing-pools/pool-names.csv`); V128 | `Pools/Knowledge.lua` (the name tables, constitution 1.10.0) |
| `PoolSpots.lua` | `GameData.PoolSpots` | `[uiMapID] = { x, y, mask, ... }`: the spawn points in tenths of a percent, points within 8 yards one spot; written by `npm run pool-spots` (`tools/pool-spots.mjs`), not by hand; the MIT notices of its two sources in the header | pfQuest and Forever Nodes (MIT, constitution 1.10.0) | `Pools/Knowledge.lua` (`Pools.Spots`) |

Not game data: the catch database's skill range step (75) and highest range (4) stay literals in `CatchDB/CatchDB.lua`,
because they are part of the saved format (place keys, the seed, records, the harvest). `tests/gamedata/shape_test.lua`
holds them equal to the Fishing ranks (`FishingSpells[1].cap`, `#FishingSpells`).

## Adding an entity

1. A new file `GameData/<Entity>.lua` with the two lines, the table, its source and its VERIFY marks.
2. Its TOC line in the GameData block, after the files it reads.
3. A shape test in `tests/gamedata/shape_test.lua`.
4. A row in the table above and in `CLAUDE.md`.

## Tests

`tests/gamedata/shape_test.lua` checks the fields and kinds of every entity. `tests/gamedata/load_order_test.lua`
checks the TOC order and the load-time read of `Core/Data.lua`. `tests/gamedata/camp_bonus_list_test.lua` checks the
camp bonuses. The behaviour that reads the data is tested with its module: lures (`tests/fishing/lures_test.lua`,
`lure_skill_test.lua`), gear, the next rank (`tests/fishing/next_rank_test.lua`) and catches.
