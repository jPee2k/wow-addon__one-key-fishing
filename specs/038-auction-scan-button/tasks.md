---

description: "Task list for spec 038: the scan button on the auction house"
---

# Tasks: The Scan Button on the Auction House

**Input**: `specs/038-auction-scan-button/` (spec, plan, research R1-R9, data-model, contracts/scan-button.md,
quickstart, verification V116-V117); the author's decisions of 2026-12-09 repeated in the spec

**Tests**: included (CLAUDE.md, constitution V: a change of logic that runs without the game gets a test; each new
behaviour test fails on the code of 1.9.0). Tests run in fengari (Lua 5.3); the addon stays free of 5.1/5.3
differences.

**Paths**: addon files under `OneKeyFishing/`, tests under `tests/<area>/`, documents in the repository root.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**: US1 hide the button, US2 move the button, US3 Auctionator's prices

## Architecture rules for this change (CLAUDE.md, constitution I to VI)

- **All in `UI/`** (research R1): `UI/AuctionButton.lua` (the setting, the drag, the place, `ns.AuctionButton`),
  `UI/Settings.lua` (`CreateAuctionPage`), `UI/Widgets.lua` (the hint line). `ns.UpdateScanButton`,
  `Auction.IsOffered`, `Auction.CanScan` stay as they are: the statistics window's scan button, the minimap menu's scan
  entry and `/okf scan` must not change (FR-004).
- **Saved keys** (data-model.md, verbatim): `settings.auctionButton` boolean, default `true`, written by "the "Auction
  prices" page's checkbox (`CreateSettingCheckbox`: fires `SETTINGS_CHANGED("auctionButton")`)";
  `auctionButtonPos` "`{ x, y }`: the offset of the button's `BOTTOMRIGHT` from `AuctionHouseFrame`'s `TOPRIGHT`, whole
  pixels", default nil ("the default offset `-24, 2`"); "A place that is not a table of two finite numbers reads as nil"
  (the bound of 4000 first planned here was dropped in review: a wide UI has larger offsets). Both account-wide (`OneKeyFishingDB`); no `DB_SCHEMA` bump, no migration.
- **Nothing protected**: the button is the addon's own frame, a child of the auction house window.
- **Texts**: `"Show the scan button on the auction house"`, `"The scan stays in the statistics window, the minimap menu
  and /okf scan."`, `"Reset position"`, `"Shift + drag to move"`, each with its nine translations in the same change as
  its use; no `L[...]` while the files load.
- **No new message, command or file**: `SETTINGS_CHANGED` gets the key `"auctionButton"`; a `/reload` is enough after the
  update.
- **VERIFY markers**: `-- VERIFY(V116): <what>` at the drag's start and end, `-- VERIFY(V117): <what>` at
  `SetClampedToScreen` (verification.md).

---

## Phase 1: Setup

- [X] T001 Run `npm run check` and `npm test` on `038-auction-scan-button` before any code change and note the counts
  (Lua files, declared globals, tests passed) for T024

---

## Phase 2: Foundational (saved keys, stubs)

**⚠️ CRITICAL**: no user story work begins before this phase is done.

