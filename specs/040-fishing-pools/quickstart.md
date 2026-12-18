# Quickstart: Fishing Pools

**Feature**: [spec.md](spec.md) | **Contract**: [contracts/pools.md](contracts/pools.md)

## What the tests prove (`npm test -- pools`, then the files named below)

| Area | Test (new unless marked) | Proves |
|---|---|---|
| Game data | `tests/gamedata/pools_data_test.lua` | every kind has a table, every pool-only item is in a table, spots are triples in range, names point at known IDs |
| Hover | `tests/pools/mouse_hover_test.lua` | a world object's name in the tables makes a hover; the UI under the mouse, a non-object, a secret text, the bobber's name, a fight make none; the 60 s, 5-yard and 20-degree turn ends; zone narrowing |
| Geometry | `tests/pools/geometry_test.lua` | the Steamwheedle Port case of spike 2 (16 yards, facing 5.13) finds the point; 30 degrees off, 30 yards and 4 yards do not; no map position gives none |
| Judgment | `tests/pools/cast_judgment_test.lua` | certain beats everything on a map of a kind holding the item; only the base slots of `Luremaster.Sort` are read; hover or geometry with fitting loot; a grey item or a foreign item makes open; a miss after a hover is a pool cast, after the geometry alone open |
| Sticky | `tests/pools/sticky_test.lua` | the next casts in time and place stay in the pool; a move, a turn, 40 s, the count, a foreign catch end it |
| Learning | `tests/pools/learn_test.lua` | two visits on two spots learn a name; one visit, two casts on one spot, or a visit elsewhere do not; the limits |
| Spots | `tests/pools/spots_test.lua` | bundled, seed, shared and own merge within 8 yards; confirmed by own catch, seed or 3 players; faint otherwise |
| Notices | `tests/pools/notices_test.lua` | the tip once per session, its long toast and chat line; the notice once per spot and session; nothing in a fight or with the switch off; the detection unchanged with it off |
| Pool part | `tests/catchdb/pool_part_test.lua`; `recording_test.lua` (edited: a pool cast writes `p`) | `Settle` writes `c`, `i`, `m`, `u` into both target cells; `HasPoolData` turns true at the first write |
| Water filter | `tests/catchdb/water_test.lua` (edited) | misses and the miss rate under "Pools" and "Open water"; an old part without `m` gives no miss rate |
| Checks | `tests/catchdb/pool_check_test.lua` | the `p.m`, `p.u` rules accept and reject as data-model says (the `k` rules: `tests/exchange/share/pool_knowledge_test.lua`, T052) |
| Exchange | `tests/exchange/share/pool_knowledge_test.lua`; `bonus_old_client_test.lua` (edited) | `k` and `p.m`, `p.u` survive `CleanRecord`, `ForSending`, import and export; an older field list drops them without rejecting |
| Shared knowledge | `tests/catchdb/pool_reports_test.lua` | 3 distinct players make a name or spot used, 2 do not; the blocklist and the bundled names win; sharing off uses the seed and the imports only |
| UI | `tests/ui/pool_layer_test.lua`, `tests/ui/here_pools_test.lua`, `tests/ui/best_places_pools_test.lua`, `tests/ui/notifications_pools_test.lua` | the spots drawn by state, the switch removes both layers, the minimap offset (shared helper, the contest layer's case unchanged), the pools line and its pin, the tag, the settings rows |
| Client locale | `tests/core/client_locale_alias_test.lua` | `ns.ClientLocale()` gives `enUS` for `enGB`, `ptBR` for `ptPT`, other locales as they are |
| Spots tool | `tests/tools/pool_spots_test.mjs` | a fixture of pfQuest's and Forever Nodes' formats gives the expected `PoolSpots.lua`; Tanaris's yards check; the MIT notices in the header |
| Minimap math | `tests/ui/minimap_offset_test.lua` | `ns.MinimapOffset` gives the contest layer's old offsets (rotated, unrotated, outside the view) |
| Debug | `tests/core/debug_pools_test.lua` | the section lists hover, sticky, judgments, names, spots |
| Harvest | `tests/tools/harvest_test.mjs` (edited) | `p.m`, `p.u` summed and scaled; `p` beside `q` kept; `k` checked; the `pools` table with 3 players and the blocklist; `--pool-check` |

Each test fails before its change (the review loop's rule).

## Checks

```text
npm run check                 # layers (Pools in layer 1), locales, docs, constitution 1.10.0 consistency
npm test -- pools             # while building: only the new or edited files
npm test                      # once, after the final review round, alone
npm run harvest               # the seed's pools table (after players share)
```

## In game (the author, `docs/checklists/fishing-pools.md`, one check per message)

1. Steamwheedle Port, fishing mode on: the tip shows once this session, for 10 s and in the chat; hover the school: "Fishing pool nearby" once; `/okf debug`
   shows the hover.
2. Cast into the school with and without a hover, and into open water beside it: `/okf debug` shows `hover`,
   `geometry` or `sticky`, and `open` for the open water cast; a pool-only item shows `certain`.
3. The Water filter of "What can be caught here": "Pools" with the session's catches and misses, "Open water" without
   them.
4. The world map of Tanaris: spots along the coast, the fished one bright; the tooltip names the kinds (V129); the
   minimap shows the spots near the player (V129); a fight afterwards with a unit menu's raid marker: nothing blocked
   (V130).
5. The settings: the map switch takes the spots off both maps; the notices switch silences the tip and the notice.
6. A pool-only item's share among the pool part's catches after a few sessions (V127, SC-001), read from `/okf debug`.
