---

description: "Task list for spec 035: the catch's value as a receipt"
---

# Tasks: The Catch's Value as a Receipt

**Input**: `specs/035-catch-receipt/` (spec, plan, research R1-R14, data-model, contracts/receipt.md, quickstart,
verification V96-V98) and the pre-spec plan `docs/research/catch-receipt-plan.md` (D1-D17)

**Tests**: included (CLAUDE.md, constitution V: Stats, Prices and the statistics window logic get a test when they
change; each new behaviour test fails on the code of 1.8.3). Tests run in fengari (Lua 5.3); the addon stays free of
5.1/5.3 differences.

**Paths**: addon files under `OneKeyFishing/`, tests under `tests/<area>/`, documents in the repository root.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**: US1 the money I fished stays what it was, US2 a catch priced with an old price takes the first fresh
  one, US3 my old statistics keep their value, US4 an item the game does not know yet

## Architecture rules for this change (CLAUDE.md, constitution III, V, VI)

- **One module, two files**: the receipt is part of `ns.Stats`. `Catch/Stats.lua` keeps the counts and the time,
  `Catch/Receipt.lua` (new, in the TOC right after `Catch\Stats.lua`) keeps the money. They share `Stats.private`
  (`ForEachLiveBucket`, `ZoneKey`, `Changed`, `Record`); no file outside `Catch/` reads it. No new module table,
  message, setting, frame or command (research R1).
- **The saved fields** (data-model.md, verbatim): `worth` "copper, whole: the recorded value of the bucket's catches;
  absent reads 0"; `worthItems[itemID]` "the recorded value per item; the entries add up to `worth`"; `talentWorth`
  "the recorded value of the Luremaster extras (also inside `worth`); absent reads 0"; `unpriced[itemID]` "only while
  the snapshot is pending: the pieces the receipt does not hold; removed by the snapshot". Invariants: "`worth = Σ
  worthItems`; `talentWorth <= worth`; `unpriced[id] <= items[id]`; after the snapshot no bucket has `unpriced` or
  `unpricedTalent`".
