# Implementation Plan: The "Fish" Tab on the Auction House

**Branch**: `038-auction-scan-button` | **Date**: 2026-12-09 (redesign) | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/038-auction-scan-button/spec.md`; the author's quiz of 2026-12-09 (a tab
instead of the movable button). The first design (a switch, the Shift drag, the saved place, "Reset position") was
built and committed (`f833266`); it is superseded and removed by this plan ([research.md](research.md) R1).

## Summary

The button above the auction house window goes. In its place a tab "Fish" at the end of the auction house's tab row,
after Auctionator's tabs, made with the library LibAHTab (MIT, from its own repository) and LibStub, kept in a new
folder `OneKeyFishing/Libs/` loaded first ([research.md](research.md) R2, R3). The addon loads after Auctionator
(`## OptionalDeps: Auctionator`) and makes its tab a frame after the auction house's interaction event, so the tab
lands last (R4). Clicking it shows the addon's panel inside the window (title "OneKeyFishing"): the scan button, a
status line, the last scan time and the catch's price summary, laid out from the left; the two texts come from helpers
shared with the "Auction prices" page (R5, R6). A new account setting `settings.auctionTab` (on by default) and
Auctionator's prices decide whether the tab shows (R7); the page's checkbox replaces the first design's (R8). No new
message, command or module below the UI.

## Technical Context

**Language/Version**: Lua 5.1 (WoW Forever client 1.60.1, Interface 16001); tests in fengari (Lua 5.3)

**Primary Dependencies**: LibStub and LibAHTab-1-0 (embedded, third party, `OneKeyFishing/Libs/`); `AuctionHouseFrame`
and its display modes (`SetDisplayMode`, `AuctionHouseFrameDisplayMode.Buy`) from Blizzard_AuctionHouseUI;
`PLAYER_INTERACTION_MANAGER_FRAME_SHOW` with `Enum.PlayerInteractionType.Auctioneer`; the addon's helpers
(`ns.CreateButton`, `ns.CreateText`, `ns.UpdateScanButton`, `CreateSettingCheckbox`), `ns.Auction`, `ns.Prices`

**Storage**: `OneKeyFishingDB.settings.auctionTab` (boolean, default `true`); the first design's
`settings.auctionButton` and `auctionButtonPos` are dropped from the defaults without a migration (never released;
[data-model.md](data-model.md))

**Testing**: `npm test` (fengari): the real LibStub and LibAHTab load in the tests from the TOC, with the stubs the
library needs (`AuctionHouseFrame:SetDisplayMode` and its display modes, `AuctionHouseFrame.Tabs`, the tab template,
`PanelTemplates_TabResize` / `SelectTab` / `DeselectTab`, `SetHitRectInsets`, `SetTitle`, the interaction event and
its enum; `hooksecurefunc` in both forms, moved from `tests/ui/catalog_link_search_test.lua`); every load of the addon
in a test resets `LibStub` and `AuctionHouseFrame` as a `/reload` does; `npm run check` learns the `Libs/` folder (skipped by the style, layer and ASCII rules; listed in the TOC
first)

**Target Platform**: WoW Forever (Mainline API), Windows and macOS clients

**Project Type**: game add-on (single folder `OneKeyFishing/`)

**Performance Goals**: nothing per frame; the panel redraws on the events the button followed (`AUCTION_STATE`,
`PRICES_CHANGED`, `SETTINGS_CHANGED`) and only while shown

**Constraints**: every LibAHTab call that can raise an error (`CreateTab` asserts) guarded, a failure logged and the
scan left working; no `PanelTemplates_SetNumTabs` / `SetTab` on `AuctionHouseFrame` and nothing written into
`AuctionHouseFrame.Tabs` by the addon (bag taint, R3); nothing protected touched; every new text through `ns.L` with
nine translations; the statistics window's scan button, the minimap entry and `/okf scan` unchanged; a new file and a
TOC change: one game restart for the author

