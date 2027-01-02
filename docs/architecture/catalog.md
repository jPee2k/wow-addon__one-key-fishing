# Architecture: catch catalog

`Catalog/Catalog.lua`: the catch database across every map, for the "Catch catalog" tab and the tooltips. The spec,
model and contracts are in `specs/005-catch-catalog/` (`data-model.md` "Catalog", `contracts/api.md`); the tab itself is
in [ui.md](ui.md), the per-map views it is built from in [catch-db.md](catch-db.md); the in-game checklist is
[catch-catalog.md](../checklists/catch-catalog.md). It owns no frames, so the tooltips use it without the window,
and it sends no message about its data: the tab polls `Catalog.GetVersion()` on the window's tick. Its two messages
are settings': `SETTINGS_CHANGED("hiddenKinds")` from `Catalog.SetKindShown` (spec 014, "Item kinds" below) and
`SETTINGS_CHANGED("catalogSort")` from `Catalog.SetSort` (spec 017, "List order" below).

## The index

- One index per filter key (`range|source|water|bonus`); the default filter (`all|all|all|all`;
  `Catalog.DefaultFilter()` gives the tab a copy) serves the tooltips. An index maps item ID -> its places (one per
  map), made of `CatchDB.QueryMap` views. The camp bonus value `"bonusOnly"` has no index of its own: `IndexFilter`
  turns it into the filter of `"all"` before the key is made ("Camp bonus" below).
- Every read first brings the index up to date (`Freshen`): nothing to do while no `CatchDB.MapStamp` moved
  (`GetStampVersion` short-cuts the comparison); up to `SYNC_MAPS` (4) changed maps are recomputed by the read that
  finds them; more go to the job `catalog` (the default index) or `catalog 2` (the other one kept), one map a chunk,
  a large map in several ([core.md](core.md), "Background work"; `CatchDB.WalkMap`,
  [catch-db.md](catch-db.md)), while the stale index keeps answering. A tooltip waits for nothing: however few
  maps changed, its read answers from the index as it is and leaves the renewal to the job; a window that finds such a
  small renewal waiting finishes it. The state is `"building"` until a complete index exists, then `"ready"`.
- An index keeps each map's places (`byMap`) and which maps moved (`touched`), so one changed map makes only the lists of
  its own items again (`RenewItems`), not the whole index (spec 044).
- A place is `{ mapID, item, view, chance, littleData, itemCatches, order }`, at most eight fields: a ninth would double
  its memory, so its other numbers come from `ItemNumbers` and its camp bonus from `place.item`.
- The session's first loading screen (login or `/reload`) builds the default index after `DEFAULT_INDEX_DELAY`
  (10 s), so the tooltips are ready at the first hover; only with `settings.tooltipChances` on, or when it is switched
  on. With it off the index is built when a window asks.
- Places are ordered by `PlaceBefore`: those with 50 catches or more first, by chance, highest first; then the
  little-data ones by the item's catches; ties by map ID or cell. The same order serves zones, spots and tooltips.
- `Catalog.GetVersion()` grows whenever an index's items or an item's name change.

## Item names

- An item is known once `C_Item.GetItemInfoInstant` and `GetItemNameByID` both answer. The others are asked for
  once per session (`C_Item.RequestLoadItemDataByID`, `NAME_REQUESTS_PER_STEP` = 20 per frame step) and stay out
  of the lists until `ITEM_DATA_LOAD_RESULT` or `GET_ITEM_INFO_RECEIVED` brings the name; items Forever hides
  until found stay unknown (FR-005, [catch-db.md](catch-db.md)).
- Each known item keeps its name in the client's language, its search key (`ns.SearchKey`) and whether it is grey
  (`IsPoor`: quality 0). The sorted list of an index is cached until the version moves.

## Reads

