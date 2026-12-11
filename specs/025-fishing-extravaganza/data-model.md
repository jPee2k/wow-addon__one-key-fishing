# Data Model: The Stranglethorn Fishing Extravaganza Helper

**Feature**: [spec.md](spec.md) | **Research**: [research.md](research.md)

No saved field is renamed, moved or reshaped: new keys with defaults, filled by `ApplyDefaults`; no `DB_SCHEMA` bump, no
migration. A contest's tables are replaced, not merged, when the contest ID changes.

## Settings (account, `OneKeyFishingDB.settings`)

Each written by its row of the "Extravaganza" page, which fires `SETTINGS_CHANGED(key)` (R18).

| Field | Values | Default | Read by |
|---|---|---|---|
| `contestHelper` | boolean | `true` | `Contest.IsOn()`: everything of the contest but the window and `/okf event` |
| `contestBefore` | boolean | `true` | the thresholds `d1`, `h1`, `m30`, `m5` |
| `contestDuring` | boolean | `true` | the notices `start`, `first`, `end` |
| `contestIndicator` | boolean | `true` | `Contest.ShowsCounter("indicator")` |
| `contestCompact` | boolean | `true` | `Contest.ShowsCounter("compact")`; the "Master Angler until" line (shown while the title lasts, anywhere, any day: not tied to the phase or the zone) |
| `contestPin` | boolean | `true` | the pin at 40 |
| `contestAreas` | boolean | `true` | `Contest.AreasShown()` |
| `contestAreasWhen` | `"day"` \| `"always"` | `"day"` | `Contest.AreasShown()` (another value reads as `"day"`) |

The 40, rare fish and win toasts have no switch of their own: the main switch only (FR-013).

## The account's contest state (`OneKeyFishingDB.contest`)

| Field | Values | Meaning |
|---|---|---|
| `id` | number (the scheduled start in the realm's wall time) or nil | the contest the table is about |
| `shown` | set of `"d1"`, `"h1"`, `"m30"`, `"m5"`, `"start"`, `"first"`, `"end"` | the notices given (or dropped) for that contest |

As built after the review of 2026-12-11, the account keeps one such table per realm (`OneKeyFishingDB.contest[realm]`,
`GetRealmName()`): realms in other time zones hold the same Sunday's contest at other hours and may be on another
week's. A realm's table is replaced by `{ id = <new>, shown = {} }` when its next contest's ID differs. A key is set when the notice is shown, or
when it is dropped (missed thresholds at a login, a held notice that no longer applies).

## The character's contest state (`OneKeyFishingCharDB.contest`)

| Field | Values | Meaning |
|---|---|---|
| `id` | number or nil | the contest |
| `pinned` | boolean | the pin at 40 was set (or tried) in this contest: never again by itself |
| `pinOwed` | boolean or nil | the pin waits for a fight's end (as built after the review of 2026-12-11: saved, so a `/reload` in the fight keeps it; the next check pins) |
| `reached` | boolean | the 40 toast was shown in this contest (FR-012: the first time only; never after the win) |
| `fished` | number (seconds) | fishing mode time while the contest was on: the pace |
| `winners` | number | Riggle's winner yells heard (the player's layer) |
| `won` | boolean | quest 8193 turned in during this contest |
| `titleUntil` | number (epoch) or nil | the title's end from the aura (out of combat); kept across contests while ahead |

Replaced when the contest ID changes, but `titleUntil` is carried over while it is in the future.

## The contest (computed, `Contest/Schedule.lua`)

| Field | Meaning |
|---|---|
| `id` | the scheduled start in the realm's wall time (seconds since 1970 as if the realm were UTC): the same whatever the realm's offset, so a daylight saving change keeps the saved state (as built after the review of 2026-12-11) |
| `start`, `stop`, `turnInEnd` | epochs; `stop` = start + 2 h, `turnInEnd` = stop + 1 h (by the clock, or the calendar's start and end when it lists holiday 301 that Sunday) |
| `fromCalendar` | the calendar corrected it |
| `phase` | `"before"`, `"on"`, `"turnin"` (now against the epochs above) |
| `dayFrom` | the epoch of that Sunday 13:00 realm time: the areas' "On contest day" window runs from it to `stop` |

### Phases

```text
           start (14:00)            stop (16:00)             turnInEnd (17:00)
  before ─────────────────▶ on ─────────────────▶ turnin ─────────────────▶ before (next Sunday)
  d1 h1 m30 m5 notices      start, first           end (16:00, shown until 16:05 at most, else dropped)
                            counter, pace          counter in the window only; the window says "Riggle takes fish
                                                   until 17:00"
```

## The counter (computed, `Contest.Counter()`)

`{ count, goal = 40, left = stop - now, forecast = nil | seconds, late = boolean, won = boolean }`: `forecast` with
`count >= 3` and `fished >= 300`; `late` when `now + forecast > stop`. The views pick their texts from it (R15).

## The contest map

### In the seed (`ns.SeedData.contest`, written by `npm run harvest`)

```lua
contest = {
  map = 1434,
  grid = 50,
  squares = {
    [1287] = { t = 41.5, p = 3 },   -- index = row * 50 + col (0-based); t = weighted Tastyfish; p = players
    ...
  },
},
```

Optional (an older seed has none). Checked by `seedProblems` when present: `map` and `grid` numbers, each index an
integer in `0 .. grid * grid - 1`, `t > 0`, `p` an integer `>= 1`.

### At run time (`Contest/Map.lua`)

`squares`: index -> `{ t, p }`, the seed's plus the held records' contest points (R17), and `best` (the largest `t`).
Built on first use (as built: no frame steps, the others read through the index's entries of map 1434), rebuilt
when `CatchDB.MapStamp(1434)` changes; the views hear `CONTEST_CHANGED("map")`.

- **Contest point**: one record's cell on map 1434 with `px`, where `i[19807][1] * 2 >= c`; point `(px / n / 1000,
  py / n / 1000)` with `n = c + m`; value `i[19807][1]`.
- **Square of a point**: `col = min(49, floor(x * 50))`, `row = min(49, floor(y * 50))`.
- **Band** of a square: `t / best` -> `"green"` (>= 0.75), `"yellow"` (>= 0.5), `"orange"` (>= 0.25), `"red"`; pale when
  `p == 1`.

## The checklist (computed, `Contest.Checklist()`)

Four rows `{ key, ok, text, advice }`: `skill` (rank >= the lowest skill of the catalog's Tastyfish spots; advice names
225 against escapes), `pole` (a fishing pole worn or in the bags, `GameData.FishingPoles`), `lure` (a lure in the bags or
on the pole; the text "Lures: N" counts the pieces of `GameData.Lures` in the bags), `bags` (free slots >= 4).
