---

description: "Task list for spec 038: the Fish tab on the auction house (the first design, a movable button, superseded)"
---

# Tasks: The "Fish" Tab on the Auction House

**Input**: `specs/038-auction-scan-button/` (spec, plan, research R1-R10, data-model, contracts/auction-tab.md,
quickstart, verification V116-V120); the author's quiz of 2026-12-09 in the spec

**Tests**: included (CLAUDE.md, constitution V: a change of logic that runs without the game gets a test). Tests run in
fengari (Lua 5.3); the addon stays free of 5.1/5.3 differences. While building, only the test files a task adds or
edits, or that fail, are run (`npm test -- <filter>`); the full `npm test` runs once, after the final review (T026).

**Paths**: addon files under `OneKeyFishing/`, tests under `tests/<area>/`, documents in the repository root.

## First design (superseded)

Built and committed on 2026-12-09 (`f833266`, its tasks T001-T024 done, T025 the in-game run): a checkbox "Show the scan
button on the auction house", a Shift drag of the button with its place kept for the account as an offset from the
window's top right corner (`db.auctionButtonPos`), "Reset position" on the "Auction prices" page, a "Shift + drag to
move" hint in the tooltip, VERIFY V116 (the drag) and V117 (the clamp). Its review rounds also gave lasting results kept
by the redesign: `ns.SetReason` shows the tooltip of a resting pointer's scan button when a reason appears, asking
`IsMouseMotionFocus()`; `tests/wow.lua` has an `AuctionHouseFrame` frame and `IsVisible` / `IsInside` stop at a parent
that is not a stub frame; the test runner has time and memory limits per Lua file; eight test files were renamed after
their subject.

**Rejected** in the in-game check of 2026-12-09 (step 3.2): after a plain press released outside the button, Shift drags
stopped working until the auction house closed. The drag was registered in each press's own `OnMouseDown`, and its
clearing call `RegisterForDrag()` without a button has a non-nilable argument in the client's documentation (research
R1). The author chose a tab in the auction house's own row instead, which cannot cover another addon's controls at all;
V116 and V117 are withdrawn and the code goes (T011).

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**: US1 scan from the Fish tab, US2 switch the tab off, US3 Auctionator's prices

## Architecture rules for this change (CLAUDE.md, constitution I to VI)

- **The feature in `UI/`**: `UI/AuctionTab.lua` (the tab, the panel), `UI/Settings.lua` (`CreateAuctionPage`),
  `UI/Widgets.lua` (the shared texts). `Auction.IsOffered`, `Auction.CanScan`, `Auction.Scan` stay as they are: the
  statistics window's scan button, the minimap menu's scan entry and `/okf scan` must not change (FR-008).
- **Third-party code in `Libs/`** (research R3; constitution 1.8.0, Principle VI and Technical Constraints): LibStub
  and LibAHTab-1-0, unchanged copies from `github.com/Auctionator/LibAHTab` with their licenses and `Libs/README.md`,
  loaded first in the TOC, below layer 0 and outside the layer rule, exempt from the ASCII and 120-character rule, not
  from the packager keyword rule; only `UI/AuctionTab.lua` uses LibAHTab, through its public functions, every call that
  can raise an error guarded. Nothing is taken from Auctionator's own files (its license is "All Rights
  Reserved").
- **No game tab functions on the window**: no `PanelTemplates_SetNumTabs` / `PanelTemplates_SetTab` on
  `AuctionHouseFrame`, nothing written into `AuctionHouseFrame.Tabs` by the addon (bag taint, R3). The addon never
  selects its tab (FR-004).
- **Saved key** (data-model.md, verbatim): `settings.auctionTab` "boolean", default "`true`", written by "the "Auction
  prices" page's checkbox (`CreateSettingCheckbox`: fires `SETTINGS_CHANGED("auctionTab")`)", account-wide; no
  `DB_SCHEMA` bump. The first design's `settings.auctionButton` and `auctionButtonPos` leave the defaults without a
  migration (never released).
