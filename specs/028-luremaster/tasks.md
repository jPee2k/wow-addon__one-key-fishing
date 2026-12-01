---

description: "Task list for spec 028, the Luremaster talent"
---

# Tasks: The Luremaster Talent

**Input**: Design documents from `specs/028-luremaster/`

**Prerequisites**:
- [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md), [data-model.md](data-model.md)
- [contracts/module-api.md](contracts/module-api.md), [quickstart.md](quickstart.md), [verification.md](verification.md)
- The facts and decisions: [docs/research/luremaster-research.md](../../docs/research/luremaster-research.md) sections 4 and 6

**Tests**: required (constitution Principle V). Each test is written first and seen failing before its code.

**Organization**: grouped by the user stories of spec.md (US1 to US5), in priority order. Work on `028-luremaster`;
commit only when the author asks, and not before T047 to T050 are done: the new module, message, item field and
saved fields reach `CLAUDE.md` and the architecture pages there (the definition of done).

**Rules for every task** (CLAUDE.md):
- `npm run check` and `npm test` pass after it; a test written before its code is the only allowed red.
- Addon Lua: ASCII outside `Locales/`, 120-character lines, Lua 5.1/5.3 neutral (no `//`, no `math.type`; a number
  formatted with `%d` is made whole with `math.floor` first; `tostring((f()))` for a call that may return nothing).
- No Cyrillic in Markdown. Files with LF line endings.
- A new visible text: a literal English key in `Locales/enUS.lua` (the keys are given verbatim in the tasks) and its
  translation in each of the nine other locale files (`deDE`, `esES`, `esMX`, `frFR`, `ukUA`, `koKR`, `ptBR`, `zhTW`,
  `zhCN`) in the same task. The talent's name in each language is the game's own name of spell 1225455 (wago.tools
  `SpellName` of product `wowf`, one CSV per locale; English "Luremaster"); every other word as each file already
  says "catch", "fish", "lure", "rank", "chance", "Off". List the ukUA texts in the hand-over for the author's
  review. Color codes outside the strings; no `L[...]` lookup while the files load. A key in `Locales/enUS.lua` that
  no code uses fails `npm run check`: a key goes in with the code that shows it.
- A global in `.luacheckrc` that no file uses fails `npm run check`: a global goes in with the code that reads it.
- Game data by ID only: the tree 1187, node 110293 and spell 1225455 live in `GameData/Luremaster.lua`, the lure
  enchants 263, 264, 265, 266, 8773 in `GameData/Lures.lua` (one file per entity); no other addon file writes them as
  literals (tests may). `GameData/*.lua` is data only.
- Layers: `Fishing/Luremaster.lua`, `Fishing/Camp.lua`, `Catch/*.lua` are layer 1 (no `ns.CatchDB`, `ns.Catalog`,
  `ns.Share`, no frame); `ns.ItemKind` in `Core/Data.lua` is layer 0; the views and labels in `CatchDB/` and
  `Catalog/` (layer 2); frames only in `UI/`.
- `FISH_CAUGHT` and `FISH_MISSED` keep their arguments; a cast's talent state and sort are asked from
  `ns.Luremaster.CastState(castID)` / `Sort(items, castID)`, never sent in a message.
- `l` is exclusive of `c`, `i` and `q` and keyed by `tostring(rank)` ("1", "2"); no code writes it under a number
  key, and no total or camp part of a cell changes because of it (data-model.md).
- No game action anywhere in this feature: `Fishing/Luremaster.lua` reads only (no cast, item use, equip, secure
  function, no frame). No `C_Traits` call in combat.
- No `VERIFY` marker is planned (verification.md). An assumption only the game can confirm that is not listed there:
  stop and ask the author.
- A test file names its subject, never a module of its area (`tests/tools/test_names_test.mjs`).

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**: the user story of spec.md (US1 to US5)

---

## Phase 1: Setup (baseline, stubs, fixture)

**Purpose**: the baseline and the test tools; no addon behaviour.

- [X] T001 Run `npm run check` and `npm test` from the repository root on `028-luremaster`; note the test count and
  that no `VERIFY` marker is open, for the hand-over.
