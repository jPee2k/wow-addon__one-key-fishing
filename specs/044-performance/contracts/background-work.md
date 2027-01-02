# Contract: Background Work (`ns.Work`)

The one place where the addon spends frame time on work nobody waits for ([research.md](../research.md) R1). Layer 0,
in `Core/Core.lua`; it names no module.

## Functions

| Function | Meaning |
|---|---|
| `ns.Work.Run(name, step)` | Makes the job `name` active with `step` as its chunk function. `step()` does one small chunk and returns true while more is left. Returns nothing. The first chunk never runs inside the call: it comes on a later frame, or later in the same frame when `Run` was called inside a chunk of another job and the limit allows. A `Run` of an active name replaces its step. |
| `ns.Work.IsActive(name)` | True while the job has chunks left. |
| `ns.Work.Finish(name)` | Runs the job's chunks at once until it is done (a reader that needs the result now: the others index; a window that finds a tooltip's small refresh of the catalog waiting). Counted as work of the job, outside the frame limit. |
| `ns.Work.Numbers(name)` | The job's `runs`, `chunks`, `workMs`, `longestMs` this session; nil for a job that never ran (the seed check's line of the report reads them). |
| `ns.Work.Describe()` | The lines of the state report's section (below). |
| `ns.Work.FRAME_MS` | The limit, 3. |

## Rules of the driver

- One `C_Timer.After(0)` chain, alive only while a job is active. No `OnUpdate`, no ticker.
- A frame: chunks of the active jobs in turn (one chunk, then the next job) until `FRAME_MS` are spent by
  `debugprofilestop`; at least one chunk a frame. The next frame starts with the job after the last one served.
- Without `debugprofilestop`: one chunk of each active job a frame.
- A chunk runs through `ns.Safe(name, step)`. An error ends the job (it is recorded in the error log as any other); the
  other jobs go on.
- A job that becomes active inside a chunk of another gets its first chunk in the same frame if the limit allows.
- The driver changes no game state and calls nothing protected; a job must not either. It runs in a fight as outside
  one.

## Rules of a job

- A chunk is small: its aim is about 1 ms (four chain links take about 1.3 ms in the author's client). Work that cannot
  be cut (the making of one map's list from its sum) is one chunk; the report shows it as the job's longest chunk.
- A job keeps its own state and decides what a restart means (a newer request replaces or extends the walk).
- A name has one walk at a time: a `Run` of an active name replaces its step. A module that may have several walks due
  together keeps them in a queue of its own and serves them one after another under one name (the merges of a node; the
  rankings still to build under `best places`). The catalog keeps one index beside the default one, as today, so a `Run`
  of `catalog 2` for a new filter replaces the walk of the index it dropped. A test that runs several nodes in one Lua
  state gives each node its own runner.
- A job never calls `C_Timer.After(0)` for its own continuation and holds no budget of its own.
- A job that ended by an error must not leave its module waiting. "In progress" is `ns.Work.IsActive(name)`, never a
  flag that only the last chunk clears; "done" is set by the last chunk. A reader that finds the work neither done nor
  active does it at once the way the module did before this spec (the others index), or starts the walk again at the
  next request (a catalog index, the best places' queue without the failed ranking, the search of a subzone; the marks
  and the proof gap at the next bump; the pool knowledge at the next rebuild, the old tables standing until then; a seed
  check cut short is walked at the next login). An import or export ends with today's answer for a failure (`Guarded` in
  `ShareTransfer.lua`), so the page never waits. The node's merge keeps its own `pcall` around each chunk, as today, and
  never ends by an error.
- Not jobs: a one-shot defer to the next frame, and the two pacers of requests to the game (`SendNames` of the
  catalog, `AskPaced` of the receipt), which count requests a frame, not time.
- The result of a job is announced as today (a message, a version bump, a callback); the driver announces nothing.

## The jobs

| Name | Module | One chunk |
|---|---|---|
| `seed check` | `Exchange/ShareGame.lua`, `Share.lua` | `PROOF_CHUNK` links of one stored record's chain; the mark when a record is done |
| `merge` | `Exchange/ShareProtocol.lua` (through `env.work`) | decode and check of one record; or `PROOF_CHUNK` links; or store, message and eviction |
| `import`, `export` | `Exchange/ShareTransfer.lua` (through `env.work`) | one record; or `PROOF_CHUNK` links of its chain (import); or `HASH_SLICE` characters of the checksum (import) |
| `others index` | `CatchDB/Index.lua` | 25 stored records |
| `pool knowledge` | `CatchDB/Pools.lua` | 10 stored records |
| `marks` | `CatchDB/CatchDB.lua` | `CHAIN_CHUNK` links of the own chain (the module's own constant, 4 like `PROOF_CHUNK`); after the last mark, of the walk to the own record's proof when it has none |
| `proof gap` | `CatchDB/CatchDB.lua` | `CHAIN_CHUNK` links below the mark of the next version's gap |
| `areas` | `CatchDB/CatchDB.lua` | `P.AREA_CHUNK` (2,000) area IDs; the first chunk runs inside `CatchDB.LookupArea`, as today, outside the job |
| `catalog`, `catalog 2` | `Catalog/Catalog.lua` | one map's view of an index, a large map's in chunks of `CatchDB.StepWalk` (T106); `catalog` also runs the refresh a tooltip asks for after a catch |
| `best places` | `Catalog/BestPlaces.lua` | one map of a ranking (the rankings to build wait in the module's queue) |

The steps of the exchange's node and of the transfer never name `ns.Work`: their environment carries `work(name, step)`.
The game's two environments (the node's in `ShareGame.lua`, the transfer's own in `ShareTransfer.lua`) hold
`ns.Work.Run`; a test's environment may run the chunks in a loop.

## The state report

A section "Background work" of `/okf debug` (English, numbers only):

```text
-- Background work --
  limit: 3 ms a frame
  seed check: 1 runs, 2004 chunks, 2412.6 ms of work, longest chunk 1.31 ms
  catalog: 2 runs, 51 chunks, 88.0 ms of work, longest chunk 4.92 ms
  frames over the limit by one chunk: 3 (worst 4.92 ms, catalog)
  longest event: BAG_UPDATE_DELAYED 6.10 ms
```

The last line is the longest dispatch of one game event to the addon's handlers this session (two clock reads an
event; it names what a job's chunk does not: a catch, a login handler). A timer or a frame script is in neither.

A job that never ran has no line. The line of the frames over the limit always stands with a clock (`frames over the
limit by one chunk: 0` when there was none). Without a clock a job's line ends "<chunks> chunks, not measured", and the
lines of the frames and of the event are left out. The exchange's part of the report (`Share.Describe`) adds one line;
`/okf share` is localized and gains none:

```text
seed check at this login: 180 records, 8016 links, 0.30 ms a link; marks held 0
```

On a later login with nothing changed: `0 records, 0 links, not measured; marks held 180`.
