# Implementation Plan: Tech Debt Batch for 1.8.1

**Branch**: `031-tech-debt-batch` | **Date**: 2026-11-29 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/031-tech-debt-batch/spec.md`

## Summary

Eleven low items of `docs/tech-debt.md`, each fixed with a test that fails without it. The statistics window lays its
table out from the shown rows and gives the freed room to "Top catches" (up to 8 lines), lays the bottom buttons out
again when the scan button is shown or hidden, and its fallback frame gets the copy window's background through a
shared `ns.CreateWindow`. The "Auction prices" page follows the Stats version once a second and item data of a catch
while shown, its switch reads "Use auction prices for catch value", and an Auctionator of another shape is named "not
supported" (`Prices.AuctionatorStatus`). Behind the scenes: the newer stack of a blocked action recorded before the
saved log attaches, a `with` helper for the faction tests, the Luremaster part in the harvest's outlier report, and one
helper each for the scan date (`ns.FormatDateTime`) and the scan offer (`Auction.IsOffered`). Decisions D1 to D12 in
[research.md](research.md). Nothing saved changes shape; no new message.

## Technical Context

**Language/Version**: Lua 5.1 (WoW Forever client 1.60.1, Interface 16001); tests in fengari (Lua 5.3); the harvest
in Node.js 18+

**Primary Dependencies**: the WoW API already in use (`CreateFrame` with `BackdropTemplate`, `SetBackdrop`,
`ClearAllPoints` / `SetPoint`, `GET_ITEM_INFO_RECEIVED`); Auctionator's `API.v1` read only through `Catch/Prices.lua`;
no library

**Storage**: none new; `settings.auctionPrices` keeps its key and value; `db.errors` keeps its shape

**Testing**: `npm test` (fengari, `tests/wow.lua` stubs; `tests/tools/harvest_test.mjs` in Node), `npm run check`
(luacheck, layers, locales, docs)

**Target Platform**: WoW Forever (Mainline API), Windows and macOS clients

**Project Type**: game add-on (single folder `OneKeyFishing/`) with a Node tool (`tools/harvest.mjs`)

**Performance Goals**: none new: the page's check is one number compare a second while shown; the layout runs only
when the set of shown rows changes

**Constraints**: no new saved field, no `DB_SCHEMA` change, no new message; every new text through `ns.L` with nine
translations; layers unchanged (UI asks `Prices` and `Auction`, layer 1); Lua free of 5.1/5.3 differences

**Scale/Scope**: five addon files changed in `UI/` (`StatsFrame`, `Settings`, `Widgets`, `CopyWindow`, `Minimap`),
two in `Catch/` (`Prices`, `Auction`), one in `Core/` (`Core`), ten locale files, one tool; tests: `tests/wow.lua` and
nine test files changed, three new (`stats_layout_test.lua`, `stats_buttons_test.lua`, `blocked_saved_test.lua`);
docs

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Policy | No game action is added or changed; the fishing key, gear and lures are untouched | Pass |
| II. Language-independent data | Items by ID (the item data filter, the harvest's item IDs); the two texts through `ns.L` with nine translations, no color code in them; no `L[...]` while the files load | Pass |
| III. Safe, restorable state | No saved field changes; the switch keeps `settings.auctionPrices` and its setter `Prices.SetAuctionPrices` | Pass |
| IV. Verified Forever API | Only calls already used in the game (`SetBackdrop` by the copy window, `GET_ITEM_INFO_RECEIVED` by the statistics window, `ClearAllPoints` by the window's wrap); no new API global; the review of 2026-11-29 added two assumptions only the game confirms, V84 (the window's place after a drag) and V85 (a settings page in a closed panel), in [verification.md](verification.md) with checklist steps | Pass |
| V. Checked and tested | Every item has a test that fails on 1.8.0 (quickstart.md); `npm run check` and `npm test` pass | Pass |
| VI. Simple boundaries | UI asks `Prices.AuctionatorStatus` and `Auction.IsOffered` (layer 1); `Catch/` names no UI module; Auctionator is read only in `Catch/Prices.lua`; the test helper lives in `tests/wow.lua` | Pass |

**Post-design re-check (after Phase 1)**: unchanged, all pass. No complexity to justify.

## Project Structure

### Documentation (this feature)

```text
specs/031-tech-debt-batch/
├── spec.md              # the batch: 11 items, 3 user stories
├── plan.md              # this file
├── research.md          # Phase 0: today's code per item, decisions D1-D12
├── data-model.md        # Phase 1: the layout state, the page's drawn version, the Auctionator status
├── contracts/           # Phase 1: the new functions (addon and test helper)
│   └── functions.md
├── quickstart.md        # Phase 1: what the tests prove, per item
├── checklists/requirements.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
OneKeyFishing/
├── UI/Widgets.lua       # ns.CreateWindow (D3), ns.FormatDateTime (D11); ns.UpdateScanButton asks Auction.IsOffered
├── UI/CopyWindow.lua    # its fallback through ns.CreateWindow
├── UI/StatsFrame.lua    # Layout (D1), 8 Top catches lines, LayoutButtons (D2), ns.CreateWindow, ns.FormatDateTime
├── UI/Settings.lua      # the page: Stats version tick (D4), item data (D5), new label (D6), status note (D7)
├── UI/Minimap.lua       # the scan entry asks Auction.IsOffered
├── Catch/Prices.lua     # Prices.AuctionatorStatus (D7); HasAuctionator from it
├── Catch/Auction.lua    # Auction.IsOffered (D12); CanScan and WhyNot ask it
├── Core/Core.lua        # AttachErrorLog: the newer stack for the blocked contexts (D8)
└── Locales/*.lua        # one key renamed, one new key, ten files each
tools/harvest.mjs        # outlierReport reads l (D10)
tests/
├── wow.lua                          # with(changes, fn) (D9)
├── ui/stats_window_test.lua         # the spec 020/028 layout test updated (rows shown in steps)
├── ui/stats_layout_test.lua         # new: no gaps, 8 Top catches lines with 8 items (its own session)
├── ui/stats_buttons_test.lua        # new: the bottom row with a wrapping scan button (stubbed width)
├── ui/windows_fallback_test.lua     # both fallbacks have the backdrop
├── ui/auction_page_test.lua         # the page's tick, item data, label, status note
├── catch/prices_auctionator_test.lua  # Prices.AuctionatorStatus
├── catch/auction_price_test.lua     # Auction.IsOffered through CanScan / WhyNot
├── ui/minimap_menu_test.lua         # no scan entry with Auctionator's prices
├── core/blocked_saved_test.lua      # new: the newer stack at the attach (D8)
├── catalog/best_places_ranking_test.lua     # with(), its own test
├── ui/best_tab_test.lua             # with()
└── tools/harvest_test.mjs           # the l cases
docs/
├── tech-debt.md                     # the eleven items leave
├── architecture/ui.md, catch-and-stats.md, core.md   # the new functions
CHANGELOG.md, OneKeyFishing/README.md                 # the visible changes, the new label
```

**Structure Decision**: the existing single add-on folder; every change stays in the module that owns it today. No new
module, folder, message or saved field, so `CLAUDE.md`'s module table and message list are unchanged; the new functions
go into their architecture pages.

## Complexity Tracking

No violation to justify.
