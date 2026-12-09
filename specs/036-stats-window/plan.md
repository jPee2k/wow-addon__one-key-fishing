# Implementation Plan: Best Catches and the Compact Statistics Window

**Branch**: `036-stats-window` | **Date**: 2026-12-07 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/036-stats-window/spec.md`; the agreed decisions B1 to B11 and W1 to W13 in
[best-catches-plan.md](../../docs/research/best-catches-plan.md), and the four clarifications of 2026-12-07

## Summary

The statistics tab's "Top catches (all time)" (items by count) becomes "Best catches": a new layer 2 module,
`Catalog/BestCatches.lua` (`ns.BestCatches`, [research.md](research.md) R1), orders a bucket's items by Quality, Price
per piece (spec 035's recorded sums) or Rarity (the catalog's best-place chance, read by a new `Catalog.BestChance`,
R4), leaves junk out, and keeps the order and the bucket (All time, Session) in two account settings written by its
setters (R2, R3). The list takes every line between the table and Zones, which get a fixed place (R6). The same window
folds, by an arrow button next to its close button on every tab, into a compact view of the session: the four numbers
and the session's items as icons in the Best catches order, scrolling sideways (R9 to R11); a new file
`UI/StatsCompact.lua` draws it, `UI/StatsFrame.lua` keeps the fold state and the place for the account, takes the
compact view out of Escape's list (R12, R13) and opens and closes it with fishing mode on `MODE_CHANGED`, behind a
switch on the main settings page (R14). No new message; two assumptions for the game (V105, V106).

## Technical Context

**Language/Version**: Lua 5.1 (WoW Forever client 1.60.1, Interface 16001); tests in fengari (Lua 5.3)

**Primary Dependencies**: the WoW API already in use (`C_Item.GetItemQualityByID`, `C_Item.GetItemNameByID`,
`GameTooltip`, `UISpecialFrames`, `BasicFrameTemplateWithInset`, frame drag and wheel scripts, `UIParent`'s size for
the screen); the addon's own menus (`ns.OpenRadioMenu`), item tooltips and chat links; no library and no new WoW
global

**Storage**: `OneKeyFishingDB.settings` gains `bestCatchesOrder`, `bestCatchesBucket`, `compactWithMode`;
`OneKeyFishingDB` gains `statsFolded`, `statsPos`. Defaults filled by `ApplyDefaults`; no `DB_SCHEMA` bump
([data-model.md](data-model.md))

**Testing**: `npm test` (fengari; `tests/wow.lua` stubs: `item_qualities`, `item_quality`, string widths; new: a
frame's `GetLeft` / `GetTop` from its anchor, `UIParent`'s size, `EnableMouseWheel`), `npm run
check` (luacheck, layers, locales, docs)

**Target Platform**: WoW Forever (Mainline API), Windows and macOS clients

**Project Type**: game add-on (single folder `OneKeyFishing/`)

**Performance Goals**: one `List` per redraw (a catch, a setting, a price, the catalog's version under Rarity), never
per tick: a few hundred rows with precomputed keys; the compact view's tick only sets two texts; the catalog is read
only under Rarity (R5, R16)

**Constraints**: nothing protected: frames shown, hidden and resized, a Lua table edited, in or out of a fight; the
addon's own menus only (spec 029); every new text through `ns.L` with nine translations, none looked up at load; game
data by ID; two new files need a game restart

**Scale/Scope**: two new files (`Catalog/BestCatches.lua`, `UI/StatsCompact.lua`); changed: `Catalog/Catalog.lua`
(`BestChance`), `UI/StatsFrame.lua`, `UI/Settings.lua` (one toggle), `Core/Core.lua` (defaults), the TOC, ten locale
files (eleven texts in, one out); one checklist

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Policy | No game action: the window opens and closes with fishing mode (a frame, not a cast, a swap or an item use); fishing mode itself still starts and ends on a key press or by Principle III. No request to the server | Pass |
| II. Language-independent data | Items by ID; quality by `GetItemQualityByID`; names only for ties, in the client's language; eleven new texts through `ns.L` with nine translations, the compact labels reuse the table's | Pass |
| III. Safe, restorable state | No CVar, gear or camera change. New saved keys with defaults, nothing renamed or reshaped, so no migration; fishing mode's fold leaves the player's saved state as it was | Pass |
| IV. Verified Forever API | Every call is in use already but the wheel script (common frame API); the two assumptions only the game confirms carry V105 and V106 ([verification.md](verification.md)) with a checklist | Pass |
| V. Checked and tested | New tests for the orders, the building state, the setters, the list's lines and room, the compact view, its saved state and Escape list, fishing mode and the switch ([quickstart.md](quickstart.md)); each new behaviour test fails on 1.8.4 | Pass |
| VI. Simple boundaries | The ranking is a module of layer 2 beside the best places, read by the UI through functions; the frames stay in `UI/`; the UI listens to `MODE_CHANGED` and `SETTINGS_CHANGED`, no new message; the settings change only through their setters (the switch through the page's checkbox, as the other toggles); a new file of `UI/` for a job of its own | Pass |

**Post-design re-check (after Phase 1)**: unchanged, all pass. No complexity to justify.

## Project Structure

### Documentation (this feature)

```text
specs/036-stats-window/
├── spec.md                    # the spec (clarified 2026-12-07)
├── plan.md                    # this file
├── research.md                # Phase 0: decisions R1-R17
├── data-model.md              # Phase 1: the saved keys, the window's states, a Best catches row
├── contracts/stats-window.md  # Phase 1: ns.BestCatches, Catalog.BestChance, StatsFrame, StatsCompact, the views, texts
├── quickstart.md              # Phase 1: what the tests prove, the in-game steps
├── verification.md            # V105, V106 (open)
├── checklists/requirements.md
└── tasks.md                   # /speckit-tasks
```

### Source Code (repository root)

```text
OneKeyFishing/
├── OneKeyFishing.toc        # Catalog\BestCatches.lua after Catalog\BestPlaces.lua; UI\StatsCompact.lua before
│                            # UI\StatsFrame.lua
├── Catalog/BestCatches.lua  # new: the choices and their setters, the texts, List (R1 to R5)
├── Catalog/Catalog.lua      # BestChance (R4)
├── UI/StatsCompact.lua      # new: the compact content: the four numbers, the icon row, its scroll (R9 to R11; VERIFY
│                            # V106)
├── UI/StatsFrame.lua        # the Best catches list, its controls and room (R6 to R8); the fold button, the fold
│                            # state, the place, Escape, fishing mode, named tabs (R12 to R16; VERIFY V105, V106)
├── UI/Settings.lua          # the toggle "Open the compact statistics with fishing mode" after the session timer
├── Core/Core.lua            # the defaults of the five keys
└── Locales/*.lua            # eleven texts in, "Top catches (all time)" out, ten files
tests/
├── catalog/best_catches_orders_test.lua, best_catches_building_test.lua, best_catches_settings_test.lua   # new
├── ui/stats_best_list_test.lua, stats_compact_fold_test.lua, stats_compact_saved_test.lua,
│      stats_compact_mode_test.lua, settings_main_test.lua                                           # new
├── ui/stats_layout_test.lua                                                                         # changed
└── wow.lua                  # GetLeft / GetTop, UIParent's size, the wheel
docs/
├── architecture/catalog.md (BestCatches, BestChance), ui.md (the list, the compact view, the window's states),
│   core.md (the saved keys)
├── checklists/best-catches.md (new), checklists/README.md (its row)
├── research/best-catches-plan.md (status), ROADMAP.md (the item leaves when the feature is done)
CLAUDE.md                    # the module table (Catalog/BestCatches.lua, UI/StatsCompact.lua), the setters' rule,
                             # 036 in the list of features with a verification.md
CHANGELOG.md, OneKeyFishing/README.md   # under [Unreleased]: Best catches, the compact window, the switch
```

**Structure Decision**: the existing layout. The ranking joins the best places in the Catalog area (layer 2), the
frames stay in `UI/`, with the compact content in a file of its own. No new folder, message or command.

## Complexity Tracking

No violation.
