---

description: "Task list for spec 036: Best catches and the compact statistics window"
---

# Tasks: Best Catches and the Compact Statistics Window

**Input**: `specs/036-stats-window/` (spec with the clarifications of 2026-12-07, plan, research R1-R17, data-model,
contracts/stats-window.md, quickstart, verification V105-V106) and the pre-spec plan
`docs/research/best-catches-plan.md` (B1-B11, W1-W13)

**Tests**: included (CLAUDE.md, constitution V: a change of logic that runs without the game gets a test; each new
behaviour test fails on the code of 1.8.4). Tests run in fengari (Lua 5.3); the addon stays free of 5.1/5.3
differences.

**Paths**: addon files under `OneKeyFishing/`, tests under `tests/<area>/`, documents in the repository root.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**: US1 the list shows the best things I caught, US2 the list uses the window's room, US3 a small window
  with my session while I fish, US4 the compact window comes and goes with fishing mode

## Architecture rules for this change (CLAUDE.md, constitution I to VI)

- **The ranking is layer 2**: `Catalog/BestCatches.lua` (`ns.BestCatches`, new, in the TOC right after
  `Catalog\BestPlaces.lua`) reads `ns.Stats` (layer 1) and `ns.Catalog` (layer 2) and names no UI module. The frames
  stay in `UI/`: the list in `UI/StatsFrame.lua`, the compact content in `UI/StatsCompact.lua` (new, in the TOC right
  before `UI\StatsFrame.lua`). `npm run check` enforces the layers (research R1, R9).
- **The saved keys** (data-model.md, verbatim): `settings.bestCatchesOrder` `"quality"` | `"price"` | `"rarity"`,
  default `"quality"`, "Written by `BestCatches.SetOrder` only (fires `SETTINGS_CHANGED("bestCatchesOrder")`)",
  "another value reads as the default"; `settings.bestCatchesBucket` `"total"` | `"session"`, default `"total"`, by
  `BestCatches.SetBucket` only (`SETTINGS_CHANGED("bestCatchesBucket")`); `settings.compactWithMode` boolean, default
  `true`, by the main settings page's checkbox (`SETTINGS_CHANGED("compactWithMode")`); `statsFolded` boolean, default
  `false`, "the player's fold or unfold only (the fold button, a named tab)"; `statsPos` `{ "TOPLEFT", "BOTTOMLEFT",
  left, top }` or nil, "a place of another shape reads as none". All account-wide (`OneKeyFishingDB`); nothing in the
  character's DB; no `DB_SCHEMA` bump, no migration (`ApplyDefaults` fills them).
