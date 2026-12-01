# Implementation Plan: The Luremaster Talent

**Branch**: `028-luremaster` | **Date**: 2026-11-28 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/028-luremaster/spec.md`; the author's decisions L1 to L18 and their
revision R1 to R13 in [docs/research/luremaster-research.md](../../docs/research/luremaster-research.md), section 4; the spike's
results in its section 6 and [docs/checklists/luremaster.md](../../docs/checklists/luremaster.md).

## Summary

A new layer 1 module `ns.Luremaster` (`Fishing/Luremaster.lua`) reads the talent's rank by ID, the lure on the pole by
its enchant ID, keeps each cast's state from its start to its settle, and **sorts** each catch's loot slots into the
base (the first slot at the quantity its loot source reports), the camp's extras and the talent's extras (later
slots, sorted by the lure, the camp mask and the item's kind; a merge's pieces). `Catch/Catch.lua` adds each slot's
source quantity to `FISH_CAUGHT`. The catch database writes the base and the camp's slots as today and the talent's
into a new, exclusive cell field `l` per rank with its own count of catches that could have had a proc; it checks,
cleans, shares, imports and harvests it, and the views add it per catch when the new "With Luremaster" switch picks a
rank. `Camp.IsBonusCatch` takes the sort, so the statistics count only the camp's slots. The statistics, the toast,
a setting, the debug report and the tabs follow.

- **The talent and the lure (P2 to P4)**: `C_Traits` first, the spell as a fallback; the enchant against
  `GameData.LureEnchants`; the cast's state at its start, unknown when it changed by the settle.
- **The sort (P5 to P7)**: the rules the spike's log was run through (no slot on the wrong side); `sourceQuantity` from
  `GetLootSourceInfo`; the kind rule moves to `Core/Data.lua` (`ns.ItemKind`) for layer 1.
- **The data (P8 to P10, P17)**: `l["1"]`, `l["2"]` = `{ c, i = { [item] = { extra catches, pieces } } }`, outside `i`
  and `q`; checked like `q`; carried by `CleanCell` and the harvest; read by the own items (trophies).
- **The count (P11)**: `IsBonusCatch(mask, items, sorted)`.
- **The views (P13, P18)**: `filter.talent`, `item.talent[r]`, the fifth field of `FilterKey`, `HasTalentData`.
- **The player's side (P12, P14, P15)**: two bucket fields and three rows (two as built); `LURE_WARNING` with `luremasterWarning`;
  a debug section.

## Technical Context

**Language/Version**: Lua 5.1 (the WoW Forever client, Interface 16001), tests in fengari (Lua 5.3); Node.js 18+ for
the tools

**Primary Dependencies**: `C_Traits.GetConfigIDByTreeID` / `GetNodeInfo`, `C_SpellBook.IsSpellKnown`,
`C_PaperDollInfo.GetTemporaryEnchantmentInfo` (`GetWeaponEnchantInfo` as a fallback), `GetLootSourceInfo`,
`C_Item.GetItemInfoInstant`, `C_Spell.GetSpellTexture`; the events `TRAIT_CONFIG_LIST_UPDATED`, `TRAIT_CONFIG_UPDATED`,
`TRAIT_NODE_CHANGED`, `TRAIT_TREE_CHANGED`, `PLAYER_ENTERING_WORLD`; the addon's `Catch/Catch.lua`, `Fishing/Camp.lua`,
`Fishing/Bags.lua`, `Catch/Stats.lua`, `CatchDB/*`, `Exchange/Share.lua`, `Catalog/*`, `UI/*`; `tools/harvest.mjs`

**Storage**: a cell's optional `l` in `OneKeyFishingDB.shared` (the own counts, the own record, others' records) and in
the bundled `CatchDB/SeedData.lua`; `OneKeyFishingDB.settings.luremasterWarning` (new, default on); `talentProcs` /
`talentItems` in the character's statistics buckets. Added fields only: no `DB_SCHEMA` bump

**Testing**: `npm test`, `npm run check`; stubs in `tests/wow.lua` for `C_Traits`, `C_PaperDollInfo`, the trait events
and `GetLootSourceInfo` with quantities (today it returns a GUID only); a fixture of the spike's catches (item IDs,
quantities, source quantities, lure, camp; no names, GUIDs or places beyond the map ID)

**Target Platform**: WoW Forever client (Windows / macOS)

**Project Type**: game addon (single package `OneKeyFishing/`) with Node tooling

**Performance Goals**: two calls at a cast's start (the enchant; the rank only while unknown); one pass over a loot's
slots per settle, shared by `Stats` and `CatchDB`; a cell writes at most one more small table; a view sums `l` in the
pass it already makes, the switch off adds a field per item with talent data only

**Constraints**:
- Principle I: reads only; nothing is cast, used or applied; the notice is text. No new traffic: `l` travels inside
  the records already exchanged, under the same 32 KB record limit and budget.
- Principle II: the talent, the spell, the node and the lures by ID (`GameData/Lures.lua`); the kinds by ID and class;
  new texts through `ns.L` with nine translations, read at runtime; the debug lines English.
- Principle III: added saved fields only; nothing renamed or reshaped; no CVar, gear or camera.
- Principle IV: every call measured in the spike (no `VERIFY`); `C_Traits`, `C_PaperDollInfo`, `INVSLOT_MAINHAND` and
  the trait events in `.luacheckrc` where missing; a missing namespace degrades to the unknown state.
- Layers: `Luremaster` in layer 1 (asked by `Stats`, layer 1, and `CatchDB`, layer 2); `ns.ItemKind` in layer 0;
  the views' talent numbers in `CatchDB` and `Catalog` (layer 2); frames only in `UI/`; `Luremaster` names no UI
  module (a message to the toast).
- Compatibility: a 1.7.x client must accept every record this version sends: `l` is exclusive, so its cleaning drops
  it and keeps a clean base; the place keys and the messages' arguments do not change.
- ASCII outside the locales; 120-character lines; Lua 5.1 / 5.3 neutral.

**Scale/Scope**:
- Addon: three new files (`Fishing/Luremaster.lua`, `GameData/Luremaster.lua` and `GameData/LureEnchants.lua`, the last split from `Lures.lua` in the code review; in the TOC: a game restart);
  `GameData/Lures.lua` (`LureEnchants`);
  `Catch/Catch.lua`, `Catch/Stats.lua`, `Fishing/Camp.lua`; `Core/Data.lua` (`ns.ItemKind`), `Core/Core.lua` (a
  default), `Core/Debug.lua`; `CatchDB/CatchDB.lua` (`Settle`), `Checks.lua`, `Index.lua` (`AddItemsOf`), `Views.lua`,
  `Events.lua`; `Exchange/Share.lua` (`CleanCell`); `Catalog/Catalog.lua`, `Catalog/BestPlaces.lua`;
  `UI/CatchHere.lua`, `CatalogTab.lua`, `BestPlacesTab.lua`, `PlaceList.lua`, `Widgets.lua`, `ItemHooks.lua`,
  `StatsFrame.lua`, `Toast.lua`, `Settings.lua`; `Locales/*.lua` (10 files); `.luacheckrc`.
- Tools: `tools/harvest.mjs`.
- Tests: fourteen new files, eleven extended (quickstart).
- Documents: `CHANGELOG.md` (Unreleased: the talent, the switch, the fixed camp count, the request to update),
  `OneKeyFishing/README.md` (the switch, the icon, the statistics rows, the notice and its setting), `CLAUDE.md` (the
  `Fishing/Luremaster.lua` row, `GameData` row, the new message and the `FISH_CAUGHT` item field, the cross-module
  rule "a cast's talent state is asked from `Luremaster.CastState` / `Sort`, never sent", the features with a
  `verification.md`), `docs/architecture/fishing-mode.md`, `catch-and-stats.md`, `catch-db.md`, `exchange.md`,
  `catalog.md`, `ui.md`, `core.md` (the saved fields, `ns.ItemKind`, the debug section), `game-data.md`,
  `specs/002-local-catch-db/data-model.md` (the cell's shape), `docs/forever-api.md` (the spike's API facts), new
  `docs/checklists/luremaster-feature.md` with its row in `docs/checklists/README.md`, `docs/ROADMAP.md` (the item
  leaves "Planned"), `docs/release-plan.md` (the accepted rows A1 to A3).

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Blizzard Policy | The addon reads the talent, the pole's enchant and the loot; no cast, item use or lure applied by it; the notice is text; no new addon message, `l` rides in the records already exchanged | Pass |
| II. Language-Independent Game Data | The tree, node, spell and lure enchants by ID in the game data model; the sort by item ID and kind (class numbers), never names; texts through `ns.L` with nine translations at runtime; debug lines English | Pass |
| III. Safe, Restorable State | Only added fields (a cell's `l`, a setting, two bucket fields); defaults fill the setting, missing fields read as 0; no `DB_SCHEMA` bump; no CVar, gear or camera | Pass |
| IV. Verified Forever API | Every call measured in the spike (`docs/research/luremaster-research.md` section 6); a missing namespace or a nil answer gives the unknown state; three assumptions accepted in `verification.md`; a checklist for the look in game; the new globals in `.luacheckrc`; the facts go to `docs/forever-api.md` | Pass |
| V. Checked and Tested Changes | Every rule that runs without the game has a test that fails without it (quickstart), the spike's log as a fixture for the success criteria | Pass |
| VI. Simple Module Boundaries | One new module in an existing area (`Fishing/`); the kind rule moves to layer 0 so layer 1 can use it (one owner); one new message, listed in `CLAUDE.md`; no command; the one new setting has a concrete need (L17); no new frame type (a button and a menu like the Camp bonus one, a second tag icon) | Pass |
| Technical Constraints | Two TOC lines; the game data stays data only, one file per entity (the talent's IDs in `GameData/Luremaster.lua`, the lure enchants beside the lures); ASCII outside the locales | Pass |

Re-check after Phase 1: the contract adds `ns.Luremaster` (eight functions), `Camp.CastKnown`, a third argument of
`Camp.IsBonusCatch`, `ns.ItemKind`, a fourth argument of `Settle`, `CatchDB.HasTalentData` and `DescribeTalentData`, a
fifth field of `FilterKey`, two `Catalog` functions and one UI helper; `FISH_CAUGHT` keeps its arguments (one item
field more); the cell grows by one optional field that 1.7.x drops. One message is new. Pass.

## Project Structure

### Documentation (this feature)

```text
specs/028-luremaster/
├── plan.md              # This file
├── research.md          # Phase 0: P1 to P18
├── data-model.md        # Phase 1
├── quickstart.md        # Phase 1: what the tests prove, the in-game checklist
├── verification.md      # no markers; A1 to A3 accepted
├── contracts/
│   └── module-api.md    # Phase 1
├── checklists/
│   └── requirements.md  # the spec's quality checklist
└── tasks.md             # Phase 2 (/speckit-tasks)
```

### Source Code (repository root)

```text
OneKeyFishing/
├── GameData/Lures.lua          # + LureEnchants
├── GameData/Luremaster.lua     # new: the talent's IDs
├── Core/Data.lua               # + ns.ItemKind (moved from Catalog)
├── Core/Core.lua               # + settings.luremasterWarning
├── Core/Debug.lua              # + the Luremaster section
├── Catch/Catch.lua             # + sourceQuantity
├── Fishing/Camp.lua            # + CastKnown, IsBonusCatch(..., sorted)
├── Fishing/Luremaster.lua      # new: rank, lure, cast state, sort, notice, debug
├── Catch/Stats.lua             # + talentProcs, talentItems
├── CatchDB/CatchDB.lua         # Settle writes l
├── CatchDB/Checks.lua          # CheckCell checks l
├── CatchDB/Index.lua           # AddItemsOf reads l
├── CatchDB/Views.lua           # sum.l, item.talent, filter.talent, FilterKey, HasTalentData
├── CatchDB/Events.lua          # the sort into Settle
├── Exchange/Share.lua          # CleanCell copies l
├── Catalog/Catalog.lua         # filter copies, labels, the tooltip line
├── Catalog/BestPlaces.lua      # the filter copy
├── UI/CatchHere.lua, CatalogTab.lua, BestPlacesTab.lua, PlaceList.lua, Widgets.lua, ItemHooks.lua,
│   StatsFrame.lua, Toast.lua, Settings.lua
└── Locales/*.lua
tools/harvest.mjs               # l in clean, check, sum, scale, write
tests/fishing/, tests/catch/, tests/catchdb/, tests/exchange/share/, tests/catalog/, tests/ui/, tests/core/,
tests/gamedata/, tests/tools/   # see quickstart.md
```

**Structure Decision**: the existing single addon package and its areas; the new module joins `Fishing/` (the game
layer, beside `Camp`), its tests `tests/fishing/`; no new area, so no new architecture document (its section goes into
`docs/architecture/fishing-mode.md`, as `Camp`'s did).

## Complexity Tracking

No violation to justify.