- **Texts**: new `"Show the Fish tab on the auction house"` with its nine translations in the same change as its use;
  the tab's name is the existing `L["Fish"]`; the title `"OneKeyFishing"` is the addon's name, not translated; out:
  `"Show the scan button on the auction house"`, `"Reset position"`, `"Shift + drag to move"`. No `L[...]` while the
  files load.
- **No new message or command**: `SETTINGS_CHANGED` gets the key `"auctionTab"`. New files and a TOC change: the author
  restarts the game after the update.
- **VERIFY markers**: `-- VERIFY(V118): <what>` where the tab is made, `-- VERIFY(V119): <what>` at `CreateTab` (the
  panel shown by the library, no taint), `-- VERIFY(V120): <what>` at the `SetDisplayMode(... .Buy)` call
  (verification.md).

---

## Phase 1: Setup

- [X] T001 Record the baseline: `npm run check` (its counts of Lua files and globals) and the test counts of
  `npm test -- ui/auction`, `npm test -- ui/scan_buttons` and `npm test -- core/report_sections` (no full run,
  constitution V)
- [X] T002 [P] Copy the libraries from `github.com/Auctionator/LibAHTab` at commit `2ddbec5` (2026-10-02,
  `LibAHTab-1-0` minor 5, which knows `WOW_PROJECT_CAMELOT`, Forever's project ID 18) unchanged:
  `LibAHTab.lua` to `OneKeyFishing/Libs/LibAHTab/LibAHTab.lua`, `LICENSE` (MIT) to
  `OneKeyFishing/Libs/LibAHTab/LICENSE`, `LibStub/LibStub.lua` to `OneKeyFishing/Libs/LibStub/LibStub.lua` (public
  domain, stated in its own header: no separate license file exists, so `Libs/README.md` records it); add `OneKeyFishing/Libs/README.md` naming each library, its source, commit and license.
  Not the library's `.toc` (it holds `@project-version@`) or `.xml`
- [X] T003 Edit `OneKeyFishing/OneKeyFishing.toc`: `## OptionalDeps: Auctionator`; `Libs\LibStub\LibStub.lua` and
  `Libs\LibAHTab\LibAHTab.lua` first, before `Core/Localization.lua` (the same TOC path style as the other lines);
  `UI\AuctionButton.lua` stays until T011, and T012 puts `UI\AuctionTab.lua` in its place
- [X] T004 Teach the tools the `Libs/` folder in `tools/addon.mjs` and `tools/check.mjs` (constitution 1.8.0): a TOC
  line under `Libs/` is allowed (first, before every area folder); files under `Libs/` are skipped by the ASCII and
  line-length rules, the style, layer, `CreateFrame`, `GameData` and localization rules, and keep the packager keyword
  rule; the only files allowed under `Libs/` are the Lua files the TOC lists, each library's license file (a library
  whose license is stated in its Lua file's header, as LibStub's, has none) and `Libs/README.md`; the packaged addon includes `Libs/` with the
  license files (check `ADDON_EXTRAS` / `.pkgmeta`); `.luacheckrc` excludes `OneKeyFishing/Libs/` and adds `LibStub`
  to `read_globals`; extend the test of the changed tool function in `tests/tools/` with a `Libs/` case

**Checkpoint**: `npm run check` passes with the libraries in the TOC.

---

## Phase 2: Foundational (stubs and the shared texts: additions only)

