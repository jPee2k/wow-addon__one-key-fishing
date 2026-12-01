# Research: The Luremaster Talent

The game facts are in [docs/research/luremaster-research.md](../../docs/research/luremaster-research.md) (sections 1 to 3 and 6) and
the author's decisions in its section 4 (L1 to L18, revised by R1 to R13). This file settles how the addon builds
them. Each entry: Decision, Rationale, Alternatives considered.

## P1. One new layer 1 module, `ns.Luremaster` (`Fishing/Luremaster.lua`)

- **Decision**: a new module after `Fishing/Camp.lua` in the TOC (before `Catch/Stats.lua`). It owns the rank, the
  lure state, each cast's talent state, and the sort of a catch's slots (P5). `Catch/Stats.lua` and
  `CatchDB/Events.lua` ask it for the cast they settle, as they ask `Camp.CastMask` (spec 020); `FISH_CAUGHT` keeps
  its two arguments.
- **Rationale**: the sort needs the lure (this module) and the camp mask (`Camp`), and two consumers in layers 1 and
  2 need the same answer; the layer rule allows a layer 1 module for both. The Camp pattern (state at the cast's
  start, asked at the settle, dropped after it) is known to work.
- **Alternatives**: the sort in `Catch/Catch.lua` sent inside `FISH_CAUGHT` (the camp mask is deliberately never
  sent: CLAUDE.md, a cross-module rule); the sort in `Camp` (Camp would then read the lure and the talent, which are
  not camp bonuses); the sort in `CatchDB` (layer 2: `Stats`, layer 1, could not use it).

## P2. The rank

- **Decision**: `C_Traits.GetConfigIDByTreeID(1187)`, then `C_Traits.GetNodeInfo(configID, 110293).activeRank`, read
  out of combat on `PLAYER_ENTERING_WORLD`, `TRAIT_CONFIG_LIST_UPDATED`, `TRAIT_CONFIG_UPDATED`,
  `TRAIT_NODE_CHANGED` (node 110293), `TRAIT_TREE_CHANGED` (tree 1187), and once at every cast start when still
  unknown. The answer is a number 0 to 2 with source `"traits"`. When the config or the node info is nil but
  `C_SpellBook.IsSpellKnown(1225455)` is true, the rank is `nil` with source `"spell"` (known, rank unknown: FR-001);
  when the spell is not known either and the config is not readable, unknown with source `"none"`. The last answer is
  kept for the session (not saved): a rank read before a fight stays during it. The IDs (tree, node, spell, the
  highest rank) live in a new game data file `GameData/Luremaster.lua` (`GameData.Luremaster`): the game data model
  holds one file per entity (Principle VI), and the talent is not a lure.
