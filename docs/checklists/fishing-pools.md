# Checklist: Fishing pools

**Feature**: casts into fishing pools are told apart from open water (a mouse hover over the school before the cast,
the spots ahead of the player, the next casts at the same place, a pool-only item in the catch) and counted in the
pool part with their misses; the Water filter of "What can be caught here" and the catalog shows them; a tip once per
session and a "Fishing pool nearby" notice; the spots on the world map, the zone map and the minimap, in "What can be caught
here" and in the best places; names and spots learned and shared through the catch exchange
([specs/040-fishing-pools](../../specs/040-fishing-pools/spec.md)).

**Closes**: SC-001, V126 to V130 ([verification](../../specs/040-fishing-pools/verification.md)).

**Needs**: one character with Fishing at Steamwheedle Port in Tanaris (or another coast with schools), lures, a mob
near the water, about 40 minutes; a second session on another day for step 7.

## Setup

- [ ] `npm run install-addon` (or `npm run link` once), then **restart the game**: new files were added to the TOC,
  which a `/reload` does not load.
- [ ] Log in on the character at Steamwheedle Port.

## Steps

1. **The tip** (FR-020)
   - [ ] Turn fishing mode on within 60 yards of a school's spot: the tip "Hover a fishing pool with the mouse before
     you cast: its catches are then counted apart." shows once, stays about 10 seconds and is also in the chat. Turn
     fishing mode off and on: it does not show again; after `/reload` (a new session) it shows again. Noted: ____

2. **The hover and the notice** (FR-002, FR-021; V126)
   - [ ] Rest the mouse on a school: "Fishing pool nearby: <name>" shows once. Move the mouse away and back: no second
     notice for the same school this session. Noted: ____
   - [ ] `/okf debug`, section "Fishing pools": the line `hover:` names the kinds and the seconds since. Then rest the
     mouse on the minimap and on an action bar for a few seconds and run `/okf debug` again: the hover's time did not
     refresh (V126). Noted: ____

3. **The casts' judgment** (FR-010 to FR-013, FR-018)
   - [ ] Cast into the school after a hover; then cast again without moving the mouse over it; then turn to open water
     beside it and cast. `/okf debug`: `cast N:` lines show `hover` or `certain`, then `sticky` or `geometry`, then
     `open`. Noted: ____
   - [ ] A catch with a pool-only item (a trunk, a rum, Stranglekelp, Raw Sagefish): its line shows `certain`.
     Noted: ____

4. **The Water filter** (FR-014, FR-015)
   - [ ] "What can be caught here", Water: **Pools**: the session's pool catches with a "Nothing caught" share;
     **Open water**: the open casts without them. Noted: ____

5. **The maps** (FR-032, FR-034, FR-035; V129)
   - [x] The world map of Tanaris: fish icons along the coast, the school you fished bright, the others dimmed and
     grey. Noted: passed 2026-12-18 (an oasis of Tanaris: the fished spot bright, five others grey).
   - [x] The cursor over a spot: the tooltip names the kinds and "Confirmed by players" or "Possible spot".
     Noted: passed 2026-12-18 (Watertight Trunk and Raw Sagefish; the bright spot "Confirmed by players", a grey one
     "Possible spot"; the two green lines below come from another addon).
   - [x] The zone map (Shift+M) and the minimap near the coast show the spots around you; turning with "Rotate
     Minimap" on keeps them in place. Noted: passed 2026-12-18 (Stonetalon Mountains; the client's options have no
     "Rotate Minimap" row: `/console rotateMinimap 1`, then `0`).
   - [x] "What can be caught here": the line "Fishing pools: N spots" with the kinds' icons at the top right; the pin
     button sets a map pin on the nearest spot. Noted: passed 2026-12-18.
   - [x] The best places tab: Tanaris carries the fish tag; its tooltip has the line "Fishing pools". Noted: passed
     2026-12-18 (the tag, Oily Blackmouth's icon, also on Azshara, Feralas, The Barrens; Tanaris' subzones and spots
     untagged: no pool catches recorded there yet, the spot tag needs `p.c > 0`).
   - [x] A subzone where you caught in a school (Stonetalon Mountains) carries the tag too, and so does its spot.
     Noted: passed 2026-12-18 (Cragpool Lake, Blackwolf River and its spot 73, 55, Mirkfallon Lake: the six own
     cells with a pool part; "Water: Pools" lists no zone, every zone under 50 pool catches is little data).
   - [x] After the change of 2026-12-18 (no tag on a zone row): the zones untagged, the subzones and spots with pool
     catches tagged, the tooltip "This spot has fishing pools.". Noted: passed 2026-12-18 (Mirkfallon Lake (49, 38)).

6. **A fight after the map** (V130)
   - [x] Open the world map over the spots, move the cursor over one, close the map, start a fight and put a raid
     marker on the mob from its unit menu: the marker is set, no "Interface action failed"; `/okf debug` lists no
     blocked action. Noted: passed 2026-12-18 (V130 confirmed).

7. **The switches** (FR-022, FR-033)
   - [x] Options -> OneKeyFishing: untick **Show fishing pools on the maps**: the icons leave the world map and the
     minimap at once; tick it again: they come back. Noted: passed 2026-12-18.
   - [x] Notifications -> **Fishing pools**: untick **Fishing pool notices**: no notice for a new school; the casts
     are still judged (`/okf debug`). Tick it again. Noted: passed 2026-12-18 (no notice; cast 1 certain 180663).

8. **The pool-only share** (SC-001; V127)
   - [ ] After a few sessions at schools: the Water filter **Pools** lists only items of the schools' tables (Oily
     Blackmouth, Firefin Snapper, Stonescale Eel, trunks, rums, Stranglekelp, Raw Sagefish); the pool-only items are
     10 to 20 % of the pool catches. Share and items: accepted 2026-12-18 (V127), checked after the release
     (`docs/release-plan.md`).

## Results

- Date: 2026-12-18
- Client language: enUS (the addon also in frFR and deDE for the filter rows)
- Build: 1.60.1 (71542), branch `040-fishing-pools` (uncommitted)
- Problems found and fixed during the run: the tip too short (now 10 s, in the chat too, once per session); no hover
  (`GetMouseFoci()` gives no frame over the world, V126); the map tooltip stayed after the map closed; the Water
  filter hid behind Camp bonus and then a fourth button left the window (now three rows, Luremaster and Camp bonus in
  row C, checked in every language); the zone tag told nothing (now subzones and spots only, clear tooltip
  sentences). V126, V129, V130 confirmed; V127 accepted.
