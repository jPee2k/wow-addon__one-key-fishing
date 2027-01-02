# Implementation Plan: A Lighter Addon (Performance)

**Branch**: `044-performance` | **Date**: 2026-12-30 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/044-performance/spec.md`; the findings and measurements of
[docs/research/performance-research.md](../../docs/research/performance-research.md); the author's two decisions of
2026-12-30 (memory moderately, the small costs now)

## Summary

No feature changes; work moves, shrinks or stops being repeated ([research.md](research.md)).

- **One frame limit** (R1): a scheduler `ns.Work` in `Core/Core.lua` runs every background job in turn within 3 ms of a
  frame and counts what each cost. The seed check, the merges, the import and export, the catalog, the best places, the
  pool knowledge, the index of other players' records, the mark build, the proof gap and the area walk become its jobs.
- **After a login** (R2, R4): a stored record that passed the seed check gets a saved mark and is not walked again (the
  author: 8,016 hash steps, 2.5 s, at every login today); the index of other players' records is built in the
  background with lighter entries.
- **While fishing** (R3, R6, R7, R8, R10): the own proof comes from a prepared gap of links; the bag walk asks IDs
  first; a pool catch renews one map; a catch renews one map's places in the catalog and no tooltip waits; the cast bar
  and the second ticks stop allocating.
- **Without fishing** (R7, R9): six unit events for the player only; minimap icons placed only on a change; the
  indicator, the contest check and the item data handlers return early.
- **Memory** (R5, R11, R13, R16): the bundled database shares its 16,011 two-number entries (1,793 different ones,
  about 1.3 MB less); lighter index and catalog entries; settings pages and statistics tabs built at their first show;
  bounded session caches.
- **The exchange** (R12): the own record encoded when a peer wants it; a stored record encoded once; a merge in chunks.
- **The state report** (R14): a section "Background work" (the jobs, the longest event) and the seed check's numbers in
  `/okf debug`.

## Technical Context

**Language/Version**: Lua 5.1 (WoW Forever client 1.60.1, Interface 16001); tests in fengari (Lua 5.3); the tools in
Node.js 18+

**Primary Dependencies**: no library. Game calls new to the addon: `C_Container.GetContainerItemID` (in the client's
documentation; `.luacheckrc` already lists `C_Container`) and `UnitPosition("player")` (`UI/PoolMapLayer.lua`,
`UI/ContestMapLayer.lua`; seen in game in the spikes of spec 040, new in `.luacheckrc`; it gives nothing in an
instance, where the overlays fall back to today's placing). Used in new places: `debugprofilestop` (the driver, the
longest event), `eventFrame:RegisterUnitEvent` (six more events).

**Storage**: one new saved field, `db.shared.checked` ([data-model.md](data-model.md)); nothing renamed or reshaped: no
`DB_SCHEMA` bump. `CatchDB/SeedData.lua` is written in the layout of
[contracts/seed-layout.md](contracts/seed-layout.md) by `tools/harvest.mjs`; the records players exchange are unchanged.

**Testing**: while building, only the new or edited test files ([quickstart.md](quickstart.md), research R15); the
full `npm test` once, after the final review round and its fixes, alone (constitution V). The tests count calls and
objects, they do not time. `npm run check` after every change.

**Target Platform**: WoW Forever (Mainline API), Windows and macOS clients

**Project Type**: game add-on (single folder `OneKeyFishing/`) and its Node tools

**Performance Goals**: the spec's SC-001 to SC-006 on the author's data: no stored record checked twice; at most 150
frames over 1 ms and 4 over 10 ms after a `/reload` and two quiet minutes; at most 3 frames over 10 ms in ten minutes of
fishing; the worst frame at most 25 ms; 20.0 MB after a login; a still player in a pool zone costs what one elsewhere
does

**Constraints**: FR-001 to FR-005: same behaviour, same record format and proofs, 1.12.0 saved data loads, the fishing
key decides from the bags at the press, no forced collection. No new addon file (an update works after a `/reload`).
No new visible text (the debug report is English). The layers hold: the driver is layer 0, jobs stay in their modules.

**Scale/Scope**: no new addon file. Changed, by area: `Core/Core.lua` (`ns.Work`, the error path and the log's change
count, the longest event), `Core/Data.lua` (the bag walk by ID), `Core/Debug.lua`; `Fishing/Action.lua`, `Bags.lua`,
`Gear.lua` (no change of behaviour), `Catch/Stats.lua`, `Catch/Receipt.lua`; `Pools/Knowledge.lua`, `Pools/Hover.lua`;
`CatchDB/CatchDB.lua`, `Index.lua`, `Views.lua`, `Events.lua`, `Pools.lua`; `Exchange/Share.lua`, `ShareNode.lua`,
`ShareProtocol.lua`, `ShareGame.lua`, `ShareTransfer.lua`; `Catalog/Catalog.lua`, `BestPlaces.lua`;
`Contest/Schedule.lua`, `Notices.lua`, `Progress.lua`; `UI/Indicator.lua`, `PoolMapLayer.lua`, `ContestMapLayer.lua`,
`Widgets.lua`, `Settings.lua`, `TransferPage.lua`, `ContestSettings.lua`, `StatsFrame.lua`, `ContestWindow.lua` (and
`CatalogTab.lua`, `CatchHere.lua` only where the audit of FR-023 finds a handler that works for an item nobody waits
for); `CatchDB/SeedData.lua` (rewritten by the tool); `tools/harvest.mjs`, `tools/check.mjs`. New:
test files per area, `docs/checklists/performance.md`, `specs/044-performance/verification.md` (V132, V133).

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Policy | No game action is added or moved. The fishing key's `PreClick` still resolves at each press from the bags as they are (R6: the same test, asked by ID first; nothing remembered). The driver runs data work only, never a protected call. No traffic outside the game. | Pass |
| II. Language-independent data | Nothing is matched by name; the pool poll's remembered text is the localized name the name tables already turn into IDs (constitution 1.10.0), kept per map and stamp for the session only. | Pass |
| III. Safe, restorable state | No CVar, gear or camera path changes. The gear's cast-end handlers keep their logic; only the registration of their events narrows to the player. One saved field is added; without it or with a damaged one the work is done again. | Pass |
| IV. Verified Forever API | `RegisterUnitEvent` is in use for two events; `C_Container.GetContainerItemID` and `UnitPosition` are documented and the latter was seen in game (spec 040). Two assumptions only the game confirms: `VERIFY(V132)` the seed file with shared entries loads, `VERIFY(V133)` a settings page built at its first show (R17). The measured targets are checklist steps. | Pass |
| V. Checked and tested | A test per change that fails without it, by counts (R15); only new or edited test files while building; the full suite once at the end; `npm run check` validates the seed's layout. | Pass |
| VI. Simple boundaries | `ns.Work` in layer 0 names no module; each job is a step function of its own module. `CatchDB/Pools.lua` reads the record keys in its own module's index file. The UI changes stay in `UI/`. `<Module>.private` is used only inside its folder. No new module, no new message. | Pass |

**Post-design re-check (after Phase 1)**: unchanged. The exchange's node takes its runner from its environment
(`env.work`), as it takes its timer today, so `Exchange/ShareProtocol.lua` still names no core scheduler in the tests.

## Project Structure

### Documentation (this feature)

```text
specs/044-performance/
├── spec.md                    # the spec
├── plan.md                    # this file
├── research.md                # Phase 0: decisions R1-R17
├── data-model.md              # Phase 1: the checked mark, the proof gap, a job, the index entry, the catalog place
├── contracts/
│   ├── background-work.md     # ns.Work: the functions, the rules of a job, the jobs, the report's lines
│   └── seed-layout.md         # SeedData.lua with shared entries: the file, who writes and reads it
├── quickstart.md              # what the tests prove, the in-game measurements
├── verification.md            # V132, V133 (each row with its marker)
├── checklists/requirements.md # the spec's quality checklist
└── tasks.md                   # Phase 2 (/speckit-tasks)
```

### Source Code (repository root)

```text
OneKeyFishing/
├── Core/
│   ├── Core.lua               # ns.Work (the driver); ns.Safe's error path looks up before the stack
│   ├── Data.lua               # the bag walk that asks the item ID first
│   └── Debug.lua              # the section "Background work"
├── Fishing/                   # Action (PreClick sets changed attributes), Bags (FindContainer by ID),
│                              # Gear, Action, Bags: unit events for the player
├── Catch/                     # Stats (PLAYER_FLAGS_CHANGED for the player), Receipt (the awaited set)
├── Pools/                     # Knowledge (per-map cache, numbers instead of P.Yards per pair), Hover (the poll)
├── CatchDB/
│   ├── SeedData.lua           # the shared entries (written by tools/harvest.mjs)
│   ├── CatchDB.lua            # the proof gap, the mark build as a job, the area walk as a job, the report key
│   ├── Index.lua              # the lighter entries, the build as a job
│   ├── Views.lua              # the entries' readers, PoolPlaces by prefix, Reporters kept, BuildView's scratch,
│   │                          # the bound of mapCache
│   ├── Events.lua             # the entries' reader
│   └── Pools.lua              # the record keys without the index; its walk as a job
├── Exchange/                  # Share (the mark, the constant set, the encode cache), ShareNode (the lazy own data),
│                              # ShareProtocol (the merge in chunks), ShareGame (the check as a job, env.work, the
│                              # report line), ShareTransfer (the steps as jobs)
├── Catalog/                   # Catalog (places per map, the build and the tooltip's refresh as a job),
│                              # BestPlaces (the ranking as a job, top items only)
├── Contest/                   # Schedule (the calendar with the helper on or its window opened), Notices, Progress
│                              # (one working-out)
└── UI/                        # Indicator, PoolMapLayer, ContestMapLayer, Widgets (the view table),
                               # Settings, TransferPage, ContestSettings, StatsFrame, ContestWindow (asks for the
                               # calendar)

