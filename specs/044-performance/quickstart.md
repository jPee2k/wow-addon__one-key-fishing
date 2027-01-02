# Quickstart: A Lighter Addon (Performance)

What proves the feature: the tests (they count calls and objects, they do not time), then the measurements in the
game. Contracts: [background-work.md](contracts/background-work.md), [seed-layout.md](contracts/seed-layout.md); data:
[data-model.md](data-model.md).

## Commands

```text
npm run check                         after every change
npm test -- <filter>                  only the test files a change added or edited
npm test                              once, at the end, alone
npm run harvest                       not needed here: T074 changes the seed's layout without new data
npm run dev                           the package for the in-game measurements
```

## What the tests prove

| Test file (new unless marked) | Proves | FR |
|---|---|---|
| `tests/core/work_test.lua` | the limit by the clock; one chunk a job without a clock; the turn between jobs; an error ends one job only; no timer while idle; `Finish`; the report's lines | 009, 031, 032 |
| `tests/exchange/share/checked_mark_test.lua` | a second login walks no link (`ns.ProofStep` not called); a changed record, seed seq, seed proof or mark walks again; a failing record is deleted; a check cut short keeps its marks; a merge of a newer version writes the mark, also while the old one is being walked; `CleanUp` drops stale marks; data of 1.12.0 without the table | 006, 007, 008, 003 |
| `tests/exchange/share/seed_check_job_test.lua` | the check runs as the job `seed check`; a second login starts none; a logout mid-check keeps the finished marks; the report line's numbers | 006, 008, 009, 031 |
| `tests/exchange/share/merge_chunks_test.lua` | the merge, the import and the export as jobs, their chunks; the same stored records, messages, tally and text as today's code gives; an error ends only that record or transfer | 030, 009, 002 |
| `tests/exchange/share/own_data_lazy_test.lua` | no encode at a seq change far below the limit; one at a peer's want; an eager one near the limit; the same summary and hashes as today | 029, 002 |
| `tests/exchange/share/encode_cache_test.lua` | a stored record is encoded once for several sessions | 029 |
| `tests/catchdb/proof_gap_test.lua` | a bump inside a filled gap and one into the next gap call `ns.ProofStep` 0 times; the proofs equal today's for every seq of two gaps; a bump before the gap is filled is still right; the mark build in chunks gives the same marks and the own proof; a logout and a new chain mid-gap | 013, 010, 002 |
| `tests/catchdb/others_index_test.lua` | the pool knowledge at login builds no index; a reader before the job ends gets complete numbers, also when sharing is switched meanwhile; the views' numbers equal today's on a fixed store; an entry has four fields and shares `src` and `at` | 011, 025 |
| `tests/catchdb/jobs_test.lua` | the area walk and the pool knowledge run as jobs with today's answers and no timer chain of their own; an error leaves nothing waiting | 009 |
| `tests/catchdb/seed_shared_test.lua` | a guard: the seed is untouched after every view, the catalog and the best places were built (compared with a fresh load) | 024 |
| `tests/catchdb/pool_places_test.lua` | `PoolPlaces` gives today's answer and reads only its map's prefixes | 027 |
| `tests/catchdb/report_key_test.lua` | a cast with unchanged inputs builds no report; a changed log builds one | 017 |
| `tests/catalog/index_patch_test.lua` | one changed map: the places of the other maps are the same tables; the lists and the order equal a full rebuild; a tooltip read triggers no synchronous rebuild and is right once the job `catalog` ended, a frame later for one map; a window's read is complete at once | 016 |
| `tests/catalog/cache_bound_test.lua` | views of a sixth filter key drop the one used longest ago; the catalog keeps at most 20 spot lists; a place has at most eight fields; the ranking keeps the top items only | 027, 028 |
| `tests/catalog/jobs_test.lua` | the catalog's and the best places' builds are jobs that share one limit; their answers equal today's | 009 |
| `tests/catalog/login_index_test.lua` | no default index at login with the tooltip lines off; a window or the setting switched on builds it | 012 |
| `tests/fishing/bag_walk_test.lua` | a walk calls `GetContainerItemInfo` only for a fished container; the chosen slot is right in the cases this file builds (skipped, locked, no space, loot open, two containers), recorded from today's code; `PreClick` sets no unchanged attribute | 014, 004 |
| `tests/fishing/unit_events_test.lua` | the six events are registered for the player; another unit's event reaches no handler; without unit registration the handlers still drop it | 019 |
| `tests/pools/spots_rebuild_test.lua` | a pool catch drops one map's spots; a catch that only confirms a spot caught at twice drops no list and fires no `POOLS_CHANGED`, while the stamp moves for the own record; a `known` point whose spot went away becomes a spot at its second catch; a build calls `GetMapWorldSize` once; the spots equal today's | 015 |
| `tests/pools/hover_poll_test.lua` | a second read of the same text on the same map makes no table; another map gives its own kinds | 018 |
| `tests/contest/check_cost_test.lua` | the contest worked out once a check (twice after a calendar correction); no second timer for a later moment, the next one armed after each that fired; no notice work with the helper off; the calendar opened only with the helper on or its window opened | 022, 012 |
| `tests/ui/minimap_still_test.lua` | a still player: no `SetPoint`, `Show` or `Hide`; a step, a turn of a rotating minimap, a zoom, a new width and a changed list (a new spot, the layer switched off and on) place again; the offsets equal today's | 020 |
| `tests/ui/indicator_idle_test.lua` | outside the mode no timer is armed; in the mode several events in a frame update once; the cast bar sets its text once a second | 021, 018, 014 |
| `tests/ui/lazy_pages_test.lua` | a page's content is built at its first show, once; a function called on an unbuilt page builds it; a settings message to an unbuilt page does nothing; the statistics window with the compact view builds no tab's content, and the price, scan and settings messages raise nothing there; its size is the same whichever tab was built | 026 |
| `tests/ui/map_canvas_test.lua` | a refresh with the map closed draws nothing; showing the map draws | 015 |
| `tests/ui/stats_hidden_test.lua` | data-load events do nothing while the statistics window is hidden | 023 |
| `tests/core/errors_test.lua` (extended) | a repeated error is found in the log before the stack is taken | the edge case of a full error log |
| `tests/core/report_sections_test.lua` (extended) | the section "Background work" of the report, numbers and job names only | 031, 032 |
| `tests/ui/item_data_idle_test.lua` | the other eight handlers of item data do one lookup for an item nobody waits for | 023 |
| `tests/core/event_cost_test.lua` | the longest event is kept with two clock reads and no table; its line in the report | 031 |
| `tests/catch/receipt_awaited_test.lua` | item data of an item not awaited scans no list; an awaited one acts as today | 023 |
| `tests/tools/harvest_test.mjs` (extended) | the new file's values equal the old file's; `P` sorted, without equal entries, all used; the reader's errors | 024 |
| existing suites | unchanged behaviour: the fishing key, the gear, the exchange's protocol, the views | 001, 002 |

