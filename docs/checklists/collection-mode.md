# Checklist: Collection mode (an optional build)

**Feature**: collection mode and the reminder, added to an installed copy only with `OKF_COLLECT=1`
([specs/045-collection-mode](../../specs/045-collection-mode/spec.md), [collect.md](../architecture/collect.md)).

**Closes**: SC-004, SC-005, SC-006 and the rate of an hour.

**Needs**: one character with sharing on, about 35 minutes away from the keyboard for step 5, an hour for step 7.

## Setup

- The measurements of [performance.md](performance.md) come after this checklist (the author, 2026-12-31), with a copy
  without the mode; nothing of them is needed here.
- [ ] `OKF_COLLECT=1` in `.env`, `npm run install-addon`: its last line is `Collection mode: added (OKF_COLLECT=1)`.
  Restart the game.

## Steps

1. **It is there, and off**
   - [ ] No Lua error; `/okf` lists `collect`; the minimap menu ends with "Start collecting (2 h 00 min)".
2. **The page** ("Collection mode", the last one)
   - [ ] Complete at its first show, in the language in use. The checkbox and the menu entry agree after a click on either;
     `-30 min` and `+30 min` change the length.
3. **A `/reload`**
   - [ ] `/okf collect 30`, `/okf share`, `/reload`, `/okf share`: still on, with less time left.
4. **The call** (SC-006)
   - [ ] Note the master volume, lower than full: ____. `/okf collect alarm`, then put the game in the background: after
     10 s the icon flashes and the sound rings three times. 8 s later the volume is the noted one.
5. **A real absence** (SC-005)
   - [ ] `/okf collect 120`, the game in the background, no input until the game's countdown, then press Cancel and move the
     character. `/okf collect log`: `away`, `reminder` 20 minutes later, `countdown` at least 4 minutes after that, a second
     `reminder`, `back`. Both calls were seen and heard. The lines: ____
6. **The end** (SC-006)
   - [ ] `/okf collect stop`: the chat line has the counts; "Sound in Background" and the volume are the player's own;
     `/okf debug`, section "Collection mode": the gap is 120 s, the budget 51200 bytes an hour.
7. **An hour** (SC-003), on the realm where the sending stopped at 50 KB after 20 minutes, with no `/reload` meanwhile
   - [ ] An hour with the mode on. New records: ____ (an ordinary hour brings 100 to 150).
   - [ ] Before the mode ends, `/okf debug`: "traffic ... of 204800 bytes in the last hour", below that number: ____.
     "send results" has `0` only (`3` or `8` is the game's throttle): ____. New records still came in the last 10 minutes.
8. **The cost while off** (SC-004)
   - [ ] The mode off, two quiet minutes at the place of [performance.md](performance.md), step 1, with its command B. Noted:
     ____
9. **Without the switch**
   - [ ] `OKF_COLLECT` out of `.env`, `npm run install-addon` (`Collection mode: not in this build`), a restart: `/okf
     collect` prints the help, no menu entry, no page. The same two minutes at the same place: no fewer slow frames than
     in step 8. Noted: ____

## Results

- Date, client language, build: ____
- Problems found: ____