- [X] T002 [P] `tests/wow.lua`: stubs for the talent and the lure. `wow.traits = { configs = { [1187] = id or nil },
  nodes = { [nodeID] = { activeRank = n } } }` read by `C_Traits.GetConfigIDByTreeID(treeID)` and
  `C_Traits.GetNodeInfo(configID, nodeID)` (nil when not set); `wow.spells_known[spellID]` read by
  `C_SpellBook.IsSpellKnown`; `wow.temp_enchant = { enchantID = n } or nil` read by
  `C_PaperDollInfo.GetTemporaryEnchantmentInfo(slot)` (slot 16) and by the fourth value of `GetWeaponEnchantInfo()`
  (keep its present behaviour when the table is not set); `INVSLOT_MAINHAND = 16`. `GetLootSourceInfo(slot)` keeps
  returning `loot_sources[slot]` as a GUID and, when `loot_source_quantities[slot]` is set, returns GUID, quantity
  pairs (`guid, n` or a list of pairs). A helper `fire_trait_event(name, ...)`. Resets between tests in the file's
  style. No test changes its result.
- [X] T003 [P] `tests/fishing/luremaster_spike_data.lua` (new, data only, not a test file): the spike's catches as a
  fixture, made once by a script outside the repository from
  `WTF\Account\<account>\SavedVariables\OKFSpike.lua` (the author's game folder; the scripts of the analysis stayed in
  the session's scratchpad). One entry per caught cast: `{ map = mapID, session = "A".."E", lure = enchantID or false,
  camp = mask (0, 1, 2, 3), rank = n or false, slots = { { item = itemID, qty = n, source = n, quest = true or nil },
  ... } }`, in the log's order. No names, GUIDs, zone texts, positions or times. A header comment: the source, the
  date, the sessions (research section 6). Check it holds 667 catches (471 at Moonglade, 72 at Tanaris, 124 at Riverglades) and that Moonglade B has 99
  with a lure and no camp.

---

## Phase 2: Foundational (game data, the kind rule, the loot source, the module)

**Purpose**: what every story reads. Blocks US1 to US5.

- [X] T004 [P] `tests/gamedata/shape_test.lua` (extended, fails first): `ns.GameData.LureEnchants` holds exactly
  263, 264, 265, 266 and 8773 set to true; `ns.GameData.Luremaster` is `{ tree = 1187, node = 110293, spell =
  1225455, maxRank = 2 }`.
- [X] T005 `OneKeyFishing/GameData/Lures.lua`: `GameData.LureEnchants` of data-model.md with a comment naming the
  lures of each enchant; `OneKeyFishing/GameData/Luremaster.lua` (new, data only, header comment like the other game
  data files): `GameData.Luremaster`; both with the source (wago.tools `wowf` build 1.60.1.71139, the spike of
  2026-11-27/28). `OneKeyFishing/OneKeyFishing.toc`: `GameData\Luremaster.lua` after `GameData\Lures.lua`. What
  `tools/check.mjs` / `tools/addon.mjs` need for a new game data file, if anything. T004 passes.
- [X] T006 [P] `tests/core/item_kind_test.lua` (new, fails first): `ns.ItemKind` gives `"fish"` for 13758, `"trophies"`
  for 13882, `"containers"` for 6645 (a Bloated fish), `"potions"` for 6149, `"reagents"` for 2772, `"other"` for
  288206; for an unlisted item the class rules (`7:8` fish, `7` reagents, `0` potions, `12` quest) through the
  `C_Item.GetItemInfoInstant` stub, `"other"` for another class and for an item the client does not know;
  `ns.Catalog.ItemKind(id)` equals `ns.ItemKind(id)` for each.
- [X] T007 `OneKeyFishing/Core/Data.lua`: `ns.ItemKind(itemID)`, the body of today's `Catalog.ItemKind`
  (`Catalog/Catalog.lua` near line 630) moved with its comment; `Catalog.ItemKind` becomes a one-line call of it. T006
  passes; the catalog's kind tests stay green.
- [X] T008 [P] `tests/catch/caught_test.lua` (extended, fails first): with `loot_source_quantities` set, each
  `FISH_CAUGHT` item carries `sourceQuantity` (1 for a slot of 2 whose source gave 1; 3 for a stack of 3; the sum
  of two pairs); without a source quantity, `sourceQuantity` is nil and every other field unchanged.
- [X] T009 `OneKeyFishing/Catch/Catch.lua`: in `LOOT_READY`, `sourceQuantity` from `GetLootSourceInfo(i)` (sum the
  second value of each GUID, quantity pair; guard the call's absence); update the file's header comment on the item
  shape. T008 passes.
- [X] T010 [P] `tests/fishing/luremaster_rank_test.lua` (new, fails first): with the stubs of T002, after
  `PLAYER_ENTERING_WORLD` the rank is the node's `activeRank` (0, 1, 2) with source `"traits"`; no config and the spell
  known gives rank nil with `"spell"`; neither gives `"none"`; `TRAIT_CONFIG_LIST_UPDATED` after a login reads it
  when it became readable; `TRAIT_NODE_CHANGED(110293)` and `TRAIT_CONFIG_UPDATED` read it again (rank 1 -> 2);
  another node's change does not read; in combat (`InCombatLockdown` true) no read happens and the last answer stands;
  a cast start while unknown reads (FR-001, FR-002).
- [X] T011 [P] `tests/fishing/luremaster_lure_test.lua` (new, fails first): with a fishing pole equipped (the
  present pole stub), `LureEnchant()` is the enchant ID and `IsLure` true for each of the five; an oil's enchant
  (2629) is no lure; no temporary enchant gives false; no pole gives false; no `C_PaperDollInfo` falls back to
  `GetWeaponEnchantInfo`; neither gives nil. `CastState(castID)`: a lure at the start and the same at the settle is
  `lure = true`; none at both is false; one put on or run out between is nil; a cast it did not see is `{}` with both
  nil; rank as at the start; states older than eight casts are dropped; `CouldProc` true only for `lure == true` and
  rank 1 or 2 (FR-003, FR-004).
- [X] T012 `OneKeyFishing/Fishing/Luremaster.lua` (new, layer 1, header comment like `Fishing/Camp.lua`'s): `ns.Luremaster`
  with `Read`, `Rank`, `LureEnchant`, `IsLure`, `CastState`, `CouldProc` of the contract, the events of research P2
  and `FISHING_CAST_START` (store `{ rank, lure }` under `ns.GetFishingCastID()`), the lure read again at the settle
  by `CastState`. `OneKeyFishing/OneKeyFishing.toc`: `Fishing\Luremaster.lua` after `Fishing\Camp.lua`.
  `.luacheckrc`: `C_Traits`, `C_PaperDollInfo`, `INVSLOT_MAINHAND` if missing. T010 and T011 pass. (A new TOC file: the
  hand-over says a game restart is needed.)
- [X] T013 [P] `tests/fishing/camp_cast_test.lua` (extended, fails first): `Camp.CastKnown(castID)` is true when the
  start mask was a number equal to `Mask()` at the settle, false when it was unknown or changed; it can be asked
  before or after `CastMask` for the same cast.
- [X] T014 `OneKeyFishing/Fishing/Camp.lua`: `Camp.CastKnown(castID)`; `CastMask` keeps the cast's entry so both can
  be asked within the settle (today it drops only earlier casts: keep that). T013 passes.
- [X] T015 [P] `tests/fishing/luremaster_sort_test.lua` (new, fails first), research P5 case by case with stubbed
  cast states and masks: one slot of 1 with source 1 is base 1, no talent; a slot of 2 with source 1 is base 1 and a
  merge of 1 (talent); Stonescale Eel 13422 x3 with source 3 is base 3; no lure: every later slot the camp's; a lure
  and mask 0 known: every later slot the talent's (with its quantity); a lure and mask 2: a second slot of 8365
  (fish), 13882 (trophy), 7973 (container), 6149 (potion) the talent's, of 6645 (Bloated), 2772 (reagent), 288206
  ("other"), 4338 x2 (cloth stack) the camp's; three slots 6149, 13758, 6647: base, talent, camp; a merge under the
  Hut stays the talent's; lure unknown or camp unknown: sorted as a lure and a camp; a quest item (a
  `FishedQuestItems` ID) first and second: outside the sort, the next slot is the base; `procs` 1 with any talent
  pieces, else 0; the same castID asked twice gives the same table (FR-005 to FR-008).
- [X] T016 `OneKeyFishing/Fishing/Luremaster.lua`: `Luremaster.Sort(items, castID)` per research P5 and data-model.md
  "Sorted catch" (`ns.ItemKind`, `ns.Camp.KnownBonuses`, `CastMask`, `CastKnown`, `GameData.FishedQuestItems`; keep the
  last sort per castID so `Stats` and `CatchDB` get one answer). T015 passes.

**Checkpoint**: a catch can be sorted; nothing writes or counts the sort yet.

---

## Phase 3: User Story 1 - The shared numbers stay clean of the talent (Priority: P1) MVP

**Goal**: the base goes into `c`, `i`, `q`; the talent's extras into `l` per rank; checked, shared, imported, harvested.

**Independent Test**: `tests/catchdb/talent_recording_test.lua` and the spike fixture: Moonglade B's base pieces per
catch are 1.000.

- [X] T017 [P] [US1] `tests/catchdb/talent_recording_test.lua` (new, fails first): a catch with `CouldProc` and rank 1:
  the cell's `c` + 1, `i` holds the base (and the camp's slots, also in `q` under mask 2), `l["1"].c` + 1, a talent
  slot adds `{ 1, pieces }` to `l["1"].i[item]`, a merge adds `{ 0, pieces }`; both target cells (`shared.mine` and
  the own record's build cell) get the same; rank 2 writes `l["2"]`; no lure, rank 0, an unknown state write no `l`
  and still the base; a miss writes no `l`; pieces capped at 20 per catch and item; `l` keys are strings (FR-010 to
  FR-012).
- [X] T018 [US1] `OneKeyFishing/CatchDB/Events.lua` and `OneKeyFishing/CatchDB/CatchDB.lua`: on `FISH_CAUGHT`, ask
  `ns.Luremaster.Sort(items, castID)` and `CastState`; `CatchItems` over the base and camp slots (quest items as today)
  with the base slot's base pieces; `Settle(cast, caught, castID, talent)` with `talent = { rank, items = { [itemID] = {
  extraCatches, pieces } } }` when `CouldProc`, else nil; a `TalentPart(cell, rank)` beside `BonusPart`, which resets
  `P.talentData`; comment the exclusivity. T017 passes; `recording_test.lua` and the bonus tests stay green.
- [X] T019 [P] [US1] `tests/catchdb/own_item_test.lua` (extended, fails first): an item only in `l` of the own cells
  counts for `CatchDB.IsOwnItem`; a trophy first caught as a talent slot fires `ITEM_FIRST_CAUGHT` once (P10).
- [X] T020 [US1] `OneKeyFishing/CatchDB/Index.lua` (`AddItemsOf` reads `l`'s items) and `CatchDB.lua` (`Settle`'s
  first-catch list includes the talent's items). T019 passes; `first_caught_test.lua` and the trophy tests stay green.
- [X] T021 [P] [US1] `tests/catchdb/talent_check_test.lua` (new, fails first): a cell with a valid `l` passes
  `CatchDB.CheckRecord`; refused, each with its reason: `l` not a table; more than 2 entries; a key other than "1" /
  "2" (also `1` as a number); an entry without a count `c`; `c` above the cell's `c`; an item ID out of range; an item
  entry whose extra catches exceed `c`, whose pieces are below its catches, below 1, or above `20 * c`; the own record
  written by T018 under the talent passes (P9, data-model "Validation").
- [X] T022 [US1] `OneKeyFishing/CatchDB/Checks.lua`: `CheckTalent(cell)` called from `CheckCell`, the rules of T021
  verbatim from data-model.md: "`l` absent, or a table of at most 2 entries, keys `"1"` or `"2"` only"; "`c` a count,
  `c <= cell.c`"; "each item entry two counts `{ x, p }` with `x <= c`, `p >= x`, `p <= MAX_PIECES * c`, and `p >= 1`".
  T021 passes.
- [X] T023 [P] [US1] `tests/exchange/share/talent_clean_test.lua` (new, fails first): `CleanCell` keeps `l` in fresh
  tables (`{ c, i }` per rank, fresh item entries), drops other fields of an entry and other keys of `l`; a relay
  keeps the string keys; a cell cleaned by the 1.7.2 field list (a copy of today's `CleanCell` in the test) loses `l`,
  keeps `c`, `i`, `q` unchanged and passes the check (FR-013, R10). The encoded size cannot be measured in the
  tests (the stubs do not compress): it was measured offline (research P17: 23 KB without `l`, 30 KB with `l` at
  every one of 500 places, limit 32 KB).
- [X] T024 [US1] `OneKeyFishing/Exchange/Share.lua`: `CleanCell` copies `l` (a `CleanTalent` beside `CleanPart`,
  using `CleanItems`). T023 passes; `bonus_clean_test.lua`, `store_test.lua` stay green.
- [X] T025 [P] [US1] `tests/exchange/share/transfer_test.lua` (extended, fails first if it does): an exported own
  record with `l` and its import keep `l` equal. No code change expected (the import goes through `Store.Accept`);
  if it fails, fix the path in `OneKeyFishing/Exchange/ShareTransfer.lua`.
- [X] T026 [P] [US1] `tests/tools/harvest_test.mjs` (extended, fails first): `cleanCell` keeps `l`, `checkCell`
  refuses each bad `l` of T021 (the cell skipped, not the record), `sumContributions` sums `l` per rank over players
  (`c` and the items), `scaleCell` scales `l` by the cell's factor (rounded as the parts are), `cellLines` writes `l`
  after `q` and the written seed loads and passes the client's check.
- [X] T027 [US1] `tools/harvest.mjs`: `l` in `cleanCell`, `checkCell` (mirroring T022), `sumContributions`, `scaleCell`,
  `cellLines` (research P17). T026 passes; `npm run harvest` is not run here.
- [X] T028 [US1] `tests/fishing/luremaster_spike_test.lua` (new): the fixture of T003 replayed per catch through the
  stubs (`CastState` from its `lure` / `rank`, the mask from `camp`, the loot from `slots`) into the sort and `Settle`,
  one cell per map and session; assert SC-001 (Moonglade A and B base pieces per catch 1.000, D 1.161 within 0.001),
  SC-002 (base plus `l["1"]` pieces per catch within 0.01 of the real amounts in every session: Moonglade B 1.283, D
  1.404, Tanaris D 1.394, E 1.250), SC-004 (no later slot of Moonglade D on the wrong side: the truth is "the item came
  as a first slot on that map", computed from the fixture), SC-005 (Stonescale Eel 2 to 2.5 pieces per catch in the
  base at Tanaris).

**Checkpoint**: US1 done: the shared data is clean and the talent's part travels.

---

## Phase 4: User Story 2 - Camp bonus catches counted right (Priority: P1)

**Goal**: only the camp's slots make a camp bonus catch.

**Independent Test**: `tests/catch/stats_bonus_test.lua` and the fixture's counts 17 / 25 / 0.

- [X] T029 [P] [US2] `tests/fishing/camp_cast_test.lua` (extended, fails first): `IsBonusCatch(2, items, sorted)` is
  true with a camp slot or a known Bloated fish, false with only a talent slot or a merge, false for mask 0; without
  `sorted`, today's cases unchanged (FR-009).
- [X] T030 [US2] `OneKeyFishing/Fishing/Camp.lua`: `IsBonusCatch(mask, items, sorted)` per the contract; update its
  comment (spec 020's contract stays as it is, as history). T029 passes.
- [X] T031 [P] [US2] `tests/catch/stats_bonus_test.lua` (extended, fails first): under the Hut with a lure, a second
  fish of the water is no bonus catch, a Bloated fish is, a three-slot catch is; without a lure a second slot is.
- [X] T032 [US2] `OneKeyFishing/Catch/Stats.lua`: `AddBonus` asks `ns.Luremaster.Sort(items, castID)` and passes it.
  T031 passes.
- [X] T033 [US2] `tests/fishing/luremaster_spike_test.lua` (extended): SC-003, the bonus catches of the replay through
  `Stats`: Moonglade C 17, D 25, Tanaris D 0 and E 0.

**Checkpoint**: US2 done: the statistics count the camp bonus right.

---

## Phase 5: User Story 3 - See what the talent adds (Priority: P2)

**Goal**: the "With Luremaster" switch, the icon and the tooltip line.

**Independent Test**: `tests/catchdb/talent_views_test.lua`; in game the checklist's switch steps.

- [X] T034 [P] [US3] `tests/catchdb/talent_views_test.lua` (new, fails first): own, seed and others' cells with `l`:
  `item.talent[r] = { chance, perCatch }` from the scope's `l` (`x / l.c`, `p / l.c`), unweighted; the switch off
  leaves `chance` and `pieces` as without `l`; `filter.talent = 1` makes `chance` the base plus the extra chance and
  `pieces` (base chance x base pieces + extra per catch) / that chance, keeping `baseChance` / `basePieces`; an item only in `l` is not in the view's items while the switch is off and joins with its extra chance (base
  chance 0) when it picks a rank; under "none", a bonus key and the tag sub-views the same
  `l` applies; `catchesPerHour` and the miss rate unchanged; `HasTalentData(1)` true and `(2)` false for rank 1 data,
  dropped on `SHARED_DATA_CHANGED`; `FilterKey` has five fields, `-` when off (FR-015, FR-017).
- [X] T035 [US3] `OneKeyFishing/CatchDB/Views.lua`: `sum.l` in `NewSum` and `AddCell` (before the filters, into the
  tag sub-sums too), `item.talent` and `filter.talent` in `BuildView` and `Tag`/`BonusNumbers`, `FilterKey`'s fifth
  field, `CatchDB.HasTalentData(rank)` with `P.talentData` reset where `P.bonusData` is (`CatchDB/Events.lua`,
  `CatchDB.lua`), `CatchDB.DescribeTalentData()`. T034 passes; every view test stays green.
- [X] T036 [P] [US3] `tests/catalog/talent_test.lua` (new, fails first): `Catalog.TalentLabel(nil / 1 / 2)` gives
  "Luremaster: Off", "Luremaster: Rank 1", "Luremaster: Rank 2"; `TalentLine` gives "Without Luremaster: <chance>,
  with rank r: <chance>"; `IndexFilter`, `ViewFilter` and the best places'
  ranking keep `filter.talent`; best places' gold per hour with the switch equals the base plus the extras' value per
  catch times catches per hour; `Catalog.TalentLine(item)` for the player's rank, rank 1 when the player has none, nil
  without `item.talent`; `TooltipLines` holds it (FR-016 to FR-018).
- [X] T037 [US3] `OneKeyFishing/Catalog/Catalog.lua` and `OneKeyFishing/Catalog/BestPlaces.lua`: the filter copies,
  `TalentLabel`, `TalentLine`, `TooltipLines`. Texts (enUS keys verbatim, nine translations): `"Luremaster: Off"`,
  `"Luremaster: Rank 1"`, `"Luremaster: Rank 2"`, `"Without Luremaster: %s, with rank %d: %s"` (the one text of
  the line, also the row tooltip's). T036 passes.
- [X] T038 [P] [US3] `tests/ui/here_talent_test.lua`, `tests/ui/catalog_talent_test.lua` (new, fail first) and
  `tests/ui/best_tab_test.lua` (extended, fails first): the button beside Camp bonus in What can be caught here, the
  catalog and the best places, hidden while
  `HasTalentData` is false for both ranks; its menu offers "Off" and "Rank %d" for each rank with data, the player's rank as
  "Rank %d (yours)"; a choice requeries with `filter.talent` (and the scroll retain key changes); an item row
  with `item.talent` shows the second tag icon left of the camp tag, none without; the row tooltip and
  `ns.ShowItemTooltip` add `Catalog.TalentLine`'s text; the button's tooltip text (FR-016, FR-018).
- [X] T039 [US3] `OneKeyFishing/UI/CatchHere.lua` (`OpenTalentMenu`, the button, the filter and retain key),
  `UI/CatalogTab.lua`, `UI/BestPlacesTab.lua`, `UI/PlaceList.lua` (the second tag icon), `UI/Widgets.lua`
  (`ns.ShowTalentTag`, the tooltip line in `ns.ShowItemTooltip`), `UI/ItemHooks.lua` (the game tooltip line from
  `TooltipLines`). Icon: `C_Spell.GetSpellTexture(GameData.Luremaster.spell)`, else the icon of Bright Baubles (6532).
  Texts (enUS keys verbatim, nine translations): `"Rank %d"`, `"Rank %d (yours)"` (the menu; `"Off"` exists),
  `"Adds the extra fish of the Luremaster talent at the chosen rank to the chances, pieces and gold per hour."` (the
  button's tooltip). The line's text comes from `Catalog.TalentLine` (T037). T038 passes; the bonus UI tests stay
  green.
- [X] T040 [US3] `tests/catchdb/scan_items_test.lua` (extended, fails first) then `OneKeyFishing/CatchDB/Views.lua`
  `CatchDB.ScanItems`: an item another player caught only as a talent extra (only in a counted cell's `l`) is in the
  scan's items, with the same reporter rule as the items of `i` (FR-017).

**Checkpoint**: US3 done: a player sees what the talent adds, by rank.

---

## Phase 6: User Story 4 - The talent in the player's own statistics (Priority: P2)

**Goal**: the procs, the extra fish and their value in the statistics window.

**Independent Test**: `tests/catch/stats_talent_test.lua`.

- [X] T041 [P] [US4] `tests/catch/stats_talent_test.lua` (new, fails first): three procs in a session (two talent
  slots of 1 and a merge of 1) give `talentProcs` 3 and `talentItems` the three pieces in the session, zone and
  total; `items` still holds every piece; a saved bucket without the fields reads 0 / empty; `Stats.GetTalentValue`
  is the value of `talentItems` by `Prices.Get`; a proc in an unknown talent state still counts (FR-019).
- [X] T042 [US4] `OneKeyFishing/Catch/Stats.lua`: the two fields (data-model "Statistics bucket": "`talentProcs`
  catches with a talent slot or a merge (any cast state)", "`talentItems` item ID -> extra pieces of the talent"),
  `GetTalentValue`. T041 passes.
- [X] T043 [US4] `tests/ui/stats_window_test.lua` (extended, fails first) then `OneKeyFishing/UI/StatsFrame.lua`: rows
  "Luremaster procs" and "Luremaster extra fish" in Results after the camp rows, "Luremaster value" in Money after
  "Gold per hour", shown once the total has a proc (like `bonusOnly`); tips `"Catches with an extra fish of the
  Luremaster talent."`, `"Extra pieces the Luremaster talent brought."`, `"Value of the extra pieces of the Luremaster
  talent."`. Texts in the nine translations.

