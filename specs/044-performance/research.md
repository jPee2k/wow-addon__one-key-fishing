# Research: A Lighter Addon (Performance)

Phase 0 of [plan.md](plan.md). The findings (A1 ... X5), the measurements and the sources are in
[docs/research/performance-research.md](../../docs/research/performance-research.md); this file holds the decisions the
plan rests on. Each was checked against the code of 1.12.0 on 2026-12-30.

## R1. One shared frame limit: `ns.Work` in `Core/Core.lua`

**Decision**: a small scheduler in the core. A background job is a named step function that does one small chunk and
returns true while more is left. One driver (a `C_Timer.After(0)` chain that exists only while a job is active) runs
the active jobs in turn, chunk by chunk, until `FRAME_MS = 3` of the frame are spent by `debugprofilestop`; the next
frame starts with the job after the last one served. Every chunk runs through `ns.Safe`; a job that raises an error is
ended and recorded. Per job the driver keeps the runs, the chunks, the work in ms and the longest chunk, for the state
report (R14). Without a clock (the tests) each active job gets one chunk a frame.

**Rationale**: today eight chains (`C_Timer.After(0)` each) hold their own budget: 3 ms the catalog, 3 ms the best
places, 4 ms the chain walks, none the mark build, a record count the pool knowledge, an ID count the area walk; due
together they add up (X5). A driver gives one limit, a fair turn (a long check cannot hold back a merge) and the numbers
of FR-031 in one place. It lives in `Core/Core.lua`, beside `ns.Safe`, so the feature adds no file: an update then
works after a `/reload` (a new file is loaded only after a game restart).

**Alternatives considered**: a shared ledger that the existing chains ask ("how much of this frame is left") was less
code to move, but the chain scheduled first would take the whole share every frame until it ends: the first login after
this update walks 8,016 links, and merges would wait behind it. A lower limit in a fight was left out: nothing does it
today, and 3 ms is below what one chain takes now.

## R2. The checked mark of a stored record (L4)