- [X] T005 Stub the auction house's tabs in `tests/wow.lua` (documented in its header list, "spec 038"):
  `hooksecurefunc` in both of the game's forms, `(name, hook)` for a global and `(table, name, hook)` for a table's
  function, running the hook after the original with the same arguments; the original read with a plain
  `target[name]` (not `rawget`: a stub frame's methods live in its metatable, so `rawget` would replace
  `AuctionHouseFrame:SetDisplayMode` with an empty function); none exists in `tests/wow.lua` today, so this moves the
  copy of `tests/ui/catalog_link_search_test.lua` (lines 8-19) into `tests/wow.lua` and removes it there (no
  duplicate); `tests/core/blocked_test.lua` and `tests/ui/alt_click_test.lua` keep their own, which override it. The
  real stub now also wraps the addon's global hooks in every test file (`UI/ItemHooks.lua` on
  `HandleModifiedItemClick`; `Core/Core.lua` skips its hook while `DisplayInterfaceActionBlockedMessage` is not a
  function): run `npm test -- ui/alt_click ui/catalog_link_search core/blocked` and every test file that calls
  `HandleModifiedItemClick` (grep), and fix what the hook changes;
  `AuctionHouseFrame.Tabs` holding three buttons (Buy, Sell, Auctions) of `AuctionHouseFrameDisplayModeTabTemplate`;
  `AuctionHouseFrameDisplayMode` with `Buy`, `ItemSell`, `Auctions` lists; `AuctionHouseFrame:SetDisplayMode(mode)`
  recording `displayMode` and `modesSet` (each call), hiding the panel frames of no mode; `AuctionHouseFrame:SetTitle`
  (`title`); `PanelTemplates_TabResize`, `PanelTemplates_SelectTab` / `DeselectTab` (`tab.selected`),
  `PanelTemplates_SetNumTabs` / `SetTab` recording a call (a test asserts none); `Frame:SetHitRectInsets`,
  `Frame:IsObjectType("Frame")`; `WOW_PROJECT_ID`, `WOW_PROJECT_MAINLINE` (1), `WOW_PROJECT_CAMELOT` (18);
  `Enum.PlayerInteractionType.Auctioneer`; a helper `open_auction_house()` firing
  `PLAYER_INTERACTION_MANAGER_FRAME_SHOW` (Auctioneer) and `AUCTION_HOUSE_SHOW`, showing `AuctionHouseFrame` and setting
  the Buy mode as the game's `OnShow` does, and `close_auction_house()`. Only additions here: the
  first design's stubs and the reset of the auction house per load go with its tests (T011)
- [X] T006 [P] Move `PriceSourceText()` and `CatchCountsText(counts)` from `OneKeyFishing/UI/Settings.lua` to
  `OneKeyFishing/UI/Widgets.lua` as `ns.PriceSourceText()` and `ns.CatchCountsText()` (the counts from
  `ns.Prices.CountSources()` inside it); the "Auction prices" page calls them; `tests/ui/auction_page_test.lua` still
  passes unchanged for those lines

**Checkpoint**: `npm run check` passes; `npm test -- ui/auction_page ui/auction_scan_button` pass (the first design still
in place; nothing removed yet).

---

## Phase 3: User Story 1 - Scan from the Fish tab (Priority: P1) 🎯 MVP

**Goal**: a "Fish" tab at the end of the auction house's tab row shows the addon's panel with the scan button, the
status, the last scan time and the counts; the button above the window is gone.

**Independent Test**: open the auction house: Buy shows, the last tab is "Fish"; click it: title "OneKeyFishing", the
panel; scan: the status follows the progress; click Buy: the game's view back.

### Tests for User Story 1 (write first; they fail before T012)

- [X] T007 [US1] In a new `tests/ui/auction_tab_test.lua`: the real LibAHTab is loaded (`LibStub("LibAHTab-1-0")`); no
  tab before the first opening; `open_auction_house()` then one frame: the tab `"Fish"` exists, anchored after the
  game's last tab, its panel hidden; a stand-in tab another addon makes with the same library inside its own handler of
  the interaction event lands before "Fish"; a second opening makes no second tab; `PanelTemplates_SetNumTabs` /
  `SetTab` never called and `#AuctionHouseFrame.Tabs` still 3; a `CreateTab` that raises an error (the library
  replaced by one that asserts) leaves an entry in the error log, no tab, no error out of the handler, and the
  statistics window's scan button still scans; two loads in one file (`load_addon`, then `login_with`): the second
  starts with no tab, as after a `/reload` (FR-001, FR-010; spec edge case "The tab cannot be made")