- `Catalog.Items(filter, search)`: `{ itemID, name, zones, chance, littleData, players, bonus }` (those of the
  item's best place, the first of `Places`) in the saved order ("List order" below; by `ns.CompareText` by default);
  known items only, grey ones only with search text, and with search text only the names whose key contains it;
  under `filter.bonus == "bonusOnly"` only the rows whose `bonus` is not `plain` (spec 020). Returns the state too.
- `Catalog.Places(itemID, filter)`: the zones of an item, `{ mapID, name, chance, catches, itemCatches, players,
  littleData, ranges, bonus }`.
- `Catalog.Spots(itemID, mapID, filter)`: the spots of an item on one map from `CatchDB.QueryCells`, `{ cell, name,
  point, area, chance, catches, itemCatches, players, littleData, ranges, pin, bonus }`; summed when a zone is expanded
  and kept until the map's stamp moves, the item lists are renewed or `SPOT_LISTS` (20) lists are held.
- A spot's `pin` is `ns.MapPin.Target({ mapID }, x, y)` (`Core/MapPin.lua`, [core.md](core.md)): `{ mapID, x, y }`
  on the spot's own map, or for a Micro map (a cave, a building) on its zone's map through the world position; nil
  without a point (cell `"x"`), without the waypoint API, under the game rule, and in instances (V30, V33).
- `Catalog.SpotName(spot)`: "Subzone (45, 72)" in the client's language from the cell's area ID
  (`C_Map.GetAreaInfo`), the coordinates alone without a known subzone, "No exact spot" for the cell without a
  position. `Catalog.ZoneName(mapID)`: "Zone - Inner map" for a map inside a zone, "Unknown zone (%d)" without map
  info.
- `Catalog.TooltipLines(itemID)`: the "Caught in" lines, up to three `{ zone, right }` pairs from the default
  index, stale or not; reliable zones first, little-data ones only without any; nil for an item outside the
  database and before any index exists. `Catalog.MinimapLines()`: the likely catches of the current place in
  fishing mode, counted like the "What can be caught here" tab with its defaults (the own range through
  `CatchDB.SkillFilter`, so the ranges up to it, 300+ as `"all"`: spec 021); nil outside fishing mode or with
  `settings.tooltipChances` off.
- `Catalog.Find(text)`: the item IDs of the default index whose name contains the text, for `/okf catalog`;
  `Catalog.CommandArg(rest)` turns an item link into its ID.
- `Catalog.Describe()`: lines for `/okf debug`, counts and times only, never an item name.

## Camp bonus

`specs/020-camp-buffs`: the camp bonus tag and the chance with the bonus ([catch-db.md](catch-db.md) "Camp bonus
parts" builds `item.bonus` in each view).

- `PlaceNumbers(item, view)`: a place (`RebuildItems`), a spot row (`Spots`) and so a list row take `chance`,
  `littleData`, `catches` and `players` from `item.bonus` when the item has one that is not `plain`, else from the
  item and the view as before; each carries `bonus = item.bonus` (the table: its `key`, its `plain`). A known item
  without data under its bonus has no chance, 0 catches and 0 players; catches and players are never nil, and a
  missing chance is written "Little data".
- `Catalog.ChanceText(chance, littleData, players, withBonus)`: a nil chance is "Little data" too; with `withBonus`
  the number goes inside `L["%s with the bonus"]`, then the players' wrapper ("0.47% with the bonus (3 players)"),
  for the tooltips, the "Caught in:" lines and the minimap lines, never for a `plain` tag; the rows' cells show the
  number alone.
- `Catalog.BonusTag(key)` (the tag's name, "Fishing Rack bonus" / "Fishing Hut bonus"), `Catalog.BonusTip(key,
  several)` (its explanation: the catch comes only with that buff; with `several`, an item known to more than one
  bonus, the one text "... of a Fishing Rack or a Fishing Hut.", spec 020 decision 32; callers pass `bonus.key,
  bonus.several`), `Catalog.BonusLabel(value)` (a filter value as the menu names
  it: "All catches", "No camp bonus", "Bonus catches only", "Fishing Rack", "Fishing Hut"),
  `Catalog.BonusButtonText(value)` (the button's text, one whole text per value so each language words it its own
  way: "Camp bonus: All", "Camp bonus: No bonus", "Camp bonus: Bonus only", "Camp bonus: Rack", "Camp bonus: Hut";
  an unknown value reads as "all"), all looked up when drawn.
  `Catalog.BonusIcon(key)`: the camp feature's item icon by `GameData.CampBonuses[].item` through
  `C_Item.GetItemIconByID` (by ID, the same in every language), or nil (V66, confirmed 2026-11-20).
- "Bonus catches only" (`filter.bonus == "bonusOnly"`, spec 020 research R20) is a filter of the list over "All
  catches", like the kinds: `IndexFilter` maps it to the filter of `"all"`, so `IndexFor`, `Places` and `Spots` read
  the index of "All catches" (an item's page shows all its zones, and `Describe` names no index for it), and
  `Catalog.Items` drops the rows whose `bonus` is nil or `plain`. `CatchDB` never sees the value. Under "No camp
  bonus" `Catalog.Items` drops every tagged row, plain ones too (decision 35): `Catalog.BonusShown(bonus, value)`,
  shared with "What can be caught here" (`CatchHere.BonusItems`), says which rows a value lists.
- `Catalog.TooltipLines(itemID)` writes a tagged place's chance in the bonus form and returns a second value, the
  best place's `bonus` table (or nil), for the explanation line of `UI/ItemHooks.lua`. `Catalog.MinimapLines()`
  queries with `bonus = "all"` and writes a tagged item's `right` with its bonus chance.

## Luremaster

The Luremaster switch (spec 028) is the filter's `talent` (nil, 1 or 2): `IndexFilter` / `ViewFilter`, the index's
own filter and the best places' `Ranking` copy it, and the views add the rank's extras (catch-db.md "The Luremaster
part"), so the catalog's rows and places and the best places' gold per hour follow without code of their own.
`Catalog.TalentLabel(rank)` names the state ("Luremaster: Off", "Rank 1", "Rank 2"), `Catalog.TalentRank()` is the
player's rank or 1, `Catalog.TalentLine(item, rank)` the line "Without Luremaster: X, with rank r: Y" for an item that
came as a talent slot (a merge alone adds pieces, no line), `Catalog.TalentIcon()` the talent spell's icon (Bright
Baubles' without one). `Catalog.TooltipLines` returns the best place's line third; a catalog row carries the best
place's `talent`.

## Item kinds

`specs/014-catch-filters` and `specs/023-item-kinds`: both lists ("What can be caught here" and the catalog's) are
grouped by kind, and the player may hide kinds.

- `Catalog.KINDS` = `fish`, `containers`, `trophies`, `potions`, `reagents`, `quest`, `other`, in display order; `Catalog.KindText(kind)`
  is the translated name, looked up when drawn.
- `Catalog.ItemKind(itemID)`: `GameData.ItemKinds.byItem` by ID, else `byClass` by the class numbers of
  `C_Item.GetItemInfoInstant` (`"<class>:<subclass>"`, then `"<class>"`), else `"other"` (also for an item the
  client does not know yet). Never by name or quality; not cached, so an item learned in the session moves at the
  next draw ([game-data.md](game-data.md)).
- `Catalog.Group(items)`: `list, hiddenCount`; `list` is what both tabs draw: `{ header = kind }` before each shown
  kind's rows, in `KINDS` order, no header for an empty or hidden kind, the rows in their input order (not copied);
  `hiddenCount` counts the rows of hidden kinds.
- The choice: `settings.hiddenKinds` (hidden kind -> true, account-wide), read by `IsKindShown` and `ShownKinds`,
  written only by `SetKindShown`, which fires `SETTINGS_CHANGED("hiddenKinds")` when it changed; a saved name that
  is no kind is ignored, a kind the set does not name is shown.
- The filter applies to finished lists only: the views, their sums, their cache keys (`CatchDB.FilterKey`) and the
  indexes never see it, so a shown item's chance, pieces, price and players are the same whatever is hidden, and a
  click costs no index rebuild (research R2 of spec 014). `Places`, `Spots`, `TooltipLines` and `MinimapLines`
  ignore it; `Describe` ends with `kinds hidden: ...`.
- The trophy collection (spec 023): `Catalog.TrophyIDs()` is the items `GameData.ItemKinds` lists as `trophies` (36),
  ascending, built once; `Catalog.TrophyCount()` gives `caught, total`, caught being those `CatchDB.IsOwnItem` holds
  (the account's own catch, every character and game version). It counts the collection, not the rows shown: search,
  filters and hidden kinds do not change it. The tab draws it on the Trophies header and as a check mark on a caught
  trophy's icon; a new item moves every stamp (`BumpAll` in Settle), so the tab redraws at its next tick.

## Subzone groups

`specs/024-best-places`: `Catalog.GroupSpots(rows, sum, before)` groups a zone's spot rows by their subzone (the
area ID with the most casts, `Catalog.AreaName`); spots without a known subzone form one group (`area = false`,
`Catalog.GroupName` "No subzone"); a group of one spot is that spot's row. A group is `sum(spots)` with `area`,
`order`, `spots` and the pin of its first spot with one (the rows come sorted best first); the list is sorted by
`before`. `Catalog.SpotGroups(itemID, mapID, filter)` is the catalog's: the item's chance weighted by the spots'
catches, `PlaceBefore` order. `Catalog.ViewFilter(filter)` is the view filter of a list filter ("Bonus catches
only" reads "all").

## Best places

`Catalog/BestPlaces.lua` (`ns.BestPlaces`, specs 024 and 026), no frames:

- A place's numbers (`Numbers(view, bonus)`): the value of one catch over the shown kinds' items (and those the camp
  bonus value lists, `Catalog.BonusShown`), `chance x pieces x Prices.Get`; `goldPerHour` = that x the view's
  `catchesPerHour`; `unpriced`, the share of the catch's pieces without a price (`UNPRICED_MARK` 0.25 shows a "*");
  `top`, up to five items by the gold they bring with their share; the skill span of its items.
- `BestPlaces.Zones(filter)`: per view filter and bonus value a ranking of every map of `CatchDB.Maps` but a continent
  (`IsContinent`: old records kept a cave's catch on the continent, spec 011), recomputed for
  the maps whose stamp or the generation (the kinds and the prices) moved, more
  than four by the job `best places`, one map a chunk (the rankings due wait in a queue; one whose map raised an error
  leaves it, to be built again at its next request; a build's numbers are swapped in at its end); the top 10 with gold, at least 50 catches, passing Safe for me (a zone of the
  other faction hides, spec 026; the lowest level above the character's plus 3 hides; a contested zone only by its
  level) and the continent; best first, ties by catches, then map ID. The character's level and faction are read
  when the list is read, so Safe for me, the continent, a level-up and the faction only redraw, never recount.
- `BestPlaces.Spots(mapID, filter)`: the zone's spots from `CatchDB.QueryCells`, grouped by `Catalog.GroupSpots`; a
  group's gold is its spots' summed value over their summed time; cached per map, filter, Safe for me and the
  character's faction until the cells or the generation change. It returns the list and a note key (below).
- The pools tag (spec 040, research R21): a zone's `pools` is true when `Pools.HasSpots(mapID)` or
  `CatchDB.PoolPlaces(mapID)` names a cell, read on every `Zones` call (not cached with the numbers: the spots change
  with `POOLS_CHANGED`); a spot's `pools` when its cell has pool catches, a group's when one of its spots has. The
  list tags only spots and groups; a zone's `pools` gives its tooltip line (`UI/PlaceList.lua`, `UI/BestPlacesTab.lua`).
- `ZoneLevels(mapID)` from `GameData.ZoneLevels` (Forever's client has no zone levels: `C_Map.GetMapLevels` gives 0;
  the table's ranges confirmed in game, V75), `Continent(mapID)` by the map's parents up to the continent
  type (confirmed in game, V76; cached for the session); a continent map itself is never ranked (`IsContinent`); a
  map the table does not list takes its first listed parent's range (`FirstListed`, shared with the factions; one
  parent walk, `ns.MapAndParents` of `Core/Data.lua`, serves the levels, the factions and the continents, and the
  Extravaganza's zone); `GameData.Continents` names Kalimdor and the Eastern Kingdoms; `ContinentText` gives the game's own name
  of the continent map.
- The factions (spec 026): `ZoneFaction(mapID)` from `GameData.ZoneFactions` or its first listed parent's
  (`"Alliance"`, `"Horde"`, nil for contested; V77, confirmed in game 2026-11-24), stored on a zone's numbers as `faction`;
  `PlayerFaction()` the character's from `UnitFactionGroup("player")` (nil while unknown or neutral: then only the
  level rule applies); `Hostile(zone)` both known and different. `Unsafe(zone)` (the Level column in red) is a
  hostile zone or one whose lowest level is above the character's.
- The hostile towns (spec 037 research R12, R13): `TownFaction(area)` from `GameData.TownFactions` (the side of a
  town's flight master; a town lies in a contested zone); `HostileTown(area)` that side when it is hostile to the
  character, else nil (also with the faction unknown). `Spots` marks each spot row with `town` before grouping, and a
  group with it when every one of its spots has it ("No subzone" may mix). With Safe for me on, those spots are left
  out before grouping, so a group's numbers and pin follow the shown spots; when every spot was left out the list is
  empty and the note is `"hostileTowns"`. `Zones`, `Passes` and the zones' numbers are not touched: a zone of towns
  only stays listed. Until a game restart loads `TownFactions.lua` (a file an update added), no area is a town.
- The character's choices (`ns.charDB.bestPlaces`): `GetSafe` / `SetSafe`, `GetContinent` / `SetContinent`, each
  setter firing `SETTINGS_CHANGED("bestPlaces")`; `GetVersion()` for the tab's tick; `Describe()` for `/okf debug`
  (its last line: Safe for me, the continent and the character's faction).

## Best catches

`Catalog/BestCatches.lua` (`ns.BestCatches`, spec 036), no frames: the statistics tab's list of the character's own
catches and the compact view's icons.

- The choices, account-wide: `settings.bestCatchesOrder` (`"quality"` by default, `"price"`, `"rarity"`) and
  `settings.bestCatchesBucket` (`"total"` by default, `"session"`), read by `GetOrder` / `GetBucket` (a value that is
  none of them reads the default and is not rewritten), written only by `SetOrder` / `SetBucket`, which fire
  `SETTINGS_CHANGED("bestCatchesOrder")` / `("bestCatchesBucket")` when it changed. `ORDERS`, `BUCKETS`,
  `OrderText`, `BucketText` and `Title(bucket)` give the menus' and the header's texts, looked up when drawn;
  `Bucket(choice)` the Stats bucket (`GetTotal` / `GetSession`).
- `List(bucket, order)` returns the rows and a state: one row per item of `bucket.items` but grey junk (quality 0;
  an unknown quality stays), `{ itemID, count, value, perPiece, quality, name }`, value from `Stats.GetItemValue`
  (recorded at the catch, spec 035; the Luremaster extras are in the bucket's items like any piece) and the per-piece
  price from it. Quality: highest first, then the higher per-piece price; Price: the per-piece price; Rarity: the
  catalog's best chance (`Catalog.BestChance`, the default index's first place of the item, the same chance the
  catalog's row shows, a camp bonus tag's included), lowest first, places with little data after them and items with
  no place last; ties by name (an unknown name last), then by ID.
- The catalog is read only under Rarity: `List` asks `Catalog.State(default filter)`, which starts the index's build
  when it is not ready; until it is, the state is `"building"` and the rows come in the Quality order. Nothing is
  sent and no auction request is made; nothing is cached (the view tick calls `List` again after a change).

## List order

`specs/017-catalog-sort`: the catalog's item list in one of three orders, chosen with the tab's Sort button.

- `Catalog.SORTS` = `name`, `price`, `chance` (the menu's order); `Catalog.SortText(sort)` is the translated name,
  looked up when drawn.
- The choice: `settings.catalogSort` (account-wide, `"name"` by default), read by `Catalog.GetSort()` (a value that is
  no order, a later version's, reads `"name"` and is not rewritten), written only by `Catalog.SetSort(sort)`, which
  fires `SETTINGS_CHANGED("catalogSort")` when it changed.
- `Catalog.Items` sorts the list it returns (`SortRows`), after the search and the grey rule: by name as before; by
  price `ns.Prices.Get` (the statistics' value: vendor or a trusted auction price, the higher), highest first, no
  price (0) last; by chance the best place's `chance`, highest first, the rows whose best place has little data
  after the others. Ties keep the order by name; the rows are the index's tables, not copied.
- Prices are read on every call, once per row (not in the comparator), never cached: a scan moves them without moving
  `Catalog.GetVersion()`, and the tab redraws on `PRICES_CHANGED` and `SETTINGS_CHANGED` through its tick (by price
  also on `GET_ITEM_INFO_RECEIVED` of a listed item: a vendor price may arrive after the draw, as on the other tabs).
  `Group` keeps the order inside each kind; `Find`, `Places`, `Spots` and the tooltips ignore the choice.

`Catalog.BestChance(itemID)` (spec 036): `chance, littleData, players` of the item's first place in the default
index, nil while the index is not ready or the item has no place.

## Tests

`tests/catalog/bonus_test.lua` (a place's bonus numbers, the texts, the icon), `tests/catalog/sort_test.lua` (the
saved order, by price, by chance, ties, a search, a skill filter), `tests/catalog/best_catches_orders_test.lua`,
`best_catches_building_test.lua` and `best_catches_settings_test.lua` (spec 036: the orders, junk, ties, the recorded
values, the Rarity order before and after the index, the choices),
`tests/catalog/kinds_test.lua` (the kinds, the seed coverage, `Group`, the choice),
`tests/catalog/index_test.lua` (items, search, order, places, spots, names, tooltips, the name queue),
`tests/catalog/spot_pin_test.lua` (a spot's pin target and the pin button; the pin itself is tested in
`tests/core/pin_target_test.lua` and `pin_set_test.lua`), `tests/catalog/load_test.lua` (the largest
database: every build step within its bound), `tests/core/fold_test.lua` (the text helpers),
`tests/ui/tooltips_test.lua`.