- **An open group** (data-model.md): keys `i` (item ID), `z` (zone key), `d` (`floor(time() / 86400)`), `s` (the
  session's `started`); `n`, `v` pieces and copper; `tn`, `tv` the Luremaster extras among them, "`tn <= n`,
  `tv <= v`"; `t` the group's last catch; `a` "Auctionator's age of the item's price at the last catch; nil when the
  price then was not Auctionator's"; `u` "true, or nil: the client had no data for the item".
- **Constants**: `FRESH_SECONDS = 86400` (`Catch/Prices.lua`), `OPEN_SECONDS = 7 * 86400`, `SNAPSHOT_WAIT = 30`,
  `START_DELAY = 2`, `DATA_REQUESTS_PER_STEP = 20` (`Catch/Receipt.lua`).
- **The price rule does not change**: every value is pieces times `Prices.Get(itemID)`, whole copper. `Prices.Get`,
  `GetAuction`, `FormatValue`, `CanAuction`, `CountSources` stay as they are; the catalog, the best places and "What
  can be caught here" are not touched (FR-022).
- **No auction request**, nothing of the player's auctions read (FR-011, FR-023). Auctionator only through its public
  `API.v1`, every call in `pcall` with the caller name, a failing call handled by the existing `Fail`.
- **`FISH_CAUGHT` keeps its arguments**; the Luremaster pieces come from `ns.Luremaster.Sort(items, castID)`, which
  gives one answer per cast (CLAUDE.md).
- **Runtime only**: `time`, `C_Item.GetItemInfo`, `C_Item.RequestLoadItemDataByID`, `ns.db`, `ns.charDB` are read in
  handlers and functions, never while the files load. No new API global (`.luacheckrc` unchanged).
- **Texts** (research R10): `L["Items caught, each at the price of the moment it was caught: the higher of vendor and
  auction price; with few lots listed, the vendor price."]` replaces `L["Items caught, at the higher of vendor and
  auction price; with few lots listed, the vendor price."]`, which leaves all ten locale files; new
  `L["Waiting for a fresh auction price (up to 7 days): %d"]`. Nine translations each in the same change; no `L[...]`
  while the files load (the rows are built in `BuildRows()`).
- **VERIFY markers**: `-- VERIFY(V96): <what>` at the unknown-item branch and `-- VERIFY(V98): <what>` at the
  snapshot's wait in `Catch/Receipt.lua`; `-- VERIFY(V97): <what>` at the age reading in `Catch/Prices.lua`
  (verification.md).
- **No `DB_SCHEMA` bump**: every field is new and reads with a default.

---

## Phase 1: Setup

- [X] T001 Run `npm run check` and `npm test` on `035-catch-receipt` before any change and note the counts (files,
  globals, tests passed) for T041

---

## Phase 2: Foundational (the module's second file)

**Purpose**: `Stats.private`, `Catch/Receipt.lua` in the TOC and the character's saved table, with no change of
behaviour yet.

**⚠️ CRITICAL**: no user story work begins before this phase is done.

- [X] T002 In `OneKeyFishing/Catch/Stats.lua` add `Stats.private = {}` with `ForEachLiveBucket` (the existing local),
  `ZoneKey()` (returns the current `zoneKey`, reading the zone first when it is not known yet, as `CurrentZoneBucket`
  does) and `Changed` (the existing local); move `Stats.GetValue` and `Stats.GetTalentValue` out of the file (T003
  takes them); update the header comment (the money is in `Catch/Receipt.lua`)
- [X] T003 Create `OneKeyFishing/Catch/Receipt.lua`: the header comment (the receipt: what is recorded, open groups,
  the snapshot; research R1-R8), `local _, ns = ...`, `local Stats = ns.Stats`, `local private = Stats.private`, and
  `Stats.GetValue(bucket)` / `Stats.GetTalentValue(bucket)` moved unchanged from `Stats.lua` (still today's prices)
- [X] T004 In `OneKeyFishing/OneKeyFishing.toc` add `Catch\Receipt.lua` on the line after `Catch\Stats.lua`; make
  sure `tools/addon.mjs` and the test loader (`tests/wow.lua`, `load_addon`) pick the file up from the TOC
- [X] T005 In `OneKeyFishing/Core/Core.lua` add to `CHAR_DB_DEFAULTS` `receipt = { open = {}, missing = {} }` with a
  comment naming its three fields (`snapshot`: nil, `"pending"` or a time; `open`: the open groups; `missing`: the
  item IDs whose old pieces wait for their data; `Catch/Receipt.lua`, spec 035)

**Checkpoint**: `npm run check` and `npm test` pass with the counts of T001 (one more Lua file).

---

## Phase 3: User Story 1 - The money I fished stays what it was (Priority: P1) 🎯 MVP

**Goal**: every catch records its value; Value, Gold per hour, Luremaster value and the Top catches lines read the
recorded sums and no longer move with prices.

**Independent Test**: catches recorded at one price keep their sum in the three buckets after the prices change; a
new catch adds at the new price.

### Tests for User Story 1 (write first; they fail on 1.8.3)

- [X] T006 [P] [US1] Create `tests/catch/receipt_record_test.lua` (pattern of `tests/catch/stats_talent_test.lua`:
  `item_prices`, `load_addon()`, `fish_cast`): (a) with a vendor price of 10 a catch of 2 pieces adds 20 to `worth`
  and `worthItems[id]` of the session, the zone and the total, and `Stats.GetValue` of each returns it; (b) after
  `item_prices[id] = 50` the three still return 20 and the next catch of 1 piece adds 50; (c) with a reliable own
  auction price (`ns.db.prices[id] = { price, quantity = 10, lots = 5, time = time() }`) above the vendor price the
  catch records the auction price, and wiping the price, a newer price or `Prices.SetAuctionPrices(false)` changes
  nothing; (d) an own price on few lots records the vendor price; (e) `worth` equals the sum of `worthItems` after
  several catches of two items; (f) an item without any price adds 0 and creates no error; (g) a table without the
  fields (an old bucket literal) reads 0 from `GetValue`, `GetTalentValue` and `GetItemValue`; (h) a second zone gets
  its own sums (change `player_map_id` / the subzone and fire the zone event as the existing zone tests do)
- [X] T007 [P] [US1] Create `tests/catch/receipt_talent_test.lua` (the Luremaster setup of
  `tests/catch/stats_talent_test.lua`): a catch with talent pieces adds their value to `talentWorth` and the whole
  catch to `worth` (`talentWorth <= worth`); `Stats.GetTalentValue` returns it; a later price change moves neither
- [X] T008 [P] [US1] Create `tests/ui/stats_value_test.lua` (pattern of `tests/ui/stats_window_test.lua`): the Value
  cells of the three columns show the recorded value and keep it after a price change and `Refresh`; Gold per hour
  is the recorded value over the fishing time; a Top catches line shows the item's recorded sum of the total with no
  "few lots" text even when the item's own price rests on few lots; the Value row's tooltip holds the new text of
  research R10

### Implementation for User Story 1

- [X] T009 [US1] In `OneKeyFishing/Catch/Receipt.lua` add `private.Record(itemID, pieces, talentPieces)`: `price =
  ns.Prices.Get(itemID)`, `value = pieces * price`, `talentValue = (talentPieces or 0) * price`; through
  `private.ForEachLiveBucket` add `value` to `bucket.worth` and `bucket.worthItems[itemID]` (create the table when
  missing) and `talentValue` to `bucket.talentWorth` (each `(field or 0) + ...`); no `Changed()` here (the caller's
  handler bumps the version once)
- [X] T010 [US1] In `OneKeyFishing/Catch/Stats.lua`'s `FISH_CAUGHT` handler, inside the loop over `items`, call
  `Stats.private.Record(item.itemID, item.quantity, sorted.talent[i] or 0)` for each item with an ID, with `sorted =
  ns.Luremaster.Sort(items, castID)` read once in the handler (the same answer `AddTalent` gets); `NewBucket()` gets
  `worth = 0, worthItems = {}, talentWorth = 0` with a comment beside the spec 020/028/032 fields (missing in an
  older bucket, read as 0)
- [X] T011 [US1] In `OneKeyFishing/Catch/Receipt.lua` rewrite the read functions (contracts/receipt.md):
  `Stats.GetValue(bucket)` = `(bucket.worth or 0)` plus the unpriced pieces at `Prices.Get` (`bucket.unpriced`, nil
  until T025 creates it); `Stats.GetTalentValue(bucket)` likewise with `talentWorth` / `unpricedTalent`; new
  `Stats.GetItemValue(bucket, itemID)` = `(worthItems and worthItems[itemID] or 0)` plus `unpriced[itemID] *
  Prices.Get(itemID)`; none of them walks `bucket.items`
- [X] T012 [US1] In `OneKeyFishing/UI/StatsFrame.lua`: the Top catches line's value becomes
  `ns.FormatMoney(ns.Stats.GetItemValue(total, itemID))` (was `ns.Prices.FormatValue(itemID, items[itemID])`); the
  `value` row's `tip` becomes the new text; update the comment above `ROWS` (`c.value` is the recorded value)
- [X] T013 [P] [US1] In the ten `OneKeyFishing/Locales/*.lua` files replace the key `"Items caught, at the higher of
  vendor and auction price; with few lots listed, the vendor price."` by `"Items caught, each at the price of the
  moment it was caught: the higher of vendor and auction price; with few lots listed, the vendor price."` (enUS the
  key, nine translations in the style of each file's neighbouring statistics texts)
- [X] T014 [US1] Run `npm test` and update the existing tests that pin a value at today's prices to the recorded
  value (candidates: `tests/ui/stats_window_test.lua`, `tests/catch/stats_talent_test.lua`,
  `tests/ui/stats_layout_test.lua`, `tests/ui/auction_page_test.lua`); a test that sets a price after its catches
  now sets it before them, or asserts the recorded sum. The receipt is not bent to keep an old assertion

**Checkpoint**: T006-T008 pass; the value of new catches is fixed. (The catches made before the update read 0 until
User Story 3: the two ship together.)

---

## Phase 4: User Story 2 - A catch priced with an old price takes the first fresh one (Priority: P1)

**Goal**: a catch without a fresh reliable auction price stays open in a saved group and is re-priced once by the
first newer reliable price, or closed after 7 days; the Value row's tooltip says how many pieces wait.

**Independent Test**: a catch with a price older than a day is re-priced by the first newer reliable price and by no
second one; few lots or nothing on sale leave it open; after 7 days it closes at its recorded value.

### Tests for User Story 2 (write first; they fail on 1.8.3)

- [X] T015 [US2] In `tests/wow.lua` extend `auctionator_api(prices, ages)`: `ages` (item ID -> days) served by
  `API.v1.GetAuctionAgeByItemID(callerID, itemID)`; `ages == false` builds the API without that function; update
  the header comment that lists the stand-in
- [X] T016 [P] [US2] Create `tests/catch/receipt_open_test.lua` (own source; `now` / `advance` for the clock,
  `ns.db.prices[id] = { price, quantity, lots, time }`): open or closed at the catch by research R6: (a) a reliable
  price 1 hour old: closed (`#ns.charDB.receipt.open == 0`); (b) a reliable price 25 hours old, no price at all, and
  a fresh price on few lots: each open, recorded at what `Prices.Get` gives; (c) `settings.auctionPrices` off, a
  bound item (`item_bind[id] = 1`), a poor item (`item_quality[id] = 0`): closed. The group: (d) two catches of one
  item in one zone, day and session share a group (`n`, `v`, `t` of the last catch); another zone, another day
  (`advance(86400)`) and another session (a login) each start one; the talent pieces go into `tn`, `tv`. The check:
  (e) a newer reliable price and `ns.Fire("PRICES_CHANGED")` re-price the group to pieces times the new
  `Prices.Get`, up and down, in the total, the zone and the session, `talentWorth` by its pieces, and remove it; a
  second newer price changes nothing; (f) a newer price on few lots, and a newer `ns.db.priceScans[id]` with the old
  price kept (nothing on sale), leave the group open; (g) a price whose time is older than the group's `t` does not
  re-price; (h) 7 days and 1 second after `t` the check removes the group and the sums keep their recorded value,
  even with a newer price arriving in the same check; (i) a group of an earlier session re-priced after a login
  changes the zone and the total, not the running session; (j) a group caught in zone A re-priced while the
  character stands in zone B changes zone A's bucket; (k) the check also runs 2 s after the first
  `PLAYER_ENTERING_WORLD` and on `SETTINGS_CHANGED` of `auctionPrices` / `auctionatorPrices`; with auction prices off
  nothing is re-priced; (l) `Stats.GetVersion()` moves once per check that changed something, and
  `Stats.OpenPieces()` is the sum of the groups' `n`; (m) a price learned while the character was away (US2 scenario
  7): with an open group in the saved tables, write a newer reliable price into `ns.db.prices[id]` before the login;
  2 s after the first `PLAYER_ENTERING_WORLD` the group is re-priced in its zone and the total; (n) no auction
  request (FR-011, FR-023, SC-006): after the catches, the checks and the re-pricings of this file `auction_requests`
  and `auction_queries` of `tests/wow.lua` are still empty
- [X] T017 [P] [US2] Create `tests/catch/receipt_auctionator_test.lua` (after T015; `Auctionator =
  auctionator_api(prices, ages)` set after `load_addon()`): `Prices.Age(id)` is the age when Auctionator's price is
  the one in use for the item, nil for the own source, without a price or without the age function;
  `Prices.IsFresh`: age 0 true, age 1 false, no age function true, auction prices off false; a catch at age 0 is
  closed, at age 7 open with `a == 7`; `Prices.IsNewer(id, since, ageThen)`: age 0 right after an update true; age 7
  still 7 one hour later false; `ageThen` 7, two days later age 1 true (refreshed on another character) and age 9
  false (only grew); `ageThen` nil with a price of age 0 true, of age 3 one day after `since` false; no age function
  true; a nil age with a price false; an open group is re-priced with Auctionator's price on its notice (the stub's
  `RegisterForDBUpdate` callback, then `advance(1)`); a failing call (`error` in the stub) falls back to the own
  source for the session as `tests/catch/prices_auctionator_test.lua` shows
- [X] T018 [P] [US2] Extend `tests/ui/stats_value_test.lua`: with open pieces the Value row's tooltip has a second
  line `Waiting for a fresh auction price (up to 7 days): <n>`; with none the line is absent; the Value cell carries
  no mark in either case

### Implementation for User Story 2

- [X] T019 [US2] In `OneKeyFishing/Catch/Prices.lua` add (contracts/receipt.md, research R4) `Prices.FRESH_SECONDS =
  86400`; a local reader of Auctionator's age (`pcall(API().GetAuctionAgeByItemID, CALLER, itemID)`, `Fail` on an
  error; three results: no function, a number, nil) with `-- VERIFY(V97): Auctionator's age is in whole days, 0 right
  after a search or scan of the item, and grows without one`; `Prices.Age(itemID)` (the age when `select(3,
  Prices.GetAuction(itemID)) == "auctionator"` and the function is there, else nil); `Prices.IsFresh(itemID)` (own:
  `price` not on few lots and `time() - time <= FRESH_SECONDS`; Auctionator: no age function or age 0; false without
  a price or with auction prices off); `Prices.IsNewer(itemID, since, ageThen)` (false when `Prices.GetAuction(itemID)` gives no price: the item has
  none, or auction prices are off; own: not on few lots and `time > since`; Auctionator: no function true; nil age
  false; `ageThen` set: `age < ageThen + math.floor((time() - since) / 86400)`; `ageThen` nil: `age * 86400 <=
  time() - since`)
