---

description: "Task list for the tech debt batch of 1.8.1"
---

# Tasks: Tech Debt Batch for 1.8.1

**Input**: Design documents from `specs/031-tech-debt-batch/`

**Prerequisites**: plan.md, spec.md, research.md (D1-D12), data-model.md, contracts/functions.md, quickstart.md

**Tests**: requested by the spec (SC-005): every item gets a test that fails on 1.8.0 and passes with the fix. Write
the test first, see it fail, then fix.

**Organization**: by user story (spec.md): US1 the statistics window, US2 the "Auction prices" page, US3 the author's
tools and tests.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**: US1, US2, US3
- Paths are from the repository root; the addon is in `OneKeyFishing/`

---

## Phase 1: Setup

- [X] T001 Confirm the baseline on branch `031-tech-debt-batch`: `npm run check` and `npm test` pass before any change (repository root)

---

## Phase 2: Foundational

No blocking prerequisite: each story touches its own files, and the shared ones (`OneKeyFishing/UI/Widgets.lua`,
`OneKeyFishing/UI/StatsFrame.lua`) are edited in story order below.

---

## Phase 3: User Story 1 - The statistics window uses its room (Priority: P1) 🎯 MVP

**Goal**: the table lays out only the shown rows, "Top catches" takes the freed room (up to 8 lines), the bottom row
follows the scan button, and the fallback window has a background (FR-001 to FR-005).

**Independent Test**: `tests/ui/stats_layout_test.lua`, `tests/ui/stats_buttons_test.lua`,
`tests/ui/stats_window_test.lua` and `tests/ui/windows_fallback_test.lua` (quickstart.md rows FR-001 to FR-005).

### Tests for User Story 1

- [X] T002 [P] [US1] Create `tests/ui/stats_layout_test.lua` (its own session, so the ordered steps of `tests/ui/stats_window_test.lua` keep their counts): with no bonus cast and no proc, the Results rows (`casts`, `catches`, `misses`, `catchesPerHour`) and the Money rows (`value`, `goldPerHour`) are 18 px apart with no gap, the "Money" section header follows `catchesPerHour` by one section step (24 px), `window.itemsHeader` sits 72 px higher than with every row shown, there are 8 `window.itemLines` and all 8 show when the total has 8 different items (catch 8 item IDs first)
- [X] T003 [US1] In `tests/ui/stats_window_test.lua`, update "the camp bonus rows end the Results block ..." for the new layout: with only the camp rows shown (no proc yet) `itemsHeader` is 36 px higher than with all rows and 8 lines are in use; after the Luremaster proc test, add a check that with every row shown the places are today's (`itemsHeader` at `-360 - 36 - 36`), 6 lines are in use (line 7 and 8 hidden) and the "Zones" header is where it is today; then `ns.Stats.ResetAll()` + `ns.StatsFrame.Refresh()` hides both groups and the layout of T002 comes back
- [X] T004 [P] [US1] Create `tests/ui/stats_buttons_test.lua` for the bottom row: before `load_addon()` define `Frame.GetFontString` so that the button whose `text` is `ns.L["Scan auction prices"]` reports a string width that makes `StatsFrame.ButtonRows` wrap (e.g. 600) and every other button reports none (its minimum width); check: scan shown → `window:GetHeight()` 764 and the "Reset session" button anchored `BOTTOMLEFT` at y 40; Auctionator's prices in use (stub `Auctionator.API.v1` with both functions, `ns.Prices.SetAuctionator(true)`, `ns.StatsFrame.Refresh()`) → scan hidden, height 736, "Reset session" at y 12; Auctionator off again → 764 and 40
- [X] T005 [P] [US1] In `tests/ui/windows_fallback_test.lua`, before `load_addon()` record `Frame.SetBackdrop` calls on the frame (`function Frame:SetBackdrop(b) self.backdrop = b end`), and add a test that both windows (statistics and copy) have `backdrop.bgFile == "Interface\\DialogFrame\\UI-DialogBox-Background"` and `backdrop.edgeFile == "Interface\\DialogFrame\\UI-DialogBox-Border"`
- [X] T006 [US1] Run `npm test` and confirm T002 to T005 fail on the unchanged addon

### Implementation for User Story 1

