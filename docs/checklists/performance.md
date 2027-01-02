# Checklist: A lighter addon (performance)

**Feature**: the same addon with less work and less memory: the stored records checked once, one time limit for all
background work, catches and key presses without a hitch, next to no cost without fishing, a smaller memory
([specs/044-performance](../../specs/044-performance/spec.md)).

**Closes**: the baseline of SC-006 (before the build); V132, V133 ([verification](../../specs/044-performance/verification.md))
and SC-001 to SC-010 (after it).

**Needs**: the author's character with its saved data (stored records of other players, sharing on), Stranglethorn Vale,
a zone without fishing pool spots, a city with many players; about 15 minutes for the first part, an hour for the
second; for steps 7 and 8 a second player.

The commands are those of [performance-research.md](../research/performance-research.md), section 7, each at most 255
characters. The game's counters run since the login, so the slow frames are the difference of two readings (command B
takes both).

- **A**, the average of the last 60 frames in ms:
  `/run print("avg", C_AddOnProfiler.GetAddOnMetric("OneKeyFishing", Enum.AddOnProfilerMetric.RecentAverageTime))`
- **B**, the frames over 1, 5 and 10 ms of the next 60 s, printed after them:
  `/run local P,E=C_AddOnProfiler,Enum.AddOnProfilerMetric local function c(k) return P.GetAddOnMetric("OneKeyFishing",E["CountTimeOver"..k.."Ms"]) end local a,b,d=c(1),c(5),c(10) C_Timer.After(60,function() print("60 s:",c(1)-a,c(5)-b,c(10)-d) end)`

## Before any code (the baseline, with 1.12.0)

### Setup

The order of 2027-01-02 (the author left it to the plan): this part, then "After the build", then
[collection-mode.md](collection-mode.md). Each build is installed once, and no collecting changes the data between the
two measurements.

