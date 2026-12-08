# Data Model: Best Catches and the Compact Statistics Window

**Feature**: [spec.md](spec.md) | **Research**: [research.md](research.md)

No saved field is renamed, moved or reshaped: five new keys with defaults, filled by `ApplyDefaults`; no `DB_SCHEMA`
bump, no migration. Nothing is added to the character's DB.

## Saved (account, `OneKeyFishingDB`)

| Field | Values | Default | Written by | Read by |
|---|---|---|---|---|
| `settings.bestCatchesOrder` | `"quality"` \| `"price"` \| `"rarity"` | `"quality"` | `BestCatches.SetOrder` only (fires `SETTINGS_CHANGED("bestCatchesOrder")`) | `BestCatches.GetOrder` (another value reads as the default) |
| `settings.bestCatchesBucket` | `"total"` \| `"session"` | `"total"` | `BestCatches.SetBucket` only (fires `SETTINGS_CHANGED("bestCatchesBucket")`) | `BestCatches.GetBucket` (another value reads as the default) |
| `settings.compactWithMode` | boolean | `true` | the main settings page's checkbox (fires `SETTINGS_CHANGED("compactWithMode")`) | `UI/StatsFrame.lua`'s `MODE_CHANGED` handler |
| `statsFolded` | boolean | `false` | `UI/StatsFrame.lua`: the player's fold or unfold only (the fold button, a named tab) | `Toggle`, the window's creation |
| `statsPos` | `{ "TOPLEFT", "BOTTOMLEFT", left, top }` or nil | nil (the default place: `TOP` on the screen's centre, `HEIGHT / 2` up) | `UI/StatsFrame.lua` at a drag's end, and when the window was moved back onto the screen | `ns.PlaceFrame` at the window's creation (a place of another shape reads as none) |

## Session only (`UI/StatsFrame.lua`, not saved)

| State | Meaning | Set | Cleared |
|---|---|---|---|
| `folded` | the window shows the compact view now | a fold (the player's or fishing mode's); `Toggle` from `db.statsFolded` | an unfold (the button, a named tab); `Toggle` from `db.statsFolded` |
| `openedByMode` | fishing mode opened the window and the player has not unfolded it since | `MODE_CHANGED(true)` that opened a closed window | the window's hide (any way), the player's unfold |
| the icon row's offset | the first icon shown | the wheel, an arrow | 0 when the compact view shows; clamped to the row's range at each redraw |

### The window's states

```text
            Toggle / named tab / MODE_CHANGED(true)
  closed ─────────────────────────────────────────▶ open (full | folded)
    ▲                                                   │
    │   close button, Escape (full only), Toggle,       │ fold button: full ⇄ folded (writes statsFolded,
    └── MODE_CHANGED(false) while openedByMode ─────────┘   an unfold clears openedByMode)
```

- Open by `Toggle`: `folded = db.statsFolded`. Open by a named tab: `folded = false`, `db.statsFolded = false`.
  Open by `MODE_CHANGED(true)` (switch on, window closed): `folded = true`, `db.statsFolded` unchanged,
  `openedByMode = true`.
- While `folded`, the window's global name is out of `UISpecialFrames` (Escape passes it); while full, in it.

## Derived, not saved: a Best catches row (`BestCatches.List`)

| Field | Source |
|---|---|
| `itemID` | a key of the bucket's `items` |
| `count` | `bucket.items[itemID]` (every piece, the Luremaster extras included) |
| `value` | `Stats.GetItemValue(bucket, itemID)`: the value recorded at the catches (spec 035) |
| `perPiece` | `value / count` |
| `quality` | `C_Item.GetItemQualityByID(itemID)`; nil while the client does not know the item; 0 (Poor): the item is left out |
| `name` | `C_Item.GetItemNameByID(itemID)` or nil, for ties only |
| `chance`, `littleData`, `players` | under Rarity only: `Catalog.BestChance(itemID)`; all nil when the item has no place in the catalog's default index |

`List(bucket, order)` returns the rows in the order's sequence (research R3) and a state: `"ready"`, or `"building"`
under Rarity while the catalog's default index is not ready (the rows then come in the Quality order, R5). An empty
bucket gives no rows.

## The two buckets

| Choice | Bucket | Empty |
|---|---|---|
| `"total"` (All time) | `Stats.GetTotal()` | a character that never caught anything ("You have not caught anything yet.") |
| `"session"` (Session) | `Stats.GetSession()` | after a login (not a `/reload`) and after "Reset session" ("Nothing caught this session yet.") |

The compact view always shows the session bucket in the chosen order.
