# Contract: Catch and the cell's cut count

## `ns.Catch` (`Catch/Catch.lua`, layer 1)

| Function | Returns |
|---|---|
| `Catch.IsCut(castID)` | true when that cast ended without loot and was judged cut short; false for a catch, a miss, a cast not judged yet or one older than the last 10 |
| `Catch.Describe()` | lines for `/okf debug`, newest first, at most 5: `cast <n>: <catch\|miss\|cut>, stop <±ms> ms to the end[, fish line]` or `..., end unknown[, fish line]` |

`ns.GetFishingCastID()` is unchanged.

## Messages

- `FISH_MISSED (castID)`: unchanged arguments and order. It still fires for **every** cast that ends without loot,
  one `LOOT_GRACE` after its stop, and settles that cast and every earlier one. The judgment is stored before it
  fires, so a listener asks `ns.Catch.IsCut(castID)` inside its handler. Listeners:
  - `Catch/Stats.lua`: `cut + 1` when cut, else `misses + 1`; `AddBonus` either way.
  - `CatchDB/Events.lua`: `Settle(cast, nil, castID, nil, cut)`.
  - `UI/Toast.lua`: "Nothing caught" only when not cut.
- `FISH_CAUGHT`, `FISH_ESCAPED`, `FISHING_CAST_START`, `FISHING_CAST_STOP`: unchanged.

## The cell (exchange, import, export, harvest, seed)

- `u`: optional count, `u <= m`; `q[mask].u`: optional count, `<= q[mask].m`; Σ parts' `u` <= `u`; the rest's `u`
  <= the rest's `m`. Anything else refuses the record (client) or stops the harvest (seed).
- A client of 1.8.0 drops `u` and keeps the totals; its checks pass on a cell with `u`, since it never reads it.
- An updated client reads a cell without `u` as `u = 0`.
- The harvest scales `u` with `m` (the miss factor) and clamps it to the scaled `m`, per part and for the rest.
