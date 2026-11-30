# Research: Honest Misses

**Feature**: [spec.md](spec.md) | **Date**: 2026-11-30

The game facts come from the spike of 2026-11-30 ([forever-api.md](../../docs/forever-api.md), "How a Fishing cast
ends"); the code facts from `develop` at 7e94ae8. Each decision lists what was rejected.

## R1. The judgment of a cast without loot

**Decision**: `Catch/Catch.lua` judges a cast when its `LOOT_GRACE` timer (1 s after `FISHING_CAST_STOP`) finds no
loot, just before it fires `FISH_MISSED`:

1. a fish line of the game was named for this cast (the existing `FISH_ESCAPED` logic, kept per cast): **miss**;
2. the channel's end is unknown for this cast: **miss** (today's rule, FR-003);
3. the stop came no earlier than `END_MARGIN_MS` = 1000 ms before the channel's end: **miss** (it ran out);
4. otherwise: **cut short**.

The end is the 5th value of `UnitChannelInfo("player")` (`endTimeMs`), read in Catch's own `FISHING_CAST_START`
handler (it runs first, TOC order) and kept per cast number; nil or secret (`ns.IsSecret`) means unknown. The stop is
`GetTime() * 1000` in Catch's `FISHING_CAST_STOP` handler, kept per cast. Both are on the game's `GetTime` clock: the
spike's logger printed `GetTime() * 1000 - endTimeMs` and got −30000 at every start.

**Rationale**: the spike's early stops lay 11.5 to 25.7 s before the end, the stops of a channel that ran out 1.7 s
after it; 1 s leaves room for a lag spike on either side. A press without a catch always showed the fish line before
the stop (cases 2 and 3), so an early stop without a line is the player's.

