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

- [ ] The game runs the released 1.12.0. The build of this branch may have been installed before (the author's order of
  2026-12-31: [collection-mode.md](collection-mode.md) first), so install 1.12.0 from CurseForge over it, never into a
  folder of `npm run link` (CurseForge would delete the repository's files), and restart the game. `/okf debug`, its first
  lines, says 1.12.0, and `/okf` lists no `collect`. The saved data stay: 1.12.0 reads them.
- [ ] After these steps the build is installed without the mode: no `OKF_COLLECT` in `.env`, `npm run install-addon`, a
  restart.
- [ ] Fishing mode off, no window of the addon open, at least two minutes after the login or the last `/reload`.

### Steps

1. **Stranglethorn Vale with the pool map** (SC-006, finding A1)
   - [ ] "Show fishing pools on the maps" on, spots visible on the minimap. Stand still, type B, wait the minute
     without moving, then type A three times, a few seconds apart. Noted: ____
2. **A zone without pool spots** (SC-006)
   - [ ] The same in a zone where the minimap shows no fishing pool: B, a minute of standing still, A three times.
     Noted: ____
3. **A city with many players** (finding A2)
   - [ ] The same in a crowded city: B, a minute of standing still, A three times. Noted: ____
4. **The catalog's build** (finding A3)
   - [ ] `/okf debug`: the line "last build ... of work, longest step ..." of the catalog. Noted: ____

## After the build

The commands of this part, beside A and B:

- **C**, the memory in KB:
  `/run UpdateAddOnMemoryUsage() print(("OKF %.0f KB"):format(GetAddOnMemoryUsage("OneKeyFishing")))`
- **D**, the memory in KB after a forced collection (the measuring command's own, the addon never forces one):
  `/run collectgarbage() UpdateAddOnMemoryUsage() print(("OKF %.0f KB"):format(GetAddOnMemoryUsage("OneKeyFishing")))`
- **E**, the frames over 1, 5 and 10 ms and the longest one since the login:
  `/run local P,E=C_AddOnProfiler,Enum.AddOnProfilerMetric local function g(k) return P.GetAddOnMetric("OneKeyFishing",E[k]) end print(g("CountTimeOver1Ms"),g("CountTimeOver5Ms"),g("CountTimeOver10Ms"),g("PeakTime"))`

### Setup

- [ ] Still with 1.12.0, at one place: screenshots of the catalog's first page, "What can be caught here", the best
  places' list, the statistics table and the contest map (Stranglethorn Vale with "Extravaganza" areas shown always).
- [ ] `npm run install-addon`, then at once, without a cast between, a `/reload` (no file was added, no restart is needed).

### Steps

1. **The bundled data and the same numbers** (V132, SC-007)
   - [ ] `/okf debug`: `seed epoch 26`, no new entry under "Errors and blocked actions". The same five
     views show the numbers of the screenshots. Noted: ____
2. **The stored records checked once** (SC-001, SC-010)
   - [ ] Wait two minutes, `/okf debug`, the line "seed check at this login" (this first time the records are walked).
     Noted: ____
   - [ ] Log out and in, wait two minutes, `/okf debug`: `0 records, 0 links, not measured; marks held 180` (the number
     of the first time). Noted: ____
3. **After a login** (SC-002; 663 and 8 before)
   - [ ] `/reload`, type E at once, two minutes without moving, E again. The difference: over 1 ms at most 150, over
     10 ms at most 4. Noted: ____
4. **Memory** (SC-005; 35.6 MB and 22.6 MB before)
   - [ ] `/reload`, then C: at most 33 MB (33,792 KB). Noted: ____
   - [ ] D: at most 20.0 MB (20,480 KB). Noted: ____
5. **Ten minutes of fishing**, sharing on, with the fishing key's cases (SC-003, SC-004, SC-009)
   - [ ] E, ten minutes of fishing, E again. The difference: over 10 ms at most 3 (was 9), over 5 ms at most 8 (was 16);
     the last number at most 25 (was 45.65), after a fresh login. Noted: ____
   - [ ] Meanwhile the key does what it did: it uses a lure (and the lure hat), opens a fished container, casts, hooks;
     a container left with loot in it and one moved to another slot between two presses are still found. Noted: ____
   - [ ] `/okf debug`, the section "Background work" pasted whole: ____
6. **At rest** (SC-006)
   - [ ] The baseline's steps 1 to 3 again (B, a minute of standing still, A three times): the pool zone within 0.01 ms
     of the zone without spots, no frame over 1 ms in both. Noted: ____
   - [ ] In the pool zone, standing still: "Show fishing pools on the maps" off and on again: the icons are back on the
     minimap at their places without a step; a step, a turn and a zoom move them. Noted: ____
   - [ ] A pool catch at a spot the map did not show, then one more: its icon is at its place. Noted: ____
7. **Another player fishing beside you** (the events of the own unit only)
   - [ ] In fishing mode the cast bar, a catch, a cast without a catch, a lure and the gear at the mode's end follow the
     own casts as before, whatever the other player does; `/afk` pauses the session's time. Noted: ____
8. **The exchange with 1.12.0** (SC-008)
   - [ ] A guild or group member with 1.12.0: both `/okf share` name an exchange in the last hour, and neither ignores
     the other. Noted: ____
9. **The settings pages** (V133)
   - [ ] After a `/reload` type `/okf sound`: the page is complete at once. `/okf share import`: the import page is
     complete. Then open every other page of the addon once: every checkbox is as saved, nothing is missing.
     Noted: ____
   - [ ] The statistics window on each of its four tabs, folded and unfolded: complete, its size as before.
     Noted: ____
10. **The calendar with the helper off**
    - [ ] "Extravaganza" page: the helper off; other addons off, the calendar's weekly holidays shown. A fresh login,
      `/okf event`: the window opens. `/okf debug`, section "Contest": `from calendar` and `calendar: listed`.
      Noted: ____

## Results

- Date: ____
- Client language: ____
- Build: ____
- Problems found: ____