- [X] T020 [US2] In `OneKeyFishing/Catch/Receipt.lua` extend `private.Record` with research R6 steps 2 to 4 (auction
  prices off, `not ns.Prices.CanAuction(itemID)` or poor quality (`select(3, C_Item.GetItemInfo(itemID)) == 0`):
  closed; `ns.Prices.IsFresh(itemID)`: closed; else open) and the group store: find the entry of
  `ns.charDB.receipt.open` with the same `i`, `z` (`private.ZoneKey()`), `d` (`math.floor(time() / 86400)`) and `s`
  (`ns.charDB.session.started`), or insert one; add the pieces and values to `n`, `v`, `tn`, `tv`; set `t = time()`
  and `a = ns.Prices.Age(itemID)`
- [X] T021 [US2] In `OneKeyFishing/Catch/Receipt.lua` add the check of the open groups (research R7): walk the list
  backwards; a group older than `OPEN_SECONDS` (`time() - t > OPEN_SECONDS`) is removed; else with
  `ns.Prices.IsNewer(i, t, a)` it is re-priced (`newV = n * Prices.Get(i)`, `newTV = tn * Prices.Get(i)`; the
  differences into `worth`, `worthItems[i]`, `talentWorth` of `ns.charDB.stats.total`, of
  `ns.charDB.stats.zones[z]` when it exists, and of `ns.charDB.session` when `session.started == s`) and removed; one
  `private.Changed()` when anything changed. Run it by `C_Timer.After(START_DELAY, ...)` at the session's first
  `PLAYER_ENTERING_WORLD`, on `PRICES_CHANGED`, and on `SETTINGS_CHANGED` with the key `auctionPrices` or
  `auctionatorPrices`