**Scale/Scope**: new: `Libs/LibStub/LibStub.lua`, `Libs/LibAHTab/LibAHTab.lua` (+ their license files),
`UI/AuctionTab.lua` (replaces `UI/AuctionButton.lua`); changed: `OneKeyFishing.toc`, `UI/Settings.lua` (the page),
`UI/Widgets.lua` (the first design's hint removed), `Core/Core.lua` (defaults), `Core/Debug.lua` (one line), ten locale
files, `tools/check.mjs` / `tools/addon.mjs`, `.luacheckrc`; tests: `tests/ui/fish_tab_test.lua` (new; first planned as `auction_tab_test.lua`) replacing the
two `auction_scan_button*_test.lua`, `tests/ui/auction_page_test.lua`, `tests/ui/scan_buttons_test.lua`,
`tests/core/report_sections_test.lua`, `tests/ui/catalog_link_search_test.lua` (its `hooksecurefunc` moves to
`tests/wow.lua`), `tests/wow.lua`; docs and a new checklist

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Policy | The scan still starts only on the player's click and keeps its one-request pace; a tab and a panel are the addon's own frames, not a game action; no new server request; the tab is never selected by the addon (FR-004) | Pass |
| II. Language-independent data | No game data read; new texts through `ns.L` with nine translations, none looked up at load; the title is the addon's name | Pass |
| III. Safe, restorable state | No CVar, gear or camera change; one new saved key with a default; the dropped keys were never released, so no released data is reshaped | Pass |
| IV. Verified Forever API | The auction house's tab code and LibAHTab read from the client export and the library's source ([research.md](research.md) R2-R4); what only the game shows carries V118 and V119 (V120 withdrawn in the review) ([verification.md](verification.md)) with a checklist | Pass |
| V. Checked and tested | Tests for the tab (made, last, hidden by the setting and by Auctionator), the panel (selected, the title, the button, the status, the summary, back to the game's tabs), the page's checkbox and line, the statistics window's button unchanged, the debug line ([quickstart.md](quickstart.md)); the full suite once at the end | Pass |
| VI. Simple boundaries | The tab and panel in `UI/` (layer 3); the libraries in `Libs/` (constitution 1.8.0: below layer 0, unchanged copies from their own repositories with their licenses, used only through their public functions, every call that can raise an error guarded), used only by `UI/AuctionTab.lua`; the summary texts shared from one UI helper instead of two copies; `SETTINGS_CHANGED` with a new key, no new message | Pass |
| Technical Constraints | `Libs/` files ship with their license files and `Libs/README.md`, and are exempt from the ASCII and 120-character rule as unchanged copies (constitution 1.8.0; `LibAHTab.lua` and `LibStub.lua` have lines over 120 characters); no packager keyword in them (the library's `.toc` with `@project-version@` is not copied) | Pass |

**Post-design re-check (after Phase 1)**: all pass after the constitution's amendment 1.8.0 (2026-12-09, asked for by
`/speckit-analyze`: the shipped files, the ASCII exception and the layer of `Libs/`). The library's need is justified
below (Complexity Tracking).

## Project Structure

### Documentation (this feature)

```text
specs/038-auction-scan-button/
├── spec.md                      # the spec (redesigned 2026-12-09)
├── plan.md                      # this file
├── research.md                  # Phase 0: R1-R10
├── data-model.md                # Phase 1: the saved key, the tab's states
├── contracts/auction-tab.md     # Phase 1: ns.AuctionTab, the shared texts, the page's rows, the libraries
├── quickstart.md                # Phase 1: what the tests prove, the in-game steps
├── verification.md              # V116, V117, V120 withdrawn; V118, V119 (open)
├── checklists/requirements.md
└── tasks.md                     # /speckit-tasks (the first design's tasks and "As built" kept)
```

### Source Code (repository root)

```text
OneKeyFishing/
├── OneKeyFishing.toc      # ## OptionalDeps: Auctionator; Libs/ first; UI/AuctionTab.lua instead of UI/AuctionButton.lua
├── Libs/LibStub/          # LibStub.lua + its license note (public domain)
├── Libs/LibAHTab/         # LibAHTab.lua + LICENSE (MIT), from the library's repository
├── UI/AuctionTab.lua      # the tab, the panel, its redraw (R4-R7; VERIFY V118, V119)
├── UI/AuctionButton.lua   # removed
├── UI/Settings.lua        # the page: the checkbox and the line (R8); the summary texts shared (R6)
├── UI/Widgets.lua         # the first design's hint removed from ns.ShowReasonOnHover (R9)
├── Core/Core.lua          # default settings.auctionTab = true; auctionButton, auctionButtonPos gone
├── Core/Debug.lua         # "auction tab: on/off/hidden (Auctionator)"
└── Locales/*.lua          # the first design's texts out, the tab's in (R10)
tests/
├── ui/fish_tab_test.lua                    # new; replaces ui/auction_scan_button_test.lua and _saved_test.lua
├── ui/auction_page_test.lua, ui/scan_buttons_test.lua, core/report_sections_test.lua   # changed
└── wow.lua                # the auction house tab stubs; the first design's drag stubs removed
tools/check.mjs, tools/addon.mjs, .luacheckrc   # the Libs/ folder
docs/
├── architecture/ui.md (the tab), core.md (the saved key), development.md or core.md (Libs/ as a layer below Core)
├── checklists/auction-scan-button.md (rewritten), checklists/README.md
CLAUDE.md                  # the UI row's AuctionTab, the Libs/ layer, the third-party rule
CHANGELOG.md, OneKeyFishing/README.md   # under [Unreleased]: the Fish tab and its checkbox instead of the button
```

**Structure Decision**: the existing layout plus `Libs/` for embedded third-party libraries, loaded first and outside
the layers' rules; everything of the feature itself stays in `UI/`.

## Complexity Tracking

| Addition | Why needed | Simpler alternative rejected because |
|---|---|---|
| Third-party code (`Libs/LibStub`, `Libs/LibAHTab`) | A tab in the auction house's row without the bag taint the game's tab functions cause, sharing one library instance (LibStub) with Auctionator so the tabs line up in one row | Own code of the same technique: more code to keep, and landing after Auctionator's tabs would mean reading Auctionator's private frames; the game's `PanelTemplates` tab path: bag taint after a reopening (R3) |