- **Session-only state** (`UI/StatsFrame.lua`, not saved): `folded` (the view shown now), `openedByMode` ("fishing
  mode opened the window and the player has not unfolded it since"), the icon row's offset ("0 when the compact view
  shows; clamped to the row's range at each redraw").
- **The value of the own catch** comes from `Stats.GetItemValue(bucket, itemID)` (spec 035, CLAUDE.md); the price per
  piece is that over `bucket.items[itemID]`; never a count times `Prices.Get`.
- **Game data by ID**: quality from `C_Item.GetItemQualityByID(itemID)` (0 = Poor: left out; nil: not known yet), the
  name from `C_Item.GetItemNameByID(itemID)` for ties only, compared with `ns.CompareText`.
- **The catalog is read only under Rarity** (`Catalog.State(Catalog.DefaultFilter())`, `Catalog.BestChance`,
  `Catalog.GetVersion()`): the other orders never start or step its index (research R4, R5).
- **Nothing protected**: frames shown, hidden, resized and moved, `UISpecialFrames` edited, in or out of a fight; the
  addon's own menus only (`ns.OpenRadioMenu`, spec 029); Shift-click through `ns.LinkItemClick` (spec 037).
- **Texts** (contracts/stats-window.md): new `L["Best catches (all time)"]`, `L["Best catches (this session)"]`,
  `L["Quality"]`, `L["Rarity"]`, `L["Nothing caught this session yet."]`, `L["Pieces caught: %d"]`, `L["Value when
  caught: %s"]`, `L["Per piece: %s"]`, `L["Fold to the session"]`, `L["Unfold the window"]`, `L["Open the compact
  statistics with fishing mode"]`, nine translations each in the same change as their use; `L["Top catches (all
  time)"]` leaves all ten locale files. Reused: `"Sort: %s"`, `"Price"`, `"All time"`, `"Session"`, `"Time fishing"`,
  `"Catches"`, `"Value"`, `"Gold per hour"`, `"You have not caught anything yet."`, `"Counting the catch..."`. No
  `L[...]` while the files load (texts are looked up in functions and in `Create`).
- **No new message**; `SETTINGS_CHANGED` gets three keys; the UI listens to `MODE_CHANGED`.
- **VERIFY markers**: `-- VERIFY(V105): <what>` where the fold takes the window's name out of `UISpecialFrames`
  (`UI/StatsFrame.lua`); `-- VERIFY(V106): <what>` where the compact size is set and where the arrow textures are set
  (`UI/StatsFrame.lua`, `UI/StatsCompact.lua`) (verification.md).
- **Two new files**: the game must be restarted after the update, a `/reload` is not enough.

---

## Phase 1: Setup

- [X] T001 Run `npm run check` and `npm test` on `036-stats-window` before any code change and note the counts (Lua
  files, declared globals, tests passed) for T043

---

## Phase 2: Foundational (saved keys, files, test stubs)

**Purpose**: the five saved keys, the two new files in the TOC, the stubs the window tests need; no change of
behaviour yet.

**⚠️ CRITICAL**: no user story work begins before this phase is done.

- [X] T002 In `OneKeyFishing/Core/Core.lua` add to the account defaults: in `settings`, after `catalogSort`,
  `bestCatchesOrder = "quality"` and `bestCatchesBucket = "total"` with a comment ("the Best catches list's order and
  bucket (spec 036); written only by BestCatches.SetOrder / SetBucket") and, after `sessionTimer`, `compactWithMode =
  true` ("Open the compact statistics with fishing mode", spec 036); at the top level, after `statsTab`, `statsFolded
  = false` ("the statistics window folded by the player, spec 036") and `statsPos = nil` ("{ point, relativePoint, x,
  y } of the statistics window's top left corner; nil: the default place")
- [X] T003 Create `OneKeyFishing/Catalog/BestCatches.lua` with its header comment (the Best catches list's rule:
  orders, buckets, the choices; research R1-R5; layer 2, no frame), `local _, ns = ...`, `local L = ns.L`,
  `local BestCatches = {}`, `ns.BestCatches = BestCatches`; and `OneKeyFishing/UI/StatsCompact.lua` with its header
  comment (the compact view's content inside the statistics window; research R9-R11), `local StatsCompact = {}`,
  `ns.StatsCompact = StatsCompact`
- [X] T004 In `OneKeyFishing/OneKeyFishing.toc` add `Catalog\BestCatches.lua` on the line after `Catalog\BestPlaces.lua`
  and `UI\StatsCompact.lua` on the line before `UI\StatsFrame.lua`; check that `tools/addon.mjs` (the layer rule, the
  packaged files) and `load_addon` in `tests/wow.lua` pick both up from the TOC
- [X] T005 [P] In `tests/wow.lua` add what the window tests need: `Frame:GetLeft()` / `Frame:GetTop()` (and
  `GetWidth` / `GetHeight` if missing) computed from a `TOPLEFT` / `BOTTOMLEFT` anchor on `UIParent` or a `TOP` /
  `CENTER` one, nil without a point; a settable `UIParent` size (`ui_parent_size = { 1920, 1080 }`, read by
  `UIParent:GetWidth()` / `GetHeight()`); `Frame:EnableMouseWheel(on)` recorded; and document each in the header list

**Checkpoint**: `npm run check` and `npm test` pass with the counts of T001 (two more Lua files).

---

## Phase 3: User Story 1 - The list shows the best things I caught (Priority: P1) 🎯 MVP

**Goal**: "Top catches (all time)" becomes "Best catches" with three orders and two buckets, no junk, both choices
remembered for the account.

**Independent Test**: on a character with a long catch history, switch the three orders and the two buckets: the top
lines follow each rule, no junk shows (spec, story 1).

### Tests for User Story 1 (write first; they fail on 1.8.4)

- [X] T006 [P] [US1] Create `tests/catalog/best_catches_orders_test.lua` (pattern of `tests/catch/stats_talent_test.lua`:
  `load_addon()`, `item_prices`, `item_qualities`, `fish_cast`): (a) Quality: a quality-3 item caught once above a
  quality-1 fish caught 600 times; inside one quality the higher price per piece first; an item whose
  `item_qualities` reads nil after every known one; (b) Price: a 5 g item caught once above a 2 c fish caught 1000
  times, and its row's `perPiece` is 5 g, not the fish's sum; (c) junk (quality 0) is in no order and no bucket; a
  quest item and a container (quality 1, kinds of `GameData.FishedQuestItems` / `FishedContainers`) are; (d) ties of
  quality and price by name, then by item ID; (e) a Luremaster extra counts as a piece (the setup of
  `stats_talent_test.lua`): `count` is `bucket.items[id]`; (f) `value` is `Stats.GetItemValue`: a price change after
  the catch does not move it; (g) the Session bucket after `Stats.ResetSession()` gives no rows, All time keeps them;
  (h) `List` sends no auction request and fires no message
- [X] T007 [P] [US1] Create `tests/catalog/best_catches_building_test.lua` (catalog data as `tests/catalog/sort_test.lua`
  builds it, `catch_cell` and the index steps): (a) Rarity with the default index not built: state `"building"` and
  the rows in the Quality order; (b) once built (`advance`): `"ready"`, reliable chances lower first, then the
  little-data items lower first, then the items with no place in the index; ties by name, then ID; (c) under Quality
  and Price, `Catalog.State` and `Catalog.BestChance` are never called (wrap them to count; nothing is asserted about
  the index's own state, which the catalog's timer after the login starts by itself); (d)
  `Catalog.BestChance(itemID)` returns the chance, little-data flag and players of the item's first place in
  `PlaceBefore` order (for an item with a camp bonus tag, the chance with the bonus), nil for an item without a place
  and while the index is not built
- [X] T008 [P] [US1] Create `tests/catalog/best_catches_settings_test.lua`: the defaults `"quality"` / `"total"`;
  `SetOrder("price")` saves it and fires `SETTINGS_CHANGED("bestCatchesOrder")` once; the same value again, an unknown
  value and nil change nothing and fire nothing; `SetBucket` likewise with `"bestCatchesBucket"`; a saved unknown value
  (`settings.bestCatchesOrder = "count"`) reads as the default; after `login_with` of the saved `OneKeyFishingDB` and
  no character DB (another character) both choices read as saved (FR-010, SC-005)
- [X] T009 [P] [US1] Create `tests/ui/stats_best_list_test.lua` (pattern of `tests/ui/stats_value_test.lua`): (a) the
  header reads "Best catches (all time)", "Best catches (this session)" after `SetBucket("session")` and the next tick;
  (b) the order button reads "Sort: Quality" and opens the addon's radio menu (`ns.MenuEntries()`) with Quality, Price,
  Rarity, Quality marked; a click on Price calls the setter, the button and the list follow at the next tick; the
  bucket button likewise with All time, Session; (c) the right column: the price per piece under Quality and Price,
  "-" for an item with a recorded value of 0, `Catalog.ChanceText` under Rarity ("Little data" for an item without a
  place); (d) a line's tooltip holds the item's tooltip and "Pieces caught: N", "Value when caught: X", "Per piece:
  Y"; (e) Shift-click on a line gives the item's link (as `tests/ui/item_links_test.lua` does); (f) the grey lines:
  "Nothing caught this session yet." (Session, empty, and Session with one junk item only), "You have not caught
  anything yet." (All time, empty),
  "Counting the catch..." (Rarity before the index), and the list by itself at the tick after the index is ready; (g)
  `SETTINGS_CHANGED` from another view redraws the open list; (h) with `in_combat = true` the two buttons open their
  menus, a click on a choice calls the setter and the list redraws, and `take_errors()` empty (FR-026)
- [X] T010 [US1] Update the tests that read the old list: `tests/ui/stats_value_test.lua` (a line's value is now the
  price per piece; the all-time sum is in the tooltip), `tests/ui/stats_window_test.lua` (lines 6 to 8 at
  `itemLines`; the order is no longer by count), `tests/ui/item_links_test.lua` (the first line is the best item, not
  the most caught); keep what each proved, under the new rule

### Implementation for User Story 1

- [X] T011 [US1] In `OneKeyFishing/Catalog/Catalog.lua` add `Catalog.BestChance(itemID)` (contracts: "`chance,
  littleData, players` of the item's first place (`PlaceBefore` order) in the default filter's index as it stands, or
  nil when the index has none for the item or is not built; starts and steps nothing"): read the default index from
  the `indexes` table by `DEFAULT_KEY` without `Freshen` (nil unless its `state` is `"ready"`), `places =
  index.items[itemID]`, and return `places[1].chance`, `places[1].littleData`, `places[1].players` (the numbers
  `SortedItems` gives the catalog's rows)
- [X] T012 [US1] In `OneKeyFishing/Catalog/BestCatches.lua` add the choices: `BestCatches.ORDERS = { "quality",
  "price", "rarity" }`, `BUCKETS = { "total", "session" }`, `GetOrder()`, `SetOrder(order)`, `GetBucket()`,
  `SetBucket(bucket)` (the pattern of `Catalog.GetSort` / `SetSort`: a known value that differs is saved in
  `ns.db.settings` and fires `SETTINGS_CHANGED` with the key; anything else does nothing; an unknown saved value reads
  as the default); `OrderText(order)` ("Quality", "Price", "Rarity"), `BucketText(bucket)` ("All time", "Session"),
  `Title(bucket)` ("Best catches (all time)", "Best catches (this session)"), each looked up when called;
  `Bucket(bucket)` (`ns.Stats.GetTotal()` or `ns.Stats.GetSession()`)
- [X] T013 [US1] In `OneKeyFishing/Catalog/BestCatches.lua` add `BestCatches.List(bucket, order)` (research R3, R5;
  data-model "a Best catches row"): one row per `bucket.items` key with `count > 0` and a quality other than 0:
  `{ itemID, count, value = ns.Stats.GetItemValue(bucket, itemID), perPiece = value / count, quality, name }`; under
  `"rarity"` with `ns.Catalog.State(ns.Catalog.DefaultFilter()) == "ready"` also `chance, littleData, players` from
  `Catalog.BestChance`; keys computed once per row, then `table.sort` by the order: Quality (known quality higher
  first, nil last; then `perPiece` higher first), Price (`perPiece` higher first), Rarity (group 1 reliable, group 2
  little data, group 3 no place; inside 1 and 2 the lower chance first); every tie by name (`ns.CompareText`, a
  missing name after the named ones), then by item ID; returns `rows, state` with state `"building"` only under
  Rarity while the index is not ready (the rows then sorted as Quality), else `"ready"`
- [X] T014 [US1] In `OneKeyFishing/UI/StatsFrame.lua` replace "Top catches": the header text from
  `ns.BestCatches.Title(ns.BestCatches.GetBucket())`; two buttons right of it (`ns.CreateButton`, the right one at the
  page's right margin): the order's, `(L["Sort: %s"]):format(BestCatches.OrderText(order))`, and the bucket's,
  `BestCatches.BucketText(bucket)`, each opening `ns.OpenRadioMenu(owner, choices, isSelected, setter, name)` with the
  choices from `ORDERS` / `BUCKETS` (pattern of `UI/CatalogTab.lua`'s sort button); the header and the buttons set
  their texts in `Refresh`
- [X] T015 [US1] In `OneKeyFishing/UI/StatsFrame.lua` fill the lines from `ns.BestCatches.List(BestCatches.Bucket(b),
  order)`: icon, name, `x<count>`, the right column (`ns.FormatMoney(perPiece)` under Quality and Price, "-" for a
  value of 0; `ns.Catalog.ChanceText(chance, littleData, players)` under Rarity); a line keeps `itemID` and its row;
  with no rows one grey line in the first line's name ("Nothing caught this session yet." for Session, "You have not
  caught anything yet." for All time); with state `"building"` one grey line "Counting the catch..." and no rows
- [X] T016 [US1] In `OneKeyFishing/UI/StatsFrame.lua` the line's tooltip: `ns.ShowItemTooltip(line, itemID, true)`,
  then `(L["Pieces caught: %d"]):format(count)`, `(L["Value when caught: %s"]):format(ns.FormatMoney(value))`,
  `(L["Per piece: %s"]):format(ns.FormatMoney(perPiece))`, then `GameTooltip:Show()`; Shift-click stays
  `ns.LinkItemClick`
- [X] T017 [US1] In `OneKeyFishing/UI/StatsFrame.lua` the redraws: `TickStatistics` also refreshes when the order is
  Rarity and `ns.Catalog.GetVersion()` moved since the last refresh (the catalog is not read under the other orders);
  `SETTINGS_CHANGED` already marks the window dirty (check the two new keys reach `MarkDirty`); `GET_ITEM_INFO_RECEIVED`
  keeps marking it for a caught item (a quality that arrives re-sorts)
- [X] T018 [US1] Add the US1 texts to `OneKeyFishing/Locales/enUS.lua` ("Best catches (all time)", "Best catches (this
  session)", "Quality", "Rarity", "Nothing caught this session yet.", "Pieces caught: %d", "Value when caught: %s",
  "Per piece: %s") with their translations in the nine files `deDE`, `esES`, `esMX`, `frFR`, `koKR`, `ptBR`, `ukUA`,
  `zhCN`, `zhTW` (the terms of `docs/languages.md`: the catalog's "Chance", "Price", the table's "Session", "All time");
  remove "Top catches (all time)" from all ten

**Checkpoint**: T006-T010 pass; `npm run check` reports no unused key and no missing translation.

---

## Phase 4: User Story 2 - The list uses the window's room (Priority: P1)

**Goal**: the list takes every line between the table and Zones; Zones keep their place and 5 lines.

**Independent Test**: with and without the camp bonus and Luremaster rows, count the lines: the list ends above
Zones, Zones keep 5 lines above the bottom buttons (spec, story 2).

### Tests for User Story 2 (write first; they fail on 1.8.4)

- [X] T019 [US2] Rewrite the line counts of `tests/ui/stats_layout_test.lua`: (a) with every optional row shown 5
  lines and the Zones header at its place of 1.8.4; (b) each hidden row adds a line: 7 with the two camp rows hidden,
  9 with all four hidden (`MAX_LIST_LINES`), and the Zones header does not move; (c) no shown line's top is below the
  Zones header's top minus a line; (d) with the Scan button wrapped (`string_widths` as `tests/ui/stats_buttons_test.lua`
  does) the list and Zones keep their places; (e) fewer items than lines: the rest stay empty, Zones in place; (f)
  `StatsFrame.ListLines(listTop, zonesTop)` for the three cases and its floor of 5; (g) 9 equals the lines the rows'
  count gives with every optional row hidden (a test that fails when a row is added to `ROWS` without a look at it)

### Implementation for User Story 2

- [X] T020 [US2] In `OneKeyFishing/UI/StatsFrame.lua` give Zones a fixed place (`ZONES_Y`, today's header place with
  every optional row shown, a named constant with its derivation in a comment) and add `StatsFrame.ListLines(listTop,
  zonesTop)` = `max(5, floor((listTop - zonesTop - 12) / LINE_HEIGHT) - 1)` (research R6); `Layout` places the header
  row and sets `f.listCount = ListLines(...)` from where the table ended; create `MAX_LIST_LINES = 9` lines; remove
  `TOP_ITEMS`, `MAX_TOP_ITEMS`, `f.topCount` and update the comments that name them (the file's head, `Layout`,
  `HEIGHT`)

**Checkpoint**: T019 passes, and T006-T010 still pass.

---

## Phase 5: User Story 3 - A small window with my session while I fish (Priority: P1)

**Goal**: one click folds the window in place into the session's four numbers and its items as icons; the state and
the place are kept for the account; Escape leaves the compact view.

**Independent Test**: open the statistics, fold, fish a few casts: the numbers and icons follow; unfold: the full
window comes back on its tab (spec, story 3).

### Tests for User Story 3 (write first; they fail on 1.8.4)

- [X] T021 [P] [US3] Create `tests/ui/stats_compact_fold_test.lua`: (a) the fold button is on the window (not a page) and
  shown on each of the four tabs; a click folds: the pages and tabs hidden, the title "Session", the compact content
  shown, the window's `GetLeft` / `GetTop` unchanged; a second click unfolds to the tab that was open; (b) the compact
  width is 420 in English and at most three quarters of the full width, the height at most a quarter of 736; (c) the
  four numbers: fishing time, catches, `Stats.GetValue(session)`, the per-hour value ("-" under a minute) follow
  `fish_cast`, a miss, `advance(1)` while the timer runs, a price change (`PRICES_CHANGED`) and "Reset session"; (d) the
  icons follow the Best catches order of `List(session, order)` and a change of the order; the count on an icon, "12k"
  for 12345; no junk; (e) with nothing caught this session, and with a session of one junk item (quality 0) only, one
  grey line "Nothing caught this session yet."; (f) with 14 items: 10 or 11 icons shown, the left arrow hidden and the
  right one shown; a wheel step (`OnMouseWheel(-1)`) and a right-arrow click move by one icon; at the end the right
  arrow hides; a new catch keeps the offset; fold, unfold, fold: the offset is 0; (g) an icon's tooltip holds the item's
  tooltip, "Pieces caught: N" and "Value when caught: X" of the session; Shift-click gives the link; (h) a label made
  long by `string_widths` widens the window so that no label is cut; (i) a catch is on the compact view at the next tick
  (SC-004); (j) with `in_combat = true`: fold, unfold, a wheel step, both arrows and the close button work, and
  `take_errors()` empty (FR-026)
- [X] T022 [P] [US3] Create `tests/ui/stats_compact_saved_test.lua`: (a) fold, drag (`OnDragStart` / `OnDragStop`
  with the stub's place) and `login_with` the saved tables as a `/reload`, as a login and with no character DB
  (another character): `Toggle` opens folded at the dragged place; (b) `Toggle` opens in `db.statsFolded`'s state and
  hides a shown window; (c) `OpenStats`, `OpenCatalog()`, `OpenBest()` on a folded window unfold it on that tab and
  set `statsFolded = false`; the same with the window closed and `statsFolded = true` (the minimap menu's entry, `/okf
  best`): `OpenCatalog()` shows the full window on the catalog's tab, never the compact view first, and
  `statsFolded` reads false; (d) the window's name leaves `UISpecialFrames` when it folds and is in it exactly once
  after an unfold (fold and unfold three times); (e) `StatsFrame.OnScreen` moves a rectangle that sticks out at the
  bottom, the right, the top and the left back onto a 1920 x 1080 screen and leaves one inside as it is; (f) a saved
  place below the screen (`statsPos` with a negative top) is brought back at the window's creation and saved again;
  an unfold near the bottom moves the full window up onto the screen; (g) `statsPos` of another shape
  (`{ "NOWHERE", 1 }`) reads as the default place

### Implementation for User Story 3

- [X] T023 [US3] In `OneKeyFishing/UI/StatsCompact.lua` add `StatsCompact.Create(window)`: a content frame on the
  window, hidden; four columns, each a label (`GameFontNormalSmall`: "Time fishing", "Catches", "Value", "Gold per
  hour") over its number (`GameFontHighlight`), right under the title bar; the icon row under them: icon buttons of 30
  px, 4 px apart, each with the count at its bottom right (`NumberFontNormal`), and a 14 px arrow at each end; the
  grey line (`GameFontDisable`) in the row's place; icons and arrows pass a drag on to the window (as the table's
  label frames do); `StatsCompact.Width()` = 420 or the width four of the widest label (`GetUnboundedStringWidth`)
  plus padding need (research R10); store the window and the parts on the module
- [X] T024 [US3] In `OneKeyFishing/UI/StatsCompact.lua` add `StatsCompact.Refresh(rows)` (the four numbers from
  `Stats.GetSession()`, `Stats.GetLiveTime()`, `Stats.GetValue`, the per-hour rule of `UI/StatsFrame.lua`; the icons
  from `rows`, the count up to 9999 as is, above in thousands `"%dk"`; with no rows the grey line "Nothing caught this
  session yet."), `StatsCompact.Tick(liveMode)` (the fishing time and the per-hour value only), `StatsCompact.Scroll(
  steps)` (offset clamped to `0 .. max(0, #rows - shown)`, arrows shown only while there is more on their side),
  `StatsCompact.ResetScroll()`; the icon's `OnEnter` (`ns.ShowItemTooltip(icon, itemID, true)`, "Pieces caught: %d",
  "Value when caught: %s", `GameTooltip:Show()`), `OnLeave`, `OnMouseUp` (`ns.LinkItemClick`); the row's
  `EnableMouseWheel(true)` and `OnMouseWheel(delta)` = `Scroll(-delta)`; the arrows' textures
  (`Interface\Buttons\UI-ScrollBar-ScrollUpButton-Up` / `-Down` turned by `SetRotation` for left and right) with
  `-- VERIFY(V106): <what>`
- [X] T025 [US3] In `OneKeyFishing/UI/StatsFrame.lua` add the fold button in `Create`: a small button on the window at
  the close button's left (the template's `CloseButton` or the fallback one of `ns.SetupWindow`), the scroll bar's
  down arrow texture when full and the up arrow when folded (`-- VERIFY(V106): <what>`), its tooltip "Fold to the
  session" or "Unfold the window"; its click calls `StatsFrame.Fold(not folded)`; keep the title font string on the
  window (`f.title`)
- [X] T026 [US3] In `OneKeyFishing/UI/StatsFrame.lua` add the views (data-model "The window's states"): a local
  `ShowView(folded)` that turns the default place into a top left one (`GetLeft` / `GetTop`, as `StopMoving` does),
  then for folded: hides the pages and `f.Tabs`, sets the title to "Session", the size to `StatsCompact.Width()` x the
  compact height (`-- VERIFY(V106): <what>`), shows the compact content, resets its scroll, takes the window's global
  name out of `UISpecialFrames` (`-- VERIFY(V105): <what>`); for full: hides the compact content, shows the tabs, the
  title "OneKeyFishing - Statistics", the width of today and `LayoutButtons`' height, `SelectTab(ns.db.statsTab)`, puts
  the name back into `UISpecialFrames` once; then keeps the window on the screen (T028); `StatsFrame.Fold(folded)` (the
  player's: writes `ns.db.statsFolded`, clears `openedByMode` on unfold, calls `ShowView`) and `StatsFrame.IsFolded()`
- [X] T027 [US3] In `OneKeyFishing/UI/StatsFrame.lua` route the opens and the redraws: `Toggle` shows a hidden window
  in `ns.db.statsFolded`'s view; `Open(key)` (behind `OpenStats`, `OpenCatalog`, `OpenBest`) on a folded window, or on a
  closed one saved folded, calls `StatsFrame.Fold(false)` before it shows the window (FR-020a); `OnShow` selects the
  view; `OnHide` clears `openedByMode`; `StatsFrame.Tick` runs the compact view while folded: a full redraw
  (`StatsCompact.Refresh(BestCatches.List(session, order))`) when the statistics' version, the dirty mark or, under
  Rarity, the catalog's version moved, else `StatsCompact.Tick`; the page ticks only while full
- [X] T028 [US3] In `OneKeyFishing/UI/StatsFrame.lua` the place: `StatsFrame.OnScreen(left, top, width, height,
  screenWidth, screenHeight)` (pure, research R12; the screen is `UIParent:GetWidth()` / `GetHeight()`); `Create`
  places the window with `ns.PlaceFrame(f, ns.db.statsPos, default)` (the default: `TOP` on `CENTER`, `0, HEIGHT / 2`,
  as today), `StopMoving` saves `{ "TOPLEFT", "BOTTOMLEFT", left, top }` in `ns.db.statsPos`; after `Create` and after
  each `ShowView` a window off the screen is moved back on and its place saved
- [X] T029 [US3] Add "Fold to the session" and "Unfold the window" to `OneKeyFishing/Locales/enUS.lua` with their nine
  translations

**Checkpoint**: T021-T022 pass, and the tests of US1 and US2.

---

## Phase 6: User Story 4 - The compact window comes and goes with fishing mode (Priority: P2)

**Goal**: entering fishing mode opens the compact view of a closed window; leaving closes only what it opened and the
player did not unfold; a switch on the main settings page, on by default.

**Independent Test**: with the window closed, enter fishing mode: the compact view opens; leave it: it closes; open
or unfold it by hand: it stays; switch off: nothing opens (spec, story 4).

### Tests for User Story 4 (write first; they fail on 1.8.4)

- [X] T030 [P] [US4] Create `tests/ui/stats_compact_mode_test.lua`: (a) `settings.compactWithMode` is true by default;
  (b) `MODE_CHANGED(true)` with the window closed opens it folded and leaves `statsFolded` false; `MODE_CHANGED(false)`
  hides it; the next `Toggle` opens it full; (c) a window the player opened (full or folded) before
  `MODE_CHANGED(true)` stays after `MODE_CHANGED(false)`; (d) unfolded by the button, or by `OpenCatalog()`, after the
  mode opened it: it stays; (e) closed by the player while fishing: `MODE_CHANGED(false)` changes nothing, the next
  `MODE_CHANGED(true)` opens it again; (f) a second `MODE_CHANGED(true)` while it is open opens nothing more and
  keeps it the mode's; (g) the resume after a `/reload` (`login_with` with `resumeMode` set, `isReloadingUi`, as
  `tests/fishing/` resume tests do) opens it folded; (h) with the switch off neither message opens or closes it; (i)
  (b) with `InCombatLockdown` true raises no error and logs no blocked action
- [X] T031 [P] [US4] Create `tests/ui/settings_main_test.lua`: the main settings page has the checkbox "Open the
  compact statistics with fishing mode" in the second column right after "Show session fishing time under the
  indicator", checked by default; a click writes `settings.compactWithMode = false` and fires
  `SETTINGS_CHANGED("compactWithMode")`

### Implementation for User Story 4

- [X] T032 [US4] In `OneKeyFishing/UI/StatsFrame.lua` listen to `MODE_CHANGED` (research R14): on true with
  `ns.db.settings.compactWithMode` and the window not shown, create it if needed, show it in the folded view without
  writing `statsFolded`, set `openedByMode`; on false with `openedByMode` and the window shown, hide it; a comment
  that the exit after a fight fires when the fight is over and that a plain frame may hide in a fight
- [X] T033 [US4] In `OneKeyFishing/UI/Settings.lua` add `{ key = "compactWithMode", label = L["Open the compact
  statistics with fishing mode"] }` to `Toggles()` right after `sessionTimer`; add the text to
  `OneKeyFishing/Locales/enUS.lua` with its nine translations

**Checkpoint**: T030-T031 pass, and every earlier test.

---

## Phase 7: Documents and polish

- [X] T034 [P] Update `docs/architecture/catalog.md` (a part for `Catalog/BestCatches.lua`: the choices and setters,
  `List`'s orders and states, the catalog read only under Rarity; `Catalog.BestChance`), `docs/architecture/ui.md` (the
  statistics tab's Best catches list, its controls and lines, Zones' fixed place and `ListLines`; the compact view,
  `UI/StatsCompact.lua`, the window's states, Escape, the saved place, fishing mode; replace the "Top catches" text at
  its lines 81-95 and 182) and `docs/architecture/core.md` (the five saved keys)
- [X] T035 [P] Update `CLAUDE.md`: the module table (`Catalog/BestCatches.lua` beside `Catalog/BestPlaces.lua`:
  `ns.BestCatches`, the Best catches list's rule, spec 036; `UI/StatsCompact.lua` in the UI row's list and its job),
  a cross-module rule beside the catalog's sort ("The Best catches order and bucket by `BestCatches.SetOrder` /
  `SetBucket`, never by a write of `settings.bestCatchesOrder` / `bestCatchesBucket` (they fire `SETTINGS_CHANGED`)"),
  `SETTINGS_CHANGED`'s new keys if listed, and 036 in the list of features with a `verification.md`
- [X] T036 [P] Update `CHANGELOG.md` under `[Unreleased]` and the manual `OneKeyFishing/README.md` (FR-027): Best
  catches replaces Top catches (three orders, two buckets, no junk, remembered), the list fills the window, the
  compact window (the arrow, what it shows, scrolling, Escape, the saved place), the switch on the main settings page,
  and that a game restart is needed after the update; the manual's lines 133 and 151 about Top catches go
- [X] T037 [P] Create `docs/checklists/best-catches.md` from the template of `docs/checklists/README.md` with the
  seven steps of quickstart.md (V105 at step 5, V106 at step 3) and add its row to the table of
  `docs/checklists/README.md` (needs: a character with a long history, one with the camp bonus or Luremaster rows, a
  second character, German, French and Ukrainian)
- [X] T038 [P] Update `docs/research/best-catches-plan.md` (status: built in spec 036), `docs/ROADMAP.md` (the item
  "Best catches and the compact statistics window" leaves; "A statistics window the player can resize" stays) and
  `docs/README.md` if its row names the plan's state
- [X] T039 Look for dead code and duplicates left by the change: `TOP_ITEMS`, `MAX_TOP_ITEMS`, `topCount`, the old
  `SortedKeys` use for items, a per-hour rule written twice (`UI/StatsFrame.lua` and `UI/StatsCompact.lua`: share one),
  a locale key without a reader (`npm run check`); make sure every `VERIFY` marker of verification.md is in the code
- [X] T040 Before any commit, grep the repository for the names the author keeps out of it (zero matches)
- [X] T041 Review the result against the spec's FR-001 to FR-027 (FR-020a included) and SC-001 to SC-007, and the
  tests against the table of quickstart.md (each row has its test; each new behaviour test fails when its fix is
  reverted)
- [X] T042 Run the review-fix loop (real findings only, blocker to low fixed in the loop, nothing of the feature into
  `docs/tech-debt.md`), then record what differs from these tasks in an "As built" section below
- [X] T043 Run `npm run check` and `npm test`; compare with the counts of T001 (two more Lua files, the new test
  files, no test lost)
- [X] T044 Hand `docs/checklists/best-catches.md` to the author for the in-game run, one check per message, and record
  the answers in `specs/036-stats-window/verification.md` (V105, V106: confirmed or accepted); a marker leaves the code
  only then; facts about the game confirmed there go into `docs/forever-api.md` (constitution IV)

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)** → **Foundational (Phase 2)** → the stories.
- **US1 (Phase 3)**: after Phase 2. `BestCatches.List` (T013) is used by US3's icon row.
- **US2 (Phase 4)**: after US1 (both change the list's code in `UI/StatsFrame.lua`).
- **US3 (Phase 5)**: after US1 (the icon row draws `List`'s rows); independent of US2's layout.
- **US4 (Phase 6)**: after US3 (it opens the folded view).
- **Polish (Phase 7)**: after the stories the release includes; T044 last.

### Within Each User Story

- Tests first; they fail before the implementation.
- `Catalog/` before `UI/` (T011-T013 before T014-T017); `UI/StatsCompact.lua` (T023-T024) before the window's views
  (T025-T028).
- Each story's texts in the same change as their use, with the nine translations.

### Parallel Opportunities

- T005 beside T002-T004 (a test file).
- US1 tests T006-T009 together (four new files); T011 beside T012 (two files).
- US3 tests T021-T022 together; T023-T024 (`UI/StatsCompact.lua`) beside T025 (`UI/StatsFrame.lua`'s button) once the
  tests are written.
- US4 tests T030-T031 together; T033 (`UI/Settings.lua`) beside T032 (`UI/StatsFrame.lua`).
- Polish T034-T038 together (different documents).

### Parallel Example: User Story 1

```text
Task: "T006 Create tests/catalog/best_catches_orders_test.lua"
Task: "T007 Create tests/catalog/best_catches_building_test.lua"
Task: "T008 Create tests/catalog/best_catches_settings_test.lua"
Task: "T009 Create tests/ui/stats_best_list_test.lua"
then
Task: "T011 Catalog.BestChance in OneKeyFishing/Catalog/Catalog.lua"
Task: "T012 the choices in OneKeyFishing/Catalog/BestCatches.lua"
```

### Parallel Example: User Story 3

```text
Task: "T021 Create tests/ui/stats_compact_fold_test.lua"
Task: "T022 Create tests/ui/stats_compact_saved_test.lua"
then
Task: "T023-T024 OneKeyFishing/UI/StatsCompact.lua"
Task: "T025 the fold button in OneKeyFishing/UI/StatsFrame.lua"
```

---

## Implementation Strategy

### MVP First

User Story 1 alone answers the request that started the feature: the list shows the best catches. Stop after Phase 3
to check the orders on a real history.

### Incremental Delivery

1. Phases 1 and 2: the keys, the files, the stubs (`npm test` as before).
2. US1: Best catches; the tests of the old list are updated (T010).
3. US2: the list fills the room.
4. US3: the compact view; from here the window has its new states.
5. US4: fishing mode and the switch.
6. Phase 7, the review loop, then the in-game checklist.

## Notes

- One commit for the feature when the author asks (no commit or push without the author's word).
- Two new files in the TOC: the game must be restarted after the update (the changelog says so, T036).
- Nothing of this is shared: the catch database, the exchange and the harvest are not touched.

## As built

What differs from the tasks above (2026-12-08):

- One more text than planned: `L["%dk"]`, the compact count above 9999 ("12k"), with its nine translations (the
  Korean, Ukrainian and Chinese ones use their own thousand marks).
- `Stats.PerHour(amount, seconds)` (`Catch/Stats.lua`, nil under a minute) is the one per-hour rule; the table's rows
  and the compact view both call it (T039).
- `StatsCompact.ShowRowTooltip(owner, withPerPiece)` is the one Best catches tooltip: the compact icons call it, and
  the statistics tab's lines with the price per piece (T039).
- `StatsCompact.Offset()` exists for the tests only (the row's scroll offset).
- `ns.SetupWindow` (`UI/Widgets.lua`) stores its fallback close button as `frame.CloseButton`, where the template
  keeps its own, so the fold button sits by either.
- The compact height is 110 px (`StatsCompact.HEIGHT`), the width `StatsCompact.Width()` (at least 420).
- `Open(key)` writes `statsFolded = false` and clears `openedByMode` itself and shows the full view, instead of calling
  `StatsFrame.Fold(false)` (the same effect, and a closed window never shows the compact view first).
- The window is kept on the screen in `ShowView`, which runs at every show and every fold or unfold, not also right
  after `Create` (the window's size is only known once its view is chosen).
- `Behind()` is the one test for a full redraw (the dirty mark, the statistics' version, under Rarity the catalog's
  version), shared by the statistics tab's tick and the compact view's.
- The resume check of T030(g) is the first test of `tests/ui/stats_compact_mode_test.lua` and that file's only login:
  a second login in one test file leaves the first load's handlers to take the resume flag.
- `tests/ui/stats_buttons_test.lua` checks the window's top-left anchor (spec 036) instead of the top one, and that
  the Scan button's wrap moves neither the list nor Zones (T019 d).
- Review round 1 (2026-12-08):
  - After an update and a `/reload` without a game restart, `Catalog/BestCatches.lua` and `UI/StatsCompact.lua` are
    missing while `UI/StatsFrame.lua` is new (as `Catch/Receipt.lua` in spec 035): `StatsFrame`'s `BUILT` guard gives
    the window no fold and no list buttons, fishing mode opens nothing, and the list is the all-time catch by count
    (`tests/ui/stats_missing_files_test.lua`).
  - The compact Gold per hour is computed only at a full redraw, as the table's row is (FR-014, FR-021: the same
    numbers); a plain tick moves the fishing time only.
  - `StatsCompact.Width()` also measures the shown numbers, and a redraw widens the window when a number (a large
    Value) outgrows its column.
  - The compact test of a price change counts the full redraws instead of only reading an unchanged value.
- The in-game check (2026-12-08, T044; `docs/checklists/best-catches.md`): V105 confirmed; V106 confirmed for the
  template at the compact size and the fold button, accepted for the row's turned arrows (more than 11 items in a
  session not reached). The fold button's arrow drew far smaller than the close button's cross: its textures' empty
  margins are cut (`SetTexCoord`), and it sits 2 px left of the cross.
- Review rounds 2 and 3 (2026-12-08):
  - Hiding the interface (Alt+Z, a cinematic) runs the window's OnHide while it stays shown: that no longer counts as
    a close, so fishing mode's end still closes the window it opened.
  - The compact view's redraw keeps the window on the screen when a number widened it, and narrows it again when the
    number shrinks; `KeepOnScreen` counts the full window's tab row below it.
  - A click on the fold button redraws its tooltip under the mouse.
  - With the switch turned off while fishing mode's window is open, the window becomes the player's: a later mode's
    end with the switch back on does not close it.