- [X] T022 [US2] Add `Stats.OpenPieces()` to `OneKeyFishing/Catch/Receipt.lua` (the sum of `n` over
  `receipt.open`), and in `OneKeyFishing/UI/StatsFrame.lua` let a row's `tip` be a function: `ShowRowTooltip` calls
  it for the lines; the `value` row's tip returns the text of T012 and, while `ns.Stats.OpenPieces() > 0`, the line
  `L["Waiting for a fresh auction price (up to 7 days): %d"]` formatted with it (white, wrapped like the first)
- [X] T023 [P] [US2] In the ten `OneKeyFishing/Locales/*.lua` files add `"Waiting for a fresh auction price (up to 7
  days): %d"` (enUS the key, nine translations)

**Checkpoint**: T016-T018 pass; a stale price no longer fixes a catch for good.

---

## Phase 5: User Story 3 - My old statistics keep their value (Priority: P1)

**Goal**: the catches recorded before the update are valued once per character, when their items' data has come or
after 30 s; until then the window values them at today's prices.

**Independent Test**: buckets with counts and no sums are valued once; catches made before the run are not valued
twice; a later price change moves nothing.

### Tests for User Story 3 (write first; they fail on 1.8.3)

- [X] T024 [P] [US3] Create `tests/catch/receipt_snapshot_test.lua` (saved tables set before `load_addon()`:
  `OneKeyFishingCharDB.stats` with a total and two zones holding `items` and `talentItems`, no `worth`, no
  `receipt.snapshot`): (a) after `PLAYER_LOGIN` the state is `"pending"` and each bucket has `unpriced` /
  `unpricedTalent` equal to its counts; (b) while pending `Stats.GetValue`, `GetTalentValue` and `GetItemValue`
  follow today's prices for the old pieces; (c) a catch made while pending is recorded in `worth` and not added to
  `unpriced`; (d) with every item known, after the first `PLAYER_ENTERING_WORLD` and `advance(3)` each bucket has
  `worth`, `worthItems`, `talentWorth` for the old pieces at the prices of that moment plus the catch of (c) once,
  no `unpriced` tables, `receipt.snapshot` is a number and `Stats.GetVersion()` moved; (e) after it a price change
  moves no value; (f) an item with `item_info_missing[id] = true` is asked for (`item_load_requests`), the run
  waits, and when the data comes (clear the flag, fire `GET_ITEM_INFO_RECEIVED`) the next look values everything;
  (g) the same item never coming: 30 s after the start the run values what is known and `receipt.missing` lists the
  ID; (h) more than 20 unknown items are asked for 20 per frame step; (i) a character without items anywhere is
  marked done at `PLAYER_LOGIN` with no request and no `unpriced`; (j) a `"pending"` state loaded from the saved
  tables (a logout before the run) is not copied again and the run continues; (k) a done snapshot is never run
  again; (l) the whole run sends no auction request (`auction_requests` and `auction_queries` stay empty)

