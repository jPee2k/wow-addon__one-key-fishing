# Contract: Best Catches and the Compact Statistics Window

**Feature**: [../spec.md](../spec.md) | **Data model**: [../data-model.md](../data-model.md)

The functions other files call, and what each view shows. Internal helpers are the implementation's.

## `ns.BestCatches` (`Catalog/BestCatches.lua`, layer 2)

| Function | Contract |
|---|---|
| `BestCatches.ORDERS` | `{ "quality", "price", "rarity" }`: the menu's order |
| `BestCatches.BUCKETS` | `{ "total", "session" }`: the menu's order |
| `BestCatches.GetOrder()` | the saved order; a value that is no order reads as `"quality"` |
| `BestCatches.SetOrder(order)` | saves a known order that differs from the saved one and fires `SETTINGS_CHANGED("bestCatchesOrder")`; anything else does nothing |
| `BestCatches.GetBucket()` | the saved bucket; another value reads as `"total"` |
| `BestCatches.SetBucket(bucket)` | as `SetOrder`, `SETTINGS_CHANGED("bestCatchesBucket")` |
| `BestCatches.OrderText(order)` | "Quality", "Price", "Rarity" in the addon's language, looked up when called |
| `BestCatches.BucketText(bucket)` | "All time", "Session" |
| `BestCatches.Title(bucket)` | "Best catches (all time)", "Best catches (this session)" |
| `BestCatches.Bucket(bucket)` | `Stats.GetTotal()` or `Stats.GetSession()` |
| `BestCatches.List(bucket, order)` | `rows, state` by [data-model.md](../data-model.md): no item of quality 0; the order's sequence of research R3 with its ties; under Rarity and a default index not ready, `"building"` and the rows in the Quality order; reads the catalog only under Rarity; sends no request and no message |

## `ns.Catalog` (`Catalog/Catalog.lua`), one new read

| Function | Contract |
|---|---|
| `Catalog.BestChance(itemID)` | `chance, littleData, players` of the item's first place (`PlaceBefore` order) in the default filter's index as it stands, or nil when the index has none for the item or is not built; starts and steps nothing |

## `ns.StatsFrame` (`UI/StatsFrame.lua`)

| Function | Contract (changes only) |
|---|---|
| `StatsFrame.Toggle()` | hides a shown window; shows a hidden one in `db.statsFolded`'s state (FR-020a) |
| `StatsFrame.OpenStats()`, `OpenCatalog(arg)`, `OpenBest()` | as today, and a folded window, or a closed one saved folded, opens full on that tab as the player's unfold (`db.statsFolded = false`, `openedByMode` cleared; never the compact view first) |
| `StatsFrame.Fold(folded)` | the fold button's action: the player's fold or unfold; writes `db.statsFolded` |
| `StatsFrame.IsFolded()` | whether the compact view is shown (for the tests and the minimap's tooltip, if wanted) |
| `StatsFrame.OnScreen(left, top, width, height, screenWidth, screenHeight)` | `left, top` moved by the least that puts the whole rectangle on the screen (pure; research R12) |
| `StatsFrame.ListLines(listTop, zonesTop)` | the number of Best catches lines between the two (pure; at least 5; research R6) |

Listens to `MODE_CHANGED` (research R14), `SETTINGS_CHANGED` (as today: marks the window dirty; the two Best catches
keys redraw at the next tick), the events of today.

## `ns.StatsCompact` (`UI/StatsCompact.lua`)

| Function | Contract |
|---|---|
| `StatsCompact.Create(window)` | builds the compact content into the window, hidden; returns it |
| `StatsCompact.Width()` | the compact width for the current language: 420 or wider for the labels (FR-015) |
| `StatsCompact.Refresh(rows)` | draws the session's four numbers and the rows as icons (offset clamped); no rows: the grey line |
| `StatsCompact.Tick(liveMode)` | the fishing time and the per-hour value only |
| `StatsCompact.Scroll(steps)` | moves the offset by `steps` icons within the range; shows or hides the arrows |
| `StatsCompact.ResetScroll()` | sets the icon row's offset to 0; called when the compact view shows |

## What the views show

**The statistics tab's list** (FR-001 to FR-012):

```text
Best catches (all time)                    [Sort: Quality] [All time]
[ico] [Item name]                    x12                  1g 20s  ← price per piece (Quality, Price)
[ico] [Item name]                     x1           0.08% (5 players) ← the catalog's chance (Rarity)
...   as many lines as fit above Zones, at least 5
Zones (all time)                                   (fixed place, 5 lines)
```

- A tooltip: the item's, then "Pieces caught: %d", "Value when caught: %s", "Per piece: %s". Shift-click: the link.
- Grey lines: "You have not caught anything yet." (All time, empty), "Nothing caught this session yet." (Session,
  empty), "Counting the catch..." (Rarity while the index builds).

**The compact view** (FR-013 to FR-021):

```text
+-[ Session ]-----------------------------[v][x]-+
|  Time fishing   Catches    Value    Gold per hour |
|    1:23:45        214     12g 30s      8g 50s     |
|  < [ico][ico][ico][ico][ico][ico][ico][ico][ico] > |
+-------------------------------------------------+
```

- An icon: the count at its bottom right (up to 9999, then thousands: "12k"); a tooltip: the item's, then "Pieces
  caught: %d", "Value when caught: %s"; Shift-click: the link.
- No row: "Nothing caught this session yet." in grey.
- The fold button's tooltip: "Fold to the session" (full) or "Unfold the window" (compact).

## Texts

New (with nine translations each): "Best catches (all time)", "Best catches (this session)", "Quality", "Rarity",
"Nothing caught this session yet.", "Pieces caught: %d", "Value when caught: %s", "Per piece: %s", "Fold to the
session", "Unfold the window", "Open the compact statistics with fishing mode".

Reused: "Sort: %s", "Price", "All time", "Session", "Time fishing", "Catches", "Value", "Gold per hour", "You have not
caught anything yet.", "Counting the catch...".

Removed: "Top catches (all time)".

## Messages

None new. `SETTINGS_CHANGED` gets three keys: `"bestCatchesOrder"`, `"bestCatchesBucket"` (from the setters),
`"compactWithMode"` (from the settings page).