- [x] The game runs the released 1.12.0. A build of this branch with collection mode was installed on 2026-12-31, so
  install 1.12.0 from CurseForge over it with the game closed ("Reinstall"), never into a folder of `npm run link`
  (CurseForge would delete the repository's files), and start the game. `/okf debug`, its first
  lines, says 1.12.0 without `-dev`, and `/okf` lists no `collect`. The saved data stay: 1.12.0 reads them.
- [ ] After these steps the build is installed without the mode: no `OKF_COLLECT` in `.env`, then "After the build",
  Setup.
- [ ] Fishing mode off, no window of the addon open, at least two minutes after the login or the last `/reload`.
- [ ] Not in Stranglethorn Vale on a Sunday from 14:00 to 17:00 of the realm: the contest adds its own work and players.
  "Show catch areas on the maps" (the "Extravaganza" page) stays the same here and in step 6 after the build: on,
  shown always (2027-01-02)

### Steps

1. **Stranglethorn Vale with the pool map** (SC-006, finding A1)
   - [x] "Show fishing pools on the maps" on, spots visible on the minimap. Stand still, type B, wait the minute
     without moving, then type A three times, a few seconds apart. Noted: B 0 / 0 / 0, A 0.0719, 0.0746, 0.0753
     (2027-01-02, the contest's areas shown always); the place: 25.5, 66.6
2. **A zone without pool spots** (SC-006)
   - [x] The author stays at the place of step 1 (2027-01-02), so the switches stand in for another zone, there: "Show
     fishing pools on the maps" off, 10 s, A three times: 0.0334, 0.0402, 0.0422. Then "Show catch areas on the maps" off too, 10 s, A three
     times: 0, 0.0006, 0. Both on again afterwards
3. **A city with many players** (finding A2)
   - [x] The same in a crowded city: B, a minute of standing still, A three times. Noted: Orgrimmar, B 0 / 0 / 0, A 0, 0, 0
     (2027-01-02; the profiler was on and counting: since the login 791 / 28 / 9 over 1 / 5 / 10 ms,
     peak 25.59 ms)
4. **The catalog's build** (finding A3)
   - [x] `/okf debug`: the line "last build ... of work, longest step ..." of the catalog. Noted: 155.3 ms of work, longest
     step 20.6 ms, 25 steps of at most 4 maps (49 maps, 338 items)
5. **Memory with today's data** (SC-005)
   - [x] The 35.6 and 22.6 MB were measured with 447 stored records; collection mode has brought more since (543 on
     2027-01-02), about 0.015 MB each, so they no longer fit. `/reload`, C at once, two minutes without moving (the catalog's index is
     built meanwhile), D twice. Noted: C 22,978 KB, D 25,775 and 25,775 KB (2027-01-02). C is
     below D: the game had already collected, and the index was not built yet; so D is the number to compare
   - [x] `/okf share`, the number of records: 542, 3,975 places (`/okf debug`, 2027-01-02)

## After the build

The commands of this part, beside A and B:

- **C**, the memory in KB:
  `/run UpdateAddOnMemoryUsage() print(("C %.0f KB"):format(GetAddOnMemoryUsage("OneKeyFishing")))`
- **D**, the memory in KB after a forced collection (the measuring command's own, the addon never forces one):
  `/run collectgarbage() collectgarbage() UpdateAddOnMemoryUsage() print(("D %.0f KB"):format(GetAddOnMemoryUsage("OneKeyFishing")))`
- **E**, the frames over 1, 5 and 10 ms and the longest one since the login:
  `/run local P,E=C_AddOnProfiler,Enum.AddOnProfilerMetric local function g(k) return P.GetAddOnMetric("OneKeyFishing",E[k]) end print(g("CountTimeOver1Ms"),g("CountTimeOver5Ms"),g("CountTimeOver10Ms"),g("PeakTime"))`

### Setup

- [x] Still with 1.12.0, at one place: screenshots of the catalog's first page, "What can be caught here", the best
  places' list, the statistics table and the contest map (Stranglethorn Vale with "Extravaganza" areas shown always; set
  them back afterwards, step 6 needs the baseline's setting).
- [x] `npm run install-addon`, then at once, without a cast between, a `/reload` (no file was added, no restart is needed).

### Steps

1. **The bundled data and the same numbers** (V132, SC-007)
   - With 1.12.0 (2027-01-02, Southern Savage Coast, every filter at all): here 5,785 catches from 189 players, nothing
     caught 43 %, Raw Rockscale Cod 29 %, Oily Blackmouth 16 %; best places Silverpine Forest 59g 42s 21c (4,055
     catches), The Barrens 53g 20s 17c (52,854), Mount Hyjal 36g 64s 1c (15,124); statistics 7,734 casts, 5,873 catches,
     1,568 nothing caught, 288 cut short, value 329g 69s 29c; catalog Firefin Snapper 16 zones, Oily Blackmouth 22.
   - [x] `/okf debug`: `seed epoch 26`, no new entry under "Errors and blocked actions". The same five
     views show the numbers of the screenshots. Noted: passed 2027-01-02 with `1.12.0-dev+06bbe1e`: every visible number
     the same, the contest map 66 squares, best 143 as before, 49 maps and 338 items, no error
2. **The stored records checked once** (SC-001, SC-010)
   - [ ] Wait two minutes, `/okf debug`, the line "seed check at this login". The build ran before (with collection mode,
     since 2026-12-31) and its marks are saved (187 on 2027-01-02), so only what 1.12.0 stored or changed meanwhile is
     walked now, perhaps nothing. Noted: 1 record, 6 links, 0.30 ms a link, marks held 186
   - [x] Log out and in, wait two minutes, `/okf debug`: `0 records, 0 links, not measured; marks held N`, N at least 187.
     Noted: after a second `/reload` (2027-01-02) 0 records, 0 links, marks held 187
3. **After a login** (SC-002; 663 and 8 before)
   - [x] `/reload`, type E at once, two minutes without moving, E again. The difference: over 1 ms at most 150, over
     10 ms at most 4. Noted: 2673 / 149 / 49 to 2698 / 158 / 53: 25 over
     1 ms, 9 over 5 ms, 4 over 10 ms; peak 38.00 ms before and after (1.12.0 ran in the same login, so not SC-004's)
4. **Memory** (SC-005). Its 33 and 20.0 MB hold for 447 stored records (35.6 and 22.6 MB before). With more records the
   saving is compared: 2.6 MB (2,660 KB) less than the baseline's step 5
   - [ ] `/reload`, then C: at least 2,660 KB below the baseline's C. Noted: 20,527 KB, 2,451 below (C depends on when the
     game collects)
   - [x] Two minutes later D twice: at least 2,660 KB below the baseline's D. Noted: 22,945 and 22,945 KB, 2,830 below
   - [x] `/okf share`, the number of records (close to the baseline's): 546, 4,009 places
5. **Ten minutes of fishing**, sharing on, with the fishing key's cases (SC-003, SC-004, SC-009)
   - [ ] E, ten minutes of fishing, E again. The difference: over 10 ms at most 3 (was 9), over 5 ms at most 8 (was 16);
     the last number at most 25 (was 45.65), after a fresh login. Noted: 2027-01-02, a fresh
     login, 21 casts: 36 / 13 / 6 to 91 / 25 / 8, so 55 over 1 ms, 12 over 5 ms (above the 8), 2 over 10 ms; peak 23.68 ms
   - [ ] Meanwhile the key does what it did: it uses a lure (and the lure hat), opens a fished container, casts, hooks;
     a container left with loot in it and one moved to another slot between two presses are still found. Noted: 2027-01-02: the lure went on (6532,
     pole enchant 265), casts and hooks as before; a trunk opened by the key with auto loot; the lure hat and
     a container moved to another slot open
   - [x] `/okf debug`, the section "Background work": catalog 15 runs, 70 chunks, 471.3 ms, longest chunk 24.20 ms; pool
     knowledge 2 runs, 16 chunks, 51.3 ms, longest 14.18 ms; proof gap 1.30 ms, others index 0.62 ms, merge 1.53 ms at
     most; 36 frames over the limit by one chunk; longest event `ZONE_CHANGED_NEW_AREA` 19.05 ms. No error. Open: 14
     catalog runs of about 22 ms after catches do not fit the 2 frames over 10 ms of the game's counter
6. **At rest** (SC-006)
   - [x] The baseline's steps 1 to 3 again (B, a minute of standing still, A three times): at the place of step 1 both on
     within 0.01 ms of both off, no frame over 1 ms in both. Noted: 2027-01-02: B 0 / 0 / 0; both on A 0.0095,
     0.0096, 0.0101 (1.12.0: 0.0719 to 0.0753); both off 0.0017, 0.0004, 0. The city was 0 with 1.12.0 and is not repeated
   - [x] In the pool zone, standing still: "Show fishing pools on the maps" off and on again: the icons are back on the
     minimap at their places without a step; a step, a turn and a zoom move them. Noted: passed 2027-01-02, the contest's areas too
   - [x] A pool catch at a spot the map did not show, then one more: its icon is at its place. Noted: 2027-01-02 a dimmed
     spot turned bright after a pool catch (own points 2 to 3, confirmed 50 to 52)
7. **Another player fishing beside you** (the events of the own unit only)
   - [ ] In fishing mode the cast bar, a catch, a cast without a catch, a lure and the gear at the mode's end follow the
     own casts as before, whatever the other player does; `/afk` pauses the session's time. Noted: ____
8. **The exchange with 1.12.0** (SC-008)
   - [x] No second player is needed: until this version is released, everybody else has 1.12.0 or older. After half an
     hour online with the public channel in use `/okf share` names at least one player exchanged with. `/okf debug`,
     the exchange's lines pasted: 2027-01-02: exchanged with 1 after about 10 minutes, one
     merge, 546 to 550 records, 0 refused, 0 rejected senders, send results 0 only; own record offered (480 bytes)
9. **The settings pages** (V133)
   - [x] After a `/reload` type `/okf sound`: the page is complete at once. `/okf share import`: the import page is
     complete. Then open every other page of the addon once: every checkbox is as saved, nothing is missing.
     Noted: passed 2027-01-02
   - [x] The statistics window on each of its four tabs, folded and unfolded: complete, its size as before.
     Noted: passed 2027-01-02
10. **The calendar with the helper off**
    - [ ] "Extravaganza" page: the helper off; other addons off, the calendar's weekly holidays shown. A fresh login,
      `/okf event`: the window opens. `/okf debug`, section "Contest": `from calendar` and `calendar: listed`.
      Noted: ____

## Results

- Date: ____
- Client language: ____
- Build: ____
- Problems found (2027-01-02):
  - `Catch/Stats.lua:114`, twice when fishing mode was entered (16:10:38, 16:12:48): `UnitIsAFK` gave a secret value, so the
    session's time did not start. The author was on a battleground then. The same in 1.12.0. Fixed, to check again there.
  - The catalog: 20 more runs in the second fishing (35 runs, 1,016.6 ms, longest chunk 36.72 ms; one map is one chunk),
    started by item tooltips after catches. The game's counter in the same fishing: 173 / 44 / 13 to 255 / 62 / 15, peak
    30.19 ms; why it shows fewer long frames is not known. The map's sum is cut into chunks (T106), to measure again.
  - `calendar: month not loaded` in every report, with 1.12.0 too, with the helper on: the game's calendar stood on 11/2004; once the
    author had opened it the report said `from calendar`, `calendar: listed`. The addon now sets the month (V134).
- After the fixes (2027-01-02, the build with collection mode, the mode off, a game restart):
  - `/okf debug` after the login: `from calendar`, `calendar: listed`.
  - 9 casts in Orgrimmar, about 5 minutes: 482 / 114 / 29 to 502 / 118 / 29 (+20 / +4 / +0), within SC-003 but half its
    time and on a map with few catches; to repeat at the coast of Stranglethorn.
  - Longest chunks: `catalog` 6.18 ms (36.72 before), `pool knowledge` 1.42 ms (14.18 before), Stranglethorn's view in
    the login's build included. The longest event 8.95 ms (`CHAT_MSG_ADDON`).
  - Open: the peak since the login was 31.33 ms, over SC-004's 25, and 29 moments over 10 ms, all before the first cast.
    No job and no event was that long, so a window, a map, a timer or a command did it. `/okf debug` itself costs about
    half of one map's whole sum on a copy of the author's data (some 15 ms in game by that measure).
- Not the addon's (2027-01-02): no fight sounds. The game's effects, ambience and dialog were all off, the three its
  "Toggle Sound" key switches together; the addon never writes the last two. Turned on again, all three stayed `1` through
  fishing mode on, a cast and off.