**Checkpoint**: US4 done.

---

## Phase 7: User Story 5 - A reminder and a debug view (Priority: P3)

**Goal**: the notice at a mode start without a lure; the debug section.

**Independent Test**: `tests/fishing/luremaster_notice_test.lua`, `tests/core/report_sections_test.lua`.

- [X] T044 [P] [US5] `tests/fishing/luremaster_notice_test.lua` (new, fails first): `MODE_CHANGED(true)` with rank 1,
  a pole, no lure enchant and `Bags.FindLure()` nil fires `LURE_WARNING` once with the text; none with a lure in the
  bags, a lure on the pole, rank 0, rank unknown and the spell not known, no pole, `settings.luremasterWarning` false,
  or a second `MODE_CHANGED(true)` without leaving the mode; a new entry fires again; the toast shows it with catch
  notifications off (FR-020).
- [X] T045 [US5] `OneKeyFishing/Fishing/Luremaster.lua` (the notice), `Core/Core.lua` (the default
  `luremasterWarning = true` beside `campBonusWarning`), `UI/Toast.lua` (`LURE_WARNING` like `CAMP_BONUS_WARNING`),
  `UI/Settings.lua` (the checkbox after the camp bonus one). Texts: `"Luremaster works only with a lure on the pole,
  and there is none in your bags."`, `"Warn when Luremaster has no lure"`. T044 passes.