**Decision**: `db.shared.checked[unit] = "<seq>:<proof>:<held seq>:<held proof>"`, written when the walk of
`Store.CheckSeedChains` ends with "ok" for that record and the store still holds it (a merge may have replaced it during
the walk, and the newer version's mark must stay). `Store.SeedChainWork` leaves out a record whose mark equals the
string built from the record and the seed's version now; `pendingChains` is then never set for it. A merge or an import
that stores a newer version of a unit whose chain was just walked down to the stored version (`Store.HeldFor` gave the
stored record, not pending, and that record's mark is current, or it gave the seed's version) writes the mark of the
new version, since it continues a checked one. `Store.CleanUp` drops the marks of units no longer stored, and a mark
that is no string. The check itself becomes a job of R1, one `PROOF_CHUNK` a chunk.

**Rationale**: the walk proves one thing, that this proof at this seq steps down to the seed's proof at the seed's seq.
All four values are in the mark, so a new seed version, a newer record or an edit of either makes the mark differ and
the walk runs again with today's outcome (FR-007). A mark is written per record, so a check cut short keeps what it
finished (FR-008). The author's data: 180 records, 8,016 links, about 2.5 s, once after the update and then only for
what a release changes.

**Alternatives considered**: a mark inside the record (`record.checked`) would travel to peers unless every sending
path dropped it, and `CheckRecord` knows the record's fields. A mark by the seed's epoch alone would walk everything
again at each release, though a release changes few units. Trust: whoever can write the mark can write the record, and
a peer checks what it receives for itself (the spec's assumption).

## R3. The own record's proof (F1) and the marks (L3)

**Decision**: a session table of the links between two marks: `gap = { mark = m, links = { [seq] = link } }`, filled by
a job of R1 from `chain.marks[m]` down (63 steps, `CHAIN_CHUNK` a chunk: `CatchDB`'s own constant, 4 like the exchange's
`PROOF_CHUNK`, which it cannot read). `ProofFor` answers from it; while the gap of the asked seq is not filled yet it
walks as today, so a proof is never wrong or late. The gap held is always the one of the next seq: the job starts when
the marks are ready (login, end of the mark build), and again at the bump onto a mark, for the gap above it (the mark's
own proof is the mark itself). So the first bump into a gap, the longest walk of all, finds it filled, a minute
(`SEQ_INTERVAL`) later as a rule. The mark build becomes a job too: its
position and link inside a gap are session state, bound to the chain they belong to (a new chain starts from its top), a
mark is saved when its gap is done, so a logout loses at most 63 steps. Its last part is the walk to the own record's
proof when it has none (up to 64 steps, which today run in one frame after the last mark); a login with every mark and
no own proof (a logout between the two) starts the job for that part alone. It does not wait for the gap's job, so the
mark build is complete without it. The `repeat until BuildMarkStep` of a roll
before the marks were ready stays (rare, and the kept record needs its proof at once).

**Rationale**: a bump walks `mark - seq` steps, 32 on average and 63 at worst at 0.33 ms, in the frame of the loot,
about once a minute; 2,016 steps per gap of 64 bumps. Filled once, a bump is a lookup and a gap costs 63 steps in the
background. Memory: 63 strings of 16 characters.

**Alternatives considered**: saving every link (4,096 strings, 170 KB of saved data for nothing a session needs);
walking the bump itself in the background (the proof would lag behind the seq, and `FlushSeq` before a send needs it at
once).

## R4. The index of other players' records (L2)

**Decision**: three changes in `CatchDB/Index.lua`. (1) The pool knowledge's walk at `PLAYER_LOGIN` reads the keys of
`shared.records` with the index's own rule (`CountedUnit`, `Share.IsImported` with sharing off) instead of asking for
the index. (2) The index is built by a job of R1 after the login, a number of records a chunk; `Others()` called before
it is done finishes it at once, so every reader still gets complete numbers (FR-011). The walk's place is kept on the
index table: a switch of sharing drops the table, and the walk starts again with the new one. (3) An entry holds four
fields, `{ cell, place, src, at }`: `src = { id, build, other = true }` is one table per record and build, `at = {
prefix, mapID, range }` one per prefix. The twelve reading sites change from `entry.id` to `entry.src.id` and so on.

**Rationale**: eight fields are a table of 384 bytes, four are 224; the author's 3,090 cells save 0.5 MB, the store at
its limit 3.2 MB. The first reader after a login is the default catalog index 10 s later; by then a build of 10 to
15 ms has long ended in the background.

**Alternatives considered**: entries as arrays (128 bytes) save 0.27 MB more for the author but turn every read into a
number index; kept in reserve (R16). No index at all (walking the records per query) would move the cost into every
view.

## R5. The bundled database's layout (L1)

**Decision**: step (b) by sharing, not by a new shape. Of the seed's 16,011 two-number entries (`{ catches, pieces }`
in `i` and in the parts `q`, `l`, `p`) only 1,793 are different. The harvest writes them once, `local P = { { 1, 1 },
{ 1, 2 }, ... }` at the top of `SeedData.lua`, and every cell refers to one: `[3820] = P[17]`. Every reader gets the
same table shape as today. The tools' Lua reader (`tools/harvest.mjs`: `parseSeed`, `seedProblems`, the harvest's own
input) learns to resolve `P[n]`. A test proves that no code writes into a seed table (R15).

Step (a), `absorbed` and `proofs` in one flat table, is **not** done: measured again it saves 0.3 MB, not 0.5 (the flat
keys are 3,542 new strings), and the `absorbed` table in today's shape is an argument of the exchange's functions that
77 test files build by hand.

**Built** (2026-12-30): the seed of epoch 26 in the new layout has 16,011 references to 1,793 entries, 14,218 tables
less; the file went from 831,825 to 797,495 bytes, its values deeply equal. No code was found that writes into a seed
table (the audit of T068; `seed_shared_test.lua` guards it).

**Rationale**: 14,218 tables and about 1.3 MB less for every player, the largest single saving, with no reader
changed. The seed is read-only by design, which the sharing now relies on.

