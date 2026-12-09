# Implementation Plan: The Scan Button on the Auction House

**Branch**: `038-auction-scan-button` | **Date**: 2026-12-09 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/038-auction-scan-button/spec.md`; the author's decisions of 2026-12-09
(research section 13 on the branch `025-fishing-extravaganza`, repeated in the spec)

## Summary

The "Scan fish prices" button above the auction house window gets a switch and a place of its own. A new account setting
`settings.auctionButton` (on by default) hides it at once from the "Auction prices" page ([research.md](research.md)
R2); `UI/AuctionButton.lua` applies it after the shared `ns.UpdateScanButton`, so the statistics window's button, the
minimap menu and `/okf scan` are untouched (R1). The button moves by Shift + drag, a plain click still scans (R4); its
place is kept for the account as an offset from the window's top right corner (`db.auctionButtonPos`, R3), and "Reset
position" on the page puts it back (R5). The tooltip names the Shift drag through a hint line of
`ns.ShowReasonOnHover` (R6). While the prices come from Auctionator both controls are disabled and keep their values
(R7). No new message, command, file or module below the UI.

## Technical Context

**Language/Version**: Lua 5.1 (WoW Forever client 1.60.1, Interface 16001); tests in fengari (Lua 5.3)

**Primary Dependencies**: the frame API already in use (`SetMovable`, `SetClampedToScreen`, `RegisterForDrag`,
`StartMoving`, `StopMovingOrSizing`, `GetRight` / `GetBottom` / `GetTop`, `IsShiftKeyDown`, `GameTooltip`),
`AuctionHouseFrame`; the addon's settings helpers (`CreateSettingCheckbox`, `CreateButton`), `ns.UpdateScanButton`,
`ns.ShowReasonOnHover`, `ns.Prices.UsesAuctionator`; no library, no new WoW global

**Storage**: `OneKeyFishingDB.settings.auctionButton` (boolean, default `true`) and `OneKeyFishingDB.auctionButtonPos`
(`{ x, y }` or nil); defaults by `ApplyDefaults`, no `DB_SCHEMA` bump ([data-model.md](data-model.md))

**Testing**: `npm test` (fengari; `tests/wow.lua` stubs to add: `IsShiftKeyDown` from a settable flag, `RegisterForDrag`
and the drag scripts run by a helper, `StartMoving` / `StopMovingOrSizing` recorded, `GetRight` / `GetBottom` /
`GetTop` of an anchored frame, an `AuctionHouseFrame` with a size and a place), `npm run check`

**Target Platform**: WoW Forever (Mainline API), Windows and macOS clients

**Project Type**: game add-on (single folder `OneKeyFishing/`)

**Performance Goals**: nothing per frame; a redraw on the events the button already follows

**Constraints**: nothing protected (the addon's own button, a child of the auction house window); every new text
through `ns.L` with nine translations; the statistics window's scan button must not change

**Scale/Scope**: changed: `UI/AuctionButton.lua`, `UI/Settings.lua` (the auction page), `UI/Widgets.lua` (the hint
line), `Core/Core.lua` (two defaults), ten locale files (four texts); tests: `tests/ui/auction_scan_button_test.lua` (new),
`tests/ui/auction_page_test.lua` and `tests/ui/scan_buttons_test.lua` (extended), `tests/wow.lua`; one checklist

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Policy | No game action changes: the scan still starts only on the player's click and keeps its one-request pace; hiding or moving the addon's own button is not a game action; no new server request | Pass |
| II. Language-independent data | No game data read; four new texts through `ns.L` with nine translations, none looked up at load | Pass |
| III. Safe, restorable state | No CVar, gear or camera change; two new saved keys with defaults, nothing renamed or reshaped; a damaged place reads as the default | Pass |
| IV. Verified Forever API | Every call is in use in the addon already (the indicator's and the toasts' drags), but `IsMouseMotionFocus` (`ns.SetReason`, added in the final review), read from the client export ([research.md](research.md), R4); the two behaviours only the game shows carry V116 and V117 ([verification.md](verification.md)) with a checklist | Pass |
| V. Checked and tested | Tests for the setting (live, saved, Auctionator), the drag (Shift only, no scan, the saved offset, the re-anchor), the reset, a damaged place, the hint, the page's rows and greying, and that the statistics window's button is unchanged ([quickstart.md](quickstart.md)); each fails on 1.9.0 | Pass |
| VI. Simple boundaries | All in `UI/`: the button's file, the page, one shared helper; `SETTINGS_CHANGED` with a new key, no new message; the page calls `ns.AuctionButton.ResetPosition` (UI to UI) | Pass |

**Post-design re-check (after Phase 1)**: unchanged, all pass. No complexity to justify.

## Project Structure

### Documentation (this feature)

```text
specs/038-auction-scan-button/
├── spec.md                      # the spec
├── plan.md                      # this file
├── research.md                  # Phase 0: decisions R1-R9
├── data-model.md                # Phase 1: the two saved keys, the button's states
├── contracts/scan-button.md     # Phase 1: ns.AuctionButton, the hint, the page's rows, the texts
├── quickstart.md                # Phase 1: what the tests prove, the in-game steps
├── verification.md              # V116, V117 (open)
├── checklists/requirements.md
└── tasks.md                     # /speckit-tasks
```

### Source Code (repository root)

```text
OneKeyFishing/
├── UI/AuctionButton.lua   # the setting, the Shift drag, the saved place, ResetPosition, the hint (R1-R6; VERIFY V116,
│                          # V117)
├── UI/Settings.lua        # CreateAuctionPage: the checkbox, the line, "Reset position", their state in Sync (R7)
├── UI/Widgets.lua         # ns.ShowReasonOnHover / SetReason: button.hint after button.reason (R6)
├── Core/Core.lua          # defaults: settings.auctionButton = true, auctionButtonPos = nil
└── Locales/*.lua          # four texts, ten files
tests/
├── ui/auction_scan_button_test.lua   # new
├── ui/auction_page_test.lua, ui/scan_buttons_test.lua   # extended
└── wow.lua                # the drag and Shift stubs, AuctionHouseFrame's place
docs/
├── architecture/ui.md (the button), core.md (the two saved keys)
├── checklists/auction-scan-button.md (new), checklists/README.md (its row)
CLAUDE.md                  # 038 in the list of features with a verification.md; the UI row's AuctionButton job
CHANGELOG.md, OneKeyFishing/README.md   # under [Unreleased]: the switch, the Shift drag, "Reset position"
```

**Structure Decision**: the existing layout; the change stays in `UI/`, with two saved keys in `Core/Core.lua`.

## Complexity Tracking

No violation.