Each test fails without its change, apart from the guards named as such in tasks.md.

## The measurements in the game

The commands are those of the research document, section 7 (each under 255 characters). The counters run since the
login, so a number is the difference of two readings. One step at a time; the checklist
`docs/checklists/performance.md` holds them with the results.

**Before any code** (the baseline still missing):

1. Stranglethorn Vale, the pool map on, standing still for a minute: `RecentAverageTime` and the slow frames of 60 s.
2. The same in a zone without pool spots.
3. A city with many players, a minute: the same two numbers.
4. `/okf debug`: the catalog index's build time and longest step.

**After the build**, on the author's data (the targets of the spec):

| Step | Target | SC |
|---|---|---|
| Log in twice; `/okf debug` after the second | `0 records, 0 links`, marks held 180 | 001, 010 |
| `/reload`, two quiet minutes, the slow frames | over 1 ms at most 150 (was 663), over 10 ms at most 4 (was 8) | 002 |
| Ten minutes of fishing, sharing on | over 10 ms at most 3 (was 9), over 5 ms at most 8 (was 16) | 003 |
| `PeakTime` of a fresh login with the three steps above | at most 25 ms (was 45.65); `/okf debug` names the longest chunk and the longest event | 004 |
| Memory after a `/reload`, then after a forced collection | at most 33 MB and 20.0 MB (were 35.6 and 22.6) | 005 |
| Steps 1 to 3 of the baseline again | the pool zone equals the zone without spots within 0.01 ms; no frame over 1 ms | 006 |
| Standing still in a zone with pool spots: "pool map" off and on in the settings; a pool catch at a new spot | the icons are back at their places without a step; the new spot's icon at its place | - |
| Screenshots of the catalog's first page, "What can be caught here" at one place, the best places' top list, the statistics table and the contest map with 1.12.0, then at once, without a cast between, the build and a `/reload`, and the same five again (the same saved data) | the same numbers | 007 |
| An exchange with a 1.12.0 client (a second account or a guild member) | records pass both ways | 008 |
| The fishing mode checklist's key cases: lure, hat, container, cast, a container left with loot, a container moved between presses | as before | 009 |
| `VERIFY(V132)`: the catalog shows numbers after a `/reload` with the new seed | confirmed | - |
| `VERIFY(V133)`: every settings page complete at its first show (every checkbox with its saved state), also by `/okf` commands that open one | confirmed | - |
| Fishing mode with another player fishing beside you: the cast bar, a catch, a missed cast, the gear at the mode's end, a lure, `/afk` (the six unit events) | as before | - |
| The Extravaganza helper off, other addons off (one may open the calendar itself), the weekly holidays shown in the calendar: a fresh login, `/okf event`, then `/okf debug` | the window opens; the section "Contest" says `from calendar` and `calendar: listed` | - |
| A fished container in the bags: the fishing key opens it (`C_Container.GetContainerItemID` gives its ID) | as before | - |

If the memory is above 20.0 MB, the reserve of research R16 comes next.