### Implementation for User Story 3

- [X] T025 [US3] In `OneKeyFishing/Catch/Receipt.lua` at `PLAYER_LOGIN` (after `Stats.lua`'s own handler has made
  the tables) with `ns.charDB.receipt.snapshot == nil`: for the total, every zone and the session, a bucket with a
  non-empty `items` gets `unpriced` (a copy of `items`) and `unpricedTalent` (a copy of `talentItems`, when not
  empty); with at least one such bucket the state becomes `"pending"`, else `time()` (FR-017)
- [X] T026 [US3] In `OneKeyFishing/Catch/Receipt.lua` add the run (research R8): while `"pending"`, `START_DELAY`
  after the session's first `PLAYER_ENTERING_WORLD` collect the unpriced item IDs the client does not know
  (`C_Item.GetItemInfo(id) == nil`), ask for them `DATA_REQUESTS_PER_STEP` per frame step
  (`C_Item.RequestLoadItemDataByID`, `C_Timer.After(0, ...)`), and look again every second; when none is unknown, or
  `SNAPSHOT_WAIT` seconds after the start (`-- VERIFY(V98): the items' data comes within the wait and Auctionator's
  prices are ready`), value each bucket's `unpriced` and `unpricedTalent` by `Prices.Get` into `worth`,
  `worthItems`, `talentWorth`, remove the two tables, write the still unknown IDs into `receipt.missing`, set
  `receipt.snapshot = time()` and call `private.Changed()`

**Checkpoint**: T024 passes; with User Story 1 the value rows are right for old and new catches.

---

## Phase 6: User Story 4 - An item the game does not know yet (Priority: P2)

**Goal**: a catch of an item without data is kept open, the data is asked for, and the catch takes its price when
the data comes.

**Independent Test**: such a catch is open and saved; when the data comes it takes the vendor price and is closed or
left open by the rule of User Story 2; it survives a logout.

### Tests for User Story 4 (write first; they fail on 1.8.3)

- [X] T027 [P] [US4] Create `tests/catch/receipt_unknown_test.lua` (`item_info_missing[id] = true` at the catch):
  (a) the catch is recorded at what `Prices.Get` gives (0 without an auction price), a group with `u` exists and
  the ID is in `item_load_requests`; (b) the data comes (clear the flag, set `item_prices[id]`, fire
  `GET_ITEM_INFO_RECEIVED` with the ID; the same for `ITEM_DATA_LOAD_RESULT`): the sums grow to pieces times the
  vendor price in the three buckets, `u` is dropped, and with auction prices off the group is removed; (c) with
  auction prices on and no fresh price the group stays open without `u` and a newer reliable price re-prices it;
  (d) with a fresh reliable price at that moment the group is removed with that price's value; (e) the saved tables
  loaded again (a login) keep the group and ask for the data again; (f) more than 7 days after its catch the group
  is removed as it is, data or not; (g) an event for another item changes nothing