- **Rationale**: the spike measured it (section 6): readable 4 to 6 s after login from `TRAIT_CONFIG_LIST_UPDATED`, at
  once after `/reload`, without Blizzard's Legacy UI; `IsPlayerSpell` is a deprecated wrapper (CVar
  `loadDeprecationFallbacks`). A saved rank would be wrong after a respec on another character of the account
  (Legacy is account-wide but the config is the player's), and R7 accepts the few unknown casts after a login.
- **Alternatives**: `IsPlayerSpell` (deprecated, rank-blind); the rank saved in the character DB (stale after a
  change elsewhere: rejected in quiz Q7); polling with a ticker (the events suffice; the cast-start read covers a
  missed event).

## P3. The lure on the pole

- **Decision**: `C_PaperDollInfo.GetTemporaryEnchantmentInfo(INVSLOT_MAINHAND)` and its `enchantID`, matched against
  a new table `GameData.LureEnchants` (enchant ID -> true: 263, 264, 265, 266, 8773) in `GameData/Lures.lua`. Only a
  fishing pole in the main hand counts (`ns.IsFishingPoleEquipped`). The time left is not read. When the namespaced call
  is missing, the module falls back to the fourth value of `GetWeaponEnchantInfo()` (it works in Forever, guarded);
  when neither answers, the lure is unknown.
- **Rationale**: spike section 6: the enchant ID agrees in both calls; `remainingTimeMs` read 0 for lures the key
  applied. Any other temporary enchant (oils, stones) is not a lure (research section 3, L16).
- **Alternatives**: any temporary enchant (counts an oil as a lure); the hidden aura 1277246 (the client does not see
  it: spike).

## P4. A cast's talent state

- **Decision**: at `FISHING_CAST_START` the module stores for the cast `{ rank, lure }` (the enchant ID or false), and
  at the settle `Luremaster.CastState(castID)` answers `{ rank = 0|1|2|nil, lure = true|false|nil }`: `lure` is nil
  when it was not readable at the start, or when the lure read at the settle differs (put on or run out during the
  cast); `rank` is nil when unknown at the start. "Could have had a proc" (FR-011) is `lure == true` and `rank` 1 or
  2. Older casts' entries are dropped as `Camp.CastMask` drops its masks (eight casts kept).
- **Rationale**: the same rule as the camp mask (spec 020 decision 17): a state that changed during the cast belongs
  to neither side. A lure that ran out mid-cast gives no proc chance at the loot the spike could tell apart, so the
  catch is unknown, not "no lure".
- **Alternatives**: the state at the loot only (a lure put on in the middle would count the whole cast); the start
  only (a lure that ran out would count).

## P5. The sort of a catch

- **Decision**: `Luremaster.Sort(items, castID)` returns, for the `FISH_CAUGHT` item list of one loot:
  `{ base = { [i] = pieces }, camp = { [i] = true }, talent = { [i] = pieces }, state }` keyed by the list's index,
  so both consumers sum the same thing. The rules (R1, R2):
  1. A slot whose item is a fished quest item (`GameData.FishedQuestItems`, or the quest class) is outside the
     sort: it counts in the totals as today and is neither base, camp nor talent (spec 020 decision 33).
  2. The first other slot is the **base**, at `item.sourceQuantity` (new, P6), or its `quantity` when the source
     gave none; its `quantity - sourceQuantity` above 0 is a **merge**, the talent's.
  3. A later slot: with the lure false or rank 0 read from the tree, the camp's (and the first slot whole in the
     base); with the lure true and the camp mask known and 0, the talent's; with the lure true and a camp bonus (mask
     above 0) or the camp state unknown, the camp's when `ns.ItemKind(itemID)` is `"reagents"` or `"other"` or
     the item is a known camp bonus item (`Camp.KnownBonuses`), else the talent's, and once the talent has one extra
     (a merge or a slot) every further slot is the camp's; a lure or camp state that is unknown is sorted as a lure
     and a camp, as FR-007 says. (Built first as "a third slot is always the camp's"; changed in the code review.)
  The talent's pieces go into the shared numbers nowhere (P8); the camp's and the base stay where they are today.
- **Rationale**: section 6 ran exactly these rules over the spike's 667 catches: no slot sorted wrong, the base of
  the lure sessions equals the catches without one. Sorting an unknown lure or camp as "maybe both" keeps the camp's
  items in the totals (where spec 020 wants them) and the water's fish out of them, the safe side for the shared data.