tools/
├── harvest.mjs                # writes and reads the shared entries
└── check.mjs                  # the seed's layout rule

tests/                         # new files in core/, fishing/, pools/, catchdb/, exchange/, catalog/, contest/,
                               # ui/, tools/ (quickstart.md names them)
docs/
├── checklists/performance.md  # the in-game measurements and checks
└── architecture/              # core.md (ns.Work), catch-db.md, exchange.md, pools.md, catalog.md, ui.md,
                               # contest.md, fishing-mode.md: the changed rules
```

**Structure Decision**: the existing layout; no file is added to the addon. Each change stays in the module that owns
the work; only the driver is new, in the core.

## Order of work

The stories of the spec can ship one by one (a story committed on its own gets its own full test run first, constitution
V, and carries its own part of the documents, tasks.md "Implementation Strategy"); inside the plan the order follows
what the others build on.

1. **The baseline** (before any code), the four steps of [quickstart.md](quickstart.md): Stranglethorn Vale with the
   pool map on, a zone without pool spots, a city, `/okf debug` for the catalog's build time.
2. **The driver** (R1, R14) with its tests: everything after it becomes a job. The report's section is story 5; it needs
   only the driver (and the seed check's line story 1), so it may come right after story 1.
3. **After a login** (story 1): the checked mark (R2), the jobs of the exchange and of `CatchDB` with the mark build
   (R3), the index in the background (R4 steps 1 and 2).
4. **Fishing** (story 2): the proof gap (R3), the bag walk (R6), the pools and the map canvases (R7), the catalog after
   a catch (R8), the repeating paths (R10), the exchange's remaining parts (R12).
5. **Without fishing** (story 3): the events (R9), the minimap overlays (R7), after the tasks of stories 1 and 2 on the
   same files.
6. **Memory** (story 4): the seed's layout with the tools (R5), the lighter entries (R4 step 3, R8), the lazy windows
   (R11), the caches (R13); then the measurement and, if needed, the reserve of R16.
7. The documents, the checklist, the measurements of the spec's success criteria.

## Complexity Tracking

No violation of the constitution to justify.