### Implementation for User Story 4

- [X] T028 [US4] In `OneKeyFishing/Catch/Receipt.lua` put research R6 step 1 first in `private.Record`:
  `C_Item.GetItemInfo(itemID) == nil` makes the catch open with `u = true` and calls
  `C_Item.RequestLoadItemDataByID(itemID)` (`-- VERIFY(V96): an item may have no data at the catch; the request
  brings it and GET_ITEM_INFO_RECEIVED or ITEM_DATA_LOAD_RESULT names it`)
- [X] T029 [US4] In `OneKeyFishing/Catch/Receipt.lua` extend the check: a group with `u` older than `OPEN_SECONDS`
  is removed; one whose item is known now is re-valued (`Prices.Get`, the differences as in T021), loses `u`, and is
  then removed when research R6 steps 2 to 3 close it, else kept with `a = ns.Prices.Age(i)`; one still unknown
  waits. Run the check for the item on `GET_ITEM_INFO_RECEIVED` (itemID, success) and `ITEM_DATA_LOAD_RESULT`
  (itemID, success) when a group with `u` holds that item, and ask for the data of every `u` group again in the
  check that follows the login

**Checkpoint**: T027 passes.

---

## Phase 7: Resets and the report (FR-019, FR-021)

- [X] T030 [P] Create `tests/catch/receipt_reset_test.lua`: `Stats.ResetSession()` leaves the session's `worth`,
  `worthItems`, `talentWorth` empty and the zone, the total and the open groups as they were; a group of the reset
  session re-priced afterwards changes the zone and the total only; `Stats.ResetAll()` empties every sum,
  `receipt.open` and `receipt.missing`, sets `receipt.snapshot` to a number, and a later login copies nothing
- [X] T031 [P] Extend `tests/core/report_sections_test.lua`: the report has a "Catch value" section after "Auction
  prices" with `snapshot: not needed` / `snapshot: pending, <n> items wait for their data` / `snapshot: done <date>`,
  `waiting for item data: <ids>` only when `missing` is not empty, `open: none` or `open: <g> groups, <p> pieces,
  oldest <d> d <h> h`, and `of them unknown items: <n>` only above 0
- [X] T032 In `OneKeyFishing/Catch/Stats.lua` `Stats.ResetAll()` also sets `ns.charDB.receipt = { open = {}, missing
  = {}, snapshot = time() }`; `Stats.ResetSession()` needs no change (a new session bucket; confirm with T030)
- [X] T033 Add `Stats.DescribeReceipt()` to `OneKeyFishing/Catch/Receipt.lua` (research R11; English, `ns.FormatDateTime`
  for the date) and a "Catch value" section to `OneKeyFishing/Core/Debug.lua` right after "Auction prices" that
  prints its lines

**Checkpoint**: T030-T031 pass.

---

## Phase 8: Documents and polish

