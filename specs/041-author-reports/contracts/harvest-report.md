# Contract: the Harvest's New Report Sections

`npm run harvest` (all its existing forms) prints two new sections after the outlier report; it writes nothing new and
changes no file it did not write before (`OneKeyFishing/CatchDB/SeedData.lua`, `seed/contributions.json`). A cleaned
contribution in `seed/contributions.json` keeps `{ id, epoch, seq, proof, builds, k }` as today, never `r`.

## "Problem reports"

Printed when at least one accepted, not blocked, not disputed record of the input carries a report. Example:

```text
Problem reports: 14 contribution(s) (1.12.0: 9, 1.11.1: 4, older: 1)
  Auction items the house did not answer (1.12.0, 1.11.1):
    12345   4 player(s)   candidate for GameData/AuctionUnanswered.lua
    67890   1 player(s)
  Errors of 1.12.0:
    3 player(s), 17x  FISH_CAUGHT  Catch/Stats.lua:120: attempt to index a nil value (field 'cells')
        at Catch/Stats.lua:120 < Core/Core.lua:201
    1 player(s), 1x   ADDON_ACTION_BLOCKED  Frame:Hide()
  Errors of 1.11.1:
    2 player(s), 5x   Receipt  Catch/Receipt.lua:88: bad argument #1 to 'format' (number expected, got nil)
        at Catch/Receipt.lua:88
  Older versions: 3 error entries from 1 contribution(s), 0 auction item(s)
```

- One contribution ID counts once per item and once per error group, from its newest unit in the input.
- Auction items: the current versions together, the most players first, then the lower ID; `candidate` at 3 or more.
- Errors: per current version, the newest version first; groups keyed by context, message and first stack line; the
  most players first, then the larger count; the stack lines of the first report of the group.
- Older versions: versions other than the two newest `x.y.z`, and versions that are not `x.y.z` (`dev`).

## "Patch report"

Printed when the included contributions hold more than one game version. Example:

```text
Patch report: 1.61.0 against the earlier game versions (share change >= 0.4 over places of 100 / 50 catches,
  >= 200 catches and 3 contributions after; new items >= 10 catches from 3 contributions, 2000 catches before)
  map 1413: share change 0.47 over 12 place(s), 3400 catches before, 820 after from 7 contribution(s)
    new items: 12345 (14 catches)
    if the catch changed: npm run harvest -- --reset 1413
  map 1437: no share change measured, 5200 catches before, 260 after from 4 contribution(s)
    new items: 67890 (11 catches)
    if the catch changed: npm run harvest -- --reset 1437
```

- Maps whose reset is the newest game version are left out; "before" counts only builds from the map's reset on.
- The largest score first; a map listed only for its new items last.
- When the contributions hold one game version, nothing is printed.