**Alternatives considered**: flat arrays `{ id, n, id, n }` (the research's step b) need a second code path wherever a
cell's items are read, since own and received records keep the nested shape; one number per entry (`catches * 2^20 +
pieces`) the same. Compressed text per map is out of scope by the author's decision.

## R6. The fishing key's bag walk (F2)

**Decision**: `ns.ForEachBagItem` gains a sibling that asks `C_Container.GetContainerItemID(bag, slot)` first and
fetches the info table only for an ID the caller's test accepts; `Bags.FindContainer` uses it with `IsFishedContainer`.
`IsOpenable` already refuses every other ID first, so the answer is the same in every case. `Indicator.Update` runs at
most once a frame for the game's events and the messages `ACTION_STATE` and `LURE_READY` (a flag and one
`C_Timer.After(0)`; the mode's and a setting's switch update at once), and `PreClick` sets an attribute only when its
value differs. Nothing is remembered between presses.

**Rationale**: a walk made a table per occupied slot, six to eight times a cast; now it makes one for a container in
the bags and none otherwise, and FR-004 holds without any question of a stale answer.

**Alternatives considered**: a remembered answer until the bags change removes the walk itself, but a missed event
would leave a container unopened or open the wrong slot; the gain over the ID test is small.

## R7. The pool spots (F3) and the map layers (A1, A4 of the UI audit)

**Decision**:

- The spot cache is dropped by map and no longer compared with the stamp. `P.Changed(mapID)` drops the cached spots of
  that map only (all maps when called without one: the shared tables, a learned name), moves the stamp and sends
  `POOLS_CHANGED`; `P.MarkPoint` calls it with its map (and with every map that lost a point to the limit of own
  points). When the catch only raised `n` on an own point that already was on a known spot and already had two catches,
  with no new kind, it moves the stamp alone: no list is dropped and no message sent (with one catch only the point may
  be in no list, when its spot went away since, and the second catch must make it one). An empty answer of the game, a
  map's size or an icon, is not kept. The one stamp so moves wherever it moves today, and the record's knowledge `k`
  (the learned names and the points' `n`) follows it as before.
- `Pools.Spots` reads the map's size once and compares numbers (`dx * width`, `dy * height`) instead of calling
  `P.Yards` per pair; `Blocked` and the nearest-spot search make no table per comparison.
- The minimap overlays (pools and the contest's areas) place their icons only when the inputs changed: the player's
  position by `UnitPosition("player")` (numbers, no table; while it gives nothing, as in an instance, the icons are
  placed on every tick as today), the facing when the minimap rotates (the CVar read once and kept by `CVAR_UPDATE`),
  the view radius and the minimap's width. The view is one reused table; a texture is touched only when its offset or
  its shown state changes. A rebuilt list (a catch, another map, the layer switched) drops everything remembered, since
  the rebuild paints the textures by index and hides them: a player who stands still, as one who fishes does, sees the
  new icons at once.
- A layer's refresh draws a map canvas only while that map is visible. A hidden map needs no mark: the client calls
  every data provider's `RefreshAllData` when the map is shown (`MapCanvasMixin:OnShow`, `Blizzard_MapCanvas.lua:96-103`
  of the client export), and the providers draw there already. The icon of a spot is kept with the spot list (one lookup
  per spot list, not per draw). The contest layer listens to its own settings keys only.

**Rationale**: the rebuild in Stranglethorn Vale was up to 10,000 game calls at every Tastyfish catch; the overlay
about 2,900 spot passes a second for a player who stands still.

**Alternatives considered**: a grid over the spots to find the near ones; not needed once a still player costs nothing
and a moving one pays 144 number comparisons.

## R8. After a catch: the catalog (A3, F4)

**Decision**: the catalog index keeps, beside `items`, the places per map (`byMap[mapID]`). `Freshen` with changed maps
replaces only those maps' places in the item lists and re-sorts only the lists that changed; the version bump stays.
`Catalog.TooltipLines` reads the index as it is and, when a stamp moved, starts the job `catalog` over the changed maps,
so a tooltip never waits and up to four map views do not meet in one frame outside the limit of R1 (the lines may be
those from before the catch until the job ended, one frame for one map, as the function's comment already allows). A
window's read stays complete at once for up to `SYNC_MAPS` changed maps, as today: it finishes such a refresh when it
finds it waiting. `CatchDB.Maps`, which `Freshen` asks, keeps its list per `filter.source` until the stamp version moves
(it depends on nothing else of the filter). A place keeps eight fields (R16): `catches`, `players` and `bonus` go, read
through `Catalog.ItemNumbers` and `place.item`; `itemCatches` and `order` stay for `PlaceBefore`, which also sorts spot
rows; a ninth field would put the table in the size class of today's eleven. `CatchDB.PoolPlaces` walks the seed index's
prefixes of its map and the own index, not every seed cell. `Reporters` is kept per map and stamp. `WriteReport` is
skipped while a cheap key of its inputs is unchanged: the record, the error log's change count (`ns.ErrorsVersion()`,
raised by the core wherever the log is written) and the unanswered items' IDs (a size would miss one item replaced by
another).

**Rationale**: one changed map re-made 1,232 place tables and sorted 338 lists, about 0.9 MB of garbage, inside the
first tooltip after every catch.

**Alternatives considered**: renewing the index in the background for the windows too would let a list the player just
opened show old numbers; skipping `BumpAll` for a first catch of an item the seed already knows was left to its own
change (it alters what "shown" means and needs its own tests).

## R9. Events (A2, A5, A6, L7, A4)

**Decision**:

- `ns.RegisterUnitEvent(event, "player", fn)` for `UNIT_SPELLCAST_CHANNEL_START`, `_CHANNEL_STOP`, `_STOP`,
  `_INTERRUPTED`, `UNIT_INVENTORY_CHANGED` and `PLAYER_FLAGS_CHANGED`; every handler of each event moves in the same
  change (the core refuses a mix). The handlers keep their `unit` test for a client without unit registration.
- `Indicator`: outside fishing mode its event handlers and those of `ACTION_STATE` and `LURE_READY` return before any
  timer; the hidden state is set once at `MODE_CHANGED`.
- `UI/StatsFrame.lua`: the data-load events mark dirty only while the window is shown; opening it draws from scratch as
  today.
- `Catch/Receipt.lua`: a set of the item IDs it waits for, kept by the functions that fill `missing` and `open`.
- `Contest`: `Check` works the contest out once and hands it down, also to `Accrue` and `PinIfOwed` (a second time only
  after the calendar's correction of a contest new to the session was read; the kept answer of R10 is dropped then);
  `Schedule` keeps the pending timer's due time and arms a new one only for an earlier moment; with the helper off the
  check stops after the phase, the fishing time, the timer and the owed pin, which it drops without setting one, as
  today. A timer that fired clears its due time before its check, so that check arms the next one. The calendar is
  opened once a session: at login only with the helper on, else when the helper is switched on or the contest window is
  opened, which `/okf event` does with the helper off too. The line that command prints before the window opens then
  shows the computed time on its first use; the window follows the calendar's answer as today.
- The error path of `ns.Safe` looks an entry up by context and message before it takes the stack.
- The other handlers of item, quest and spell data (the catalog's names, the best places, the gear list, the catalog
  tab, "What can be caught here", the contest window, the catch counts of `UI/Widgets.lua`, the gear page) are
  audited against the same rule: one lookup and a return for an item nobody waits for. Result (T066): all eight already
  return after one lookup or while hidden, nothing was changed; `tests/ui/item_data_idle_test.lua` guards it.

**Rationale**: all are returns earlier than today's, with the same outcome; the unit registration is how `UNIT_AURA`
and `UNIT_SPELLCAST_CHANNEL_UPDATE` are already heard.

**Alternatives considered**: registering events only while fishing mode is on (needs an unregister in the core and a
rule for a restore that waits; out of scope).

## R10. What repeats in fishing mode (F5, F6, F7)

**Decision**: the cast bar reads `UnitChannelInfo` when the cast starts (the message `FISHING_CAST_START`, its `OnShow`)
and at `UNIT_SPELLCAST_CHANNEL_UPDATE` (a unit event of the player; today the bar hears no event and asks every frame),
and per frame only sets the value from `GetTime()`; the text is set when the shown second changes. The indicator and the
compact view share one answer of the contest's clock per second (`Contest.Current()` kept for the realm second it was
asked in, and the calendar's offset). The pool poll remembers the last text's IDs per map and stamp, asks the player's
place once a read and reuses its hover table. The indicator's white colour is a constant.

**Rationale**: no visible change; the per-frame and per-second paths stop allocating.

## R11. Lazy windows (L6)

**Decision**: each settings page registers its (empty) frame as today and builds its content in a `Build` function the
first `OnShow` calls once; its messages and events are registered there too, so nothing reaches an unbuilt page; the
functions other modules call (`SettingsUI.Open*`, the transfer page's fill) build first. A widget that fills itself only
in its own `OnShow` (the checkboxes of `CreateCheckbox`) is filled at creation too: made inside its page's `OnShow` it
is created shown and gets none. The statistics window's `Create` builds the frame, the compact view, the tab bar and the
statistics page's empty frame with its four bottom buttons; each tab's content is built when it is first selected, by
one `Page(name)` that `SelectTab` calls; everything else passes over an unbuilt page. The buttons cannot wait: the
window's width and height come from them on every tab, and the scan button is updated by the price, scan and settings
messages in every view, the compact one included.

**Rationale**: about 150 widgets and their closures are built at every login for pages most sessions never open; the
saving in memory is small (0.1 to 0.3 MB, estimated) but it also shortens the login's frame.

**Alternatives considered**: creating the settings category itself lazily is not possible (the game lists the pages at
login). `VERIFY(V133)`: a page built at its first show appears complete (every checkbox with its saved state), also when
a command opens it directly.

**Built**: `SettingsUI.CreatePage(build)` holds the first show for every page, those of `UI/TransferPage.lua` and
`UI/ContestSettings.lua` too. `SettingsUI.Open*` needs no build of its own: the game shows the page it opens, and that
show builds it. In the statistics window the build is a field of the tab's entry in `pages`, run by `SelectTab`.

## R12. The exchange (X1, X2, X3)

**Decision**:

- `KnownIDs`' set is a module constant; `Store.Units` tests the own record for cells without cleaning its `k` and `r`
  (the cleaning never removes a cell); `UnitOf(own)` is computed once per summary.
- The own record's data is encoded when a peer wants it. The summary needs the verdict "sendable": it is taken from the
  size of the last encode of that unit while that was below three quarters of `MAX_RECORD_BYTES` and the cheap tests
  pass (the proof, cells, `CheckRecord`); otherwise the record is encoded at once as today. The first summary of a
  session encodes once. Should a later encode be too large after all, the unit leaves the summary as today's "too
  large" does.
- A stored record of another player is encoded once per record table (a weak-keyed cache, as `placeCache`), emptied
  with the record and when it holds 50 records: a session sends at most 25 a direction, and without the bound the
  cache would grow to the whole store (about 2 MB of text at the store's limit).
- A merge is a job of R1 in three kinds of chunk: decode and check; the chain walk, `PROOF_CHUNK` a chunk; store,
  change message and eviction. The node asks its environment for the runner (`env.work`), the game node passes
  `ns.Work.Run`, the tests' environment runs the chunks in a loop.
- The "No player named" lines need no change: a chat line costs one table lookup today (`NotFoundEntry`), and the
  strings are built once per whisper sent.

**Rationale**: the own record was cleaned twice, checked and encoded about once a minute of fishing though a peer wants
it a few times an hour; a record grows by bytes a minute, so the last size is a safe verdict far from the limit.

**Alternatives considered**: no verdict without an encode (keeps today's cost); always lazy (a record near 32 KB could
be offered and then not sent, which keeps both sides' hashes apart: the reason the code encodes today).

## R13. Lists that are made again and session caches (FR-027, FR-028)

**Decision**: `BuildView` computes the weight factors over `tc` once and fills scratch tables it owns (cleared, not
re-made) for its two item passes; the tables a view returns stay new (views are cached and compared by identity).
`mapCache` keeps the views of the five filter keys used last (`CatchDB` knows no default filter; the catalog's default
is asked at every tooltip and stays among them); the catalog's `spots` are emptied with their index's rebuild and keep
at most 20 lists (`SPOT_LISTS`, emptied when full). The best places' ranking keeps per zone the top items only, not a
table per item.

**Rationale**: a session that tries many filter combinations kept up to 360 keys of 49 views each.

## R14. The state report (FR-031)

**Decision**: `ns.Work.Describe()` gives the lines of a new section "Background work" in `Core/Debug.lua`: per job
`<name>: <runs> runs, <chunks> chunks, <ms> ms of work, longest chunk <ms> ms`, the limit, and the frames in which the
limit was passed by one chunk. The exchange's status adds: the stored records and links checked against the seed at this
login, the marks already held, and the ms of a link (work of the check divided by its links, else "not measured"). The
catalog's own build lines stay. The event dispatch of the core keeps the longest dispatch of one event (its name and ms,
two clock reads an event, no table): the section's last line, so a slow moment outside a job (a catch, a login handler)
has a name too. Numbers and the names of jobs and game events only; English.

## R15. Tests

**Decision**: every change of behaviour or cost gets a test that fails without it, by counting rather than timing;
tidy-ups with nothing to count (the constant `KnownIDs` set and white colour, `BuildView`'s scratch tables) and the rule
of the read-only seed get a guard of the results where one is useful. Counted: `ns.ProofStep` calls at a bump and at a
second login; `C_Container.GetContainerItemInfo` calls per walk; `C_Map.GetMapWorldSize` calls per spot build;
`SetPoint` calls of the overlay for a still player; handler calls for another unit's events; tables made again by
`Freshen` for one changed map (identity of the untouched places); timers armed by the indicator and the contest. For the
seed: the new file gives the same values as the old one through the tools' reader and through the addon's views (the
catalog's numbers of a fixed set of items before and after), `npm run check` accepts it, and a deep comparison after
every view was built proves the seed untouched. For the driver: the limit, the turn, an error in a job, no timer when
idle, the lines. New test files go into the folders of their area.

## R16. The memory target (SC-005)

Estimated on the author's data: the shared seed entries 1.3 MB, the index entries 0.5 MB, the catalog's places (eight
fields instead of eleven: one size class down) 0.4 MB, the lazy windows 0.1 to 0.3 MB: 2.3 to 2.5 MB, against the
2.6 MB of the target. The estimates of 3.2 were off by a third against the game's number once already, so the target is
at the edge.

**Decision**: measure after the seed and the index changes. If the number is above 20.0 MB, take from the reserve in
this order: index entries as arrays (0.27 MB); `absorbed` and `proofs` flat (0.3 MB, the test churn of R5). (The best
places' per-item tables, 0.3 MB once the tab was opened, go already with R13 and do not count in SC-005, which is read
with the tab unopened.) If it is still above, the author decides whether the target or the scope moves.

## R17. Assumptions only the game can confirm

- `VERIFY(V132)`: the game's Lua 5.1 loads `SeedData.lua` with 16,000 references to the shared entries and the catalog
  shows the same numbers (the tests load it in Lua 5.3).
- `VERIFY(V133)`: R11.
- No marker, a checklist step: the six unit events reach the player's handlers as before (the registration is in use for
  two events since specs 020 and 032); `C_Container.GetContainerItemID` (in the client's documentation) gives the ID the
  info table gives; `C_Calendar.OpenCalendar` called later than the login brings the contest's day events too (the
  client's own calendar calls it whenever it is shown, `Blizzard_Calendar.lua:1145` of the export); the measurements of
  SC-001 to SC-006.