- [X] T034 [P] Update `docs/architecture/catch-and-stats.md` (`Catch/Stats.lua`: the value is recorded, not computed
  at read time; a new part `Catch/Receipt.lua`: recording, the open groups and their check, the snapshot, the read
  functions; `Catch/Prices.lua`: `IsFresh`, `IsNewer`, `Age`), `docs/architecture/ui.md` (the Top catches value, the
  Value row's tooltip) and `docs/architecture/core.md` (the saved fields of data-model.md, the report's "Catch
  value" section)
- [X] T035 [P] Update `CLAUDE.md`: the module table (`Catch/Stats.lua`, `Catch/Receipt.lua`: statistics; the catch's
  recorded value, spec 035) and a cross-module rule: the value of the character's own catch is asked from
  `Stats.GetValue` / `GetTalentValue` / `GetItemValue`, never computed as a count times `Prices.Get`; the recorded
  sums and the open groups are written only by `Catch/Receipt.lua`; `Stats.private` joins the list of split modules
- [X] T036 [P] Update `CHANGELOG.md` under `[Unreleased]` and the manual `OneKeyFishing/README.md` (FR-020): Value is
  what the catch was worth when it was caught and no longer moves with prices; a catch made with an auction price
  older than a day may change once, within 7 days, at the next scan or Auctionator update; the catches made before
  the update are valued once at the prices of the day of the update; a game restart is needed after the update
- [X] T037 [P] Create `docs/checklists/catch-receipt.md` from the template of `docs/checklists/README.md` with the
  nine steps of quickstart.md (V96 to V98 named at their steps) and add its row to the table of
  `docs/checklists/README.md` (needs: a character with a catch history, an auction house, Auctionator for step 4, a
  second character)
- [X] T038 [P] Update `docs/research/catch-receipt-plan.md` (status: built in spec 035; its decisions already follow
  the spec), `docs/ROADMAP.md` (the item "The catch's value as a receipt" leaves; the "Best catches" and "Price
  sources" items keep their references to spec 035) and `docs/tech-debt.md` (the item "Repeated price lookups while
  Auctionator is in use": `Stats.GetValue` no longer reads the items' prices at a redraw, so only
  `Prices.FormatValue`'s two lookups in "What can be caught here", `Prices.CountSources` and `Prices.Describe` are
  left in it)
- [X] T039 Look for dead code and duplicates left by the change: an unused local in `Catch/Stats.lua`, a locale key
  without a reader (`npm run check` reports them), `Prices.FormatValue` still read by `UI/CatchHere.lua`, two
  walks doing one job in `Catch/Receipt.lua`; make sure every `VERIFY` marker of verification.md is in the code
- [X] T040 Review the result against the spec's FR-001 to FR-023 and the success criteria, and the tests against the
  table of quickstart.md (each row has its test; each new behaviour test fails when its fix is reverted)
- [X] T041 Run `npm run check` and `npm test`; compare with the counts of T001 (one more Lua file, the new test
  files, no test lost)
- [X] T042 Hand `docs/checklists/catch-receipt.md` to the author for the in-game run and record the answers in
  `specs/035-catch-receipt/verification.md` (V96, V97, V98: confirmed or accepted); a marker leaves the code only
  then. The facts about the game confirmed there go into `docs/forever-api.md` (constitution IV): whether an item's
  data can be missing at the catch and how it comes (V96), how soon the data of many items comes after a login
  (V98); what Auctionator's age function does (V97) goes into `docs/architecture/catch-and-stats.md`, beside its
  other API facts

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: none.
- **Foundational (Phase 2)**: after Setup; blocks every story.
- **US1 (Phase 3)**: after Foundational. The MVP of the code.
- **US2 (Phase 4)**: after US1 (it extends `private.Record` and the Value row's tooltip).
- **US3 (Phase 5)**: after US1 (T011's read functions take the unpriced terms); independent of US2.
- **US4 (Phase 6)**: after US2 (the groups and the check).
- **Resets and the report (Phase 7)**: after US2 and US3 (the report shows both); T032 after US3.
- **Documents and polish (Phase 8)**: after every story.

### Within Each User Story

- The tests are written first and fail on 1.8.3.
- `Catch/Prices.lua` (T019) before the receipt's open rule (T020, T021).
- `Catch/Receipt.lua` tasks run in order (one file): T009, T011, T020, T021, T022, T025, T026, T028, T029, T033.
- The locale tasks (T013, T023) can run beside the code of their story.

### Parallel Opportunities

- T006, T007, T008 (three test files) together; T013 beside T009-T012.
- T016, T017, T018 together after T015; T023 beside T019-T022.
- US3 (T024-T026) can be built beside US2 by a second developer, with care for the shared file.
- T030, T031 together; T034 to T038 together.

## Parallel Example: User Story 1

```text
T006 tests/catch/receipt_record_test.lua
T007 tests/catch/receipt_talent_test.lua
T008 tests/ui/stats_value_test.lua
T013 OneKeyFishing/Locales/*.lua
```

## Implementation Strategy

### MVP First

User Story 1 alone fixes the value of new catches, but the catches made before the update would read 0. The smallest
slice a player can use is **US1 + US3**; US2 keeps a stale price from being written down for good, and the author
asked for it in the same release, so the release is US1 to US4.

### Incremental Delivery

1. Phases 1 and 2: the second file, no change of behaviour (`npm test` as before).
2. US1: recorded values; the tests of the old behaviour are updated (T014).
3. US3: the snapshot; from here the window is right for a character with a history.
4. US2, then US4: the open receipt and unknown items.
5. Phase 7, then the documents, the review and the in-game checklist.

## As built (2026-12-02)

What differs from the task texts above:

- **Texts** (T012, T013): the old tooltip key of Value stays as the price rule, and a new key `Each catch keeps the
  price of the moment it was caught.` follows it (research R10); so two keys were added and none removed.
- **The snapshot's "nothing to value" state** is `"none"`, not a time (T025, T030, T032; data-model.md), so the
  report can say `snapshot: not needed`.
- **Tests**: the wait that runs out, the pace of the data requests and a `"pending"` state loaded from the saved
  tables are in `tests/catch/receipt_snapshot_wait_test.lua` (each needs its own login); the character without
  catches is in `receipt_reset_test.lua`. `auctionator_api(prices, ages)` has the age function when `ages` is given
  and lacks it otherwise (T015). The Auctionator tests fire `PRICES_CHANGED` themselves; that its notice becomes that
  message is proven in `tests/catch/prices_update_test.lua` (T017).
- **T014**: `tests/ui/stats_window_test.lua` sets the price before its first catch, and its Auctionator test now
  proves that the open catches take its price once and a later price moves nothing.
- **Review round 1** (2026-12-02): an open group waits for its item's data before a re-pricing; an unknown item's
  `a` is brought back to its catch; the four read functions moved to `Catch/Stats.lua` and `Record` is guarded, so
  nothing breaks when `Receipt.lua` is not loaded yet; `Stats.OpenPieces()` counts only what a price can still
  reach; `FRESH_SECONDS` is a local of the price-age section. Tests: `receipt_unloaded_test.lua`,
  `receipt_missing_file_test.lua`, and cases in `receipt_auctionator_test.lua`, `receipt_open_test.lua`,
  `receipt_unknown_test.lua`.
- **Review round 2** (2026-12-02): "Reset all" without `Receipt.lua` leaves the snapshot state nil; an open group
  also keeps Auctionator's price of its catch (`p`), and a changed price is a newer one (`Prices.IsNewer` takes
  `priceThen`, `Prices.Age` returns the age and the price); an unknown item's group is closed when the price it is
  valued at is already newer than its catch, and keeps the `a` of its catch (the back-dating of round 1 is gone); a
  later catch joins the group of its key whether the item is known by then or not.
- **Review round 3** (2026-12-02): `Prices.Age` gives the price 0 when Auctionator is in use without a price for
  the item, so any price it gets later is a newer one; whether an item's data is there is asked with
  `C_Item.IsItemDataCachedByID` (no request), so the snapshot's pace holds; an unknown item's group waits for its
  data also past its 7 days and is closed as it is only when the game answers that the data cannot be loaded; the
  Auctionator rule in `CLAUDE.md` names the age and price kept with an open catch.
- **Review round 4** (2026-12-02): past its 7 days an unknown item's group gives the data 30 s of the session
  (`DATA_WAIT`, the constant the snapshot uses, renamed from `SNAPSHOT_WAIT`) and is then closed as it is, so none
  stays for good (the game's "cannot be loaded" answer is no longer read); Auctionator's age and price stay with an
  open catch "until it is closed", as the rule now says. Not changed, by decision: a return to an older version is
  not supported and `DB_SCHEMA` stays 1 (spec.md, edge cases).
- **Review round 5** (2026-12-02): Auctionator's price is fresh at age 0 or 1 (it files a price under the day its
  code loaded, so a price of minutes ago reads age 1 after midnight), with the same day of slack for a catch made
  while its prices were not in use; a failing age call no longer switches Auctionator off (logged once, then the
  function counts as missing); the stale sentence about `GetTalentValue` in `catch-and-stats.md` is corrected.
- **Final review** (2026-12-02): the snapshot no longer writes an item down without its vendor price when its data
  has not come within 30 s: those old pieces stay apart, read at today's prices, and are valued when the data comes
  (its event, or a later login; asked for again at each login); the report line is `waiting for item data`. The
  data requests of the snapshot and of the waiting items share one paced helper (`AskPaced`).
- **Review of the final fix** (2026-12-02): the catch handler counts every item before any is valued, and values
  each through `ns.Safe`; a known catch that joins a group waiting for the item's data values that group at once; a
  session starts at least a second after the one before it; the last wait of an unknown item is checked a second
  after its 30 s; the item data handler does nothing before the saved data exists; the report asks for a game
  restart when `Receipt.lua` is not loaded. Tests: `receipt_robust_test.lua`, `receipt_missing_file_test.lua`.
- **Second review of the final fix** (2026-12-02): the check runs only from the login's own run on; the two item
  cache calls are guarded as the other modules do; the timers and the steps of the login's run go through
  `ns.Safe`, each on its own; a catch of a known item first lets the check value its earlier catches that waited
  for the data (this replaces the in-place valuing of the round before). Tests: `receipt_early_test.lua`, cases in
  `receipt_robust_test.lua`.
- **Third review of the final fix** (2026-12-02): a catch calls the check for an item's waiting catches only
  after the login's run; without a working Auctionator age function the same price is no newer one (open catches no
  longer all close when it fails); `Stats.lua` reads every piece at today's prices only while `Receipt.lua` is not
  loaded, so a nil state never counts a catch twice; the paced data requests go through `ns.Safe`; the manual names
  the one catch that changes with auction prices off (an item the client does not know yet). Not changed, as the
  spec accepts it (edge cases, "its 7 days still run"): a price that came inside the 7 days while the item's data
  was not loaded, with the player gone before the data came, is missed.
- **Fourth review of the final fix** (2026-12-02): one finding, a difference between the code and research R4 for a
  catch made while Auctionator's prices were not in use; the code's day of slack (round 5) is the intended rule,
  and R4 and the spec now say so. No code change.
- **T042** done 2026-12-03: the checklist's steps 1 to 3 and 9 passed in game, step 4 in part; V98 confirmed, V97
  confirmed in part (the age past midnight accepted), V96 accepted; steps 5 to 8 left to the tests. No problem
  found, no code change; the three markers are gone.

## Notes

- One commit for the feature when the author asks (no commit or push without the author's word).
- A new file in the TOC: the game must be restarted after the update, a `/reload` is not enough (the changelog says
  so, T036).
- Nothing of the receipt is shared: the catch database, the exchange and the harvest are not touched.