- [X] T008 [US1] Same file: a click on the tab hides the game's views (`SetDisplayMode({})`), shows the panel, marks the
  tab selected, the game's tabs deselected, the title `"OneKeyFishing"`; `SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)`
  hides the panel and deselects the tab; a reopening shows Buy with the panel hidden; the addon calls `SetSelected` on
  no event (FR-002, FR-004)
- [X] T009 [US1] Same file: the panel's button reads "Scan fish prices" and a click runs `ns.Auction.Scan` (a spy); it is
  disabled with the reason on hover while `Auction.CanScan()` is false; the status line reads `"Scanning %d/%d"` while a
  scan runs, `"Auction house not answering"` while stalled, `Auction.WhyNot()` otherwise, empty when ready; the source
  and counts lines equal `ns.PriceSourceText()` and `ns.CatchCountsText()`; `AUCTION_STATE` and `PRICES_CHANGED` redraw
  it while shown; a panel shown again shows the current state (FR-003)


### Implementation for User Story 1 (T010, T011, T012: one change, the button replaced by the tab)

- [X] T010 [US1] In `OneKeyFishing/Core/Core.lua` defaults (one change with T011 and T012): `settings.auctionTab = true` ("boolean", default "`true`");
  remove `settings.auctionButton` and `auctionButtonPos`; no `DB_SCHEMA` bump, no migration