- [X] T002 In `OneKeyFishing/Core/Core.lua` add the defaults: in `settings`, after `auctionatorPrices`,
  `auctionButton = true` with a comment ("Show the scan button on the auction house (spec 038); written by the "Auction
  prices" page's checkbox"); at the top level, after `toastPos`, `auctionButtonPos = nil` ("{ x, y }: the scan button's
  BOTTOMRIGHT from the auction house window's TOPRIGHT (UI/AuctionButton.lua, spec 038); nil: the default place")
- [X] T003 [P] In `tests/wow.lua` add, each documented in the header list: `IsShiftKeyDown()` from a settable
  `shift_down` flag; a frame made with `UIPanelButtonTemplate` gets the template's own `OnMouseDown` / `OnMouseUp`
  (each marks the frame when run), so a test sees whether the addon kept them; `Frame:RegisterForDrag` recorded; `Frame:SetMovable`, `SetClampedToScreen` recorded;
  `StartMoving` / `StopMovingOrSizing` recorded (a moved frame takes a settable `moved_to = { right, bottom }`);
  `GetRight` / `GetBottom` / `GetTop` of a frame anchored to another by `BOTTOMRIGHT` / `TOPRIGHT`, nil while a test
  says the frame has no valid rectangle; an
  `AuctionHouseFrame` with a size (800 x 538) and a place; a helper that runs a frame's `OnDragStart`, `OnDragStop`,
  `OnMouseDown`, `OnClick`, `OnEnter` scripts

**Checkpoint**: `npm run check` and `npm test` pass with the counts of T001.

---

## Phase 3: User Story 1 - Hide the button that covers another addon (Priority: P1) 🎯 MVP

**Goal**: one checkbox hides the auction house's scan button at once and for good; the other scan routes stay.

**Independent Test**: open the auction house, untick the checkbox: the button disappears at once; reopen: still hidden;
the statistics window's scan button still scans (spec, story 1).

### Tests for User Story 1 (write first; they fail on 1.9.0)

- [X] T004 [P] [US1] Write `tests/ui/auction_scan_button_test.lua` (visibility part): the button shows by default at the
  first `AUCTION_HOUSE_SHOW`; `settings.auctionButton = false` plus `SETTINGS_CHANGED("auctionButton")` hides it at once
  with the auction house open; `true` again shows it with its current text (ready, "Scanning %d/%d", "Auction house not
  answering"); the setting off at the next opening: hidden; a scan started by `ns.Auction.Scan` runs with the button
  hidden
- [X] T005 [P] [US1] Extend `tests/ui/scan_buttons_test.lua`: with `settings.auctionButton = false` the statistics
  window's scan button is still shown, enabled by `Auction.CanScan` and has no hint (FR-004)
- [X] T006 [P] [US1] Extend `tests/ui/auction_page_test.lua`: the page has the checkbox "Show the scan button on the
  auction house" checked by default; a click writes `settings.auctionButton` and fires
  `SETTINGS_CHANGED("auctionButton")`; the line "The scan stays in the statistics window, the minimap menu and /okf
  scan." shows only with the checkbox off

### Implementation for User Story 1

- [X] T007 [US1] In `OneKeyFishing/UI/AuctionButton.lua` create the module table `ns.AuctionButton` (its one function,
  `ResetPosition`, comes in T014) and, in `Update`, hide the button after `ns.UpdateScanButton(button)` when
  `ns.db.settings.auctionButton ~= true` (research R1, R2); update the file's header comment
- [X] T008 [US1] In `OneKeyFishing/UI/Settings.lua` `CreateAuctionPage` add under `counts` the checkbox by
  `CreateSettingCheckbox(page, "auctionButton", L["Show the scan button on the auction house"])` and the grey line; in
  `Sync` show the line while the checkbox is off and `not ns.Prices.UsesAuctionator()`; make `Sync` run on
  `SETTINGS_CHANGED("auctionButton")` too (research R7)
- [X] T009 [US1] Add `"Show the scan button on the auction house"` and `"The scan stays in the statistics window, the
  minimap menu and /okf scan."` to `OneKeyFishing/Locales/enUS.lua` and the nine translations

**Checkpoint**: US1 answers the player's request on its own.

---

## Phase 4: User Story 2 - Move the button to a free spot (Priority: P2)

**Goal**: Shift + drag moves the button; the place is kept for the account relative to the window; "Reset position"
restores it; the tooltip says how.

**Independent Test**: Shift-drag the button to the window's left side; reopen, `/reload`, another character: same place;
plain click scans; "Reset position" puts it back (spec, story 2).

### Tests for User Story 2 (write first; they fail on 1.9.0)

- [X] T010 [P] [US2] Extend `tests/ui/auction_scan_button_test.lua` (drag part): with Shift held, `OnDragStart` calls
  `StartMoving`; `OnDragStop` calls `StopMovingOrSizing`, saves `auctionButtonPos` as whole pixels from the window's
  `TOPRIGHT` to the button's `BOTTOMRIGHT` and re-anchors the button to the window by that offset; no scan starts (the
  click of the drag's press is swallowed); a drag followed by no click, then a plain press and click, scans (the flag is
  cleared by the new press, SC-003); without Shift `OnDragStart` does not move it; a plain click scans; a Shift click
  without a drag does nothing; `OnHide` during a drag ends it and saves the place; an `OnDragStop` after it does nothing; with the window's edges nil
  the drag ends without an error, `auctionButtonPos` is unchanged and the button is at the last saved place; a drag
  without Shift writes no `auctionButtonPos`; `SetClampedToScreen(true)` is set; a press still runs the template's own
  `OnMouseDown` (the addon hooked it, did not replace it)
- [X] T011 [P] [US2] Extend `tests/ui/auction_scan_button_test.lua` (place part): a saved `{ x, y }` places the button at the
  next opening with `SetPoint("BOTTOMRIGHT", AuctionHouseFrame, "TOPRIGHT", x, y)`; nil, a string, a table with one
  number, `{ 0/0, 0 }`, `{ 5000, 0 }` read as the default `(-24, 2)`; `AuctionButton.ResetPosition()` clears the key and
  re-anchors at once with the auction house open, and works with it never opened
- [X] T012 [P] [US2] Extend `tests/ui/auction_scan_button_test.lua` (tooltip part) and `tests/ui/scan_buttons_test.lua`:
  hovering the auction house button shows "Shift + drag to move" (grey) and, when a scan cannot start, the reason
  (white) first; `ns.SetReason` while hovered keeps the hint; the statistics window's button shows only its reason
- [X] T013 [P] [US2] Extend `tests/ui/auction_page_test.lua`: the page has "Reset position", which calls
  `ns.AuctionButton.ResetPosition()`

### Implementation for User Story 2

- [X] T014 [US2] In `OneKeyFishing/UI/AuctionButton.lua` read the saved place (research R3: the validity rule of
  data-model.md) and place the button by it in `Ensure`; add `AuctionButton.ResetPosition()` (research R5)
- [X] T015 [US2] In `OneKeyFishing/UI/AuctionButton.lua` add the Shift drag (research R4): `SetMovable(true)`,
  `SetClampedToScreen(true)` with `-- VERIFY(V117): a saved offset off a smaller screen stays on the screen`,
  `RegisterForDrag("LeftButton")`, and by `HookScript` (never `SetScript`: the template's own `OnMouseDown` /
  `OnMouseUp` draw the pressed look, research R4) `OnMouseDown` (clears `swallowClick`), `OnDragStart` (Shift only; sets `dragging` and `swallowClick`), `OnDragStop` and `OnHide`
  (only while `dragging`, which the first of them clears: stop, save the offset from `GetRight` / `GetBottom` against
  the window's `GetRight` / `GetTop`, re-anchor; when any of the four is nil, write nothing and re-anchor at the last
  saved place), with
  `-- VERIFY(V116): a Shift drag of a child of AuctionHouseFrame moves it; the click after it is swallowed; the
  re-anchor keeps it where released; it is not left drawn pressed`; replace the button's `OnClick` by one that scans only without Shift and when
  `swallowClick` is not set
- [X] T016 [US2] In `OneKeyFishing/UI/Widgets.lua` let `ns.ShowReasonOnHover` show `button.hint` (grey) after
  `button.reason` (white) when either is set, and `ns.SetReason` keep the hint when it re-shows the tooltip (research
  R6); set `button.hint = L["Shift + drag to move"]` in `OneKeyFishing/UI/AuctionButton.lua`'s `Ensure`
- [X] T017 [US2] In `OneKeyFishing/UI/Settings.lua` `CreateAuctionPage` add the "Reset position" button under the line
  (`CreateButton`, calls `ns.AuctionButton.ResetPosition()`)
- [X] T018 [US2] Add `"Reset position"` and `"Shift + drag to move"` to `OneKeyFishing/Locales/enUS.lua` and the nine
  translations

---

## Phase 5: User Story 3 - Auctionator's prices (Priority: P3)

**Goal**: with Auctionator's prices the two controls are disabled and keep their values; they come back at once.

**Independent Test**: turn "Take prices from Auctionator" on: the checkbox and "Reset position" grey out and keep their
state; off: active, the button follows the checkbox (spec, story 3).

### Tests for User Story 3 (write first; they fail on 1.9.0)

- [X] T019 [P] [US3] Extend `tests/ui/auction_page_test.lua`: with `ns.Prices.UsesAuctionator()` true the checkbox and
  "Reset position" are disabled, the checkbox shows its saved value, the label is grey, the line is hidden; after
  `PRICES_CHANGED` with Auctionator off (or `SETTINGS_CHANGED("auctionatorPrices")`) both are active again; and in
  `tests/ui/auction_scan_button_test.lua`: the button hidden with Auctionator's prices whatever `settings.auctionButton`, and
  shown by it again once they are off

### Implementation for User Story 3

- [X] T020 [US3] In `OneKeyFishing/UI/Settings.lua` `Sync` set the checkbox's and "Reset position"'s enabled state and the
  label's font from `ns.Prices.UsesAuctionator()` (research R7), as the Auctionator switch is greyed today

---

## Phase 6: Documents and polish

- [X] T021 [P] Update `docs/architecture/ui.md` (the auction house button: the setting, the Shift drag, the saved place,
  `ns.AuctionButton`, the hint line of `ns.ShowReasonOnHover`), `docs/architecture/core.md` (the two saved keys),
  `CLAUDE.md` (038 in the list of features with a `verification.md`; the UI row's job of `UI/AuctionButton.lua`) and the
  `CHANGELOG.md` `[Unreleased]` and `OneKeyFishing/README.md` (the switch, the Shift drag, "Reset position")
- [X] T022 [P] Create `docs/checklists/auction-scan-button.md` from the template of `docs/checklists/README.md` with the
  seven steps of quickstart.md (V116 at step 3, V117 at step 6) and add its row to the table of
  `docs/checklists/README.md`; `docs/ROADMAP.md` and `docs/release-plan.md` do not list 038 and stay as they are
- [X] T023 Look for dead code and duplicates (a second tooltip owner on the button, a place rule written twice); make
  sure both `VERIFY` markers are in the code; before any commit, grep the repository for the names the author keeps out
  of it (zero matches); review against FR-001 to FR-010 and SC-001 to SC-005 and the quickstart table; run the review-fix
  loop (real findings only, all fixed in the loop) and record what differs from these tasks in an "As built" section
- [X] T024 Run `npm run check` and `npm test`; compare with the counts of T001 (new test file, no test lost)
- [ ] T025 Hand `docs/checklists/auction-scan-button.md` to the author for the in-game run, one check per message, and
  record the answers in `specs/038-auction-scan-button/verification.md` (V116, V117: confirmed or accepted); a marker
  leaves the code only then; facts confirmed go into `docs/forever-api.md`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)** → **Foundational (Phase 2)** → the stories.
- **US1 (Phase 3)**: after Phase 2.
- **US2 (Phase 4)**: after US1 (both change `Update` / `Ensure` of `UI/AuctionButton.lua` and the page's block).
- **US3 (Phase 5)**: after US1 and US2 (it greys the controls they add).
- **Polish (Phase 6)**: after the stories; T025 last.

### Within Each User Story

- Tests first; they fail before the implementation.
- `UI/AuctionButton.lua` before `UI/Settings.lua` where the page calls `ns.AuctionButton`.
- Each story's texts in the same change as their use, with the nine translations.

### Parallel Opportunities

- T003 beside T002.
- US1 tests T004-T006 together (three files).
- US2 tests T010-T013 (T010-T012 share `auction_scan_button_test.lua`: write them in one go; T013 beside); T016
  (`UI/Widgets.lua`) beside T014-T015 (`UI/AuctionButton.lua`).
- Polish T021-T022 together.

### Parallel Example: User Story 1

```text
Task: "T004 Write tests/ui/auction_scan_button_test.lua (visibility)"
Task: "T005 Extend tests/ui/scan_buttons_test.lua"
Task: "T006 Extend tests/ui/auction_page_test.lua"
```

### Parallel Example: User Story 2

```text
Task: "T014-T015 the place and the drag in OneKeyFishing/UI/AuctionButton.lua"
Task: "T016 the hint line in OneKeyFishing/UI/Widgets.lua"
```

---

## Implementation Strategy

### MVP First

User Story 1 alone answers the player's request: the button can be hidden. It could ship as 1.9.1 by itself.

### Incremental Delivery

1. Phases 1 and 2: the keys and the stubs.
2. US1: the switch and its line.
3. US2: the Shift drag, the place, the reset, the hint.
4. US3: the controls greyed with Auctionator.
5. Phase 6, the review loop, then the in-game checklist; release 1.9.1.

## Notes

- One commit for the feature when the author asks (no commit or push without the author's word).
- No new file in the TOC: a `/reload` is enough after the update.
- Spec 025 comes after this; its verification IDs are V107-V115, this spec's V116-V117.

## As built

- `IsShiftKeyDown`, `GetRight`, `GetBottom`, the drag calls and `SetFontObject` got stubs in `tests/wow.lua`; the
  `UIPanelButtonTemplate` stub carries the template's own `OnMouseDown` / `OnMouseUp` (`frame.pressedLook`).
- A second test file, `tests/ui/auction_scan_button_saved_test.lua`, covers the saved place and the switch at the first
  opening and "Reset position" before it (the button is made once per load). The damaged values of T011 are checked
  through a drag over a window without a rectangle, which re-places the button by the saved value.
- The validity check first used `ipairs({ x, y })`, which stops at a nil: `{ 5 }` passed as a place. The test of T011
  caught it; each coordinate is now checked on its own (`IsOffset`).
- The page's switch shows its saved value through `Sync` (as the other two switches), and `Sync` also follows
  `SETTINGS_CHANGED("auctionButton")`.
- Review: the hint is set only while a scan can start (whether the game lets a disabled button be dragged is not known,
  V116); `ns.UpdateScanButton(button, hidden)` takes the switch, so a redraw no longer shows the button and hides it
  again; a saved offset has no size bound (a wide UI's offset in the thousands was read as damaged).
- Review: the clamp is on only at a chosen place and while dragging (the default place behaves as in 1.9.0: clamped, a
  window at the screen's top pushed the button over its close button); a tooltip without a reason starts with the
  button's text as its title, so the hint is not drawn in the title's font.
- Review: a Shift drag starts only while the button is enabled, and `Update` ends a drag when the button is disabled
  mid-drag (whether a disabled button gets the drag's end is not known); a drag dropped back at the default place
  saves no place; "Reset position" is active only while a place is saved. A Shift click without a drag still does
  nothing (FR-005, a decision).
- Review: the drag is registered only by a press with Shift (in `OnMouseDown`), so a plain click that moves a little
  keeps its click; the button sits 100 frame levels above the window (in front of its panels when dropped over them);
  `ns.SetReason` also shows the tooltip of a hovered button that showed nothing; `/okf debug` shows the auction button
  place.
- Final review: `ns.SetReason` asks `IsMouseMotionFocus()`, not `IsMouseOver()` (the rectangle alone would take the
  tooltip of another addon's frame lying over the button; the `tests/wow.lua` stub renamed, a test for a pointer in the
  rectangle without the focus); a press is decided by Shift held at its `OnMouseDown` (`shiftPress`), which
  `OnDragStart` and `OnClick` read instead of `IsShiftKeyDown()` again: a Shift let go before the mouse moves still
  drags and never scans. Rejected: the frame level +100 does not cover the auction house's dialogs (they are at 1000 and
  more, its `DialogOverlay` at 1000; research R4). The two test files were named
  `auction_button_test.lua` and `auction_button_saved_test.lua`, `<module>_test` once `_` is dropped, as six earlier
  test files were; the author chose to rename all eight after their subject (`ui/auction_scan_button_test.lua`,
  `ui/auction_scan_button_saved_test.lua`, `catalog/best_catches_orders_test.lua`, `catalog/best_places_ranking_test.lua`,
  `gamedata/camp_bonus_list_test.lua`, `ui/alt_click_test.lua`, `ui/stats_compact_fold_test.lua`,
  `ui/import_export_page_test.lua`), and `testNameProblem` (`tools/addon.mjs`) now drops `_` before it compares.
- The full `npm test` ran out of memory in `catch/auction_list_test.lua` (and would have in the other
  `catch/auction_*` files): those tests open the auction house with no `AuctionHouseFrame`, so the button was made on
  the permissive stub of `tests/wow.lua`, and the stub `IsVisible` (called by the new branch of `ns.SetReason`) walked
  its endless chain of `parent` stubs. `tests/wow.lua` now has an `AuctionHouseFrame` frame, and `IsVisible` and
  `IsInside` stop at a parent that is not a frame of the stubs. The runner got limits per Lua test file (time, and the
  process's resident memory, which also counts fengari's strings outside V8's heap; `tests/lua.mjs` `setLimits`,
  `tests/tools/test_limits_test.mjs`, docs/development.md). Full run: 1998 passed, 0 failed, peak 1470 to 2762 MB (the memory limit is 4096 MB).
- Review of 2026-12-09: the `swallowClick` flag was dropped (a drag starts only from a Shift press, so `shiftPress`
  alone ignores the drag's click; the flag never changed the outcome), and `OnMouseDown` now reads only the left
  button's press: a right press during a drag with Shift already let go reset `shiftPress` and turned the drag's click
  into a scan (a test in `ui/auction_scan_button_test.lua`).
- Review rounds 2 and 3 and the final review of 2026-12-09: the runner's memory-limit message says the other Lua
  files are skipped (the Node tests still run), the summary prints "no time limit" for a simulation, and a loop around
  a pcall that swallows the limit's error stops too (the hook runs at every instruction after its second raise; a test
  in `tools/test_limits_test.mjs`); a limit failure is counted once per file. The contract and ui.md describe
  `ns.UpdateScanButton(button, hidden)`, the new `ns.SetReason` branch and the drag ended by a disable; `/okf scan`
  with the switch off is checked in `ui/scan_buttons_test.lua`. Left as decided: "Reset position" active on a damaged
  saved value (it clears it); the tooltip during a drag is an observation in the checklist's step 3.