- [X] T046 [US5] `tests/core/report_sections_test.lua` (extended, fails first) then `Luremaster.Describe()` and
  `Core/Debug.lua` (the section after the camp section): the rank and its source, `loadDeprecationFallbacks`
  (`C_CVar.GetCVar`), the pole's enchant ID and whether it is a lure, the last three sorted catches (each slot's item ID,
  quantity, source quantity, side), the setting, then `CatchDB.DescribeTalentData()` (FR-021). English, no `ns.L`.

**Checkpoint**: every story done.

---

## Phase 8: Polish & Cross-Cutting

- [X] T047 [P] Documents of the architecture: `CLAUDE.md` (the module table: `Fishing/Luremaster.lua` row and
  `GameData` row; the messages: `LURE_WARNING(text)` and the `FISH_CAUGHT` item's `sourceQuantity`; the cross-module
  rules: the talent state and sort asked from `Luremaster`, `l` exclusive and keyed by the rank as a string, the
  views read `l` cell-wide; the features with a `verification.md`: add 028), `docs/architecture/fishing-mode.md` (a
  Luremaster section), `catch-and-stats.md` (the item field, the statistics fields), `catch-db.md` (`l`, `Settle`,
  the checks, `HasTalentData`, `FilterKey`), `exchange.md` (`CleanCell`), `catalog.md` (the labels, the line),
  `ui.md` (the button, the icon), `core.md` (`ns.ItemKind`, the setting, the bucket fields, the debug section),
  `game-data.md` (the two tables), `specs/002-local-catch-db/data-model.md` (the cell's `l`), `docs/forever-api.md`
  (the spike's API facts: the rank calls and their timing, the enchant calls, `remainingTimeMs` 0, the loot source's
  quantity of a merge).
- [X] T048 [P] `docs/checklists/luremaster-feature.md` following `docs/checklists/README.md` "How a checklist is
  built", and its row there: the switch in the three tabs (shown, its menu, a rank changes the numbers), the icon and
  the tooltip line, the statistics rows after a proc, the notice at a mode start with no lure in the bags and its
  setting, `/okf debug`'s section, and one session with a lure under the Hut whose bonus count matches the camp items
  seen; a restart first (new TOC file).
- [X] T049 `CHANGELOG.md` `## [Unreleased]`: `### Added` the Luremaster talent's extras kept out of the shared
  numbers, the "With Luremaster" switch with its icon and tooltip line, the statistics rows, the notice and its
  setting; `### Fixed` the camp bonus count counted the talent's fish; a line asking players with the talent to update
  (older versions share their extras). `OneKeyFishing/README.md`: the switch, the icon, the statistics rows, the
  notice and its setting.
- [X] T050 [P] `docs/ROADMAP.md` (the Luremaster item leaves "Planned"), `docs/release-plan.md` (A1 to A3 accepted, the
  new checklist open), `docs/research/luremaster-research.md` (a closing line: built in spec 028).
- [X] T051 Run `npm run check` and `npm test`; compare with T001 (the new tests added, no `VERIFY` marker); hand over
  with the ukUA texts for review, the restart note, and the reminder to delete `Interface\AddOns\OKFSpike\`.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: none; T002 and T003 in parallel.
- **Foundational (Phase 2)**: after Setup; blocks every story. T005 after T004; T007 after T006; T009 after T008;
  T012 after T010, T011 (and T005); T014 after T013; T016 after T012, T014, T015 (and T007, T009).
- **US1 (Phase 3)**: after Phase 2. T018 before T020, T022 (the own record to check), T028.
- **US2 (Phase 4)**: after Phase 2; T033 after T028 (it extends that file).
- **US3 (Phase 5)**: after US1 (it reads `l`). T035 before T037, T039, T040; T039 after T037.
- **US4 (Phase 6)**: after Phase 2 (it reads the sort only).
- **US5 (Phase 7)**: after Phase 2; T046's `DescribeTalentData` after T035.
- **Polish**: after the stories.

### User Story Dependencies

- US1 and US2: independent of each other after Phase 2.
- US3: needs US1's data.
- US4, US5: independent of US1 to US3 (US5's debug line on the data needs T035).

### Within Each User Story

- The test first, seen failing; then the code; the story's checkpoint before the next.

## Parallel Example: after Phase 2

```text
Task: "T017 tests/catchdb/talent_recording_test.lua"
Task: "T029 tests/fishing/camp_cast_test.lua (IsBonusCatch with a sort)"
Task: "T041 tests/catch/stats_talent_test.lua"
Task: "T044 tests/fishing/luremaster_notice_test.lua"
```

## Implementation Strategy

### MVP First

1. Phases 1 and 2 (the sort).
2. Phase 3 (US1): the shared data clean. Stop and check the spike replay (T028).
3. Phase 4 (US2): the camp count fixed. Together the P1 stories are the release's core: every day without them adds
   talent catches to the shared data unmarked.

### Incremental Delivery

US3 (the switch) and US4 (the statistics rows) next, US5 last, then the documents and the checklist for the author.

## Notes

- No commit without the author's word; the documents of T047 to T050 go with the code.
- The fixture of T003 holds game item IDs and counts only; it is regenerated never (the spike is done).
- `OKFSpike` is not part of the repository; the hand-over reminds the author to delete it.
