# Implementation Plan: The Simple Batch for 1.8.4

**Branch**: `037-simple-batch` | **Date**: 2026-12-03 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/037-simple-batch/spec.md`

## Summary

Four independent parts, each built on the author's quiz decisions of 2026-12-03 ([spec.md](spec.md)). The design
choices are R1-R17 in [research.md](research.md).

- **Fishing gear page (P1, R1, R7-R11)**.
  - The bonus comes from the item stat `ITEM_MOD_FISHING_SHORT` (language-free). When that is missing it comes from
    the client's own constant-bonus line; a "Use:" line never counts.
  - The Fishing-name needle goes, and the lure hats are known by ID.
  - The page gains a "Your items" list (`Gear.Candidates`) with "Add" and "Add all", which replaces "Find fishing
    items". The gear list scrolls (`ns.CreateList` with a height).
  - An item whose slot an earlier item takes is greyed (`Gear.Conflicts`, from the equip's own plan). The entry
    message names the missing items.
  - Alt+Click adds only an item the player has.
- **The worn fishing hat (P2, R2-R6)**.
  - New `GameData/LureHats.lua`. With "Apply lures automatically" on and a bare pole, `Action.Resolve` uses a ready
    worn lure hat before the bag lures, through `item = "1"` and `target-slot = 16`, never by item ID.
  - Its cooldown and failure follow the bag lures' rules, and `/okf debug` shows its state.
  - "Secret" Bait 268880 joins `GameData.Lures` after the Shiny Bauble.
- **Hostile towns (P2, R12-R14)**.
  - New `GameData/TownFactions.lua`: 35 one-side flight master towns of contested zones, plus 3 of their subzones,
    sides from `TaxiNodes.Flags`.
  - `BestPlaces.Spots` marks the other side's towns. With Safe for me on it drops them before grouping, and notes a
    zone left empty.
  - `PlaceList` and `BestPlacesTab` draw those places in red with a tooltip line, and draw the note. The zones'
    numbers do not change.
- **Shift-click (P3, R15)**. `ns.LinkItemClick` hands the item's link to `ChatFrameUtil.InsertLink` on a CHATLINK left
  click in five lists, and the row's own action is skipped.

Nothing saved changes, and there is no new message. It is released as 1.8.4 with spec 035, after the in-game
checklist.

## Technical Context

**Language/Version**: Lua 5.1 (WoW Forever client 1.60.1, Interface 16001); tests in fengari (Lua 5.3)

**Primary Dependencies**: the WoW API. Already used: `C_TooltipInfo.GetItemByID`, `C_Container.GetItemCooldown`,
`C_Item.IsEquippedItem`, secure action buttons. New:

- `C_Item.GetItemStats`;
- `IsModifiedClick` (new global);
- `ChatFrameUtil.InsertLink` (listed already);
- `TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE` (new global).

No library. Bag addons (Baganator, Bagnon) are not called.

**Storage**: none new. `charDB.gear` keeps its form, so there is no `DB_SCHEMA` bump.

**Testing**: `npm test` and `npm run check` (luacheck, layers, locales, docs, the manual's commands).

- New stubs in `tests/wow.lua`: item stats, item tooltip lines, the modified click, the link insert, the global
  string.
- New fixture `tests/fishing/gear_bonus_data.lua`: the ten languages' bonus text and the hat's "Use:" line, from
  wago.tools.

**Target Platform**: WoW Forever (Mainline API), Windows and macOS clients

**Project Type**: game add-on (single folder `OneKeyFishing/`)

**Performance Goals**:

- The bonus is cached per item, as today.
- "Your items" is computed on a redraw of the shown page only, about 100 bag slots and 19 worn slots, with
  `GetItemInfoInstant` before any stat read.
- The towns cost one table lookup per spot row, inside the existing spot cache.

**Constraints**:

- Policy (Principle I): the hat is used only on the player's key press, through the secure button, never equipped by
  the key.
- No game menu (spec 029); no `L[...]` at load; colours outside the strings.
- Every new text in ten languages.
- The Settings panel keeps the game's bags closed, so the page cannot rely on them.

**Scale/Scope**:

- Code: `Fishing/Gear.lua`, `Fishing/Bags.lua`, `Fishing/Action.lua`, `Catalog/BestPlaces.lua`, `UI/Settings.lua`,
  `UI/Widgets.lua`, `UI/PlaceList.lua`, `UI/BestPlacesTab.lua`, `UI/CatchHere.lua`, `UI/CatalogTab.lua`,
  `UI/StatsFrame.lua`, `UI/ItemHooks.lua`, `UI/Indicator.lua`.
- Game data: `GameData/LureHats.lua` (new), `GameData/TownFactions.lua` (new), `GameData/Lures.lua`,
  `GameData/EquipSlots.lua`.
- Also: the TOC, ten locale files, `.luacheckrc`, `tests/wow.lua`.
- Tests: seven new files and four extended.
- Docs: the docs, the manual, `CHANGELOG.md`, a checklist.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Policy | The hat is used only by the fishing key's press on the secure button (`type = "item"`, a slot number), like a bag lure. It is never equipped by the key, and nothing reacts to an event by itself. The gear swap rules are unchanged. Shift-click inserts a link on the player's click; it is not a game action | Pass |
| II. Language-independent data | The bonus by a fixed stat token, with the fallback needle from the client's own localized string (`TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE`). This removes today's spell-name needle, which fails in four languages. Lure hats, "Secret" Bait and towns by ID. Twelve new texts through `ns.L` with nine translations; the report stays English | Pass |
| III. Safe, restorable state | No CVar, slot record or saved field changes. The gear plan's rule is shared by the page (`Conflicts`) and the equip, so the page shows what the equip will do | Pass |
| IV. Verified Forever API | `C_Item.GetItemStats` and `ChatFrameUtil.InsertLink` are in the client export. V99-V101 and V103 are left for the checklist. V102 (the hat) is Accepted by the author with its fallback (a failed lure is skipped). Two new globals go into `.luacheckrc`. `C_Item.GetItemStats` is guarded (a missing table falls back) | Pass |
| V. Checked and tested | New tests for the bonus in ten languages, the candidates, conflicts and missing names, the hat's key logic, the towns and the shift-click; extended tests for lures, game data shapes, the gear page and the best places tab. Each fails on 1.8.3 ([quickstart.md](quickstart.md)) | Pass |
| VI. Simple boundaries | The data is in `GameData` (layer 0, data only). The gear rules (`Candidates`, `Conflicts`, `Has`) are in `Fishing/Gear.lua` and the hat's rule in `Fishing/Bags.lua` and `Fishing/Action.lua` (layer 1). The town rule is in `Catalog/BestPlaces.lua` (layer 2). Frames and the link helper are in `UI/`. No new message, command or setting (the author declined a hat switch). `ns.CreateList` gains an option rather than a second list helper | Pass |

**Post-design re-check (after Phase 1)**: unchanged, all pass. There is no complexity to justify.

## Project Structure

### Documentation (this feature)

```text
specs/037-simple-batch/
├── spec.md                      # the spec (quizzes of 2026-12-03)
├── plan.md                      # this file
├── research.md                  # Phase 0: R1-R17
├── data-model.md                # Phase 1: game data, candidates, the worn lure state, town marks
├── contracts/simple-batch.md    # Phase 1: functions, the page, the views, texts, API
├── quickstart.md                # Phase 1: the tests, the in-game steps
├── verification.md              # V99-V101, V103 open; V102 accepted
├── checklists/requirements.md
└── tasks.md                     # /speckit-tasks
```

### Source Code (repository root)

```text
OneKeyFishing/
├── GameData/LureHats.lua        # new: [259846] = { bonus, enchant, spell }
├── GameData/TownFactions.lua    # new: [areaID] = "Alliance" | "Horde", 38 entries
├── GameData/Lures.lua           # "Secret" Bait 268880, order 8
├── GameData/EquipSlots.lua      # head = 1
├── OneKeyFishing.toc            # the two new GameData files
├── Fishing/Gear.lua             # GetFishingBonus (stat, pattern), Candidates, AddAll, Has, Conflicts, ToggleItem,
│                                #   BuildPlan's missing list and blocked map, the entry message
├── Fishing/Bags.lua             # FindWornLureHat, the hat in the failure rule and the report, SkillAllows guard
├── Fishing/Action.lua           # Resolve "hat", PreClick item = slot, target-slot 16
├── Catalog/BestPlaces.lua       # TownFaction, HostileTown, Spots' town marks, filter and note
├── UI/Widgets.lua               # CreateList opts, LinkItemClick
├── UI/Settings.lua              # the gear page: two scroll lists, Your items, Add all, greyed rows, new advice
├── UI/PlaceList.lua             # name colour, note line
├── UI/BestPlacesTab.lua         # red hostile places, tooltip line, note text
├── UI/CatchHere.lua, UI/CatalogTab.lua, UI/StatsFrame.lua   # shift-click on item rows
├── UI/ItemHooks.lua             # the add hint for held items and lure hats
├── UI/Indicator.lua             # the hat's icon
└── Locales/*.lua                # the new and removed keys, ten files
.luacheckrc                      # IsModifiedClick, TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE
tests/
├── wow.lua                      # item stats, tooltip lines, modified click, link insert, global string
├── fishing/gear_bonus_test.lua, gear_bonus_data.lua, gear_candidates_test.lua, lure_hat_test.lua (new)
├── catalog/best_places_towns_test.lua (new)
├── ui/item_links_test.lua, item_hooks_test.lua, indicator_hat_test.lua (new)
└── fishing/lures_test.lua, gamedata/shape_test.lua, ui/gear_page_test.lua, ui/best_tab_test.lua (extended)
docs/: architecture/fishing-mode.md, catalog.md, ui.md, game-data.md; forever-api.md (GetItemStats, the Settings
       panel and the bags, InsertLink); ROADMAP.md (the group leaves); checklists/simple-batch.md (+ README order)
CLAUDE.md (GameData list, Gear and Bags jobs, feature 037 in the verification list), OneKeyFishing/README.md,
CHANGELOG.md
```

**Structure Decision**: the existing single add-on folder.

- Two new data files in `GameData/`.
- The gear and lure rules in their layer 1 modules.
- The town rule in the best places module (layer 2).
- Every frame change in `UI/`, the shared list helper extended rather than duplicated.

## Complexity Tracking

None.
