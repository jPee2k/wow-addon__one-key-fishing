# Implementation Plan: Fishing Pools

**Branch**: `040-fishing-pools` | **Date**: 2026-12-17 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/040-fishing-pools/spec.md`; the facts of the two spikes and the author's
decisions in sections 7 to 11 of [fishing-pools-research.md](../../docs/research/fishing-pools-research.md)

## Summary

The constitution gets the name exception (1.10.0, [research.md](research.md) R1). A new area `Pools/` in layer 1 (one
module `ns.Pools` in three files, R2) reads the object under the mouse while fishing (R3, R4), keeps each cast's
position and facing against the spawn points (R5), and judges every cast before the catch database settles it:
certain by a pool-only item, hover or geometry with loot that fits, sticky after a pool cast, else open water (R6, R8,
R9). `CatchDB` writes the cell's pool part again, now with misses and cut casts (R16), and the Water filter shows them
(R17). Names and spots come from bundled game data (R14, R15), the client's own learning (R7, R11) and other players
through a new record field `k` (R12, R13); the harvest gathers them into the seed (R18). The UI gets a pools layer on
the world map and the minimap (R20), a line in "What can be caught here" and a mark in the best places (R21), a tip and
a "pool nearby" notice with their own switch (R19), and a debug section (R22).

## Technical Context

**Language/Version**: Lua 5.1 (WoW Forever client 1.60.1, Interface 16001); tests in fengari (Lua 5.3); the harvest in
Node.js 18+

**Primary Dependencies**: the WoW API: `C_TooltipInfo.GetWorldCursor`, `Enum.TooltipDataType`, `GetMouseFoci`,
`WorldFrame`, `IsMouselooking`, `GetLocale`, `GetPlayerFacing`, `C_Map.GetBestMapForUnit`, `C_Map.GetPlayerMapPosition`,
`C_Map.GetMapWorldSize`, `C_Minimap.GetViewRadius`, `C_Item.GetItemIconByID`, `UnitName("softinteract")`,
`MapCanvasDataProviderMixin` / `MapCanvasPinMixin`, `GameTooltip`; the addon's toasts, map pin, place list, settings
pages, debug sections, the catch exchange. No library.

**Storage**: `OneKeyFishingDB.pools` (learned names, own points, the tip), two keys in `OneKeyFishingDB.settings`; the
cell's `p` gains `m` and `u`; the record gains `k`; the seed gains `pools` ([data-model.md](data-model.md)). No
`DB_SCHEMA` bump.

**Testing**: while building, only the new or edited test files (`npm test -- pools` and the files of
[quickstart.md](quickstart.md)); the full `npm test` once, after the final review round and its fixes, alone
(constitution V). New stubs in `tests/wow.lua`: the world cursor's tooltip data, `GetMouseFoci`, `GetPlayerFacing`,
`C_Item.GetItemIconByID`, `UnitName("softinteract")` (the client locale comes from the existing `CLIENT_LOCALE`).
`tests/tools/harvest_test.mjs` for the harvest. `npm run check` (luacheck, the layers with `Pools` in layer 1, locales,
docs, the constitution's version).

**Target Platform**: WoW Forever (Mainline API), Windows and macOS clients

**Project Type**: game add-on (single folder `OneKeyFishing/`) and its Node tools

**Performance Goals**: the hover poll only in fishing mode, out of a fight, 5 reads a second, each a table lookup; the
geometry once per cast over one map's spots (at most about 110); the spots of a map built once per stamp; the minimap
overlay placed every 0.05 s only while the current map has spots in the view; the world map's tooltip check every
0.1 s only while the map shows the layer; `CatchDB/Pools.lua` counts the records' `k` once at load and per
`SHARED_DATA_CHANGED`, in frame steps above 200 records

**Constraints**: no game action by the addon (constitution I: reading the mouseover, the position and the loot is
passive); the name only at the input (constitution 1.10.0); the world map: one provider, one permanent pin taking no
mouse, added out of combat (the contest layer's rules); every text through `ns.L` with nine translations, none at load;
the record within 32 KB; new files need a game restart; the bundled spots carry their MIT notices

**Scale/Scope**: new files: `GameData/Pools.lua`, `GameData/PoolNames.lua`, `GameData/PoolSpots.lua`,
`Pools/Knowledge.lua`, `Pools/Hover.lua`, `Pools/Judge.lua`, `CatchDB/Pools.lua`, `UI/PoolMapLayer.lua`,
`seed/pool-blocklist.json`, `tools/pool-spots.mjs`; changed: `CatchDB/CatchDB.lua`, `CatchDB/Checks.lua`,
`CatchDB/Views.lua`, `Exchange/Share.lua`, `UI/Widgets.lua`, `UI/ContestMapLayer.lua` (the shared minimap helper),
`UI/CatchHere.lua`, `UI/PlaceList.lua`, `Catalog/BestPlaces.lua`, `UI/BestPlacesTab.lua`, `GameData/Icons.lua`,
`Core/Localization.lua` (`ns.ClientLocale`), `UI/Toast.lua`, `UI/Settings.lua`, `Core/Core.lua` (defaults),
`Core/Debug.lua`, the TOC, ten locale files (9 texts), `tools/harvest.mjs`, `tools/addon.mjs` (the `Pools` layer, its
test folder), the constitution 1.10.0, `CLAUDE.md`; one checklist

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Policy | The feature reads the object under the mouse, the player's position and facing and the loot; it never casts, clicks, targets, turns the camera or reacts with a game action. Notices and map points only. Server-facing work: none of its own; the knowledge rides in the record within the exchange's one queue and budget | Pass |
| II. Language-independent data | **Deviation**: a pool is recognised by its localized name, the only signal the game gives (spikes 1 and 2). Amended in this feature: constitution 1.10.0 (R1); the name becomes an ID at once, everything stored, shared and shown as data is by ID; the names come from tables per locale (bundled, learned, shared). Items, maps and pools otherwise by ID; nine texts through `ns.L` with nine translations | Pass after the amendment |
| III. Safe, restorable state | No CVar, gear or camera change. New saved keys with defaults; nothing renamed or reshaped | Pass |
| IV. Verified Forever API | The calls the judgment needs were seen in the spikes (the world cursor's data during the channel, the position and facing frame); the rest are guarded and marked: V126 to V130 ([research.md](research.md)), a checklist for the author; a secret text or facing degrades to no hover or no geometry | Pass |
| V. Checked and tested | Tests for every decision listed in [quickstart.md](quickstart.md), each failing before its change; only new or edited test files while building; the full suite once at the end | Pass |
| VI. Simple boundaries | A new area folder `Pools/` in layer 1 with its document and tests; its data in `GameData/` (data only), its frames in `UI/`; joined by `POOL_NOTICE`, `POOLS_CHANGED` (listed in `CLAUDE.md`) and `Pools` functions; layer 2 pushes the shared knowledge down by `Pools.SetShared`; no new command | Pass |

| Technical Constraints | `GameData/PoolNames.lua` holds official game names in UTF-8 (allowed for data-only game data files); `GameData/PoolSpots.lua` holds third-party data under MIT with its notices (a data file, not a library: no `Libs/` entry; the notices in its header and in `README.md`'s credits); the third-party rule covers only `Libs/`, so the 1.10.0 amendment adds a bullet for converted third-party data in `GameData/` (R1) | Pass after the amendment |

**Post-design re-check (after Phase 1)**: unchanged. The provenance of pfQuest's positions (MIT repository, data
descended from VMaNGOS, GPL-2.0; R14) was put to the author, who chose both sources, pfQuest and Forever Nodes
(2026-12-17). Their data is converted by `tools/pool-spots.mjs` into the addon's own format; no file of theirs is
copied.

## Project Structure

### Documentation (this feature)

```text
specs/040-fishing-pools/
├── spec.md                    # the spec
├── plan.md                    # this file
├── research.md                # Phase 0: decisions R1-R23
├── data-model.md              # Phase 1: game data, saved data, p, k, the seed's pools, runtime state
├── contracts/pools.md         # Phase 1: ns.Pools, the messages, CatchDB, exchange, harvest, UI entries, texts
├── quickstart.md              # Phase 1: what the tests prove, the in-game steps
├── verification.md            # V126-V130 (written with the code)
├── checklists/requirements.md
└── tasks.md                   # /speckit-tasks
```

### Source Code (repository root)

```text
OneKeyFishing/
├── OneKeyFishing.toc          # GameData\Pools.lua, PoolNames.lua, PoolSpots.lua after GameData\Extravaganza.lua;
│                              # Pools\Knowledge.lua, Hover.lua, Judge.lua after Fishing\Sound.lua (before CatchDB);
│                              # CatchDB\Pools.lua after CatchDB\Events.lua; UI\PoolMapLayer.lua after
│                              # UI\ContestMapLayer.lua
├── GameData/Pools.lua         # new: kinds, loot tables, pool-only items, zones, max catches (R6)
├── GameData/PoolNames.lua     # new: names per locale (R15; VERIFY V128)
├── GameData/PoolSpots.lua     # new: bundled spots with the MIT notices (R14)
├── Pools/Knowledge.lua        # new: names, spots, learning, SetShared, OwnKnowledge (R7, R10, R11)
├── Pools/Hover.lua            # new: the poll, the hover, the tip and the notice (R3, R4, R19; VERIFY V126)
├── Pools/Judge.lua            # new: cast starts, geometry, fit, sticky, judgments (R5, R6, R8, R9; VERIFY V127)
├── CatchDB/CatchDB.lua        # PoolPart, Settle's target, the own record's k (R16, R12)
├── CatchDB/Checks.lua         # p.m, p.u, k (R16, R12)
├── CatchDB/Views.lua          # ThroughWater, HasPoolData, PoolPlaces (R17, R21)
├── CatchDB/Pools.lua          # new: the 3-player count of k, the seed's pools, SetShared (R13)
├── Exchange/Share.lua         # CleanPart(p, true), CleanKnowledge in CleanRecord and ForSending (R12, R16)
├── UI/PoolMapLayer.lua        # new: world map provider, minimap overlay, tooltip (R20; VERIFY V129, V130)
├── UI/Widgets.lua             # ns.MinimapOffset, shared with the contest layer
├── UI/ContestMapLayer.lua     # uses ns.MinimapOffset
├── UI/CatchHere.lua           # the pools line and its pin (R21)
├── UI/PlaceList.lua, Catalog/BestPlaces.lua   # the pools tag (R21)
├── UI/Toast.lua               # POOL_NOTICE (R19)
├── UI/Settings.lua            # the Notifications group, the Features row (R19, R20)
├── Core/Core.lua              # defaults: db.pools, settings.poolNotices, settings.poolMap
├── Core/Debug.lua             # the "Fishing pools" section (R22)
└── Locales/*.lua              # 9 texts, ten files
tools/
├── harvest.mjs                # p.m, p.u, p beside q, k, the seed's pools, the blocklist, --pool-check (R18)
├── pool-spots.mjs             # new: npm run pool-spots, writes GameData/PoolSpots.lua from pfQuest and Forever Nodes
│                              # (R14)
└── addon.mjs                  # Pools in layer 1, its test folder
seed/pool-blocklist.json       # new, empty lists
tests/
├── pools/ (new): mouse_hover_test.lua, geometry_test.lua, cast_judgment_test.lua, sticky_test.lua, learn_test.lua,
│   spots_test.lua, notices_test.lua
├── gamedata/pools_data_test.lua; catchdb/pool_part_test.lua, pool_check_test.lua, pool_reports_test.lua;
│   exchange/share/pool_knowledge_test.lua; ui/pool_layer_test.lua, here_pools_test.lua,
│   best_places_pools_test.lua, notifications_pools_test.lua, minimap_offset_test.lua; core/debug_pools_test.lua,
│   client_locale_alias_test.lua; tools/pool_spots_test.mjs   # new
├── catchdb/recording_test.lua, water_test.lua; exchange/share/bonus_old_client_test.lua;
│   tools/harvest_test.mjs     # edited
└── wow.lua                    # the stubs above
docs/
├── architecture/pools.md (new), catch-db.md (p, k, CatchDB/Pools.lua), exchange.md (k, p's misses), ui.md (the
│   layer, the line, the tag, the settings), game-data.md (the three files), core.md (saved keys, messages),
│   README.md (index)
├── checklists/fishing-pools.md (new), checklists/README.md (its row)
├── forever-api.md (facts confirmed by the checklist), research/fishing-pools-research.md (status), ROADMAP.md (the
│   item leaves when the feature is released)
.specify/memory/constitution.md # 1.10.0: the name exception (/speckit-constitution)
CLAUDE.md                      # the hard rule's exception, the module table (GameData, Pools, CatchDB/Pools, UI),
                               # the layer table, the two messages, 040 in the list of features with a verification.md
README.md                      # the credits of the bundled spots
CHANGELOG.md, OneKeyFishing/README.md   # under [Unreleased]: pools apart, the notices, the maps, the switches
```

**Structure Decision**: a new area folder `Pools/` in layer 1 (its document `docs/architecture/pools.md`, its tests
`tests/pools/`), its data in `GameData/`, one new file of the catch database for the shared knowledge, its frames in
`UI/`. Two new messages, no new command.

## Complexity Tracking

| Deviation | Why it is needed | Simpler alternative rejected because |
|---|---|---|
| Principle II: a pool recognised by its localized name; amended to 1.10.0 (R1) | The game gives an addon no pool ID: not the loot's source, the tooltip, the soft target, a nameplate or the minimap (spikes 1 and 2) | By ID alone only the pool-only items remain: about 15 % of a pool's catches and none of its misses, and no way to find a pool or to learn one in a new language |
| Third-party data (pfQuest's and Forever Nodes' spots, MIT) in `GameData/` (R14) | The geometry and the maps need the spots; players alone would start from an empty map | Players' points only: an empty map and no geometry for months; ForeverTDB is GPL-2.0 |