**A press before the bite** (the author's question, 2026-11-30): it ends the channel with "No fish are hooked.", as a
press after a missed bite does, so both are misses. A second spike looked for a sign of the bite to tell them apart (a
press before it would then be cut short) and found none ([forever-api.md](../../docs/forever-api.md), "How a Fishing
cast ends"): the author kept the rule (decision A).

**Alternatives rejected**: `interruptedBy` of `CHANNEL_STOP` (nil in every case); `UNIT_SPELLCAST_INTERRUPTED` /
`STOP` (never fire for the channel); the channel's length from `GetTime` alone (a press ends it early too); reading
`UnitChannelInfo` at the stop (the channel is gone, and a recast's new one starts in the same frame).

## R2. How the judgment reaches the listeners

**Decision**: a new module table `ns.Catch` in `Catch/Catch.lua` with `Catch.IsCut(castID)`: true when that cast was
judged cut short. `FISH_MISSED (castID)` keeps firing for every cast without loot and keeps its arguments; its three
listeners ask: `Catch/Stats.lua` (counts `misses` or `cut`), `CatchDB/Events.lua` (passes `cut` to `Settle`),
`UI/Toast.lua` (no notice for a cut cast). The judgment is stored before the message fires and kept for the last
`KEEP_CASTS` (10) casts, as `Camp.CastMask` keeps its masks. `ns.GetFishingCastID` stays where it is.

**Rationale**: the bus rule of `CLAUDE.md` ("asked from the module, never sent in a message: `FISH_CAUGHT` and
`FISH_MISSED` keep their arguments") and the precedent of `Camp.CastMask(castID)` and `Luremaster.Sort(items, castID)`.
A cut cast still settles in the catch database (decision 2 of the spec), so it must go through the same settling path.

**Alternatives rejected**: a new message `FISH_CUT (castID)` (Stats and CatchDB would each handle two messages that
settle a cast, and every future settling listener must remember both); a second argument of `FISH_MISSED` (the bus
rule above).

## R3. The cell's field

**Decision**: `u` (casts cut short), a whole number, inclusive in `m`: `0 <= u <= m`; in each camp bonus part of `q`
too (`0 <= part.u <= part.m`), the parts' `u` together at most the cell's `u`, and the rest (`cell.u - Σ part.u`) at
most the rest's misses (`cell.m - Σ part.m`). Written only once it is above 0 (a cell without `u` reads 0). Not in the
pool part `p` (it has no misses) nor in the talent part `l` (catches only).

**Rationale**: the spec's decision 2; a single letter as every count of a cell (`c`, `m`, `t`, `x`, `r`, `k`) keeps
the records small; `u` is free in the cell, the parts and the harvest's sums.

**Alternatives rejected**: honest misses `h` (absence would need a fallback to `m` everywhere); a pair of counters for
the new rule only (rejected by the author, 2026-11-30).

## R4. The views

**Decision** (`CatchDB/Views.lua`):
- `AddCounts` (`CatchDB.lua`) also adds `u`; `NewSum`, the `{ c, m, i }` tables of `BuildView` and `ThroughBonus`
  start it at 0; `ThroughWater` returns `u = 0` with its `m = 0` (no miss rate under a water filter).
- `MissNumbers`: honest misses `m - u`, out of `Casts(sum) - u`, for the own sum and each other player's part with the
  same cast factors; the raw casts of the little-data threshold are `RawCatches + raw misses - raw cut`.
- `Casts(cell)` (`x + m`) stays the cap of the weights; `MIN_CAST_SECONDS`, `n`, `t`, `tc` stay on `m` (FR-011).
- `view.misses` becomes the honest misses (`raw.m - raw.u`).

**Rationale**: FR-010 and FR-011; weights by `x + m` are what every client and the harvest computed before, so they
do not move.

**Alternatives rejected**: reweighting by honest casts (a change of the weights the spec keeps; it would make a
heavy recaster's part count less only on updated clients).

## R5. The checks

**Decision**: `CatchDB/Checks.lua` `CheckCell` and `CheckBonusParts`, and their mirrors `checkCell` /
`checkBonusParts` in `tools/harvest.mjs`, refuse: `u` present but not a count; `u > m`; a part's `u` not a count or
above its `m`; the parts' `u` above the cell's; the rest's `u` above the rest's `m`. The record checks (`seq <= c +
m`, `t <= STEP_SECONDS * seq`) and `c + m <= t` are not touched.

**Rationale**: FR-012; a forged `u` above `m` would give a negative honest miss count.

## R6. The exchange and import

**Decision**: `Exchange/Share.lua` `CleanCell` keeps `u` (`out.u = cell.u`), `CleanPart` keeps a part's `u` with its
misses. The codec is generic CBOR (`Share.Encode`), so nothing else changes; an import string goes through
`Store.Accept` and the same `CleanCell` (spec 027).

A client before this feature rebuilds a cell from the fields it knows and drops `u`; its relayed copy keeps the
totals. The limit (spec edge case): a newer version relayed only by old clients reaches others without its `u` until
the owner's next version arrives (the owner's copy of the same `seq` is not newer), as with `q` (1.4.0) and `l`.

## R7. The harvest and the seed

**Decision** (`tools/harvest.mjs`): `cleanCell` keeps `u` and a part's `u`; `sumContributions` sums them like `m`;
`scaleCell` / `scaleBonusCell` scale `u` by the miss factor and clamp it to the scaled `m` (per part and for the
rest, so the checks of R5 hold after rounding); `cellLines` writes `u = n` after `m` when above 0, in a part's head
too. `tests/tools/harvest_test.mjs` gains the cases. The seed of 1.8.1 is harvested after the merge (spec,
Assumptions).

## R8. The statistics

**Decision**:
- `Catch/Stats.lua`: a new bucket field `cut`; on `FISH_MISSED` a cut cast adds to `cut`, a miss to `misses`;
  `casts` (at the start) and `AddBonus` unchanged. A bucket saved before reads `cut` as 0 (`Add`, `or 0` in the row).
  No `DB_SCHEMA` bump (a new count, no reshape).
- `UI/StatsFrame.lua`: a row `cut` labelled "Cut short" right after "Nothing caught", always shown; the tooltip of
  "Nothing caught" changes. To keep the window's geometry of 1.5.0 to 1.8.0 with every row shown, `TOP_ITEMS` goes
  from 6 to 5 (each hidden optional row still gives one more line, up to `MAX_TOP_ITEMS` 8).
- Texts (each with nine translations; the old tooltip key leaves every locale file):
  - `"Cut short"`;
  - `"Casts you ended before the game did: a recast, a step, another spell."`;
  - `"Casts the game ended without loot: no fish hooked, or the line ran out. Not those you cut short."` (replaces
    `"Casts that ended without loot."`).

**Rationale**: the clarification of 2026-11-30 (Q1, Q4).

## R9. The notice

**Decision**: `UI/Toast.lua`'s `FISH_MISSED` handler shows "Nothing caught" only when `not ns.Catch.IsCut(castID)`.

## R10. The report

**Decision**: `Catch.Describe()` returns the last 5 judged casts (catches included), newest first, one line each:
`cast <n>: <catch|miss|cut>, stop <±ms> ms to the end` (or `end unknown`), `, fish line` when one came; `Core/Debug.lua`
prints them in a "Casts" section beside Camp's and Luremaster's. English, not localized (FR-016). The cast number is
the session's counter, nothing personal.

## R11. Verification

The rule rests on facts seen in game (R1); the one assumption left is that it holds in everyday play beyond the
spike's seven cases (other characters, lag, a pool). It carries `-- VERIFY(V86)` at the judgment, explained in
`verification.md`, and is checked by the in-game checklist (the `/okf debug` lines of R10 make that a reading, not a
logger). "Your fish got away!" is still read though never seen (V87, accepted: if a client sends it, it is a miss as
today).

## R12. Release and documents

Released with spec 031 in 1.8.1 (clarification Q3): the changelog lines under `[Unreleased]`; the player manual's
statistics section gains the row; `docs/architecture/catch-and-stats.md` (the judgment, `Catch.IsCut`, `cut`),
`catch-db.md` (`u`), `exchange.md` (`CleanCell`), `ui.md` (the row); `CLAUDE.md` (the module table of
`Catch/Catch.lua`, the `FISH_MISSED` line, a cross-module rule beside `Camp.CastMask`); `docs/ROADMAP.md` loses the
item; a new in-game checklist `docs/checklists/honest-misses.md` with its row in the checklists' README.
