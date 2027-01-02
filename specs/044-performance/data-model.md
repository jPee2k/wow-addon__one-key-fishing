# Data Model: A Lighter Addon (Performance)

Phase 1 of [plan.md](plan.md). Decisions: [research.md](research.md).

## Saved data

### `db.shared.checked` (new, account-wide)

| Field | Type | Meaning |
|---|---|---|
| `checked[unit]` | string | `"<seq>:<proof>:<held seq>:<held proof>"`: the stored record under `unit` (`<id>@<epoch>`) at this seq and proof was walked down to the seed's version of the unit at that seq and proof, and matched |

Rules:

- Written only by the store (`Exchange/Share.lua`): when a walk of the seed check ends "ok" and the record walked is
  still the stored one; when a merge or an import
  stores a version that continues a checked one or the seed's version (R2).
- Read only by the store: `Store.SeedChainWork` and `Store.Accept`. The first leaves a record whose mark equals the
  string built from the record and the seed now out of the work and does not set it pending; the second asks whether the
  stored version it continues has a current mark. The state report gets the number of records left out from
  `Store.SeedChainWork`.
- Removed by `Store.CleanUp` for a unit no longer stored, and whenever its record is deleted (a failed check, an
  eviction) or replaced by a version that was not walked. A value that is no string, or does not match, counts as no
  mark (FR-003, FR-007).
- Missing table (data of 1.12.0): made on the first write; every record is walked once.
- Never sent, never exported, not part of a record.

No other saved field changes. `DB_SCHEMA` stays.

## Session data

### A background job (`ns.Work`, `Core/Core.lua`)

| Field | Meaning |
|---|---|
| `name` | the job's name in the state report (`"seed check"`, `"merge"`, `"catalog"`, ...) |
| `step` | the function of one chunk; returns true while more is left |
| `runs`, `chunks` | how often the job was started and how many chunks ran, this session |
| `workMs`, `longestMs` | the work and the longest chunk by `debugprofilestop`; nil without a clock |

States: idle -> active (`Work.Run`) -> idle (the step returned false or raised an error). A `Run` of an active name
replaces its step (a job has one walk at a time; the module decides what a restart means). The counts stay for the
session.

### The longest event (`Core/Core.lua`)

One name and one number: the event whose dispatch to the addon's handlers took longest this session, and its ms. Nil
without a clock.

### The proof gap (`CatchDB/CatchDB.lua`)

| Field | Meaning |
|---|---|
| `gap.mark` | the mark the links hang under (a multiple of `MARK_STEP`): the first one at or above the next version, `own.seq + 1` |
| `gap.epoch` | the chain's epoch; a gap of another epoch is dropped |
| `gap.links[seq]` | the proof of `seq`, for `mark - 63 <= seq < mark`; `mark` itself is `chain.marks[mark]` |
| `gap.next` | the seq the filling job computes next, going down; nil when full |

`ProofFor(chain, seq)`: the mark's own link; else `gap.links[seq]` when the gap is this mark's and holds it; else the
walk of today. The answers are the same strings in all three cases.

### The mark build's place (`CatchDB/CatchDB.lua`)

`markWalk = { chain, position, link }` (`building` is today's boolean flag of the mark build, which goes): the seq and
link reached inside the gap being built, valid only while `chain` is the table being built (a new chain ignores the old
place); a mark is saved when its gap is done. After the last mark it holds the place of the walk to the own record's
proof. Lost at a logout (at most 63 steps).

### An entry of the others index (`CatchDB/Index.lua`)

| Field | Meaning | Shared by |
|---|---|---|
| `cell` | the stored cell | - |
| `place` | the place key | - |
| `src` | `{ id, build, other = true }` | the entries of one record and build |
| `at` | `{ prefix, mapID, range }` | the entries of one prefix, in every record |

Readers use `entry.src.id`, `entry.src.build`, `entry.at.mapID`, `entry.at.range`, `entry.at.prefix`; `AddCell` gets
`entry.src` as its source. The sets `byKey`, `byPrefix`, `byRecord` and `imported` keep their meaning. While the index
is built, its table also holds the place of the walk (the keys and the position) and then "built"; a dropped index
(`P.others = nil`) takes both with it.

### A place of the catalog index (`Catalog/Catalog.lua`)

At most eight fields; built with seven: `mapID`, `item`, `view`, `chance`, `littleData`, `itemCatches`, `order` (before
eleven; a table of nine to sixteen keys takes the memory of sixteen, so a ninth field would lose the saving). `catches`,
`players` and `withBonus` are asked from `Catalog.ItemNumbers(place.item, place.view)` (a tagged item's are its bonus's),
`bonus` is `place.item.bonus`. `itemCatches` and `order` stay: `PlaceBefore` also sorts the spot rows and groups, which
have no `item` or `mapID`. The index gains `byMap[mapID]`, the places of one map, so a changed map replaces only its
own.

### The spot cache (`Pools/Knowledge.lua`)

`spotCache[mapID] = { list }`, dropped by map and no longer compared with the stamp; none is kept for a map whose size
the game does not give. Each spot gains `icon`: the signature item's icon once the game gave it, false without a
signature item, nil until then (asked again at the next draw). One stamp, as today: it moves with every change, also
with a catch that only raises the `n` of an own point (the record's knowledge `k` follows it). Such a catch drops no
list and sends no message when the point is on a known spot, had `n >= 2` before and gained no kind.

### Kept answers

| What | Key | Dropped |
|---|---|---|
| the text `Share.Encode` gave for a stored record of another player (never another encoder's) | the record table (weak) | with the record; all of it when the cache holds 50 records |
| the maps of a source (`CatchDB.Maps`) | `filter.source` | when the stamp version moves; one list per source |
| the catalog's spot lists (`spots`) | item, map and filter key | with the index's rebuild; all of them at 20 lists |
| the size of the own record's last encode | the unit | at a roll |
| the items the receipt waits for | item ID | rebuilt when `missing`, `open` or the receipt table changed |
| the contest worked out (`Contest.Current()`) | the realm second and the calendar's offset | the next second, and when the calendar's correction is written or cleared |
| the pool poll's narrowed IDs of a text | the text and the map | when `Pools.Stamp()` moves |
| `Reporters` | map and source | with the map's stamp |
| the views (`mapCache`) | filter key | all but the five keys used last |

## The bundled database

The same values as today; the file's layout is in [contracts/seed-layout.md](contracts/seed-layout.md). In memory every
two-number entry (`{ catches, pieces }`) of `i` and of the parts `q`, `l`, `p` may be the same table as another equal
one. **Rule**: no code writes into a table of `ns.SeedData`.
