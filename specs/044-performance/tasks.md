---

description: "Task list for spec 044: a lighter addon (performance)"
---

# Tasks: A Lighter Addon (Performance)

**Input**: `specs/044-performance/` (spec, plan, research R1-R17, data-model, contracts/background-work.md,
contracts/seed-layout.md, quickstart); the findings A1-A8, L1-L7, F1-F8, X1-X5 of
`docs/research/performance-research.md`

**Tests**: included (CLAUDE.md, constitution V: logic that runs without the game gets a test; research R15: each test
fails without its change and counts calls or objects, it never times). Tests run in fengari (Lua 5.3); the addon stays
free of 5.1/5.3 differences. While building, run only the test files a task adds or edits (`npm test -- <filter>`); the
full `npm test` runs once, in T104, alone (a story that the author wants committed on its own before that gets its own
full run first, alone, and only then its commit). Between the first task and T104 a run names only test files this spec
added or a task edited (constitution V): an existing file is never run just to see that it still passes. Which existing
files a change can break is found by reading (`grep` in `tests/` for the function, event or field the task changes); one
that relied on the old timing or shape (a merge, an index or a check that finished in one frame; an index entry's
fields; a page built at load) is edited in that task and then run with it. Everything else waits for T104. Three more
rules hold for every task, also where it does not repeat them: (1) `npm run check` runs after every task that changes a
file; (2) one test run at a time, never beside another run, also when tasks marked [P] are built side by side; (3) code
changed after T104 (a marker removed, a chunk size lowered) gets `npm run check`, the test files it edits and, before
its commit, a new full `npm test`, alone. A few tests are guards that pass before the change too (the seed untouched,
the results of BuildView's scratch tables): the task says so.

**Paths**: addon files under `OneKeyFishing/`, tests under `tests/<area>/`, tools under `tools/`, documents in the
repository root.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can be built in parallel inside its phase (different files, no dependency on an unfinished task); the test
  runs are still taken one after another
- **[Story]**: US1 free after a login, US2 fishing without a hitch, US3 a player who is not fishing, US4 less memory,
  US5 the numbers in `/okf debug`

## Rules for this change (CLAUDE.md, constitution I, III, V, VI; the spec's FR-001 to FR-005)

- **Nothing a player relies on changes** (FR-001): the same actions on the same key presses, the same numbers, notices
  and sounds. Only when work is done changes, and the state report gains lines. No new visible text, setting, message,
  frame or command; nothing goes into `Locales/`.
- **No new addon file, no TOC change** (plan): an update then works after a `/reload`.
- **The exchange stays compatible** (FR-002): the record format, the own record's proofs and the checks of received
  records are the same strings as in 1.12.0.
- **The fishing key decides at the press** (FR-004, research R6): nothing is remembered between presses; `PreClick`
  walks the bags as they are.
- **No forced collection** (FR-005): the addon never calls `collectgarbage` to collect.
- **One frame limit** (contracts/background-work.md, verbatim): "A job never calls `C_Timer.After(0)` for its own
  continuation and holds no budget of its own"; "A chunk is small: its aim is about 1 ms"; "One `C_Timer.After(0)`
  chain, alive only while a job is active. No `OnUpdate`, no ticker"; "at least one chunk a frame"; "Without
  `debugprofilestop`: one chunk of each active job a frame"; "An error ends the job [...]; the other jobs go on".
  `ns.Work.FRAME_MS = 3`.
- **The layers** (plan, Constitution Check VI): `ns.Work` lives in `Core/Core.lua` (layer 0) and names no module; a
  job's step function stays in its own module. The steps of `Exchange/ShareProtocol.lua` and
  `Exchange/ShareTransfer.lua` call `env.work(name, step)`, never `ns.Work`; `ns.Work.Run` is put into the two
  environments only (the node's in `Exchange/ShareGame.lua`, the transfer's `local env` in `ShareTransfer.lua`, beside
  `after`).
- **The checked mark** (data-model.md, verbatim): `checked[unit]` is the string `"<seq>:<proof>:<held seq>:<held
  proof>"`; "Written only by the store (`Exchange/Share.lua`)"; "Read only by the store: `Store.SeedChainWork` and
  `Store.Accept`"; "A value that is no string, or does not match, counts as no mark"; "Missing table (data of 1.12.0):
  made on the first write; every record is walked once"; "Never sent, never exported, not part of a record". No
  `DB_SCHEMA` bump: one saved field is added, nothing renamed or reshaped.
- **The seed is read-only** (data-model.md, verbatim): "no code writes into a table of `ns.SeedData`". Two equal
  `{ catches, pieces }` entries may be the same table.
- **The seed's layout** (contracts/seed-layout.md, verbatim): "`P` holds every different `{ catches, pieces }` entry
  once, sorted by the first number, then the second"; "Every entry of a cell's `i`, and of `i` inside its parts `q`,
  `l` and `p`, is `P[n]`. No other value is shared"; "The file stays ASCII, within the line length rule, with no
  function and no call".
- **Constants**: `FRAME_MS = 3`; `PROOF_CHUNK = 4` links a chunk of every chain walk of the exchange (the local of
  `Exchange/Share.lua:40`), and `CHAIN_CHUNK = 4`, a constant of `CatchDB/CatchDB.lua` itself, for the jobs `marks` and
  `proof gap` (`CatchDB/` loads before `Exchange/` and may not read `Share.private`); `MARK_STEP = 64`, so a proof gap
  holds 63 links; the own record is encoded at once when its last encode was at or above three quarters of
  `MAX_RECORD_BYTES`; `mapCache` keeps the views of the five filter keys used last; the catalog keeps at most
  `SPOT_LISTS = 20` spot lists; `ENCODE_CACHE_RECORDS = 50`; a catalog place has at most eight fields; an entry of the
  others index has four (`cell`, `place`, `src`, `at`).
- **Unit events** (research R9): every handler of one event moves to `ns.RegisterUnitEvent(event, "player", fn)` in
  the same task (the core refuses a mix); each handler keeps its `unit` test.
- **VERIFY markers**: V132 (the game's Lua 5.1 loads the seed with shared entries) and V133 (a settings page built at
  its first show appears complete), explained in `verification.md`. The highest marker before this spec is V131.
- **The saved data** used for estimates is described by counts only.

---

## Phase 1: Setup

- [X] T001 Create the branch `044-performance` off `develop` (the uncommitted documents of the spec, the research
  document and the roadmap entry move with it); commit only when the author asks
- [X] T002 Run `npm run check` before any change and note its counts for T104 (Lua files, declared globals, version,
  the open `VERIFY` markers); no test run (constitution V)
- [X] T003 [P] Add `UnitPosition` to `.luacheckrc` `read_globals` (new to the addon; `debugprofilestop` and
  `C_Container` are listed already); run `npm run check` (done together with T060, its first use: the check refuses a
  global no file uses)
- [X] T004 [P] Create `docs/checklists/performance.md` from the template in `docs/checklists/README.md` with the part
  "Before any code" (quickstart.md, "The measurements in the game": Stranglethorn Vale with the pool map on, a zone
  without pool spots, a city, `/okf debug` for the catalog's build time and longest step), each step with `Noted: ____`,
  and its row in `docs/checklists/README.md`; take the commands from `docs/research/performance-research.md` section 7,
  count every `/run` and `/dump` with a tool (at most 255 characters, a longer one split); run `npm run check`
- [X] T005 Hand the baseline steps of T004 to the author, one step per message; write the results into
  `docs/checklists/performance.md` and section 3.3 of `docs/research/performance-research.md`. **No addon code changes
  before this is done** (the numbers must be those of 1.12.0). The author's decision of 2026-12-30: the code is written
  now, since the game runs an installed copy of 1.12.0 (compared with the repository: the same files); the baseline is
  taken with that copy before the build is installed (no `npm run install-addon`, no `npm run link` until then). Changed
  by the author on 2026-12-31: spec 045 is installed and used first; the baseline comes after it, with 1.12.0 installed
  from CurseForge, then the build without collection mode. Changed again on 2027-01-02 (the author left the order to the
  plan): the baseline with 1.12.0, then the build without the mode (T083, T105), then spec 045's checklist

---

## Phase 2: Foundational (the shared frame limit `ns.Work`)

**Purpose**: the driver every background job of US1, US2 and US5 runs on (research R1, contracts/background-work.md).

- [X] T006 [P] Create `tests/core/work_test.lua` with the timer mock and the `profile_ms` clock of `tests/wow.lua` (the
  mock has no frames: `advance(0)` runs a self-continuing zero-delay chain to its end, `tests/wow.lua:543-596`, so a
  frame is one pending timer popped by hand, as `tests/exchange/share/load_test.lua:84-93` does; every test of this spec
  that counts frames or chunks does the same): `Run` starts no chunk inside the call: the first one comes on a later
  frame, or later in the same frame when `Run` was called inside a chunk of another job and the limit allows; with the
  clock, a frame runs chunks of the active jobs in turn (one chunk, then the next job) until 3 ms are spent and always
  at least one; the next frame starts with the job after the last one served; without `debugprofilestop` each active job
  gets one chunk a frame; a job whose step returns false is idle and `IsActive` is false; a `Run` of an active name
  replaces its step; a step that raises an error ends only that job and the error reaches the error log through
  `ns.Safe`; no timer is pending while no job is active; `Finish(name)` runs the job to its end at once and counts the
  work; `Numbers(name)` gives a job's `runs`, `chunks`, `workMs` and `longestMs` (nil for a job that never ran);
  `Describe()` gives `Background work (limit 3 ms a frame)`, one line per job that ran (`<name>: <runs> runs, <chunks>
  chunks, <ms> ms of work, longest chunk <ms> ms`), then `frames over the limit by one chunk: <n> (worst <ms> ms,
  <name>)` (`: 0` without the bracket when there was none); without a clock a job's line ends `<chunks> chunks, not
  measured` and the line of the frames is left out. Run `npm test -- work_test` (fails)
- [X] T007 In `OneKeyFishing/Core/Core.lua`, after `ns.Safe`, add `ns.Work` (`Run`, `IsActive`, `Finish`, `Numbers`,
  `Describe`, `FRAME_MS = 3`) by contracts/background-work.md: one `C_Timer.After(0)` chain alive only while a job is
  active, each chunk through `ns.Safe(name, step)`, the per-job counts (`runs`, `chunks`, `workMs`, `longestMs`) and the
  count of frames in which one chunk passed the limit (with the worst chunk and its job). No module is named. Run `npm
  test -- work_test` (passes) and `npm run check`

**Checkpoint**: jobs can be moved onto the driver; nothing uses it yet, so the game behaves as before.

---

## Phase 3: User Story 1 - The game is free at once after a login (Priority: P1) MVP

**Goal**: a stored record that passed the seed check is not checked again; every background job shares the 3 ms.

**Independent Test**: on the author's saved data the second login walks no chain link (`ns.ProofStep` not called by
the seed check), and a `/reload` with two quiet minutes brings a small part of 663 frames over 1 ms.

### Tests for User Story 1 (write first)

- [X] T008 [P] [US1] Create `tests/exchange/share/checked_mark_test.lua` (store level, research R2): a walk that ends
  "ok" writes `shared.checked[unit]` as `"<seq>:<proof>:<held seq>:<held proof>"`; a walk that ends "ok" for a record
  the store replaced meanwhile writes nothing, and the mark of the newer version stays; `Store.SeedChainWork` leaves out
  a record whose mark equals the string built now and that record is not pending; a second pass calls `ns.ProofStep` 0
  times; a changed record seq, record proof, seed seq, seed proof or a damaged mark (a number, a table, another string)
  walks again; a record that fails is deleted and has no mark; a check stopped after two of five records keeps two
  marks; `Store.Accept` of a newer version of a unit whose stored version has a current mark (or whose walk went down to
  the seed's version) writes the mark of the new version; a newer version that was not walked gets none; `Store.CleanUp`
  drops the marks of units no longer stored and a mark that is no string; an evicted record (`Store.Evict`) loses its
  mark; saved data without `checked` (1.12.0) loads and gets the table on the first write; `Share.Encode`,
  `Store.ForSending` and `Share.Export` never carry a mark; an empty store (a new character) gives no work and makes no
  `checked` table. Run `npm test -- checked_mark` (fails)
- [X] T009 [P] [US1] Create `tests/exchange/share/seed_check_job_test.lua` (game level): after `ADDON_LOADED` the seed
  check runs as the job `seed check` (`ns.Work.IsActive`), `PROOF_CHUNK` links a chunk; a second login with the same
  data starts no job; with sharing off the stored records are checked and marked all the same (once), and the next
  login starts no job; a logout mid-check (the saved table read back) keeps the finished records' marks; `ShareGame.lua`
  arms no `C_Timer.After(0)` of its own for the check. Run `npm test -- seed_check_job` (fails)
- [X] T010 [P] [US1] Create `tests/exchange/share/merge_chunks_test.lua` (the merge, the import and the export). The
  merge: a received record is merged by the job `merge` in three kinds of chunk (decode and check; the chain walk,
  `PROOF_CHUNK` links a chunk; store, change message and eviction); the stored record, the messages sent and the
  `SHARED_DATA_CHANGED` keys equal those of today's merge on the same input, recorded from the code before the change
  (fixtures taken from `tests/exchange/share/protocol_test.lua`; today's `Node:MergeOne` already takes several steps for
  a record with a chain walk, under a budget of its own); two records queued are merged in order; a record that fails
  its check stores nothing; a chunk that raises an error drops that record, ignores its sender as today (`Node:Ignore`)
  and the next queued record is still merged; a test environment whose `work` runs the chunks in a loop gives the same
  result. The transfer: `Share.Import` runs as the job `import` (a chunk is `HASH_SLICE` characters of the checksum,
  then one record or `PROOF_CHUNK` links of its chain) and `Share.Export` as the job `export` (one record a chunk); the
  tally, the stored records and the export text equal those recorded from the code before the change; an imported record
  whose chain was walked to the seed's version has its checked mark; a chunk that raises an error ends the transfer with
  today's answer (`Failed`) and a new import or export can start. Run `npm test -- merge_chunks` (fails)
- [X] T011 [P] [US1] Create `tests/catchdb/others_index_test.lua` (the login part, research R4 steps 1 and 2): the pool
  knowledge's walk at `PLAYER_LOGIN` builds no index (`Others()` not called; it reads the keys of `shared.records` with
  `CountedUnit` and, with sharing off, `Share.IsImported`); the index is built by the job `others index`; a reader that
  calls `Others()` before the job ended gets the complete index (the job finished at once) and the job is idle after it;
  `CatchDB.QueryMap` and `CatchDB.EachCountedRecord` on a fixed store of 12 records give the numbers recorded from the
  code before the change; with the default settings, `PLAYER_LOGIN` and `PLAYER_ENTERING_WORLD` followed by 30 frames
  call `ns.Work.Finish("others index")` 0 times (no early reader forces the build, apart from a reader T022 lists in
  `research.md` R4 with its reason, which the test then names); a store at `MAX_OTHER_PLACES` (20,000 places, built as
  in `tests/exchange/share/load_test.lua`) is indexed in chunks of at most 25 records; when a chunk of the job raises an
  error (a damaged record), the next `Others()` builds the rest at once and never returns a half-built index as
  complete; sharing switched off and on between two chunks of the job (`SHARED_DATA_CHANGED` without keys, which drops
  the index) raises no error, and a reader right after it, like one after the job's end, gets the numbers of a full
  build. Run `npm test -- others_index` (fails)
- [X] T012 [P] [US1] Create `tests/catchdb/proof_gap_test.lua` (the marks part, research R3): the mark build runs as the
  job `marks`, `CHAIN_CHUNK` links a chunk (today one call of `BuildMarkStep` walks a whole gap of 64), and gives the
  same `chain.marks` as today's build for a secret of the fixture; a mark is saved when its gap of 64 is done; a logout
  inside a gap (the saved chain read back) resumes from the last saved mark and ends with the same marks; a roll before
  the marks are ready still completes them at once (`repeat until BuildMarkStep`); a new chain (`NewChain`, a roll)
  while the job is inside a gap of the old one gets the marks of its own secret, equal to a build from the start; the
  own proof after the last mark (FR-010): no chunk calls `ns.ProofStep` more than `CHAIN_CHUNK` times, the proof equals
  today's for the own seqs 0, 1, 63, 64 and 65, the own record is not offered before it is there (`OwnProofReady`), a
  bump during that walk leaves the proof of the new seq, and saved data with every mark but no own proof (a logout
  between the two) gets the proof after the next login without a bump. Run `npm test -- proof_gap` (fails)
- [X] T013 [P] [US1] Create `tests/catchdb/jobs_test.lua`: the area walk of `CatchDB.LookupArea` takes its first step
  inside the call, as today (a subzone among the first IDs is answered at once), and goes on as the job `areas` only
  when more is left; `done` gets today's answer; `CatchDB.RebuildPoolKnowledge` runs as the job `pool knowledge` and
  `Pools.SetShared` receives today's tables on the fixture of `tests/catchdb/pool_reports_test.lua` (the file that tests
  the rebuild); neither arms a `C_Timer.After(0)` of its own; after an error in a chunk of `areas` the next `LookupArea`
  starts a new walk and its `done` is called; after one in `pool knowledge` the shared tables stay as they were and the
  next rebuild fills them. Run `npm test -- catchdb/jobs` (fails)
- [X] T014 [P] [US1] Create `tests/catalog/jobs_test.lua`: the default index is built by the job `catalog`, the index of
  another filter by `catalog 2` (the module keeps one such index, as today: a request for a third filter drops the
  second in `IndexFor`, and its `Run` replaces the walk); every ranking is built by the one job `best places`, which
  serves the module's queue of rankings still to build (at most `KEEP_RANKINGS = 2`; there is no default ranking): two
  rankings asked together are both built, one after the other, and a ranking `Touch` dropped leaves the queue; when a
  chunk of a catalog job raises an error the next request builds the index again though no stamp moved, for a first
  build (the index not ready) and for a rebuild (the old index answers until then); when a chunk of a queued ranking
  raises one, the next ranking is still built and the failed one is built again at its next request; with the clock, a
  frame in which the three jobs are active spends the limit once (work up to 3 ms plus one chunk), not three budgets;
  `Catalog.Items` and `BestPlaces.Zones` after the jobs end equal today's answers on the fixtures of
  `tests/catalog/index_test.lua` and `tests/catalog/best_places_ranking_test.lua`. Run `npm test -- catalog/jobs`
  (fails)
- [X] T015 [P] [US1] Create `tests/catalog/login_index_test.lua` (FR-012, L5): with `settings.tooltipChances` off the
  session's first `PLAYER_ENTERING_WORLD` schedules no default index; with it on it does, as today; with it off, the
  first `Catalog.Items` (a window asked) or `Catalog.TooltipLines` call builds the index as today, and switching the
  setting on (`SETTINGS_CHANGED("tooltipChances")`) starts the build. Run `npm test -- login_index` (fails)
- [X] T016 [P] [US1] Create `tests/contest/check_cost_test.lua` (the calendar part, FR-012, L7): at login the calendar
  is opened (`C_Calendar.OpenCalendar` counted) only with the helper on (`Contest.IsOn()`); switching the helper on
  opens it; so does the contest window opened with the helper off (`ContestWindow.Open`, the way of `/okf event`), and
  the calendar's answer then corrects the window's times as in 1.12.0; at most one opening a session, whatever comes
  first; until it is opened the schedule with the helper off equals the computed one. Run `npm test -- check_cost`
  (fails)

### Implementation for User Story 1

- [X] T017 [US1] In `OneKeyFishing/Exchange/Share.lua` add the checked mark (research R2, the rules quoted above): a
  local `MarkOf(record, absorbed)` that builds the string from the record and `SeedHeld`; `Store.SeedChainWork` skips a
  record whose `store.checked[unit]` equals it (and does not set it pending) and returns the number of records it
  skipped as a second value (the report's "marks held"); `Store.CheckSeedChains` writes the mark when a record's walk
  ends "ok" and the store still holds that very record (`store.records[entry.key] == entry.record`, the test its delete
  has today), and removes it when the record is deleted; `Store.Accept` writes the new version's mark when
  `Store.HeldFor` gave the seed's version, or the stored record that is not pending and has a current mark, and removes
  the mark otherwise; `Store.CleanUp` drops marks of units not stored and values that are no string; `Store.Evict`
  removes the mark with the record it evicts; the table is made on the first write. Run `npm test -- checked_mark`
  (passes)
- [X] T018 [US1] In `OneKeyFishing/Exchange/ShareGame.lua` run the seed check as the job `seed check` (the `Step` chain
  of the `ADDON_LOADED` handler becomes the job's step: `PROOF_CHUNK` links of one record a chunk, no `C_Timer.After(0)`
  of its own); `Store.CheckSeedStep` of `Exchange/Share.lua:522` goes with its budget (the job's step is one
  `Store.CheckSeedChains(store, work, PROOF_CHUNK)` call a chunk), and the case of
  `tests/exchange/share/budget_test.lua:114` that drives it is rewritten for the job and run; count for the report's
  line the records and links walked at this login and the marks held (the second value of `Store.SeedChainWork`); add
  `work = ns.Work.Run` to the node's environment beside `after`. Run `npm test -- seed_check_job` (passes)
- [X] T019 [US1] In `OneKeyFishing/Exchange/ShareProtocol.lua` make the merge a job through `self.env.work("merge",
  step)`: `Node:ScheduleMerge` starts it, `Node:MergeStart` (decode and check), the chain walk (`PROOF_CHUNK` a chunk)
  and `Node:MergeStore` (store, message, eviction) are its three kinds of chunk in `Node:MergeOne`; no budget of its
  own. `Node:ScheduleMerge` starts the job only while the node is not merging; a record that arrives mid-merge joins the
  node's queue (a `Run` of an active name would replace the walk). The step keeps today's `pcall` around each chunk:
  data no check foresaw drops that record, ignores its sender (`Node:Ignore`) and never ends the job, so the node's
  `merging` state cannot stick. Add `work` to the environment of every test that builds a node (`grep -rn "NewNode"
  tests`: `tests/exchange/share/protocol_test.lua:52`, `game_test.lua:28`, `budget_test.lua:46`, `load_test.lua:56`,
  `store_test.lua:286` and `:299`, `channel_sessions_test.lua:41`, `tests/exchange/channel/sim_test.lua`,
  `tests/catchdb/proof_chain_test.lua:89`, `:179`, `:204` and `:262`): a function that runs the chunks in a loop, or the
  timer-driven `ns.Work.Run`, whichever the file's timing needs; `load_test.lua` (`:82-95`, "one record per step"),
  `proof_chain_test.lua` (`:189`, `:213` and its `while #node.merges > 0` loops), `budget_test.lua` (`:56-104`) and
  `protocol_test.lua` (`:443-484`, "one merged", "the rest on the next steps") drive `node:MergeOne()` by hand or assert
  today's timing and are edited for the job's chunks; a test with several nodes in one Lua state (`sim_test.lua`,
  `channel_sessions_test.lua`) gives each node its own runner, never the shared `ns.Work.Run` (two nodes under the name
  `merge` would drop one merge; the game has one node). Run `npm test -- merge_chunks` (the merge part passes) and the
  edited files (pass)
- [X] T020 [US1] In `OneKeyFishing/Exchange/ShareTransfer.lua` make `Share.Import` and `Share.Export` jobs (`import`,
  `export`) through `env.work` of the file's own environment (`local env` at line 28, which gains `work = ns.Work.Run`
  beside `after`): one record or `PROOF_CHUNK` links a chunk, the checksum's `HASH_SLICE` a chunk; the file's three
  `WithinBudget` calls go with their `clock` / `started` arguments (`Share.Export`'s `Step` at `:168`, `ImportOne` at
  `:322`, `Share.Import`'s `RecordStep` at `:363`), and so does the local taken from `P.WithinBudget` at `:12`;
  `Guarded` and `Failed` stay (an error ends the transfer as today); `env.after` and `env.clock` go when nothing reads
  them; `StoreRecord` writes the checked mark by the rule of T017 (through `Store.Accept`); then remove
  `PROOF_BUDGET_MS` and `WithinBudget` from `Exchange/Share.lua` (after T018, T019 and this task no caller is left).
  `grep -rn "WithinBudget\|PROOF_BUDGET_MS" OneKeyFishing tests` then finds nothing, once the export `P.PROOF_BUDGET_MS`
  of `Share.lua:747`, the assert of `budget_test.lua:73` and the comments that name the budget are gone or reworded
  (`Share.lua:36-37` and `:507`, `ShareProtocol.lua:463-464`, `Core/Data.lua:171`, `budget_test.lua:2`). Run `npm test
  -- merge_chunks` (passes), and `transfer_test.lua` (it replaces `P.transferEnv`, which now needs `work`) and
  `budget_test.lua` once they are edited
- [X] T021 [US1] In `OneKeyFishing/CatchDB/CatchDB.lua`: `BuildMarks` / `StartMarks` become the job `marks` (started
  again at the next bump when the marks are not ready and the job is not active) (`BuildMarkStep`, which today walks a
  whole gap of 64 links a call, walks `CHAIN_CHUNK` links, the constant added here, and keeps its place in a session
  table `markWalk = { chain, position, link }`, which counts only while its `chain` is the table being built: `NewChain`
  replaces that table, and a place of the old secret must never write a mark into the new one; the job's step asks
  `Chain()` at every chunk, as `BuildMarks` does; a mark is saved when its gap is done; the boolean `building` of line
  399 goes, `StartMarks` asks `ns.Work.IsActive("marks")`; `Roll`'s `repeat until BuildMarkStep(chain)` still ends with
  every mark); the job's last part gives the own record its proof, where `BuildMarks` calls `SetOwnProof` today (up to
  64 links in one go): while the record has none, it walks from the mark above `own.seq` down, `CHAIN_CHUNK` links a
  chunk, its place in `markWalk` too, and ends when a bump set the proof meanwhile; `StartMarks` starts the job also
  when the marks are ready and the own record has no proof (a logout between the two); `CatchDB.LookupArea` still calls
  `WalkStep` once inside the call, as today, and `WalkStep` goes on as the job `areas` (its ID count a chunk) where it
  arms `C_Timer.After(0)` today (`:228`); `LookupArea` drops a `walk` whose job is not active (it ended by an error) and
  starts a new one; neither keeps a `C_Timer.After(0)`. Run `npm test -- proof_gap` and `catchdb/jobs` (the marks and
  areas parts pass); `proof_chain_test.lua`, `proof_login_test.lua` and `area_test.lua` only if edited for the new
  timing
- [X] T022 [US1] In `OneKeyFishing/CatchDB/Index.lua` build the others index by the job `others index` (25 records a
  chunk through `IndexRecord`), started at `PLAYER_LOGIN`; add the helper that walks the counted record keys without the
  index (for T023), shared by `CatchDB.private`; `Others()` called while the job is active calls `ns.Work.Finish("others
  index")` first, and when the index is not marked built and the job is not active (it ended by an error) it indexes the
  remaining records at once ("built" is set only by the last chunk); `IndexRecord` / `UnindexRecord` of a change that
  arrives mid-build stay right (a record indexed by the change is not indexed twice by the walk). The walk's place (the
  keys and the position) and "built" are kept on the index table they belong to, never beside it: `SHARED_DATA_CHANGED`
  without keys (`CatchDB/Events.lua:148`, unchanged) drops `P.others` also mid-build, and the job's next chunk or
  `Others()`, finding no table, starts a new one from the first key; a chunk that finds the index built already ends the
  job. An index dropped while no job runs is built by its next reader at once, as today. Read every caller of
  `CountedOthers()` (`CatchDB/Views.lua:371`, `:996`, `:1193`, `:1255`, `:1297`) and the modules that ask a view in the
  first seconds after a login (the contest map, the indicator, the compact view): one that asks before the job can end
  waits for its own first use, or is listed in `research.md` R4 with the reason it must finish the build. Run `npm test
  -- others_index` (all but the pool knowledge's walk, which T023 changes)
- [X] T023 [US1] In `OneKeyFishing/CatchDB/Pools.lua`: the walk of `CatchDB.RebuildPoolKnowledge` reads the keys of
  `shared.records` through the helper T022 adds to `CatchDB/Index.lua` (shared by `CatchDB.private`) (the rule of
  `CountedUnit` and of `CountedOthers`: every record with sharing on, the imported ones with it off) instead of asking
  for the index; its `Step` becomes the job `pool knowledge` (`STEP_RECORDS` from 200 to 50 records a chunk;
  `REBUILD_DELAY` stays; `generation` goes, since a `Run` replaces the walk; an error leaves the shared tables as they
  were). Run `npm test -- catchdb/jobs`, `others_index` (pass); `tests/catchdb/pool_reports_test.lua` (its burst case at
  `:123` relies on the rebuild's timing) once it is edited for the job's frames
- [X] T024 [US1] In `OneKeyFishing/Catalog/Catalog.lua`: `Step` / `StartBuild` become jobs, one map's view a chunk, no
  `Clock()` budget of its own: the default filter's index is the job `catalog`; the one index of another filter
  (`otherKey`: `IndexFor` drops the earlier one, as today, so no queue is needed) is the job `catalog 2`, whose `Run`
  for a new filter replaces the walk of the dropped index; the module remembers which index each of the two jobs walks,
  and an index is "building" while it is that index and `ns.Work.IsActive` of its job holds (never a flag only the last
  chunk clears, and never `IsActive` alone: after `IndexFor` dropped an index its walk stays active until the new `Run`
  replaces it), and `Freshen` starts a build for an index that is not building and is not ready or still `stale`, before
  it compares `index.seen` (`:250` returns there today, and `:267` rebuilds only the state "empty"), so an index whose
  job ended by an error is built again at its next request; the login's default index (`DEFAULT_INDEX_DELAY`) is
  scheduled only with `settings.tooltipChances` on, and `SETTINGS_CHANGED("tooltipChances")` switched on starts it;
  `Catalog.Describe` keeps its build lines (`:971`): the two `Clock()` reads that measure a step stay, only the budget
  goes (`STEP_MS`, `MAPS_PER_STEP`; a step is one map, so its "at most %d maps" reads 1). Run `npm test -- catalog/jobs`
  (the catalog's part passes; the rankings come with T025) and `login_index` (passes); `tests/catalog/index_test.lua`
  (`:139-159` read "steps of at most 8 maps" and the step's budget) and `tests/catalog/load_test.lua` (`:60-65`) assert
  today's steps, are edited for one map a chunk and run
- [X] T025 [US1] In `OneKeyFishing/Catalog/BestPlaces.lua`: `Step` becomes the one job `best places` (one map of a
  ranking a chunk, no `Clock()` budget of its own) over a queue of the module: the rankings still to build, at most
  `KEEP_RANKINGS` (the two used last are kept, whatever their filters); a new request joins the queue and never replaces
  a walk, a ranking already queued is not added twice, a ranking `Touch` drops leaves the queue, and a request that
  finds the queue waiting with no active job (a chunk raised an error) drops the failed ranking from the queue, leaves
  it not ready and restarts the job. Run `npm test -- catalog/jobs` (passes); `best_places_ranking_test.lua` only if
  edited
- [X] T026 [US1] In `OneKeyFishing/Contest/Schedule.lua` move the opening of the calendar (`C_Calendar.OpenCalendar`,
  line 193) into `Contest.OpenCalendar()`, which opens it once a session and then reads it as the login does; it is
  called at login only with `Contest.IsOn()`, when the helper is switched on (`SETTINGS_CHANGED("contestHelper")`, the
  key the Extravaganza page writes), and by `ContestWindow.Open` in `OneKeyFishing/UI/ContestWindow.lua`, which `/okf
  event` opens also with the helper off; `ReadCalendar` and the correction are unchanged. Run `npm test -- check_cost`
  (passes); `schedule_calendar_test.lua` only if edited
- [X] T027 [US1] Search the addon for chains left outside the driver (`grep -rnE "C_Timer\.After\(0|after\(0"
  OneKeyFishing`; the exchange's chains go through `env.after(0`: `ShareProtocol.lua:423`, `ShareTransfer.lua:197` to
  `:399`): what may remain: the one-shot defers (`Catch/Prices.lua`, `Contest/Map.lua`, `Exchange/Comm.lua`
  `UpdatePause`, `Fishing/Gear.lua` `RunQueued`, `UI/AuctionTab.lua`) and the two request pacers, which continue
  themselves but pace requests to the game by a count a frame, not work by time (`Catalog.lua` `SendNames`,
  `NAME_REQUESTS_PER_STEP`; `Catch/Receipt.lua` `AskPaced`, `DATA_REQUESTS_PER_STEP`): they stay as they are
  (constitution I: server-facing work stays light). Every other self-continuing step is a job. Run `npm run check`

**Checkpoint**: the second login checks nothing; every background job shares one limit. Deliverable alone (MVP).

---

## Phase 4: User Story 2 - Fishing without a hitch (Priority: P1)

**Goal**: a catch, a key press, the once-a-minute version update and the first tooltip after a catch hold no frame.

**Independent Test**: ten minutes of fishing with sharing on bring at most a third of today's 9 frames over 10 ms,
and the catch numbers, the statistics and the record sent are the same on the same casts.

### Tests for User Story 2 (write first)

- [X] T028 [P] [US2] Extend `tests/catchdb/proof_gap_test.lua` (the gap part, research R3, data-model.md "The proof
  gap"): the job `proof gap` fills `gap.links[seq]` for `mark - 63 <= seq < mark`, `CHAIN_CHUNK` links a chunk; a bump
  inside a filled gap calls `ns.ProofStep` 0 times; with the job run between the bumps, so do the bump onto a mark and
  the first bump past it (two gaps walked from end to end: 0 steps in any bump); `ProofFor` gives the same string as
  today's walk for every seq of two neighbouring gaps (from the mark, from the gap, from the walk); a bump before the
  gap is filled is right; the bump onto a mark starts the job for the gap above it, and none starts above the chain's
  top; a gap of another epoch (a roll) is dropped; `CatchDB.FlushSeq` before a send has its proof at once. Run `npm test
  -- proof_gap` (the new part fails)
- [X] T029 [P] [US2] Create `tests/fishing/bag_walk_test.lua` (research R6): `Bags.FindContainer` calls
  `C_Container.GetContainerItemID` per slot and `C_Container.GetContainerItemInfo` only for a slot whose ID is a fished
  container (0 calls with none in the bags); the chosen slot is right in the cases of `IsOpenable` and
  `Bags.FindContainer` (`Fishing/Bags.lua:290-313`), which no test covers today and this file builds (a container
  skipped after a refused open, a locked one, no free slot, the loot window open, two containers), each expected slot
  recorded from the code before the change; after the container moved to another slot the next call finds the new slot
  (nothing remembered); `PreClick` sets a secure attribute only when its value differs (`SetAttribute` counted over two
  presses with the same bags: 0 on the second). `tests/wow.lua` has no slot data (`GetContainerNumSlots` returns 0; the
  test files that need bags define `GetContainerItemInfo` themselves): this file sets `GetContainerNumSlots`,
  `GetContainerItemInfo` and `GetContainerItemID` over one slot table of its own. Run `npm test -- bag_walk` (fails)
- [X] T030 [P] [US2] Create `tests/pools/spots_rebuild_test.lua` (research R7): `P.MarkPoint` on map A drops the cached
  spots of A only (`Pools.Spots(B)` returns the same table as before); a catch that only raises `n` on an own point that
  already was `known` and already had two catches (`n >= 2` before it), with no new kind, drops no spot list and fires
  no `POOLS_CHANGED`, while `Pools.Stamp()` still moves, so the record's `k` takes the raised `n` at that cast as today;
  every other catch drops its map's list and fires the message: a first point, an own point's second catch (away from
  any spot it becomes one, `Knowledge.lua:378`; so does a `known` point with `n = 1` whose spot `Pools.SetShared` took
  away since), a point that moved, became `known` or gained a kind; a point `TrimOwnPoints` removed on another map
  (`:429`) drops that map's list too; `Pools.SetShared` (`:302`) and a learned name (`:604`) drop every map and fire the
  message as today; a build of one map's spots calls `C_Map.GetMapWorldSize` once, and it, `Blocked` and
  `Pools.NearestSpot` call `P.Yards` 0 times; a map whose size the game does not give yet keeps no list, so the next ask
  finds its spots; each spot carries `icon`, and one whose icon the game does not give yet is asked again at the next
  draw; the spots, their order and `Pools.NearestSpot` equal today's on the fixture of the existing pool tests. Run `npm
  test -- spots_rebuild` (fails)
- [X] T031 [P] [US2] Create `tests/ui/map_canvas_test.lua` (research R7): `PoolLayer.Refresh` and `ContestLayer.Refresh`
  with the world map closed draw nothing (no `SetPoint`, `SetTexture`, `Show` on a canvas texture); showing the map
  draws once, from the data as it is then (the `MapCanvas` stub of `tests/wow.lua:3287` gains an `OnShow` that calls
  each data provider's `RefreshAllData`, as the client's `MapCanvasMixin:OnShow` does; the test hides the map with
  `map:Hide()`); a refresh with the map shown draws at once; the contest layer ignores a `SETTINGS_CHANGED` key that is
  not its own. Run `npm test -- map_canvas` (fails)
- [X] T032 [P] [US2] Create `tests/catalog/index_patch_test.lua` (research R8): after a catch on map A, `Freshen` leaves
  the place tables of the other maps the same tables (identity) and re-sorts only the item lists that hold a place of A;
  the item lists and their order equal a full rebuild's; `Catalog.GetVersion` still moves; `Catalog.TooltipLines` with a
  moved stamp returns at once from the index as it is (no `CatchDB.QueryMap` call inside it) and starts the job
  `catalog` over the changed maps, arming no timer of its own; it gives the fresh lines once the job ended (one frame
  later for one changed map; four changed maps are four chunks); a window's read (`Catalog.Items`) while such a refresh
  of at most `SYNC_MAPS` maps waits finishes it and is complete at once, as today; before any index exists it returns
  nil as today and the call starts the build (the job `catalog`); `Freshen` asks `CatchDB.Maps` and gets the kept list
  of T047 (no list is built for a second `Freshen` with nothing changed). Run `npm test -- index_patch` (fails)
- [X] T033 [P] [US2] Create `tests/catchdb/pool_places_test.lua`: `CatchDB.PoolPlaces(mapID)` gives today's answer on a
  seed of three maps and reads only the cells of its map's prefixes (a counting proxy on the seed's cells: no cell of
  another map is read); `Reporters` of a map and source is computed once per stamp; `CatchDB.Maps(filter)` builds its
  list once per `filter.source` while `CatchDB.GetStampVersion()` stands (two filters of one source get the same list, a
  catch on a new map gives a new one; at most one list per source, FR-028). Run `npm test -- pool_places` (fails)
- [X] T034 [P] [US2] Create `tests/catchdb/report_key_test.lua` (research R8): with `CatchDB.private.BuildReport`
  counted, a second settled cast with an unchanged error log (`ns.ErrorsVersion()`) and the same unanswered items does
  not call it; a new error, a repeated error, a new unanswered item, one unanswered item replaced by another (the same
  count) or a roll does; `own.r` equals today's in each case of `tests/catchdb/problem_report_test.lua`. Run `npm test
  -- report_key` (fails)
- [X] T035 [P] [US2] Create `tests/pools/hover_poll_test.lua` (research R10): a second `P.Read` of the same text under
  the mouse looks the name up 0 times (`P.LookupName` counted) and leaves `P.Hover()` the same table (`P.Read` returns
  nothing); a moved `Pools.Stamp()` looks it up again; the same text on another map gives that map's kinds
  (`P.NarrowToZone`); `P.PlayerPlace` is asked once a read, `P.Hover` inside it included. Run `npm test -- hover_poll`
  (fails)
- [X] T036 [P] [US2] Create `tests/ui/indicator_idle_test.lua` (the in-mode part, research R6 and R10): in fishing mode
  five bag, loot and gear events, an `ACTION_STATE` and a `LURE_READY` in one frame run `Indicator.Update` once (one
  `C_Timer.After(0)` armed); `MODE_CHANGED` and `SETTINGS_CHANGED` update at once, and an update waiting from the same
  frame then does not run again; during a channel the cast bar reads `UnitChannelInfo` at the cast's start (the message
  `FISHING_CAST_START`, the bar's `OnShow`) and at `UNIT_SPELLCAST_CHANNEL_UPDATE` only: ten runs of the bar's
  `OnUpdate` alone call the global 0 times (counted around those runs only, since `ShowNoBobber` at `Indicator.lua:156`
  and four other modules call the global too); the cast bar's text is set once per shown second; the contest is worked
  out once per realm second for the indicator and the compact view together; `Contest.Current(now)` with an explicit
  `now` gets its own answer, and a calendar clock that changed its offset inside the same second gets a new one. Run
  `npm test -- indicator_idle` (fails)
- [X] T037 [P] [US2] Create `tests/exchange/share/own_data_lazy_test.lua` (research R12): a seq change with the last
  encode below three quarters of `MAX_RECORD_BYTES` calls `Share.Encode` 0 times for the own record; the first summary
  of a session encodes once; a peer's WANT encodes once; with the last encode at or above three quarters the record is
  encoded at once as today; a later encode over `MAX_RECORD_BYTES` drops `r`, then `k`, then leaves the summary as
  today; `Node:Summary` and its hashes equal today's on the fixtures of `protocol_test.lua`; the own record's `k` and
  `r` are cleaned once per summary; with sharing off the own record is encoded by no summary and no session, and
  `Share.Export` still encodes it as today (without `r`, spec 041). Run `npm test -- own_data_lazy` (fails)
- [X] T038 [P] [US2] Create `tests/exchange/share/encode_cache_test.lua`: a stored record of another player is encoded
  once for three sessions and an export; a node whose `env.encode` is not `Share.Encode` (a test's own encoder) is never
  answered from the cache; a replaced record (a newer version) is encoded again; the cache's metatable has `__mode =
  "k"` (fengari keeps weak entries, so no test claims a collection); the cache holds at most `ENCODE_CACHE_RECORDS = 50`
  records: the 51st empties it first, and a record encoded again after that gives the same text; the wire form of a cell
  with camp and talent parts equals today's (the guard of the constant `KnownIDs` set). Run `npm test -- encode_cache`
  (fails)

### Implementation for User Story 2

- [X] T039 [US2] In `OneKeyFishing/CatchDB/CatchDB.lua` add the proof gap (data-model.md): the session table `gap = {
  mark, epoch, links, next }`, always the gap of the next version (`own.seq + 1`), so the gap above a mark is prepared
  from the bump onto that mark, a version ahead; the job `proof gap` (`CHAIN_CHUNK` links a chunk, started when the
  marks are ready, at the login or at the end of the job `marks`, and when `BumpSeq` finds the next version's gap not
  the one held, or not filled with the job not active, after an error; none above the chain's top), `ProofFor` answering
  from the mark, then the gap, then today's walk; `Roll` drops the gap. Run `npm test -- proof_gap` (passes)
- [X] T040 [US2] In `OneKeyFishing/Core/Data.lua` add the bag walk that asks `C_Container.GetContainerItemID(bag,
  slot)` first and fetches `GetContainerItemInfo` only when the caller's ID test accepts (`ns.ForEachBagItemByID(test,
  fn)`); in `OneKeyFishing/Fishing/Bags.lua` `Bags.FindContainer` uses it with `IsFishedContainer` (`IsOpenable`
  unchanged); in `OneKeyFishing/Fishing/Action.lua` `PreClick` sets an attribute only when its value differs. An
  existing test that replaces `C_Container.GetContainerItemInfo` with its own function (`grep` in `tests/`) gets the ID
  call too and is run. Run `npm test -- bag_walk` (passes)
- [X] T041 [US2] In `OneKeyFishing/UI/Indicator.lua`: `Indicator.Update` requested from a game event or from the
  messages `ACTION_STATE` and `LURE_READY` runs at most once a frame (a flag and one `C_Timer.After(0)`);
  `MODE_CHANGED`, `SETTINGS_CHANGED` and the file's own later looks (the timers of 1.2 s, 0.5 s and the bobber's grace)
  call it directly, which updates at once and clears the flag, so a waiting update does nothing; the cast bar (today its
  `OnUpdate`, line 117, asks every frame) reads `UnitChannelInfo` at the message `FISHING_CAST_START`, in its `OnShow`
  and at `UNIT_SPELLCAST_CHANNEL_UPDATE`, registered with `ns.RegisterUnitEvent(event, "player", fn)` as
  `Catch/Catch.lua:85` does; it adds no handler of `UNIT_SPELLCAST_CHANNEL_START` (T059 moves that event, and the core
  refuses a mix); per frame it only sets the value from `GetTime()`; its text is set when the shown second changes; the
  white colour is one constant table. Run `npm test -- indicator_idle` (the in-mode part passes) and the existing
  `indicator_*` tests edited for the deferred update
- [X] T042 [US2] In `OneKeyFishing/Contest/Schedule.lua` keep the answer of `Contest.Current()` under both values of
  `Clock()`, the realm second and the calendar's offset (an explicit `now` argument bypasses it; the kept answer is
  dropped when `ReadCalendar` writes or clears a correction (`Schedule.lua:171`, `:177`), so `Notices.lua:134` gets the
  corrected contest; a call still reads the clock, which is the key: what is saved is the working-out).
  `UI/Indicator.lua` and `UI/StatsCompact.lua` need no edit: their `FillContest` reaches it through
  `Contest.ShowsCounter`, `CounterLines` and `Counter`. Run `npm test -- indicator_idle` (passes);
  `next_contest_test.lua`, `indicator_contest_test.lua` only if edited (a test that moves the clock inside one realm
  second)
- [X] T043 [US2] In `OneKeyFishing/Pools/Knowledge.lua` (research R7): the list of `spotCache[mapID]` is dropped by map
  and no longer compared with the stamp: `P.Changed(mapID)` drops that map's list (every map without an argument), moves
  the stamp and fires `POOLS_CHANGED`, as today's `P.Changed()` does for all maps; `P.MarkPoint` calls it with its map,
  and with every other map `TrimOwnPoints` removed a point from (it returns nothing today; it now returns the set of
  those maps, since its loop may remove several), one `POOLS_CHANGED` for them all; when the catch only raised `n` on an
  own point that already counted, with no new kind (before the write: `kept.known`, `kept.n >= 2` and
  `P.MaskOr(kept.mask, mask) == kept.mask`), it moves the stamp alone: no list dropped, no message. The `n >= 2`
  matters: a `known` point with `n = 1` whose spot went away since is in no list, and its second catch must make it a
  spot (`:377`). `Pools.Stamp()` so moves wherever it moves today, and `WriteKnowledge` of `CatchDB/CatchDB.lua:793` and
  `Pools.OwnKnowledge` need no change (the record's `k` holds the learned names and the points' `n`); `Pools.Spots`
  reads the map's size once and compares `dx * width`, `dy * height`; `Blocked` and `Pools.NearestSpot` compare the same
  way and make no table per comparison; no list is kept for a map without a size (`P.MapYards` nil); each spot gets the
  field `icon`, filled at the first draw that gets the signature item's icon from the game (T045), false for a spot
  without a signature item. Run `npm test -- spots_rebuild` (passes); an existing `tests/pools/` file only if edited
  (one that expects `POOLS_CHANGED` or a new spot list after a catch that only confirms)
- [X] T044 [US2] In `OneKeyFishing/Pools/Hover.lua` (research R10): `P.Read` keeps the narrowed IDs of the last text
  while the text, the map (`P.NarrowToZone` depends on it) and `Pools.Stamp()` stand, asks `P.PlayerPlace()` once a read
  (it hands the place to `P.Hover(place)` and so to `StillValid`; `Judge.lua` and `Pools.Describe` call `P.Hover()`
  without one, as today) and renews its hover table in place, never the `ids` table inside it (`Judge.lua` keeps that
  one). Run `npm test -- hover_poll` (passes)
- [X] T045 [US2] In `OneKeyFishing/UI/PoolMapLayer.lua` and `OneKeyFishing/UI/ContestMapLayer.lua`: `Refresh` draws a
  map canvas (`DrawCanvas`) only while that map is visible (`provider:GetMap():IsVisible()`); nothing is remembered for
  a hidden map, because the client calls every data provider's `RefreshAllData` when the map is shown
  (`MapCanvasMixin:OnShow`, `Blizzard_MapCanvas.lua:96-103` and `:669-675` of the client export) and the providers draw
  there already (`PoolMapLayer.lua:236`, `ContestMapLayer.lua:150`); `OnAdded`, `OnMapChanged` and the canvas size
  handlers draw as today; `Icon(spot)` reads `spot.icon` and asks the game only while it is nil, keeping an answer and
  never the fallback icon; the contest layer's `SETTINGS_CHANGED` handler returns for keys that are not its own. Run
  `npm test -- map_canvas` (passes); `contest_layer_test.lua` and `pool_layer_test.lua` only if edited (a test that
  expects a draw with the map closed)
- [X] T046 [US2] In `OneKeyFishing/Catalog/Catalog.lua` (research R8): the index keeps `byMap[mapID]`; `Freshen` with
  changed maps replaces only those maps' places in the item lists (`RebuildItems` for the touched items only) and bumps
  the version; `Catalog.TooltipLines` reads the index as it is and, when a stamp moved and the job is not active, starts
  the job `catalog` over the changed maps, however few, so that this work too stays under the shared limit (FR-009) (a
  map that only went is patched out by the same job); before any index exists it returns nil and starts the build, as
  today; the other readers keep today's rule (up to `SYNC_MAPS` changed maps at once, more by the job), and one that
  finds the job active on a refresh of at most `SYNC_MAPS` maps of a ready index calls `ns.Work.Finish("catalog")`
  first. `Freshen`'s rule for a build that ended by an error (T024) stays. Run `npm test -- index_patch` (all but the
  kept list of `CatchDB.Maps`, T047) and `catalog/jobs` (passes); `tests/catalog/index_test.lua` only if edited
- [X] T047 [US2] In `OneKeyFishing/CatchDB/Views.lua`: `CatchDB.PoolPlaces` walks the seed index's prefixes of its map
  and the own index instead of every seed cell; `Reporters` is kept per map, source and stamp; `CatchDB.Maps` keeps its
  sorted list per `filter.source` until the stamp version moves (it depends on nothing else of the filter; its two
  callers, `Catalog.lua:255` and `BestPlaces.lua:395`, only read the list). Run `npm test -- pool_places`, `index_patch`
  (pass)
- [X] T048 [US2] In `OneKeyFishing/CatchDB/CatchDB.lua` `WriteReport` skips `BuildReport` while the key of its inputs is
  unchanged: the record (a roll changes it), the error log's change count and the unanswered items' IDs joined
  (`ns.Auction.UnansweredItems()`, a short sorted list; the guard's size would miss one item replaced by another); the
  `ReportSignature` comparison stays. In `OneKeyFishing/Core/Core.lua` add `ns.ErrorsVersion()`, a number raised
  wherever the log or an entry's stack is written (`AddError`, through which every new and repeated entry passes,
  `AttachErrorLog`, `ns.RecordEntry`; `grep` for every writer of `errorLog`). Run `npm test -- report_key` (passes);
  `problem_report_test.lua` only if edited (a test that expects a rebuild at every cast)
- [X] T049 [US2] In `OneKeyFishing/Exchange/Share.lua`, with the two users of its cache in
  `OneKeyFishing/Exchange/ShareTransfer.lua` and `OneKeyFishing/Exchange/ShareProtocol.lua` (research R12): the set of
  `KnownIDs` is a module constant; `Store.Units` tests the own record for cells without cleaning its `k` and `r`;
  `UnitOf(own)` is computed once per summary; `Store.ForSending` / the encode of a stored record of another player is
  kept per record table in a weak-keyed cache of `Share.Encode`'s results, used only where the encoder is `Share.Encode`
  itself (`ShareTransfer.lua` `Encoded`, and `Node:SendRecords` when `self.env.encode == Share.Encode`: the encoder a
  test passes, `sim_test.lua:218`, `protocol_test.lua:657`, is never answered from it), emptied when it holds
  `ENCODE_CACHE_RECORDS = 50` records (a session sends at most 25 a direction; without the bound it would grow to the
  whole store, FR-028). Run `npm test -- encode_cache` (passes)
- [X] T050 [US2] In `OneKeyFishing/Exchange/ShareNode.lua` (research R12): `Node:Summary` takes the verdict "sendable"
  from the size of the unit's last encode while it is below three quarters of `MAX_RECORD_BYTES` and the cheap tests
  pass (the proof, cells, `CatchDB.CheckRecord`), else encodes at once through `OwnSendable`; `Node:OwnData` encodes
  when a peer wants the record and remembers the size; a roll forgets it. Run `npm test -- own_data_lazy`
  (passes); `protocol_test.lua` and `report_field_test.lua` only if edited (a test that counts encodes or reads the own
  data right after a seq change)

**Checkpoint**: a bump is a lookup, a press makes no table per slot, a catch renews one map.

---

## Phase 5: User Story 3 - A player who is not fishing pays next to nothing (Priority: P2)

**Goal**: no work for other units' events, for a minimap icon that did not move, or for a hidden indicator.

**Independent Test**: standing still in a pool zone costs what standing still elsewhere does; in a city the addon's
handlers are not called for other units.

### Tests for User Story 3 (write first)

- [X] T051 [P] [US3] Create `tests/fishing/unit_events_test.lua` (research R9): `UNIT_SPELLCAST_CHANNEL_START`,
  `UNIT_SPELLCAST_CHANNEL_STOP`, `UNIT_SPELLCAST_STOP`, `UNIT_SPELLCAST_INTERRUPTED`, `UNIT_INVENTORY_CHANGED` and
  `PLAYER_FLAGS_CHANGED` are registered with `RegisterUnitEvent(event, "player")` on the event frame; fired for
  `"target"` on a frame mock that honours the unit, no handler of the addon runs; on a frame without
  `RegisterUnitEvent` the handlers still drop another unit; the player's events act as today (the cast start and stop,
  the gear's cast end, the lure check, the away flag). Run `npm test -- unit_events` (fails)
- [X] T052 [P] [US3] Create `tests/ui/minimap_still_test.lua` (research R7): with the pool overlay and the contest
  overlay shown and the player still, 20 ticks call `SetPoint`, `Show` and `Hide` 0 times; a step (`UnitPosition`), a
  turn with `rotateMinimap` on, a zoom (the view radius) and a new minimap width each place the icons again; a turn with
  `rotateMinimap` off places nothing; for a player who does not move, a rebuilt list places every icon again at once: a
  new spot (`POOLS_CHANGED`, with another spot now under an old texture), another map, `poolMap` switched off and on
  (the icons show again), and for the contest's areas a changed contest map and the layer hidden and shown again; a tick
  on which `ns.MinimapView` gives nothing is not remembered, so the next one places; `CVAR_UPDATE` of `rotateMinimap` is
  followed; the offsets equal those of `tests/ui/minimap_offset_test.lua`; `ns.MinimapView` returns one reused table;
  while `UnitPosition("player")` gives nothing (an instance) the icons are placed on every tick as today. The stub of
  `tests/wow.lua` gains `UnitPosition`. Run `npm test -- minimap_still` (fails)
- [X] T053 [P] [US3] Extend `tests/ui/indicator_idle_test.lua` (the idle part): outside fishing mode
  `BAG_UPDATE_DELAYED`, `LOOT_READY`, `PLAYER_EQUIPMENT_CHANGED`, `UNIT_INVENTORY_CHANGED` and the messages
  `ACTION_STATE` and `LURE_READY` arm no timer and call no bag walk; `MODE_CHANGED` off hides the indicator once;
  entering the mode shows it as today. Run `npm test -- indicator_idle` (the new part fails)
- [X] T054 [P] [US3] Extend `tests/contest/check_cost_test.lua` (research R9): one `Contest.Check` works the contest out
  once (the computation behind `Contest.Current()` counted, not the clock read that keys its kept answer): `Accrue` and
  `PinIfOwed` use the check's contest; a check in which `ReadCalendarFor` read the correction of a contest new to the
  session works it out a second time and never gets the answer kept from before the correction; with a timer pending for
  an earlier or equal moment no new timer is armed, for an earlier moment than the pending one a new one is; a timer
  that fired counts as pending no more: its own check arms the next one, also three times in a row and while the realm's
  clock gives nothing; with the helper off the check stops after the phase, the fishing time and the timer (no notice
  text built, `Notify` not called), but a pin owed from a fight is still dropped by that check, without a pin, as today:
  the helper switched on again later in the same contest sets none; `PLAYER_REGEN_ENABLED` costs one check. Run `npm
  test -- check_cost` (the new part fails)
- [X] T055 [P] [US3] Create `tests/catch/receipt_awaited_test.lua`: `GET_ITEM_INFO_RECEIVED` and `ITEM_DATA_LOAD_RESULT`
  for an item not awaited walks neither `missing` nor the open groups (a counting proxy); for an awaited item it acts as
  today (`receipt_unloaded_test.lua`'s case); the awaited set follows `missing` and `open` as they change: a new group
  after a catch (any open group of the item counts, as in today's handler), a group closed, a snapshot item valued,
  `Stats.ResetAll`. Run `npm test -- receipt_awaited` (fails)
- [X] T056 [P] [US3] Create `tests/ui/stats_hidden_test.lua` (FR-023): with the statistics window hidden the item,
  quest and spell data events mark nothing dirty and call no refresh; with it shown they mark dirty as today; opening
  the window draws from scratch. Run `npm test -- stats_hidden` (fails)
- [X] T057 [P] [US3] Extend `tests/core/errors_test.lua`: a repeated error (the same context and message) is found in
  the log before the stack is taken (`debugstack` counted: 0 calls for the repeat, 1 for a new error); the entry's
  count, time and order are as today; a full log behaves the same. Run `npm test -- errors_test` (the new part fails)
- [X] T058 [P] [US3] Create `tests/ui/item_data_idle_test.lua` (FR-023): with every window of the addon hidden and
  nothing awaited, `GET_ITEM_INFO_RECEIVED`, `ITEM_DATA_LOAD_RESULT`, `QUEST_DATA_LOAD_RESULT` and
  `SPELL_DATA_LOAD_RESULT` for an item the addon did not ask about lead to no refresh, redraw, list walk or version bump
  in `Catalog/Catalog.lua` (`ItemArrived`), `Catalog/BestPlaces.lua:61`, `Fishing/Gear.lua` (`OnItemData`),
  `UI/CatalogTab.lua:481`, `UI/CatchHere.lua` (`ItemArrived`), `UI/ContestWindow.lua:385`, `UI/Widgets.lua:73` and the
  gear page's handler of `UI/Settings.lua:475` (each counted through the function it would call); for an item a module
  waits for, and with its window shown, each acts as today. Run `npm test -- item_data_idle` (fails where a handler does
  more than one lookup)

### Implementation for User Story 3

- [X] T059 [US3] Move the unit events to `ns.RegisterUnitEvent(event, "player", fn)`, each event's handlers in this
  one task: `OneKeyFishing/Fishing/Action.lua:342` (`UNIT_SPELLCAST_CHANNEL_START`) and `:353` with
  `OneKeyFishing/Fishing/Gear.lua:865` (`UNIT_SPELLCAST_CHANNEL_STOP`); `Gear.lua:866-867` (`UNIT_SPELLCAST_STOP`,
  `UNIT_SPELLCAST_INTERRUPTED`); `OneKeyFishing/Fishing/Bags.lua:56` with `OneKeyFishing/UI/Indicator.lua:276`
  (`UNIT_INVENTORY_CHANGED`); `OneKeyFishing/Catch/Stats.lua:374` (`PLAYER_FLAGS_CHANGED`). Every handler keeps its
  `unit` test. Run `npm test -- unit_events` (passes); an existing fishing, gear or stats test file only if edited
  (one that replaces the event frame or fires these events for another unit)
- [X] T060 [US3] In `OneKeyFishing/UI/Widgets.lua` make `ns.MinimapView` fill and return one reused table; in
  `OneKeyFishing/UI/PoolMapLayer.lua` and `OneKeyFishing/UI/ContestMapLayer.lua` `PlaceMinimap` returns early while the
  inputs are unchanged (the player's `UnitPosition("player")` numbers, the facing when the minimap rotates, the view
  radius, the minimap's width) and touches a texture only when its offset or shown state changes; every rebuild of the
  list (`BuildMinimap` of each file, which paints the textures by their index and hides them with `HideFrom`) and every
  other `HideFrom` on the overlay drops the remembered inputs and the textures' remembered offsets and shown states, so
  the `PlaceMinimap` after it places everything; a pass without a view (`ns.MinimapView` nil) remembers nothing; the
  `rotateMinimap` CVar is read once and kept by `CVAR_UPDATE`; while `UnitPosition("player")` gives nothing no
  remembered answer is trusted and the icons are placed on every tick, as today (constitution IV). Run `npm test --
  minimap_still` (passes); `minimap_offset_test.lua`, `contest_layer_test.lua` only if edited (a test that expects icons
  placed on every tick)
- [X] T061 [US3] In `OneKeyFishing/UI/Indicator.lua`: outside fishing mode the event handlers and those of
  `ACTION_STATE` and `LURE_READY` return before any timer or bag walk; the hidden state is set once at `MODE_CHANGED`.
  Run `npm test -- indicator_idle` (passes); an existing `indicator_*` test only if edited
- [X] T062 [US3] In `OneKeyFishing/Contest/Notices.lua`, `OneKeyFishing/Contest/Progress.lua` and
  `OneKeyFishing/Contest/Schedule.lua`: `Contest.Check` hands its contest also to `private.Accrue` (`Progress.lua:28`)
  and `private.PinIfOwed` (`Notices.lua:207`), which ask `Contest.Current()` themselves today (`Before`, `During` and
  `Schedule` get it already); the second ask after `private.ReadCalendarFor` (`Notices.lua:133`) stays; `Schedule` keeps
  the pending timer's due time and arms a new timer only for an earlier moment; the timer's function clears that due
  time before it calls `Contest.Check`, else no check would ever arm the next timer; with the helper off the check ends
  after the phase, the fishing time, the timer and `private.PinIfOwed`, which stays before the test of
  `Contest.Enabled()` as today (it then only drops the owed pin). Run `npm test -- check_cost` (passes);
  `notices_contest_test.lua`, `notices_held_test.lua`, `ticker_no_clock_test.lua` only if edited (a test that counts
  timers)
- [X] T063 [P] [US3] In `OneKeyFishing/Catch/Receipt.lua` keep a set of the awaited item IDs, built lazily from
  `missing` and every open group's item: the places that change the lists (`GroupFor` at `:115`, a group closed in
  `CheckOpen`, `FinishSnapshot` at `:319`, `ValueWaiting` at `:343`) mark it stale, the set remembers the
  `charDB.receipt` table it was built from (`Stats.ResetAll` of `Catch/Stats.lua:279` replaces that table and must not
  name `Receipt.lua`), and `OnItemData` rebuilds a stale set once before it returns for an ID outside it.
  `Catch/Stats.lua` still works without `Receipt.lua`. Run `npm test -- receipt_awaited` (passes); a `receipt_*` file
  only if edited
- [X] T064 [P] [US3] In `OneKeyFishing/UI/StatsFrame.lua` the data-load handlers (`MarkDirtyForAdvice` of lines
  1086-1089 and the `GET_ITEM_INFO_RECEIVED` handler of line 1092) return while the window is hidden; `Open` /
  `ShowView` draw from scratch as today. Run `npm test -- stats_hidden` (passes)
- [X] T065 [P] [US3] In `OneKeyFishing/Core/Core.lua` `OnSafeError` (line 131) looks the entry up by context and message
  first and takes `debugstack` only for a new entry (`RecordError` then gets the stack or nil). Run `npm test --
  errors_test` (passes)
- [X] T066 [US3] Audit the eight handlers T058 names (FR-023): a handler that already returns after one table lookup for
  an item it does not wait for stays as it is and is listed in `research.md` R9; any other gets the early return (the
  awaited set of its module, or `IsShown()` of its window). The gear page's `Refresh` needs nothing: it returns while
  the page is hidden already (`Settings.lua:418`). Run `npm test -- item_data_idle` (passes)

**Checkpoint**: the idle costs are gone; the baseline of T005 can be measured again (T105).

---

## Phase 6: User Story 4 - Less memory (Priority: P2)

**Goal**: at most 20.0 MB after a login on the author's data, with every number unchanged.

**Independent Test**: the memory after a login is at most 20.0 MB (2.6 MB below 22.6 MB) and every list shows the
same numbers.

### Tests for User Story 4 (write first)

- [X] T067 [P] [US4] Extend `tests/tools/harvest_test.mjs` (contracts/seed-layout.md): `seedText` writes `local P = {
  ... }` before `ns.SeedData` with every different two-number entry once, sorted by the first number, then the second,
  none unused; every `i` entry of a cell and of its parts `q`, `l`, `p` is written `P[n]`; `parseSeed` of the new text
  gives values equal to `parseSeed` of the old text for the same seed (the fixture seed written both ways); a `P[n]` out
  of range, a `P` that is no list of two-number tables, and any other expression are errors with a message;
  `seedProblems` passes a file wholly in the old layout (no `P`, no reference: the committed seed until T074, and the
  existing cases of `harvest_test.mjs:907`, `:1708` and `:1810`, which stay as they are) and reports a mixed file (a `P`
  beside an `i` entry that is no reference), an unused entry and two equal entries; with its option `requireShared` a
  file without `P` is a problem too; a harvest over an old-layout file with unchanged sums rewrites it once with the
  next epoch, and a second harvest leaves it ("Nothing new"): today's comparison of the texts (`harvest.mjs:2288`) gives
  both once the writer and the reader know the layout; the text stays ASCII and under `MAX_SEED_BYTES`. Run `npm test --
  harvest` (fails)
- [X] T068 [P] [US4] Create `tests/catchdb/seed_shared_test.lua`: with a seed whose equal entries are the same table,
  build every view (`CatchDB.QueryMap` and `QueryCells` of each map with each filter kind, `CatchDB.Maps`, `PoolPlaces`,
  `ScanItems`), the catalog's default index, the best places' ranking and the contest map, record a catch on a seed
  place and merge another player's record there; then compare `ns.SeedData` deeply with a fresh load: no value changed.
  The catalog's numbers of ten fixed items equal those from the same seed with separate entry tables. Run `npm test --
  seed_shared` (a guard: the comparison passes only if no code writes into the seed; the test shares the fixture's equal
  entries itself, in Lua, so it needs no tool task)
- [X] T069 [P] [US4] Extend `tests/catchdb/others_index_test.lua` (the entries, research R4 step 3): an entry has
  exactly the fields `cell`, `place`, `src`, `at`; the entries of one record and build share `src = { id, build,
  other = true }`; the entries of one prefix share `at = { prefix, mapID, range }` across records; the views' numbers
  of T011 are unchanged; `UnindexRecord` removes a record's entries from `byKey`, `byPrefix`, `byRecord`. Run
  `npm test -- others_index` (the new part fails)
- [X] T070 [P] [US4] Create `tests/ui/lazy_pages_test.lua` (research R11): after `PLAYER_LOGIN`, where the pages are
  created (`Settings.lua:940`), no settings page has built its content (the widget constructors counted: 0); a page's
  first `OnShow` builds it once and a second show builds nothing; after that first show every checkbox of the page holds
  its saved value though the test fired no `OnShow` of the box itself (in the game a widget made inside its page's
  `OnShow` gets none; for most boxes `Settings.lua:59` is the only place that reads the value today; the others are also
  set by their page's sync); the messages `SETTINGS_CHANGED` of `gearAltClick`, `shareDB`, `shareChannel`,
  `fishingSounds` and `warningSound` with the pages unbuilt raise nothing, and a page built after such a change shows
  the new value; `SettingsUI.OpenShare`, `OpenSounds`, `OpenNotifications` and `OpenTransfer(choice)` on an unbuilt page
  build it first and then act as today; a page added through `SettingsUI.AddPage` by other code is untouched; the
  statistics window opened in the compact view builds no tab's content; selecting a tab builds that page once and none
  of the others; `StatsFrame.Tick` and `Refresh` with an unbuilt tab raise nothing, nor do the messages
  `PRICES_CHANGED`, `AUCTION_STATE` and `SETTINGS_CHANGED` in the compact view (each updates the scan button,
  `UpdateScanButton`); the window first opened on the catalog, the statistics tab unbuilt, has the size it has with that
  tab built, also with a wrapped scan button and after a change that hides it. Run `npm test -- lazy_pages` (fails)
- [X] T071 [P] [US4] Create `tests/catalog/cache_bound_test.lua` (research R13, R16): `CatchDB` keeps the views of the
  five filter keys used last (a sixth drops the one used longest ago, a key asked again counts as used, a dropped key is
  built again with equal numbers); the catalog's `spots` are emptied with their index's rebuild and hold at most
  `SPOT_LISTS = 20` lists (the 21st empties the table first); a place of the catalog index has at most eight fields
  (`mapID`, `item`, `view`, `chance`, `littleData`, `itemCatches`, `order`), a tagged item's place still
  gives its camp bonus's catches and players, the spot rows and groups sort as today, and `Catalog.Places` /
  `Catalog.ItemNumbers` give today's values; the best places' ranking keeps per zone the top items only and
  `BestPlaces.Zones` / `Spots` give today's answers; two views built one after another share no table with each other or
  with a scratch table, and their numbers equal today's (a guard of `BuildView`'s scratch tables). Run `npm test --
  cache_bound` (fails)

### Implementation for User Story 4

- [X] T072 [US4] In `tools/harvest.mjs` write the shared entries (contracts/seed-layout.md): `seedText` collects the
  different `{ catches, pieces }` entries of every cell's `i` and of `i` in `q`, `l`, `p`, writes `local P = { ... }`
  (wrapped to the line length) after `local _, ns = ...`, and `itemParts` writes `[id] = P[n]`; the header comment of
  the written file says how to read `P`; `seedText` is exported (the tests of T067 and the rewrite of T074 call it). Run
  `npm test -- harvest` (the writer's part passes; the reader comes with T073)
- [X] T073 [US4] In `tools/harvest.mjs` read the layout: `parseSeed` (and the harvest's reading of the last seed)
  resolves an index expression `P[n]` to a copy of the entry through `luaValue` with the parsed `P`, and throws for an
  index out of range, a malformed `P` or any other expression; `seedProblems` adds the rules of the contract, with the
  option `requireShared` (off here: the committed seed is still in the old layout, and `npm run check` must pass after
  this task); the tests' Lua loader of the seed needs no change (it runs the file). `tools/check.mjs` needs no rule of
  its own for the file (its data-only rule covers `GameData/` only; the seed goes through `seedProblems` at line 401).
  Run `npm test -- harvest` (passes) and `npm run check`
- [X] T074 [US4] Rewrite `OneKeyFishing/CatchDB/SeedData.lua` in the new layout without new data: a one-time Node
  command (not kept in the repository) reads the file with `parseSeed`, turns every item entry of the cells (`i`, and
  `i` in `q`, `l`, `p`) from the reader's `{ 1: a, 2: b }` back into the array `[a, b]` the writer takes, and writes
  `seedText` of it with the same epoch and date. It imports the module and never runs it as a program: `npm run harvest`
  is a harvest. Before the writer of T072 is used, the same command with the writer of `HEAD` must give the committed
  file character for character (it does for epoch 26, checked on 2026-12-30); then `parseSeed` of the old file (`git
  show HEAD:OneKeyFishing/CatchDB/SeedData.lua`) and of the new one must be deeply equal, and the command prints the
  number of references `P[n]` and of entries of `P`: their difference is the tables saved and is at least 14,000
  (FR-024; 16,011 and 1,793, so 14,218, for epoch 26); note it in `research.md` R5. No harvest runs here: it would take
  in new data, and SC-007 compares the same data; the next release's harvest adds the new data as always; switch
  `requireShared` on in `tools/check.mjs` (from here on a seed without `P` fails the check); add `-- VERIFY(V132): the
  game's Lua 5.1 loads SeedData.lua with its shared entries` at `Seed()` in `OneKeyFishing/CatchDB/CatchDB.lua` and
  create `specs/044-performance/verification.md` with its row. Run `npm test -- seed_shared` and `npm run check`
- [X] T075 [US4] Fix every write into a seed table that T068 finds (a view or a merge must copy an entry before
  changing it); if none is found, note it in `research.md` R5. Run `npm test -- seed_shared` (passes)
- [X] T076 [US4] In `OneKeyFishing/CatchDB/Index.lua` make an entry `{ cell, place, src, at }` (one `src` per record and
  build, one `at` per prefix, kept in two small lookup tables of the index) and change the readers: `Index.lua:90`
  (`entry.at.prefix`), `CatchDB/Events.lua:113` (`entry.at.mapID`), `CatchDB/Views.lua:388-389` (`entry.src.build`,
  `AddCell(sum, entry.cell, entry.src, entry.at.range)`), `:546` and `:555` (`entry.src.id`), `:542`
  (`entry.src.build`), `:1195-1196` (`entry.at.mapID`), `:1258` and `:1300` (`entry.src.build`, `entry.src.id`); then
  `grep -rnE "entry\.(id|build|mapID|range|prefix|other)\b" OneKeyFishing` finds no reader of the old fields on an
  others entry (the seed's and the own index's entries keep their shape, and `Views.lua:532` is `WeightFactors`' own
  list item `{ id, c }`, not an index entry: check each hit). Run `npm test -- others_index` (passes); the existing test
  files that build or read an others entry by hand (`grep -rnE "byRecord|byPrefix|byKey" tests/`) are edited for the new
  fields and run
- [X] T077 [US4] In `OneKeyFishing/Catalog/Catalog.lua` cut a place to the eight fields of data-model.md: `catches` and
  `players` go (their readers, `Catalog.Places` at `:448`, `SortedItems`, `Catalog.BestChance` at `:338`, whose
  `players` the Rarity order of Best catches reads, and the tooltip lines, ask `Catalog.ItemNumbers(place.item,
  place.view)`, which gives the camp bonus's numbers for a tagged item, never the view's alone) and `bonus` goes (read
  as `place.item.bonus`); `itemCatches` and `order` stay, because `PlaceBefore` also sorts the spot rows and groups
  (`:486`, `:580`), which have no `item` or `mapID`; empty `spots` with the index's rebuild and keep at most `SPOT_LISTS
  = 20` lists (emptied when full). Run `npm test -- cache_bound` (the catalog's part passes) and `index_patch` (passes);
  an existing catalog test that reads `place.catches`, `place.players` or `place.bonus` of an index place is edited and
  run
- [X] T078 [US4] In `OneKeyFishing/CatchDB/Views.lua` (research R13): `BuildView` computes the weight factors over `tc`
  once and fills module scratch tables (cleared, not re-made) for its two item passes, while the tables a view returns
  stay new; `mapCache` (the local of `CatchDB/CatchDB.lua:80`, keyed `"<kind>|<mapID>|<filter>"`, read at
  `Views.lua:934` and filled at `:937`) keeps the views of the five filter keys used last: a sixth key drops every entry
  of the key used longest ago (`CatchDB` knows no default filter; the catalog's default is asked at every tooltip, so it
  stays among the five). Run `npm test -- cache_bound` (the views' part passes)
- [X] T079 [P] [US4] In `OneKeyFishing/Catalog/BestPlaces.lua` keep per zone of a ranking the top items only: `Compute`
  (`:340-347`) drops `zone.items` once `Numbers` gave `top` (nothing reads a zone's `items`); `Numbers` itself still
  returns `items`, which `BestPlaces.Spots` (`:532`) and `SumSpots` (`:488`) read for the spot rows. Run `npm test --
  cache_bound` (the ranking's part passes; the whole file once T077 and T078 are done); `best_places_ranking_test.lua`
  only if edited (a test that reads a zone's per-item table)
- [X] T080 [US4] In `OneKeyFishing/UI/Settings.lua` (research R11) split each of `CreateMainPage`, `CreateGearPage`,
  `CreateSharePage`, `CreateNotificationsPage`, `CreateSoundPage` and `CreateAuctionPage` into the frame created and
  registered at `PLAYER_LOGIN`, as today (`:940-968`), and a `Build` its first `OnShow` runs once, before the page's own
  fill; a widget that fills itself only in its own `OnShow` is filled at creation too (`CreateCheckbox`, `:56-60`, calls
  `SetChecked(getValue())` when it makes the box and keeps its `OnShow`: a box made inside its page's `OnShow` is
  created shown and gets no `OnShow` of its own, the reason the pages start hidden, `:945`); everything else a
  `Create*Page` does today moves into its `Build` too, above all its `ns.On` and `ns.RegisterEvent` calls and
  `ns.FollowCatchCounts`: three `SETTINGS_CHANGED` handlers write widgets without asking whether the page is shown
  (`:468-473`, `:552-556`, `:769-773`) and would fail on an unbuilt page, which needs no message because `Build` reads
  the values as they are; `SettingsUI.Open*`, the only functions other modules call on these pages, build first;
  `SettingsUI.AddPage` is unchanged; add `-- VERIFY(V133): a settings page built at its first show appears complete,
  also when a command opens it` at the shared build helper and its row in `specs/044-performance/verification.md`. Run
  `npm test -- lazy_pages` (the part of these pages passes); every existing test that reads a settings page is read
  (`grep -rln "settings_pages" tests`: `tests/fishing/new_files_missing_test.lua` and, in `tests/ui`, `settings_main`,
  `gear_page`, `gear_page_fallback`, `shared_page`, `shared_page_nochannel`, `sound_page`, `notifications_page`,
  `notifications_pools`, `auction_page`, `scan_buttons`, `item_links`, `minimap_tooltip`, `toast_place`,
  `extension_points`): one that reads a page's widgets shows the page first, also one that only asserts a widget is
  absent (`shared_page_nochannel_test.lua` would pass on an unbuilt page while checking nothing); the edited files are
  run
- [X] T081 [P] [US4] The same in `OneKeyFishing/UI/TransferPage.lua` (`CreatePage`; `SettingsUI.OpenTransfer(choice)`
  builds, then shows the choice) and `OneKeyFishing/UI/ContestSettings.lua` (`CreatePage`), their messages and events
  moved into `Build` as well. Run `npm test -- lazy_pages` (the part of these pages passes);
  `import_export_page_test.lua` and `extravaganza_page_test.lua` are edited to show the page first where they read its
  widgets, and run
- [X] T082 [US4] In `OneKeyFishing/UI/StatsFrame.lua` `Create` builds the frame, the compact view, the tab bar and the
  statistics page's empty, hidden frame with its four bottom buttons (the three left ones and `f.scan`): the window's
  width (`f.fullWidth`, `f.scanWraps`) and height (`LayoutButtons`) come from them on every tab, and `UpdateScanButton`
  asks for `f.scan` in every view; each tab's content (the statistics' texts, table and lists, "What can be caught
  here", the catalog, the best places) is built by one `Page(name)` when first selected; `SelectTab` builds the selected
  page only, and its loop, `ShowView`'s, `Refresh`, `Tick` and `TickStatistics` pass over an unbuilt one;
  `UI/StatsCompact.lua` needs nothing of an unbuilt tab. Run `npm test -- lazy_pages` (passes); the existing UI tests
  that read a tab's page or widgets without selecting the tab (`grep -rnE "herePage|catalogPage|bestPage|statsPage"
  tests`: the `here_*`, `catalog_*` and `best_*` files and others) are edited and run, among them
  `filter_rows_fit_test.lua` (`:148` shows `herePage` by hand: it selects the tab first) and
  `stats_compact_fold_test.lua` (`:61` walks the four pages with `ipairs`, which ends at the first unbuilt one: each
  page is asked by its name, unbuilt or hidden)
- [X] T083 [US4] Hand the memory measurement to the author (`docs/checklists/performance.md`, the two memory commands
  of the research's section 7), one step per message: after a `/reload`, then after a forced collection (the
  measuring command's own, never the addon's). Record the numbers in the checklist
- [X] T084 [US4] Not taken: the author accepted the measured memory on 2027-01-02. Only if T083 reads above 20.0 MB: take from the reserve of research R16 in its order, each step with
  its test and a new measurement: the index entries as arrays (0.27 MB); `absorbed` and `proofs` in one flat table (0.3
  MB; the tests that build `absorbed` by hand change). If the number is still above the target after the two, the author
  decides whether the target or the scope moves; record the decision in `research.md` R16 and the spec's SC-005

**Checkpoint**: the seed shares its entries, the index and the catalog are lighter, the windows are built on demand.

---

## Phase 7: User Story 5 - The numbers can be read (Priority: P3)

**Goal**: `/okf debug` shows what the background work cost and what the login checked.

**Independent Test**: after a login and some fishing the report names the jobs with their work and longest chunk and
the records and links checked at this login.

- [X] T085 [P] [US5] Extend `tests/core/report_sections_test.lua`: the report has the section "Background work" with the
  lines of `ns.Work.Describe()` (a job that never ran has no line; the frames over the limit; `not measured` without a
  clock; the line of the longest event); the section holds digits, the names of jobs and of game events and the fixed
  words only (no player name, no item name). Run `npm test -- report_sections` (the new part fails)
- [X] T086 [P] [US5] Extend `tests/exchange/share/seed_check_job_test.lua`: `Share.Describe()` (the exchange's English
  lines of `/okf debug`) carries `seed check at this login: <n> records, <n> links, <ms> ms a link; marks held <n>`;
  `Share.PrintStatus` (`/okf share`, every line localized) prints the same lines as before; on a second login with
  nothing changed `0 records, 0 links, not measured; marks held <n>`; the ms of a link is the job's work divided by its
  links. Run `npm test -- seed_check_job` (the new part fails)
- [X] T087 [P] [US5] Create `tests/core/event_cost_test.lua` (FR-031): the event dispatch of `Core/Core.lua` keeps the
  longest dispatch of one event this session (the event's name and its ms by `debugprofilestop`, all its handlers
  together) with two clock reads an event and no table made; a shorter event does not replace it; without a clock
  nothing is kept; `ns.Work.Describe()` ends with `longest event: <EVENT> <ms> ms`, and has no such line without a
  clock. Run `npm test -- event_cost` (fails)
- [X] T088 [US5] In `OneKeyFishing/Core/Core.lua` measure each event's dispatch in the event frame's `OnEvent` (two
  `debugprofilestop` reads, the longest kept as a name and a number) and add its line to `ns.Work.Describe()`. Run
  `npm test -- event_cost`, `work_test` (pass)
- [X] T089 [US5] In `OneKeyFishing/Core/Debug.lua` add the section "Background work" from `ns.Work.Describe()` in
  `BuildReport` (English, not localized). Run `npm test -- report_sections` (passes)
- [X] T090 [US5] In `OneKeyFishing/Exchange/ShareGame.lua` add the seed check's line to `Share.Describe` only
  (`Share.PrintStatus` is localized and gains nothing: no new visible text) from the counts of T018 and
  `ns.Work.Numbers("seed check")`. Run `npm test -- seed_check_job` (passes)
- [X] T091 [US5] Update `OneKeyFishing/README.md` where it describes `/okf debug` (the background work and the seed
  check lines) and add one line under `[Unreleased]` in `CHANGELOG.md` (the addon is lighter: what a player may notice,
  in plain words); run `npm run check`

**Checkpoint**: the author reads SC-001 and the longest chunks from the report (SC-010).

---

## Phase 8: Polish & Cross-Cutting Concerns

- [X] T092 [P] Update `docs/architecture/core.md`: `ns.Work` (the functions, the rules of the driver and of a job, the
  table of jobs), the saved field `shared.checked` in the list of saved fields, the bag walk by ID, the error path's
  lookup before the stack, `ns.ErrorsVersion`, the unit events registered for the player
- [X] T093 [P] Update `docs/architecture/exchange.md` (the checked mark and who writes it; the seed check, the merge,
  the import and the export as jobs through `env.work`; the own record encoded on demand with the three-quarters rule;
  the encode cache; the seed check's line of the report) and `docs/architecture/catch-db.md` (the proof gap and the mark
  build as jobs; the others index's entry and its background build; `PoolPlaces` by prefix; the report's key;
  `mapCache`'s bound; the seed's shared entries and the rule that no code writes into `ns.SeedData`)
- [X] T094 [P] Update `docs/architecture/pools.md` (the spot cache dropped by map, the catch that only confirms, `icon`
  on a spot, the poll's kept answer), `docs/architecture/catalog.md` (`byMap`, the patch of one map, the tooltip's
  refresh by the job `catalog`, the login index only with `tooltipChances`, a place's eight fields, the jobs),
  `docs/architecture/ui.md` (the minimap overlays placed on a change, canvases drawn when shown, the lazy settings pages
  and statistics tabs, the indicator's update once a frame), `docs/architecture/contest.md` (the contest worked out once
  a check, the timer's due time, the calendar only with the helper on or its window opened) and
  `docs/architecture/fishing-mode.md` (`Bags.FindContainer` by ID, `PreClick`'s attributes)
- [X] T095 [P] Update `CLAUDE.md`: the `Core/Core.lua` row gains `ns.Work` (the shared frame limit of background work);
  cross-module rules: "Background work that is spread over frames runs as a job of `ns.Work` (the exchange's node
  through `env.work`); no module keeps a `C_Timer.After(0)` chain or a frame budget of its own", "No code writes into a
  table of `ns.SeedData`: equal entries of the seed are one table (spec 044)", "`shared.checked` is written only by the
  store of `Exchange/Share.lua` and never leaves the client"; the message `POOLS_CHANGED`: a catch that only confirms an
  own point already caught at twice sends none; 044 in the list of features with a `verification.md`
- [X] T096 [P] Update `docs/development.md` (`npm run harvest`: the seed's layout with `P`, the reader, the check's
  rules; the tests count calls and do not time) and the header comment of `tools/harvest.mjs`; add the layout note to
  `specs/002-local-catch-db/contracts/seed-data.md` as a pointer to `specs/044-performance/contracts/seed-layout.md`
- [X] T097 [P] Update `docs/forever-api.md` with the facts of the research confirmed in game: `C_AddOnProfiler` and
  its metrics, the counters running since the login and not reset by a `/reload` (2026-12-30),
  `C_Container.GetContainerItemID`, and after the checklist the results of V132 and V133
- [X] T098 [P] Complete `specs/044-performance/verification.md` (created by T074, V133 added by T080): both rows with
  their full text (what, where, how to check, what happens if it is wrong; research R17)
- [X] T099 [P] Complete `docs/checklists/performance.md` with the part "After the build" (the table of quickstart.md:
  SC-001 to SC-010, V132, V133, the minimap icons of a player who stands still, the six unit events, the calendar opened
  by the contest window with the helper off, `GetContainerItemID`), each step with its reference and `Noted: ____`;
  every chat command counted with a tool, at most 255 characters
- [X] T100 [P] `docs/ROADMAP.md`: "A lighter addon" goes, in the commit of the feature (definition of done);
  `docs/tech-debt.md`: remove the items this change fixed, if any is listed; `docs/research/performance-research.md`:
  the status line says what was built and what stayed out of scope
- [X] T101 Audit the diff with grep: no job with a budget of its own (`PROOF_BUDGET_MS`, `WithinBudget`, a `Clock()`
  comparison with a budget in `Catalog/`, such as `STEP_MS`; the reads that measure a step for `Catalog.Describe` stay);
  no `C_Timer.After(0` or `env.after(0` continuation outside `ns.Work` beyond the one-shot defers and the two request
  pacers of T027 and the one defer this spec adds (`Indicator.Update`'s once-a-frame update); no job's step touches a
  frame or a protected call; no `collectgarbage` call that collects; no reader of an old index field (T076's grep); no
  file of another folder reads a `<Module>.private`; no Lua 5.1/5.3 difference in the new code (`unpack`, `//`, integer
  division, `table.unpack`, `#` on a table with holes, `tostring` of nothing); `ns.Work` names no module
- [X] T102 Dead code and duplicates check over the diff (the old chains' leftovers, constants no longer read, a second
  copy of the bag walk or of the mark string's builder; `CHAIN_CHUNK` beside `PROOF_CHUNK` is meant: two folders)
- [X] T103 Review rounds by the review-fix loop (real holes only; blocker, high, medium and real lows fixed in the loop;
  each fix with a test that fails without it; a review never runs the full suite); no commit yet (the full run of T104
  comes first)
- [X] T104 `npm run check`, then `npm test`, once, alone, after the final review round; compare with T002 (the new test
  files added; V132 and V133 the only new `VERIFY` markers). One commit after this run passes, only when the author asks
  (constitution V: the full run MUST pass before every commit)
- [X] T105 Hand `docs/checklists/performance.md` "After the build" to the author, one step per message (a `/reload`
  loads the changed seed file: no file was added); record each result in the checklist, `verification.md` and
  `docs/forever-api.md`; remove a marker only after the author's confirmation or acceptance (an edit of the addon: the
  rule for code changed after T104 holds)
- [X] T106 From the author's `/okf debug` of T105: for a job whose longest chunk is above 3 ms, lower its chunk size
  (the records, IDs or links per chunk) or cut its chunk (one map's view), with the count test adjusted and run (then
  the rule for code changed after T104: `npm run check` and, before the commit, a new full `npm test`, alone); note a
  chunk that cannot be cut in `docs/architecture/core.md`. Built and measured 2027-01-02 (`catalog` 6.18 ms, `pool knowledge` 1.42 ms after it): the report had `catalog`
  at 36.72 ms and `pool knowledge` at 14.18 ms; one map's sum is cut (`CatchDB.WalkMap` / `StepWalk`), 10 records a chunk
  for the pools; the list from a sum (`BuildView`, about a sixth of the map's work on the author's data) stays one chunk
- [X] T107 Compare the measured numbers with SC-001 to SC-006 and write them into `spec.md`'s "What is known" as the
  result (before and after); a target that is missed goes to the author as a decision, with the report's lines that
  explain it
- [ ] T108 After the checks: the author decides the release ([docs/publishing.md](../../docs/publishing.md))

---

## Dependencies & Execution Order

- **Setup** first; T005 (the baseline in game) before any addon code. T003 and T004 may run together.
- **Phase 2** (T006, T007) before US1, US2 and US5. US4's windows and seed do not need the driver.
- **US1** needs Phase 2. Inside it: T017 before T018 and T020; T018 before T019 (the environment's `work`); T022
  before T023 (the shared key helper).
- **US2** needs Phase 2. T039 after T021 (the same file, and the gap starts when the marks job ends); T046 after T024;
  T049 after T017; T050 after T049; T041 before T042.
- **US3** comes after the tasks of US1 and US2 it builds on: T053 extends the file of T036 and T054 that of T016; T054
  and T062 need the kept answer of T042; T059 after T040 and T041 (`Action.lua`, `Bags.lua`, `Indicator.lua`); T060
  after T045; T061 after T041. T051, T052, T055-T058 and T063-T065 need nothing but Setup. T066 after T063-T065 and
  before the US4 tasks on the files it may touch.
- **US4**: T072 before T073 before T074 before T075; T076 after T022; T077 after T046; T078 after T047; T079 after T025;
  T082 after T064; T083 after T074-T082; T084 only by T083's result.
- **US5** needs Phase 2 and T018 (the counts of the seed check).
- **Polish** after the stories it describes; T101-T104 after all stories; T105-T108 last.
- Shared files are edited in task order, never side by side, whatever the phase and also where a task is marked [P] in
  its own phase (one exception to the order, not to "side by side": with US5 built early, Implementation Strategy 3,
  T088 comes before T048 and T065, which edit other functions of `Core/Core.lua`); a file named "only if edited" counts:
  `Core/Core.lua` (T007, T048, T065, T088); `Core/Data.lua` (T020, T040); `Fishing/Action.lua` and `Fishing/Bags.lua`
  (T040, T059); `Fishing/Gear.lua` (T059, T066); `CatchDB/CatchDB.lua` (T021, T039, T048, T074, T078);
  `CatchDB/Index.lua` (T022, T076); `CatchDB/Views.lua` (T047, T075, T076, T078); `Exchange/Share.lua` (T017, T018,
  T020, T049); `Exchange/ShareProtocol.lua` (T019, T020, T049); `Exchange/ShareTransfer.lua` (T020, T049);
  `Exchange/ShareGame.lua` (T018, T090); `Catalog/Catalog.lua` (T024, T046, T066, T077); `Catalog/BestPlaces.lua` (T025,
  T066, T079); `UI/Settings.lua` (T066, T080); `UI/Widgets.lua` (T060, T066); `Contest/Schedule.lua` (T026, T042, T062);
  `UI/Indicator.lua` (T041, T059, T061); `UI/PoolMapLayer.lua`, `UI/ContestMapLayer.lua` (T045, T060);
  `UI/StatsFrame.lua` (T064, T082); `UI/ContestWindow.lua` (T026, T066); `tools/harvest.mjs` (T072, T073, T096);
  `docs/checklists/performance.md` (T004, T005, T083, T099, T105); `verification.md` (T074, T080, T098, T105); the test
  files `proof_gap_test.lua` (T012, T028), `others_index_test.lua` (T011, T069), `indicator_idle_test.lua` (T036, T053),
  `check_cost_test.lua` (T016, T054), `seed_check_job_test.lua` (T009, T086), `budget_test.lua` (T018, T019, T020),
  `proof_chain_test.lua` (T019, T021), `protocol_test.lua` (T019, T050), `tests/catalog/index_test.lua` (T024, T046,
  T077), `best_places_ranking_test.lua` (T025, T079); the stubs of `tests/wow.lua` (T031, T052).

### Parallel opportunities

Building side by side only: the test runs are taken one after another.

- Setup: T003 beside T004.
- US1 tests T008-T016 together (nine files); then T024-T026 beside the exchange's T017-T020 and beside T021-T023 (T021
  edits `proof_chain_test.lua` only after T019).
- US2 tests T028-T038 together; then five lines of work side by side: the chain (T039, T048), the key and the indicator
  (T040-T042), the pools and the maps (T043-T045), the catalog and the views (T046, T047), the exchange (T049, T050).
- US3 tests T051-T058 together; T063, T064, T065 beside T059-T062; T066 last.
- US4 tests T067-T071 together; the tools (T072, T073) beside the index and the lists (T076-T079) and beside the windows
  (T080-T082); T074 and T075 before T076 and T078 (`CatchDB.lua`, `Views.lua`).
- Of US3 beside US1 or US2: T051, T052, T055-T058, T063, T064; the others wait as listed above.
- Documents T092-T100 together.

### Parallel example: User Story 1

```text
T008 checked_mark   T009 seed_check_job   T010 merge_chunks   T011 others_index   T012 proof_gap (marks)
T013 catchdb/jobs   T014 catalog/jobs     T015 login_index    T016 check_cost (calendar)
then: T017 the mark -> T018 the check as a job -> T019 the merge -> T020 import and export
      beside them: T021 marks and areas -> T022 the index -> T023 pool knowledge
      beside them: T024 catalog, T025 best places, T026 calendar
last: T027 the grep for chains left
```

## Implementation Strategy

1. **Before code**: the branch, the baseline in game (T001-T005). Without the baseline SC-006 cannot be judged.
2. **MVP = Phases 2 and 3 (US1)**: the driver and the checked mark remove the largest measured cost (8,016 links, 2.5 s
   at every login). It can be released alone: its commit then follows its own full `npm test` run (constitution V) and
   carries its documents (definition of done): the CHANGELOG line of T091 and the parts of T092 to T095 that describe
   what it built (`ns.Work`, `shared.checked`, the jobs, the background build of the others index, the login index, the
   calendar; `CLAUDE.md` with its first and third rule). The same holds for every other story committed on its own; the
   ROADMAP entry stays until the last one.
3. **US5 early, if wanted**: T085, T087, T088 and T089 need only Phase 2, T086 and T090 need T018; building them
   right after US1 lets the author read every later step's cost from `/okf debug` instead of typed commands.
4. **US2**: the fishing hitches (the proof gap first: it is the once-a-minute frame over 10 ms).
5. **US3**: small, safe returns, after the tasks of US1 and US2 it builds on (see the dependencies).
6. **US4**: the seed's layout first (the largest saving, 1.3 MB, and the one that needs V132), then the lighter entries
   and the lazy windows, then the measurement and, only if needed, the reserve.
7. **Polish**: documents, the checklist, the review loop, one full test run, one commit when the author asks, then the
   author's checks in game, one per message. `npm run build` refuses open `VERIFY` markers: V132 and V133 are
   checked or accepted first, or the author forces the build.