- **Alternatives**: the quest item sorted like any slot (a quest fish rolled by the talent would leave the totals,
  but the quest items' rules of spec 020 count them per catch; rare either way, the simpler rule kept); a list of
  camp items instead of the kinds (rejected in quiz Q3).

## P6. The base quantity in `FISH_CAUGHT`

- **Decision**: `Catch/Catch.lua` adds `sourceQuantity` to each item: the sum of the quantities `GetLootSourceInfo(i)`
  returns for the slot (its values come in pairs: GUID, quantity); nil when the call is missing or gives none. The
  message keeps its arguments; the item shape gains one optional field (CLAUDE.md "Messages").
- **Rationale**: spike section 6: a merge reads 2 in the slot and 1 from the bobber, every stack by nature agrees (33
  slots). The call is a global already in `.luacheckrc` (`Fishing/Bags.lua` reads its GUID).
- **Alternatives**: compare the quantity with the item's usual stack (unknown per item); treat every quantity 2 as a
  merge (breaks Stonescale Eel and the Hut's cloth).

## P7. The item kind in layer 0

- **Decision**: the kind resolution of `Catalog.ItemKind` (the list by ID, then the client's class, else `"other"`)
  moves to `Core/Data.lua` as `ns.ItemKind(itemID)`; `Catalog.ItemKind` calls it. The sort (layer 1) uses it.
- **Rationale**: layer 1 may not use `ns.Catalog` (layer 2); the logic reads only `GameData.ItemKinds` and
  `C_Item.GetItemInfoInstant`, both layer 0. One owner keeps the catalog's kinds and the sort in step.
- **Alternatives**: a copy of the rule in `Fishing/Luremaster.lua` (two owners of one rule).

## P8. The cell field `l`

- **Decision**: a cell gains an optional `l`: `l["<rank>"] = { c = <catches that could have had a proc>, i = {
  [itemID] = { <extra catches>, <extra pieces> } } }`, the rank as a string ("1", "2"), like `q`'s keys. `Settle`
  writes it into the same two cells as today (the own lifetime counts and the own record) when the cast's state is
  known and could have had a proc: `c` + 1 for every catch, and for each talent slot or merge its item's pieces (capped
  at `MAX_PIECES` per catch and item) and, for a talent slot (not a merge), one extra catch. A miss writes nothing.
  The base and the camp's slots go into `c`, `i` and the camp part `q` as today; the talent's pieces go nowhere
  else. `l` is cell-wide, not per camp part.
- **Rationale**: R4 to R7. Exclusive of `i`, so a client before this version that relays the cell drops `l` and keeps
  a clean base. Per rank, so rank 2 never dilutes rank 1. Cell-wide, since the talent and the camp roll apart
  (section 6: 6 catches with both against 6.0 expected), so one denominator serves every camp choice.
- **Alternatives**: inclusive like `q` (relays would carry the extras: rejected in quiz Q2); mask bit 4 (seven of the
  eight parts, a thinner "No camp bonus" on 1.6.x: rejected in Q5); one counter for both ranks (Q6).

## P9. The checks of `l`

- **Decision**: `CheckCell` (and `checkCell` in `tools/harvest.mjs`, which mirrors it) accept a cell without `l`; with
  it: a table of at most 2 entries keyed "1" or "2"; each a table with a count `c` not above the cell's `c`, and an
  optional `i` whose keys are item IDs (as `CheckItems`) and whose entries are two counts, the extra catches at most
  `c` and the extra pieces at least the extra catches and at most `MAX_PIECES * c` (a merge adds pieces without a
  catch). An unknown rank key is a fault (only two ranks exist; a third would come with a new client and a new check).
- **Rationale**: the same strictness as `q` (a peer's bad cell refuses the record); the piece bound follows from the
  cap per catch.
- **Alternatives**: unknown rank keys accepted like unknown mask bits (a talent has no hidden ranks; spec 020 needed
  it for future bonuses).

## P10. The own catch's items include `l`

- **Decision**: `AddItemsOf` (`CatchDB/Index.lua`, the own items and the seed's items) also reads the items of `l`;
  `Settle`'s first-catch test (`ITEM_FIRST_CAUGHT`) looks at the talent's items of the loot as well.
- **Rationale**: a trophy can come as a talent extra (R2 sorts trophies to the talent); it is still caught by the
  account (spec 023 FR-007: "present in the account's own catch data"), and the catalog shows an item new to the own
  catch on other maps (BuildView's rule).
- **Alternatives**: none that keeps the trophy collection right.

## P11. The camp bonus count

- **Decision**: `Camp.IsBonusCatch(mask, items, sorted)` takes the sort: a bonus catch is one with a known bonus item
  of the mask (as today) or a slot the sort gave the camp. Without `sorted` (a caller before this change) it keeps
  today's rule. `Catch/Stats.lua` passes the sort.
- **Rationale**: R3; spike: 25 instead of 44 in the Hut session with a lure, 17 of 17 without one.
- **Alternatives**: the rule moved into `Luremaster` (the camp count belongs to Camp's statistics of spec 020).

## P12. The statistics

- **Decision**: two bucket fields, read as 0 / empty when missing: `talentProcs` (catches with a talent slot or a
  merge), `talentItems` (item ID -> extra pieces). The window shows "Luremaster procs" and "Luremaster extra fish"
  (the sum of `talentItems`) in the Results section and "Luremaster value" (their value, `Stats.GetValue` over
  `talentItems`) in the Money section, all three shown once the total has a proc, like the camp rows. The items and
  the value stay the real ones (base, camp and talent). A proc is counted whatever the talent state (the loot shows it),
  so a proc after login still counts in the own statistics.
- **As built**: the rows push Top catches down; the window cannot grow (736 of the game's 768 UI units). Built with
  three rows and 5 Top catches; after the in-game check of 2026-11-29 the procs row was dropped (it read the same as
  the extra fish), so two rows and 6 Top catches. `talentProcs` stays counted: it decides when the rows show.
- **Rationale**: R9 and L17; the camp rows' pattern (`bonusOnly`).
- **Alternatives**: one combined text row (the window is a table of columns: session, zone, total).

## P13. The views

- **Decision**: a filter gains `talent` (nil, 1 or 2). In `CatchDB/Views.lua`:
  - `AddCell` adds the raw cell's `l` (every rank) into `sum.l` before the camp and water filters, and into every tag
    sub-sum it adds the cell to (`sum.subs`, `rawAll`): `l` is cell-wide, so every camp choice and every pool or open
    water choice takes the same talent rate (P8). Another player's `l` goes into its part of the sum and is weighted
    by the factor of its catches before the filters (`WeightFactors` over `tc`), as the harvest scales a contributor's `l` (changed in the code
    review: unweighted, one record could set a place's talent rate however many players fished there).
  - `BuildView` gives each item, for every rank `r` whose `sum.l[r].c` is above 0, `item.talent[r] = { chance,
    perCatch }`, the extras per catch of that rank (`x / l.c`, `p / l.c`), scaled by the item's base in the
    whole scope over its base in the cells that hold the rank (`(lb.i / lb.c) / (bi / bc)`, `bc` and `bi` summed
    with `l` from those cells' `c` and `i`, `lb` from every cell of the scope, all before the water and camp
    filters, so one rate still serves every filter; never scaled up from fewer than 5 base catches; added after the in-game check of 2026-11-29: a proc is a second roll of the water's
    loot, so its extras follow the base, and one rich spot's data no longer raises a whole zone as much; an item
    without a base there keeps its extras as measured); an item that only came as an extra joins
    the view with a base chance of 0 only while the switch picks a rank; with the switch off it is left out of the
    list (FR-015), and its `item.talent` is still kept for the tooltip of a listed item. With `filter.talent == r`, the item's shown numbers become the sums: chance =
    base chance + extra chance, pieces = (base chance x base pieces + extra pieces per catch) / that chance; the base
    stays in `item.baseChance` / `item.basePieces`. `catchesPerHour` and the miss rate do not change.
  - The tag sub-views (`Tag`, `BonusNumbers`) apply the same rule, so "Bonus catches only" and an item's camp
    numbers follow the switch.
  - `CatchDB.HasTalentData(rank)` (like `HasBonusData`: one walk over `EachHeldCells`, cached in `P.talentData`, reset
    where `P.bonusData` is) answers whether any counted cell holds that rank.
  - `CatchDB.ScanItems` (the auction scan's items, spec 018) adds the items of the counted cells' `l`, so an item
    known only as a talent extra gets a price for the switch.
  - Best places need nothing new: `Numbers` already takes `item.chance x item.pieces`, so gold per hour follows.
  - The catalog's index, its places and spots read the views' items, so they follow the filter too; `TooltipLines`
    (the default index, the switch off) adds a line from `item.talent` for the player's rank, or rank 1 when the
    player has none, the same text as the row tooltip's (one key): "Without Luremaster: <chance>, with rank r:
    <chance>".
  - UI (as built): a filter button "Luremaster: Off / Rank 1 / Rank 2" like the others, after Source in row A of What
    can be caught here and the catalog, and in a row C of its own in the best places (580 wide, rows A and B full;
    an icon button first built there was replaced for the same wording as the other filters). A menu like the
    Skill menu (`ns.OpenRadioMenu`; the entries "Off", "Rank %d", the own rank
    "Rank %d (yours)": new keys, since the Skill menu's "Up to %d (yours)" does not fit); a rank offered when `HasTalentData(rank)`; the button hidden when neither rank has data. A second tag
    icon (the talent spell's icon, `C_Spell.GetSpellTexture(1225455)`, a lure's icon when it gives none) on an item row
    whose shown rank adds a chance (a later slot of the talent; a merge alone raises only the pieces: no icon, no
    line), left of the camp tag's place; the row tooltip and `ns.ShowItemTooltip` add the line "Without
    Luremaster: <chance>, with rank r: <chance>".
- **Rationale**: R8, R10 and R11 of the quiz; the camp bonus filter's paths (spec 020) carry it with a few lines each.
  The choice of "with data" is global, as `HasBonusData` is for the camp bonus menu (the spec's "shown scope" is read
  the same way the camp menu reads it).
- **Alternatives**: the talent numbers per camp part (needs `l` per part: rejected with P8); `l` unweighted (built
  first, dropped in the code review: one forged record set the rate); the talent switch as a
  value of the camp menu (rejected in quiz Q10).

## P17. The exchange, the import and the harvest

- **Decision**: `CleanCell` (`Exchange/Share.lua`) copies `l`: each rank key "1" / "2" to `{ c, i }` with fresh item
  entries (`CleanItems`); other keys dropped. The import (spec 027) passes through the same `Store.Accept`, so it
  follows. `tools/harvest.mjs`: `cleanCell` and `checkCell` (mirroring P9), `sumContributions` (sums `l` per rank:
  `c` and the items), `scaleCell` (scales `l` with the cell's factor, as the parts), and `cellLines` (writes `l` into
  `CatchDB/SeedData.lua` after `q`). A record's size grows with the talent data; the 32 KB record limit and the roll at
  `ROLL_PLACES` stay. Measured offline on 2026-11-28 (a script outside the repository: CBOR, raw deflate and base64
  as `Share.Encode`, 500 busy places of Moonglade's shape): about 23 KB without `l` (V18 said 24 KB), 25 KB with
  `l` at a quarter of the places, 27 KB at half, 30 KB at every place. It fits, with a narrow margin when a talent
  player also fishes under camp bonuses everywhere; a record over the limit is not offered to peers (it still counts
  for its player). The tests cannot measure it (the stubs do not compress); V18's in-game check (`/okf debug`, "own
  record offered: N bytes encoded for P places") covers it.
- **Rationale**: FR-013; the parts' paths of spec 020 (agent map: `Share.lua:157-177`, `harvest.mjs:337-398, 555-746,
  883-927`).
- **Alternatives**: `l` kept out of the seed (the bundled data would lose the talent view for new players).

## P18. The filter key and the caches

- **Decision**: `CatchDB.FilterKey` gains a fifth field, the talent rank (`"-"` when off): every cache keyed by it
  (`Query`, `ByStamp`, the catalog's indexes and spots, the best places' rankings and spot cache, the scroll retain
  key) follows. The three filter copies that list fields by name (`Catalog.lua` `IndexFilter` / `ViewFilter`,
  `BestPlaces.lua` `Ranking`) copy `talent`. The catalog keeps the default index plus one other, as today.
- **Rationale**: the agent's map of the caches (`Views.lua:713-716, 750, 779`, `Catalog.lua:118-159, 437-446`,
  `BestPlaces.lua:297-330, 508`).
- **Alternatives**: a separate talent pass over a cached view (two numbers per item in every cache entry: more memory,
  no fewer passes).

## P14. The notice when no lure is at hand

- **Decision** (as built): at the first cast after `MODE_CHANGED(true)` (the gear swap may still run at the mode's
  start; a cast needs the pole), when the rank is 1 or 2 (or the spell is known with the rank unknown), no lure
  enchant is on the pole and no lure of `GameData.Lures` is in the bags (on cooldown counts; `Bags.FindLure` would
  miss one on cooldown), `Luremaster` fires a new message
  `LURE_WARNING(text)`; `UI/Toast.lua` shows it like a camp bonus notice (also with catch notifications off). A new
  setting `luremasterWarning` (default on) on the page of the camp bonus warning turns it off. Once per entry into
  fishing mode.
- **Rationale**: L17; the camp notice's pattern (a message, the toast, a setting); a lower layer names no UI module.
- **Alternatives**: reuse `CAMP_BONUS_WARNING` (its name and its setting are the camp's).

## P15. `/okf debug`

- **Decision**: `Luremaster.Describe()` (English lines): the rank and its source, `loadDeprecationFallbacks`, the
  pole's enchant ID and whether it is a lure, the last three sorted catches (each slot: item ID, quantity, source
  quantity, side), the setting. `Core/Debug.lua` prints it after the camp section.
- **Rationale**: L17; support for the sort's weak spots (P5).

## P16. Accepted assumptions and markers

- **Decision**: no `VERIFY` marker: every call the code relies on was measured in the spike (the rank calls, the
  enchant, the loot source quantity). `verification.md` lists three rows "Accepted" (R12): the Rack's extras, rank 2,
  the pools; and the in-game look (the switch, the icon, the tooltip, the statistics rows, the notice) goes to a new
  checklist `docs/checklists/luremaster-feature.md`.
- **Rationale**: R12; the constitution's rule for in-game behaviour (Principle IV).
