# Implementation Plan: The Catch's Value as a Receipt

**Branch**: `035-catch-receipt` | **Date**: 2026-12-02 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/035-catch-receipt/spec.md`; the agreed decisions D1 to D17 in
[catch-receipt-plan.md](../../docs/research/catch-receipt-plan.md)

## Summary

The statistics' value of the catch is computed from today's prices, so it moves with the auction house. Each catch
now records its value at the moment it is caught: `Catch/Receipt.lua`, a second file of the `ns.Stats` module
([research.md](research.md) R1), adds pieces times `Prices.Get` to three new bucket fields, `worth`,
`worthItems[itemID]` and `talentWorth` (R2, R3). `Stats.GetValue` and `GetTalentValue` keep their names and read
those sums; `Stats.GetItemValue` gives the Top catches lines theirs (R9). A catch whose item has no fresh reliable
auction price stays open in a saved group (item, zone, day, session) and is re-priced once by the first newer
reliable price, or closed after 7 days (R5 to R7); `Catch/Prices.lua` answers "fresh" and "newer" for the own scan by
its time and for Auctionator by its age in days (R4). An item the client does not know yet uses the same groups (R6).
The catches made before the update are valued once per character, when their items' data has come or after 30 s
(R8). No new message, setting, frame or auction request.

## Technical Context

**Language/Version**: Lua 5.1 (WoW Forever client 1.60.1, Interface 16001); tests in fengari (Lua 5.3)

**Primary Dependencies**: the WoW API already in use (`C_Item.GetItemInfo`, `C_Item.RequestLoadItemDataByID`,
`GET_ITEM_INFO_RECEIVED`, `ITEM_DATA_LOAD_RESULT`, `time`, `C_Timer`); Auctionator's public `API.v1`, optional, with
one more of its functions read (`GetAuctionAgeByItemID`, in `pcall`); no new API global, no library

**Storage**: `OneKeyFishingCharDB.stats` buckets and `.session` gain `worth`, `worthItems`, `talentWorth` (and
`unpriced`, `unpricedTalent` while the snapshot is pending); `OneKeyFishingCharDB.receipt = { snapshot, open, missing }`
is new. No `DB_SCHEMA` bump (new fields read with a default; [data-model.md](data-model.md))

**Testing**: `npm test` (fengari; `tests/wow.lua` stubs: `item_prices`, `item_info_missing`, `item_load_requests`,
the clock, the Auctionator stub with an age per item), `npm run check` (luacheck, layers, locales, docs)

**Target Platform**: WoW Forever (Mainline API), Windows and macOS clients

**Project Type**: game add-on (single folder `OneKeyFishing/`)

**Performance Goals**: a catch costs one price lookup per item and a handful of table writes; the value rows stop
walking every item through `Prices.Get` at each redraw; a check of the open groups is one pass over a short list

**Constraints**: no auction request (FR-011); Auctionator only through its public API, every call in `pcall`, nothing
of its data kept but the age and the price of an item at an open catch (until it is closed); `FISH_CAUGHT` keeps its arguments; nine translations for each new text; no
`L[...]` at load; a new file needs a game restart

**Scale/Scope**: one new file (`Catch/Receipt.lua`); changed: `Catch/Stats.lua`, `Catch/Prices.lua`,
`UI/StatsFrame.lua`, `Core/Core.lua` (the character defaults), `Core/Debug.lua`, the TOC, ten locale files; two
texts (one replaces the old tooltip); the open groups stay within one per item, zone, day and session of the last 7
days

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Policy | Nothing acts in the game: the receipt reads prices and counts money. It sends no auction request and never touches the auction house; item data is asked 20 per frame step, like the catalog | Pass |
| II. Language-independent data | Items by ID; the zone key is the statistics' own; the two new texts go through `ns.L` with nine translations; the report's lines stay English | Pass |
| III. Safe, restorable state | No CVar, gear or camera change. Saved data gains fields with defaults, nothing is renamed or reshaped, so no migration; the old counts are kept as they are, and the snapshot only adds sums beside them | Pass |
| IV. Verified Forever API | Every call is already in use by the addon except Auctionator's age function, read behind `pcall`; the three assumptions only the game can confirm carry V96 to V98 ([verification.md](verification.md)) with an in-game checklist | Pass |
| V. Checked and tested | New tests for the recording, the open groups, Auctionator's ages, unknown items, the snapshot, the resets, the window's cells and the report ([quickstart.md](quickstart.md)); each new behaviour test fails on 1.8.3 | Pass |
| VI. Simple boundaries | The receipt is part of `ns.Stats` (layer 1) in a second file sharing `Stats.private`; the UI calls module functions; no new message, setting, frame or command; the smallest saved shape that answers the spec | Pass |

**Post-design re-check (after Phase 1)**: unchanged, all pass. No complexity to justify.

## Project Structure

### Documentation (this feature)

```text
specs/035-catch-receipt/
├── spec.md              # the spec
├── plan.md              # this file
├── research.md          # Phase 0: decisions R1-R14
├── data-model.md        # Phase 1: the bucket's sums, the character's receipt, an open group, the states
├── contracts/receipt.md # Phase 1: ns.Stats and ns.Prices functions, the tab's cells, the report
├── quickstart.md        # Phase 1: what the tests prove, the in-game steps
├── verification.md      # V96, V97, V98 (open)
├── checklists/requirements.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
OneKeyFishing/
├── OneKeyFishing.toc    # Catch\Receipt.lua after Catch\Stats.lua
├── Catch/Stats.lua      # Stats.private (ForEachLiveBucket, ZoneKey, Changed); FISH_CAUGHT hands each item to the
│                        # receipt; GetValue / GetTalentValue move to Receipt.lua; ResetAll clears the receipt
├── Catch/Receipt.lua    # new: Record, the open groups and their check, the snapshot, GetValue, GetTalentValue,
│                        # GetItemValue, OpenPieces, DescribeReceipt (VERIFY V96, V98)
├── Catch/Prices.lua     # IsFresh, IsNewer, Age (VERIFY V97)
├── Core/Core.lua        # CHAR_DB_DEFAULTS.receipt = { open = {}, missing = {} }
├── Core/Debug.lua       # the "Catch value" section
├── UI/StatsFrame.lua    # the Top catches value from GetItemValue; Value's tooltip with the open line
└── Locales/*.lua        # two texts, one old key removed, ten files
tests/
├── catch/receipt_record_test.lua, receipt_talent_test.lua, receipt_open_test.lua,
│         receipt_auctionator_test.lua, receipt_unknown_test.lua, receipt_snapshot_test.lua,
│         receipt_reset_test.lua                                  # new
├── ui/stats_value_test.lua                                       # new
├── core/report_sections_test.lua                                 # extended
└── wow.lua                                                       # the Auctionator stub's age per item
docs/
├── architecture/catch-and-stats.md, ui.md, core.md (the saved fields, the report's section)
├── checklists/catch-receipt.md (new), checklists/README.md (its row)
├── research/catch-receipt-plan.md (status), ROADMAP.md (the item leaves when the feature is done)
├── tech-debt.md (the item about repeated price lookups), forever-api.md (the facts confirmed in game)
CLAUDE.md                 # the module table (Catch/Receipt.lua), the cross-module rule of the own catch's value,
                          # 035 in the list of features with a verification.md
CHANGELOG.md, OneKeyFishing/README.md   # under [Unreleased]: what Value means, the open receipt, the snapshot
```

**Structure Decision**: the existing layout. The receipt stays in the Catch area (layer 1) as a second file of the
statistics module; the price questions in `Catch/Prices.lua`; the cells and the tooltip in `UI/`. No new folder,
module table, message or setting.

## Complexity Tracking

No violation.