- [X] T011 [US1] Remove the first design (one change with T010 and T012): delete `OneKeyFishing/UI/AuctionButton.lua` (and its TOC line), `tests/ui/auction_scan_button_test.lua`,
  `tests/ui/auction_scan_button_saved_test.lua`; in `OneKeyFishing/UI/Widgets.lua` drop `button.hint` and the title
  line from `ns.ShowReasonOnHover`, and the `hidden` argument of `ns.UpdateScanButton`; keep `ns.SetReason`'s
  motion-focus branch and move its tests (a resting pointer gets the tooltip; a frame over the button keeps its own)
  into `tests/ui/scan_buttons_test.lua` on the statistics window's button; in `CreateAuctionPage` of
  `OneKeyFishing/UI/Settings.lua` replace the first design's checkbox with `"Show the Fish tab on the auction house"`
  (`CreateSettingCheckbox`, key `auctionTab`), keep the line under it, remove the "Reset position" row, and let `Sync`
  run on `SETTINGS_CHANGED("auctionTab")` in place of `"auctionButton"`; add `L["Show the Fish tab on the auction
  house"]` to `OneKeyFishing/Locales/enUS.lua` and its nine translations to `deDE`, `esES`, `esMX`, `frFR`, `koKR`,
  `ptBR`, `ukUA`, `zhCN`, `zhTW` (the tab named as each file names `L["Fish"]`); remove `"Show the scan button on the
  auction house"`, `"Reset position"`, `"Shift + drag to move"` from the ten locale files (grep: no other use); remove
  the auction button place line from `OneKeyFishing/Core/Debug.lua` (T023 adds the tab's); the first design's tests of
  the page in `tests/ui/auction_page_test.lua` follow the new key (T014 completes them); remove the first design's
  stubs of `tests/wow.lua` nothing else uses (`RegisterForDrag`, `StartMoving`, `StopMovingOrSizing`, `moved_to`,
  `SetMovable`, `SetClampedToScreen`, `no_rect`, `pressedLook`, `shift_down` / `IsShiftKeyDown` if
  `tests/ui/alt_click_test.lua` keeps its own; grep first); and make every load of the addon in a test
  (`LoadAndEnter`: `load_addon`, `login_with`) start as a `/reload` does in the game: `LibStub` cleared, so the
  libraries load anew with no tab, and a fresh `AuctionHouseFrame` with its three tabs (one Lua state serves a whole
  test file, and `NewLibrary` of the same minor would keep the old state). This waits for this step because the first
  design's tests set the window's size and place before `load_addon()` (`tests/ui/auction_scan_button_test.lua:5-7`,
  `auction_scan_button_saved_test.lua:4-6`), which a fresh frame would lose; with them gone, remove the now needless
  `AuctionHouseFrame = CreateFrame(...)` of `tests/ui/scan_buttons_test.lua:5`. T010, T011 and T012 land as one change: the button's file
  is the only reader of `L["Scan fish prices"]`, `L["Scanning %d/%d"]` and of the global `AuctionHouseFrame`, which
  `npm run check` would report unused between them, and no step may leave a key or a setting the code still reads

- [X] T012 [US1] Create `OneKeyFishing/UI/AuctionTab.lua` and put its line `UI\AuctionTab.lua` in the TOC where
  `UI\AuctionButton.lua` was:
  - **The panel**: a child of `AuctionHouseFrame` on the Auctions view's area (`LEFT` 5, `RIGHT` 0, `TOP` -42, `BOTTOM`
    27 above the money frame, research R2), laid out from the top left with the settings pages' padding: the button
    (`ns.CreateButton`, `ns.ShowReasonOnHover`, `ns.UpdateScanButton`, a click `ns.Auction.Scan()`), the status line,
    the source line, the counts line (`ns.CreateText`); `Update()` on `OnShow` and, while shown, on `AUCTION_STATE`,
    `PRICES_CHANGED`, `SETTINGS_CHANGED`; no `L[...]` at load.
  - **The tab**: on `PLAYER_INTERACTION_MANAGER_FRAME_SHOW` with `Enum.PlayerInteractionType.Auctioneer`, while the tab
    is wanted and not made, `C_Timer.After(0, ...)`, then the library from `LibStub("LibAHTab-1-0", true)` (nil: no
    tab) and, unless `DoesIDExist("OneKeyFishing")`, `CreateTab("OneKeyFishing", panel, L["Fish"], "OneKeyFishing")`
    called through `ns.Safe` (the `C_Timer.After` callback runs outside the message bus' guard; the library asserts),
    so a library error goes to the error log and nothing else breaks; markers V118 (where the tab is made) and V119
    (at `CreateTab`).
  - **Globals**: `AuctionHouseFrameDisplayMode` and any other new WoW global the file reads in `.luacheckrc`
    `read_globals` (constitution IV).
- [X] T013 [US1] Run `npm test -- ui/auction_tab` until T007-T009 pass; `npm run check`


**Checkpoint**: the tab, the panel and the scan from it work; US1 is the MVP.

---

## Phase 4: User Story 2 - Switch the tab off (Priority: P2)

**Goal**: a checkbox on the "Auction prices" page shows or hides the tab; with it off, a line names the other ways to
scan.

**Independent Test**: untick the checkbox: the line shows; open the auction house: no tab; the statistics window's button
scans; tick: the tab at the next opening.

### Tests for User Story 2 (write first)

- [X] T014 [P] [US2] In `tests/ui/auction_page_test.lua`: the checkbox `"Show the Fish tab on the auction house"` is on
  for a new account and after an update; a click writes `settings.auctionTab` and fires
  `SETTINGS_CHANGED("auctionTab")`; the line `"The scan stays in the statistics window, the minimap menu and /okf
  scan."` shows only with the checkbox off and the prices not from Auctionator; the page has no `"Reset position"`
  (FR-005, FR-006, FR-007)
- [X] T015 [P] [US2] In `tests/ui/auction_tab_test.lua`: with `settings.auctionTab = false` the first opening makes no
  tab; a made tab is hidden at the next opening after the setting goes off, and shown again after it goes on; a
  `login_with` saved data holding `auctionTab = false` makes no tab; with the auction house open, `SETTINGS_CHANGED
  ("auctionTab")` hides or shows the made tab at once (the checkbox is out of reach then, but a `/run` or another
  addon can switch it; FR-006 asks only for the next opening); a `SETTINGS_CHANGED("auctionTab")` or a
  `PRICES_CHANGED` before any tab of any addon exists raises no error (the library's `GetButton` fails while it has
  made no tab) (FR-001, FR-006, SC-003)
- [X] T016 [P] [US2] In `tests/ui/scan_buttons_test.lua`: with `settings.auctionTab = false` the statistics window's
  scan button, the minimap menu's scan entry and `/okf scan` start a scan as before (FR-008)

### Implementation for User Story 2

- [X] T017 [US2] In `CreateAuctionPage` of `OneKeyFishing/UI/Settings.lua`: make the rows T011 put there pass T014
  (the line shown only with the checkbox off and the prices not from Auctionator, `Sync` on
  `SETTINGS_CHANGED("auctionTab")`); no new text
- [X] T018 [US2] In `OneKeyFishing/UI/AuctionTab.lua`: `Wanted()` = `settings.auctionTab` and not
  `Prices.UsesAuctionator()`; the made tab's button shown or hidden on each opening and on
  `SETTINGS_CHANGED("auctionTab")`, taken by `GetButton("OneKeyFishing")` only after `DoesIDExist("OneKeyFishing")`
  (constitution VI: `GetButton` raises an error while the library has made no tab); not made while not wanted (R4)
- [X] T019 [US2] Run `npm test -- ui/auction_page ui/auction_tab ui/scan_buttons`; `npm run check`

**Checkpoint**: US1 and US2 work on their own.

---

## Phase 5: User Story 3 - Auctionator's prices (Priority: P3)

**Goal**: with Auctionator's prices there is no tab and the checkbox is disabled, keeping its value.

**Independent Test**: Auctionator's prices on: no tab, the checkbox grey with its value; off: active, the tab back at the
next opening.

### Tests for User Story 3 (write first)

- [X] T020 [P] [US3] In `tests/ui/auction_tab_test.lua`: with `Prices.UsesAuctionator()` true no tab is made, a made tab
  is hidden; `PRICES_CHANGED` after Auctionator fails shows it again; the tab hidden while selected calls
  `AuctionHouseFrame:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)`, the panel hides and Buy shows (FR-009, the
  spec's first edge case)
- [X] T021 [P] [US3] In `tests/ui/auction_page_test.lua`: with Auctionator's prices the checkbox is disabled, shows its
  saved value and the line is hidden; turned off (or failed, `PRICES_CHANGED`), the checkbox is active at once (FR-009)

### Implementation for User Story 3

- [X] T022 [US3] In `OneKeyFishing/UI/AuctionTab.lua`: `PRICES_CHANGED` re-applies `Wanted()`; hiding the tab while its
  panel shows calls `AuctionHouseFrame:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)` (marker V120); in
  `CreateAuctionPage` `Sync` disables the checkbox while `UsesAuctionator()` (its label grey, its value kept); run
  `npm test -- ui/auction_tab ui/auction_page`

---

## Phase 6: Documents and polish

- [X] T023 [P] `/okf debug` in `OneKeyFishing/Core/Debug.lua`: one line `auction tab: on` / `off` / `hidden
  (Auctionator)` (plus `made` once the library's tab exists), from `ns.db.settings`, `ns.Prices` and the library
  (`LibStub("LibAHTab-1-0", true)`, nil-checked, then `DoesIDExist("OneKeyFishing")`; `Libs/` is below layer 0, so Core
  may read it) only (Debug reads no UI module); its test in `tests/core/report_sections_test.lua` in place of the first design's "auction button place" test
- [X] T024 [P] Documents: `docs/architecture/ui.md` (the Fish tab and its panel in place of the button; the shared texts;
  `ns.ShowReasonOnHover` without the hint), `docs/architecture/core.md` (`settings.auctionTab` in the saved fields; the
  first design's two gone; `Libs/` in "Layers" as third-party code below layer 0, outside the layer rule),
  `docs/development.md` (the `Libs/` folder: unchanged copies with their licenses, what `npm run check` skips),
  `docs/forever-api.md` (the auction house's tabs and display modes, `WOW_PROJECT_CAMELOT = 18`, from the client
  export), `CLAUDE.md` (the UI row: `UI/AuctionTab.lua`; the layer table and the architecture: `Libs/` as in constitution
  1.8.0; the third-party rule: unchanged copies, only through their public functions, every call that can raise an error
  guarded, nothing of Auctionator's files; the Workflow's ASCII and packaging notes; 038 still listed with a
  `verification.md`; and, beside the VERIFY rule, one sentence: a marker whose code is removed is withdrawn, its
  `verification.md` row says "Withdrawn" and why, as V116 and V117 here; the same sentence in `docs/development.md`),
  `README.md` (the layout: `Libs/`, the third-party licenses), `CHANGELOG.md` `[Unreleased]` and
  `OneKeyFishing/README.md` (the Fish tab and its checkbox; the first design's lines rewritten, never released); check
  `docs/checklists/fishing-mode.md` and `docs/research/notifications-settings-research.md` for references to the first
  design (history stays as it is)
- [X] T025 [P] Rewrite `docs/checklists/auction-scan-button.md` from the template of `docs/checklists/README.md` with the
  six steps of quickstart.md, "In game" (V118 at step 1, V119 at steps 2 and 4, V120 at step 6), every `/run` counted
  to at most 255 characters; its row in `docs/checklists/README.md`
- [X] T026 Look for dead code and duplicates (a first-design remnant: `auctionButton`, `AuctionButton`, `hint`, the
  drag stubs; a second copy of the summary texts); make sure the three `VERIFY` markers are in the code and V116 / V117
  in none; grep the repository for the names the author keeps out of it (zero matches); review against FR-001 to FR-011,
  SC-001 to SC-005 and the quickstart table; run the review-fix loop (real findings only, all fixed in the loop) and
  record what differs from these tasks in "As built"; then `npm run check` and the full `npm test` once, alone; compare
  with T001
- [X] T027 Hand `docs/checklists/auction-scan-button.md` to the author (a game restart first: new files, a TOC change),
  one check per message; record the answers in `specs/038-auction-scan-button/verification.md` (V118-V120 confirmed or
  accepted); a marker leaves the code only then; facts confirmed go into `docs/forever-api.md`

---

## Dependencies & Execution Order

### Phase Dependencies

- Setup (T001-T004): T002 before T003 (the files the TOC names); T004 with T003.
- Foundational (T005-T006): after Setup; T005 before every test task.
- US1 (T007-T013) after Foundational, with T010, T011 and T012 as one change (`npm run check` between them would
  fail); US2 (T014-T019) and US3 (T020-T022) after US1 (they change `UI/AuctionTab.lua`).
- Polish (T023-T027) after the stories; T026 then T027 last.

### Within Each User Story

- Tests first, failing; then the implementation; then the story's own test files.

### Parallel Opportunities

- T002 beside T001; T006 beside T005; T007, T008, T009 in one file, one after another; T014,
  T015, T016 beside each other; T018 beside T017; T020 beside T021; T023, T024, T025 beside each other.

### Parallel Example: User Story 2

```text
T014 tests/ui/auction_page_test.lua   T015 tests/ui/auction_tab_test.lua   T016 tests/ui/scan_buttons_test.lua
then T017 UI/Settings.lua beside T018 UI/AuctionTab.lua
```

## Implementation Strategy

### MVP First

Setup, Foundational, then US1: the tab and its panel answer the request (nothing over the window). Stop and check the
tab's place and the panel in game if wanted (V118, V119).

### Incremental Delivery

US2 (the checkbox) and US3 (Auctionator) are small additions to the same file and the page; the documents and the
checklist follow; one review-fix loop and one full test run at the end.

## Notes

- One commit for the redesign on top of `f833266` when the author asks (no commit or push without the author's word).
- New files and a TOC change: a game restart, not `/reload`.
- Spec 025's verification IDs are V107-V115; this spec's V116-V117 (withdrawn) and V118-V120.

## As built

What differs from the tasks above, and what the tasks did not say:

- **The test file** is `tests/ui/fish_tab_test.lua`, not `auction_tab_test.lua`: `npm run check` reserves a name after
  a module (`UI/AuctionTab.lua`) for that module's own test file, and this one tests the tab as a whole (the library,
  the window's stub, the panel). `plan.md` and `quickstart.md` name it.
- **`LibStub`** went into `.luacheckrc` `read_globals` with T012 (its first use, `UI/AuctionTab.lua`), not with T004;
  `AuctionHouseFrameDisplayMode` came with it and went again with the call of review round 1. `tests/wow.lua` lists `LibStub` in `NIL_GAME_DATA`, so a test sees no
  permissive stub before the TOC's copy loads.
- **`.gitattributes`** has `OneKeyFishing/Libs/*/** -text`: git keeps the libraries' CRLF files byte for byte, so a
  checkout on any system matches the source commit (`Libs/README.md`).
- **`tests/wow.lua`** lost the first design's `SetFrameLevel` / `GetFrameLevel` stubs as well as the drag ones (no
  remaining user); it gained `IsObjectType`, `SetHitRectInsets` (the library's tab template), a real `hooksecurefunc`
  in both forms (`tests/ui/catalog_link_search_test.lua` dropped its own copy), `PanelTemplates_SelectTab` /
  `DeselectTab`, `strmatch`, the project constants and the auction house window with its three tabs and display
  modes (`new_auction_house`, `open_auction_house`, `close_auction_house`).
- **The panel** keeps its parts as fields (`scanButton`, `status`, `source`, `counts`) for the tests; the status line
  reads the short "Auction house not answering" while stalled (the button's reason on hover says the rest), else
  `Auction.WhyNot()` or nothing.
- **`/okf debug`** writes the tab's line at the end of the "Auction scan" section (`auction tab: on, made`).
- **`tasks.md` T023** was cut short in the commit of the redesign; its last words are restored.
- **Review round 1** (2026-12-09), all fixed: (1) high: T022's `SetDisplayMode(Buy)` from addon code runs
  `PanelTemplates_SetTab` (the client export), the bag taint of R3; the tab that must hide while selected now stays
  until its panel hides (the panel's `OnHide`), the call is gone and V120 is withdrawn (spec edge case, R7, the
  contract, the data model, the checklist amended); (2) medium: the panel was made shown, so a `CreateTab` that failed
  left it over the Buy view; it is made hidden, and the failure test checks it (fails without the fix); (3) low: the
  unused `Frame:GetRight` stub removed, the `.gitattributes` comment corrected (only `LibStub.lua` is CRLF).
- **Review round 2** (2026-12-09): the fixes hold; one low, fixed: a click on the kept tab itself made the library
  hide every panel (ours: `OnHide`, the tab hidden) before it showed ours again, leaving the panel without its tab;
  the `OnHide` now applies the rule a frame later (`C_Timer.After(0)`, through `ns.Safe`), tested.
- **Code review (high), round 1** (2026-12-09): (1) the panel's counts did not follow a catch, a reset or the item data
  arriving after a login, as the page's do (FR-003); the page's once-a-second follow-up moved into
  `ns.FollowCatchCounts` (`UI/Widgets.lua`), used by both, tested; (2) with Auctionator's prices and the panel kept,
  the status repeated the source line's sentence; it is empty then; (3) the gap after a hidden tab is the spec's
  accepted edge case, now named in `Make`'s comment.
- **Code review (high), round 2**: no bug; a comment of `CreateAuctionPage` corrected (a made tab follows the switch
  at once). Not changed: no migration for the first design's keys (never released, left unread, `core.md`); the tab
  ID written twice (`UI/AuctionTab.lua`, `Core/Debug.lua`: Debug reads no UI module), tied by the report's test.
- **In game** (T027, 2026-12-09): the checklist passed, steps 1 to 6; V118 and V119 confirmed and their markers
  removed (no `VERIFY` marker left in the feature's code).
- **Counts** against T001 (84 Lua files, 161 globals; `ui/auction` 36, `ui/scan_buttons` 9, `core/report_sections` 18
  tests): 86 Lua files (the two libraries; `UI/AuctionTab.lua` replaced `UI/AuctionButton.lua`), 162 globals;
  `ui/fish_tab` 24, `ui/auction_page` 16, `ui/scan_buttons` 11, `core/report_sections` 18, `tools/libs_check` 8,
  `tools/release_files` 4 (the first design's two test files are gone). The full `npm test` at the end: 2015 passed, 0 failed; after the code review (high): 2016 passed, 0 failed.