- [X] T007 [US1] Add `ns.CreateWindow(width, height)` to `OneKeyFishing/UI/Widgets.lua` (contracts/functions.md): `pcall(CreateFrame, "Frame", nil, UIParent, "BasicFrameTemplateWithInset")`, else a `BackdropTemplate` frame with the copy window's backdrop (`bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background"`, `edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border"`, `tile = true, tileSize = 32, edgeSize = 32, insets = { left = 8, right = 8, top = 8, bottom = 8 }`); `SetSize(width, height)`; no point, no `SetupWindow`
- [X] T008 [P] [US1] Use `ns.CreateWindow(680, 500)` in `OneKeyFishing/UI/CopyWindow.lua` `CreateWindow` instead of its own pcall and backdrop (keep its `SetPoint("CENTER")` and `ns.SetupWindow`)
- [X] T009 [US1] Use `ns.CreateWindow(WIDTH, HEIGHT)` in `OneKeyFishing/UI/StatsFrame.lua` `Create` (keep `SetPoint("CENTER")` and `ns.SetupWindow`)
- [X] T010 [US1] In `OneKeyFishing/UI/StatsFrame.lua` `CreateTable`, keep every widget it makes and remember, per `ROWS` entry, its section header and divider or its row parts (label, hover, the three cells) in order, so a layout pass can anchor them again; remove the fixed `y` anchoring from creation or keep it only as the first layout
- [X] T011 [US1] In `OneKeyFishing/UI/StatsFrame.lua`, add `Layout(bonusShown, talentShown)` (research D1, data-model.md "Statistics window layout"): walk the remembered entries from `headerY - 4`; a section moves `y` by `LINE_HEIGHT + SECTION_GAP` and anchors its header at `(LABEL_X, y)` and divider at `y - LINE_HEIGHT + 4` (both points); a hidden `bonusOnly` / `talentOnly` row is skipped, a shown row moves `y` by `LINE_HEIGHT` and anchors label, hover and cells at `y` (`ClearAllPoints` first); then the "Top catches" header at `y - LINE_HEIGHT - 16`, `topCount = math.min(8, 6 + hidden)` with `hidden` the number of rows skipped, line `i` at `itemsY - i * LINE_HEIGHT - 2`, and the "Zones" header and its 5 lines from `itemsY - (topCount + 1) * LINE_HEIGHT - 12`; keep `frame.topCount`
- [X] T012 [US1] In `OneKeyFishing/UI/StatsFrame.lua`, make 8 "Top catches" line frames (a constant `MAX_TOP_ITEMS = 8`, `TOP_ITEMS = 6` the least), keep the "Zones" lines and header in fields the layout can move, call `Layout(false, false)` at the end of building the page, and in `ShowBonusRows` call `Layout(bonus, talent)` when the signature differs from the last one (data-model.md `shownKey`); update the file's header comments (736 and "keep their place" no longer true)
- [X] T013 [US1] In `OneKeyFishing/UI/StatsFrame.lua` `Refresh`, fill and show only the first `frame.topCount` "Top catches" lines and hide the rest
- [X] T014 [US1] In `OneKeyFishing/UI/StatsFrame.lua`, add `LayoutButtons()` (research D2, data-model.md "Bottom button row"): remember the buttons and `wraps` from `Create`; wraps and the scan button shown: height `HEIGHT + 28`, "Reset session" `BOTTOMLEFT` at `(14, 40)`, Scan `BOTTOMLEFT` at `(14, 12)`; otherwise height `HEIGHT`, "Reset session" at `(14, 12)`, Scan `BOTTOMRIGHT` at `(-14, 12)`; call it from `Create` (instead of today's one-time wrap code) and from the local `UpdateScanButton` after `ns.UpdateScanButton(frame.scan)`
- [X] T015 [US1] Run `npm test` and `npm run check`; T002 to T005 pass and the other statistics, catalog and windows tests still pass

**Checkpoint**: the statistics window is done and testable on its own.

---

## Phase 4: User Story 2 - The "Auction prices" page tells the truth while it is open (Priority: P2)

**Goal**: the page follows catches, resets and item data while shown, the switch has its new label, and an Auctionator
of another shape is named "not supported" (FR-006 to FR-009).

**Independent Test**: `tests/ui/auction_page_test.lua` and `tests/catch/prices_auctionator_test.lua` (quickstart.md
rows FR-006 to FR-009).

### Tests for User Story 2

- [X] T016 [P] [US2] In `tests/catch/prices_auctionator_test.lua`, add a test of `ns.Prices.AuctionatorStatus()`: no `Auctionator` global → `"missing"`; an `Auctionator` table without `API` → `"unsupported"`; `Auctionator.API.v1` with only `GetAuctionPriceByItemID` → `"unsupported"` and `HasAuctionator()` false; with both functions → `"ready"` and `HasAuctionator()` true; after a failing call (as the file's existing failure test makes one) → `"failed"`
- [X] T017 [US2] In `tests/ui/auction_page_test.lua`, add tests: (a) page shown, a catch counted (`fish_cast` or `FISH_CAUGHT`), the page's `OnUpdate` driven past one second (`tick(page, 1.1)` or its script) → the counts line includes the new catch; `ns.Stats.ResetAll()` and another tick → the counts drop; (b) a caught item with no item data counts as "without a price" (`item_info_missing[itemID] = true`), then `item_info_missing[itemID] = nil` and `fire("GET_ITEM_INFO_RECEIVED", itemID, true)` → it counts under its source; the same event for an item not caught does not call the counts again (count `Prices.CountSources` calls through a wrapper); (c) the switch's label is `ns.L["Use auction prices for catch value"]` and clicking it switches `ns.db.settings.auctionPrices`; (d) the note for each status: `"unsupported"` → `ns.L["This version of Auctionator is not supported."]`, `"missing"` → `ns.L["Auctionator is not installed."]`, failed → the failure line
- [X] T018 [US2] Run `npm test` and confirm T016 and T017 fail on the unchanged addon

### Implementation for User Story 2

- [X] T019 [US2] In `OneKeyFishing/Catch/Prices.lua`, add `Prices.AuctionatorStatus()` (research D7, data-model.md "Auctionator status"): `failure` → `"failed"`; the global `Auctionator` not a table → `"missing"`; no `API()` table, or one without `GetAuctionPriceByItemID` or `RegisterForDBUpdate` as functions → `"unsupported"`; else `"ready"`; rewrite `Prices.HasAuctionator()` as `AuctionatorStatus() == "ready"`
- [X] T020 [US2] Rename the key `"Use scanned auction prices for catch value"` to `"Use auction prices for catch value"` in `OneKeyFishing/Locales/enUS.lua` and give the nine translations a text without "scanned" in `OneKeyFishing/Locales/{deDE,esES,esMX,frFR,koKR,ptBR,ukUA,zhCN,zhTW}.lua` (ukUA: the current text without the word for "scanned"); add `"This version of Auctionator is not supported."` to `enUS.lua` next to `"Auctionator is not installed."` with its nine translations
- [X] T021 [US2] In `OneKeyFishing/UI/Settings.lua` `CreateAuctionPage`: use the new label key for `pricesBox`; in `Sync`, choose the note by `ns.Prices.AuctionatorStatus()` (`failed` the failure line, `unsupported` the new text, `missing` "Auctionator is not installed.") and keep it shown whenever the status is not `"ready"`; remember `drawnVersion = ns.Stats.GetVersion()` in `Sync`
- [X] T022 [US2] In `OneKeyFishing/UI/Settings.lua` `CreateAuctionPage`, add an `OnUpdate` on the page that sums the elapsed time and, once a second, calls `Sync` when `ns.Stats.GetVersion()` differs from `drawnVersion` (research D4); register `GET_ITEM_INFO_RECEIVED` and call `Sync` when `success`, the page is shown and `ns.Stats.GetTotal().items[itemID]` (research D5)
- [X] T023 [US2] Run `npm test` and `npm run check` (the locales check: the new keys in all ten files, the old key in none); T016 and T017 pass

**Checkpoint**: the page is done and testable on its own.

---

## Phase 5: User Story 3 - The author's tools and tests hold up (Priority: P3)

**Goal**: the newer stack of a blocked action at the attach, the `with` test helper, the Luremaster part in the
harvest's outlier report, one date format and one scan rule (FR-010 to FR-013).

**Independent Test**: `tests/core/blocked_saved_test.lua`, `tests/catalog/best_places_ranking_test.lua`,
`tests/ui/best_tab_test.lua`, `tests/tools/harvest_test.mjs`, the minimap and auction tests (quickstart.md rows FR-010
to FR-013).

### Tests for User Story 3

- [X] T024 [P] [US3] Create `tests/core/blocked_saved_test.lua` (pattern of `tests/core/blocked_test.lua` for the `hooksecurefunc` stub and the addon caller): before `load_files(TOC_FILES)` set `OneKeyFishingDB = { errors = { { context = "INTERFACE_ACTION_BLOCKED", message = <the lead the addon records for the block>, stack = "old stack", version = <the TOC version>, first = 1, last = 1, count = 1 }, { context = "SomeHandler", message = "boom", stack = "first stack", version = <same>, first = 1, last = 1, count = 1 } } }`; trigger the same block and the same Lua error (through `ns.Safe("SomeHandler", ...)`) before `fire("ADDON_LOADED", "OneKeyFishing")`; then check the blocked entry has count 2 and a stack other than "old stack", and the Lua error entry has count 2 and stack "first stack" (read the version and the lead from the addon after loading the files, or match by context)
- [X] T025 [P] [US3] In `tests/tools/harvest_test.mjs`, add cases for `outlierReport` (research D10): a contribution with an item only in its `l["1"].i` where the others fished ≥ `SHARE_REST_CATCHES` → "items nobody else reports"; an `l` item whose pieces per extra catch are ≥ 3 times the others' same rank and item with both ≥ 20 extra catches → the pieces line; a rank whose extra pieces per catch (`sum of i pieces / c`) is ≥ 3 times the others' at the same place and rank with both `c` ≥ 20 and the others' extras > 0 → "extra pieces per catch 3 times the others'"; contributions without `l` → no new line
- [X] T026 [US3] Add `with(changes, fn)` to `tests/wow.lua` (contracts/functions.md): remember old values, write new ones in order, `xpcall(fn, debug.traceback)`, write old values back in reverse order, re-raise the error; document it in the header list of helpers; add a test of it at the top of the spec 026 block in `tests/catalog/best_places_ranking_test.lua` (a body that sets a value through `with` and errors: the value is back and the error is raised)
- [X] T027 [US3] Run `npm test` and confirm T024 to T026 fail (T026's helper test fails before the helper exists)

### Implementation for User Story 3

- [X] T028 [US3] In `OneKeyFishing/Core/Core.lua`, add the set `BLOCKED_CONTEXTS = { ADDON_ACTION_FORBIDDEN = true, ADDON_ACTION_BLOCKED = true, INTERFACE_ACTION_BLOCKED = true }` and in `AttachErrorLog` let the merged entry take the earlier entry's `stack` when its context is in the set (research D8); a Lua error keeps the first stack; use the set where the file already names the three contexts if that makes it simpler
- [X] T029 [US3] In `tools/harvest.mjs` `outlierReport`, read each contribution's `l` (research D10): add `l[rank].i` item IDs to `itemOwners` and to the lone-item walk; run the per-item pieces check on `l[rank].i` against the others' same rank and item; compare a rank's extra pieces per catch with the others' at the same place and rank (`PIECES_MIN_CATCHES`, `PIECES_FACTOR`, others' extras > 0) and add the reason `extra pieces per catch ${PIECES_FACTOR} times the others'`
- [X] T030 [US3] Use `with` in the spec 026 tests of `tests/catalog/best_places_ranking_test.lua`: move the file-level `ZoneFactions[3010]` / `[3009]` writes and the test maps 3991 / 3992 and `player_faction` into each test's `with` list, fire `PRICES_CHANGED` at the start of each body and after each test, and remove the clean-up lines of the last test
- [X] T031 [P] [US3] Use `with` in the spec 026 test of `tests/ui/best_tab_test.lua` for `ZoneFactions[3301]` / `[3302]`, `ZoneLevels[3301]`, `player_faction` and `player_level`, and remove its clean-up line
- [X] T032 [US3] Add `ns.FormatDateTime(seconds)` to `OneKeyFishing/UI/Widgets.lua` (`date("%Y-%m-%d %H:%M", seconds)`) and use it in `OneKeyFishing/UI/StatsFrame.lua` `Refresh` (the scanned values line) and `OneKeyFishing/UI/Settings.lua` `PriceSourceText`
- [X] T033 [US3] Add `Auction.IsOffered()` to `OneKeyFishing/Catch/Auction.lua` (`not ns.Prices.UsesAuctionator()`); `Auction.CanScan()` becomes `Auction.IsOffered() and Auction.GetState() == "ready"`, `Auction.WhyNot()` tests `not Auction.IsOffered()`; `ns.UpdateScanButton` in `OneKeyFishing/UI/Widgets.lua` shows the button by `ns.Auction.IsOffered()`; the minimap menu in `OneKeyFishing/UI/Minimap.lua` builds the scan entry when `ns.Auction.IsOffered()`
- [X] T034 [US3] In `tests/ui/minimap_menu_test.lua` and `tests/catch/auction_price_test.lua`, add or extend one check that with Auctionator's prices in use the menu has no scan entry, `CanScan()` is false and `WhyNot()` is `ns.L["Prices come from Auctionator."]`, and in `tests/ui/stats_window_test.lua` and `tests/ui/auction_page_test.lua` that both show the same date text for one scan time
- [X] T035 [US3] Run `npm test` and `npm run check`; T024 to T026 and T034 pass

**Checkpoint**: every item of the batch is fixed and tested.

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T036 [P] Remove the eleven fixed items from `docs/tech-debt.md` (the statistics fallback background, the auction page's new catches, items not loaded, "not installed" for an unsupported Auctionator, the empty strip, the switch label, the small repetitions, the harvest's `l`, the hidden rows' place, the block before the saved variables, the faction tests' restore) and keep every other item
- [X] T037 [P] Add the visible changes to `CHANGELOG.md` under `[Unreleased]` (FR-001 to FR-004, FR-006 to FR-009: Top catches up to 8 lines and no gaps, no empty strip under the buttons, the page's live counts, the new label, the "not supported" note; not the fallback background of FR-005, which no WoW Forever client shows)
- [X] T038 [P] Replace "Use scanned auction prices for catch value" with "Use auction prices for catch value" in `OneKeyFishing/README.md` (three places, lines near 420, 447, 522) and mention the "not supported" note where the manual explains the grey Auctionator switch
- [X] T039 [P] Document the new functions: `ns.CreateWindow`, `ns.FormatDateTime`, the statistics layout and bottom row in `docs/architecture/ui.md`; `Prices.AuctionatorStatus` and `Auction.IsOffered` in `docs/architecture/catch-and-stats.md`; the newer stack for the blocked contexts at the attach in `docs/architecture/core.md`; the outlier report's `l` in `docs/architecture/catch-db.md` (harvest section); `with` in `docs/development.md` if it lists the test helpers
- [X] T040 Run `npm run check` and `npm test` a last time; confirm no Cyrillic outside the locale files and the language names, no new `VERIFY` marker (the review later added V84 and V85, verification.md), and `git diff --stat` touches only the files of plan.md

---

## Dependencies & Execution Order

### Phase Dependencies

- Setup (T001) first.
- US1, US2 and US3 are independent in behaviour, but share files: `OneKeyFishing/UI/Widgets.lua` (T007 in US1, T032 and T033 in US3), `OneKeyFishing/UI/StatsFrame.lua` (US1, then T032), `OneKeyFishing/UI/Settings.lua` (US2, then T032). Do them in order US1 → US2 → US3 to avoid edit clashes.
- Polish after all three.

### Within Each User Story

- Tests first, run them to see them fail, then the implementation, then the run that passes.
- US1: T007 before T008 and T009; T010 → T011 → T012 → T013; T014 after T009.
- US2: T019 before T021; T020 before T021 (the keys); T021 before T022.
- US3: T026 before T030 and T031; T028, T029, T032, T033 are independent of each other.

### Parallel Opportunities

- T002, T004 and T005 next to each other (three files); T003 after T002 (it shares the expected places).
- T008 next to T009 (different files, both after T007).
- T016 next to T017.
- T024 and T025 next to each other and to T026; T031 next to T030.
- T036 to T039 together.

---

## Parallel Example: User Story 3

```text
Task: "T024 Create tests/core/blocked_saved_test.lua"
Task: "T025 Add the l cases to tests/tools/harvest_test.mjs"
Task: "T026 Add with() to tests/wow.lua and its test"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. T001, then Phase 3 (T002 to T015).
2. Stop and check: the statistics window's tests pass; the author can look at it in game.

### Incremental Delivery

1. US1 → the statistics window.
2. US2 → the "Auction prices" page.
3. US3 → the tools and tests.
4. Polish → docs, changelog, manual; one commit for the batch when the author asks (the author's rule: commit only when asked).

---

## Notes

- [P] tasks touch different files and depend on no unfinished task.
- Every text a player sees goes through `ns.L`; no `L[...]` while the files load.
- Lua must run the same in 5.1 (the game) and 5.3 (fengari): no `goto`, no integer division, no `//`.
- Nothing is committed or pushed unless the author asks.
