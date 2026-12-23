# Data Model: Reports for the Author

Spec: [spec.md](spec.md); rules in [research.md](research.md); the wire and harvest formats in
[contracts/](contracts/).

## The own record's report `r`

A new field of the own catch record (`OneKeyFishingDB.shared.records[myID]`, the record of
`specs/002-local-catch-db/data-model.md`), absent when there is nothing to report:

```lua
r = {
    v = 1,                    -- the report's format version (this spec: 1)
    a = "1.12.0",             -- the addon version that wrote it (ns.version)
    u = { 12345, 67890 },     -- auction items the house did not answer (scan guard), sorted, at most 16; absent if none
    e = {                     -- cleaned error entries, newest first, at most 10 and 2,048 bytes of strings; absent if none
        { x = "FISH_CAUGHT",                                     -- context, cleaned, at most 64 bytes
          m = "Catch/Stats.lua:120: attempt to index a nil value (field 'cells')", -- message, cleaned, at most 160 bytes
          s = { "Catch/Stats.lua:120", "Core/Core.lua:201" },    -- stack lines of the addon's folder, at most 4
          n = 3 },                                               -- count, as the error log has it
    },
}
```

- Written only by `CatchDB` at a settled cast, when it changed since the last write to that record (research R2); a
  roll starts the new record without `r`, and the next settled cast writes it there.
- Not a saved field of its own and no reshape of one: no `DB_SCHEMA` bump. A record of an older version simply has
  no `r`.
- The error log (`db.errors`) and the scan guard (`db.scanGuard`) are read, never written.

## Validation (the receiver's `Share.CleanReport`, the harvest's `cleanReport`)

Never refuses a record; what breaks a rule is dropped, what fits is kept ([contracts/report-format.md](contracts/report-format.md)):

| Field | Kept when | Else |
|---|---|---|
| `r` | a table | no report |
| `v` | a whole number from 1 to 1,000 | the report is dropped |
| `a` | a string of 1 to 32 bytes of `[%w%.%-]` | the report is dropped |
| `u` | a list; each a whole number from 1 to 2,147,483,647, distinct, at most 16 (the first 16 after sorting) | the bad entries dropped |
| `e` | a list; at most 10 entries, at most 2,048 bytes of strings (the entries past the budget dropped from the end) | the bad entries dropped |
| `e[i].x`, `e[i].m` | strings; cleaned again by `ReportText` (64 and 160 bytes) | the entry dropped |
| `e[i].s` | a list of strings, each kept when `^[%w_%-/]+%.lua:%d+$`, at most 80 bytes and its own `ReportStackLine` (no `Interface/` path), the first 4 | the bad lines dropped |
| `e[i].n` | a whole number from 1 to 1,000,000,000 | the entry dropped |

A report left with neither `u` nor `e` is dropped. Fields this version does not know are dropped.

## The harvest's run-local reports

Not saved anywhere (FR-012). Built while the input is read:

- `reports`: contribution ID -> `{ unit: { epoch, seq }, r }`, the copy of the newest unit of that ID among the
  accepted records of the input;
- after the read: the IDs of `store.blocked` and the units of `store.disputed` removed.

From it the section "Problem reports" ([contracts/harvest-report.md](contracts/harvest-report.md)):

- **Current versions**: the two newest addon versions among the reports, ordered as `x.y.z`; the rest, and any version
  that is not `x.y.z`, are older.
- **Auction item line**: item ID, distinct IDs that report it in a current version, `candidate` at 3 or more.
- **Error group**: per current version, the key (context, message, first stack line); the distinct IDs, the summed
  `n`, the stack lines of the first report seen.

## The patch finding (harvest, computed per run)

Per map of the included contributions, when they hold more than one game version and the map's reset is not the
newest version:

- `score`: the catch-weighted mean of the per-place total variation between the item shares before and after (places
  with at least 100 catches before and 50 after);
- `places`, `before`, `after` (catches over those places), `players` (contributions with catches after there);
- `newItems`: items with no catch before on the map, at least 10 catches after from at least 3 contributions, on a map
  with at least 2,000 catches before;
- listed when `score >= 0.4` with `after >= 200` and `players >= 3`, or when `newItems` is not empty.
