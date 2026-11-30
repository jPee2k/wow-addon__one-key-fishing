# Data Model: Honest Misses

**Feature**: [spec.md](spec.md) | **Research**: [research.md](research.md)

## Saved

### Catch database cell (`OneKeyFishingDB.shared.mine[key]`, each record's `builds[build][key]`, the seed)

| Field | Type | Rule | New |
|---|---|---|---|
| `c`, `m`, `t`, `x`, `r`, `px`, `py`, `k`, `a`, `i`, `p`, `l` | as before | unchanged; `m` keeps meaning "casts without loot" | |
| `u` | count | the casts cut short among `m`: `0 <= u <= m`; absent reads 0; written once above 0 | yes |
| `q[mask].u` | count | the cut casts of the part among its `m`: `0 <= u <= part.m`; Σ parts' `u` <= cell `u`; `cell.u - Σ u <= cell.m - Σ m` | yes |

A cut cast settles as today plus one: `t += seconds`, `px`/`py`/`a` as today, `m += 1`, `u += 1`, and in the part of
its camp bonus mask `m += 1`, `u += 1`. Honest misses of a cell (or part) = `m - u`.

### Statistics bucket (`OneKeyFishingCharDB.stats.total`, `.zones[key]`, `.session`)

| Field | Rule | New |
|---|---|---|
| `casts` | every cast, counted at its start (unchanged) | |
| `catches` | unchanged | |
| `misses` | from the update on, the casts the game ended without loot only (a bucket of 1.8.0 keeps its old count) | meaning |
| `cut` | the casts cut short; absent in an older bucket, read as 0 | yes |
| `bonusCasts`, `bonusCatches`, `talentProcs`, `talentItems`, `modeTime`, `castTime`, `items` | unchanged | |

No `DB_SCHEMA` bump: `cut` is a new count read with a default, nothing is renamed or reshaped.

## In memory (`Catch/Catch.lua`)

| State | Content | Kept |
|---|---|---|
| `casts[castID]` | `{ endMS, stopMS, line }`: the channel's end (nil when unknown), the stop, whether a fish line was named for the cast | until settled, at most the last `KEEP_CASTS` (10) |
| `judged[castID]` | `"catch"`, `"miss"` or `"cut"` | the last `KEEP_CASTS` (10) |
| `recent` | the last 5 judged casts `{ castID, result, offsetMS, line }` for `Catch.Describe()` | 5 entries, newest first |

### A cast's states

```text
started (FISHING_CAST_START: endMS read)
  └─ line out ── fish line named ──> line = true
  └─ stopped (FISHING_CAST_STOP: stopMS)
       └─ LOOT_READY within LOOT_GRACE ──> catch   (FISH_CAUGHT)
       └─ no loot after LOOT_GRACE ──> judged:
            line                        -> miss
            endMS unknown               -> miss
            stopMS >= endMS - 1000      -> miss
            else                        -> cut
          then FISH_MISSED (castID); listeners ask Catch.IsCut(castID)
```

## Views (not saved)

| Value | Before | After |
|---|---|---|
| `view.missRate` | `m / (x + m)` weighted | `(m - u) / (x + m - u)` with the same cast factors |
| `view.missLittleData` | raw catches + raw misses < 50 | raw catches + raw misses - raw cut < 50 |
| `view.misses` | `raw.m` | `raw.m - raw.u` |
| weights, `t`, `tc`, `n`, `MIN_CAST_SECONDS` | on `x + m` / `c + m` | unchanged |
