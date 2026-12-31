# Performance: CPU, memory and stutter (research)

**Status**: research of 2026-12-30 on 1.12.0; built as spec 044 but for what stayed out of its scope (the end of this
paragraph); the numbers below are those before it. The memory, the profiler at rest,
the ticks after a `/reload` and ten minutes of fishing were measured in game (section 3.3); every finding was read in
the code, and the other costs are estimates. Spec written on 2026-12-30
([specs/044-performance](../../specs/044-performance/spec.md)): memory moderately, the small costs of
section 4.1 included. Its plan (research R5) found a better form of L1's step b: of the seed's 16,011 two-number entries
only 1,793 differ, so the file can share them (about 1.3 MB, no reader changed); step a saves 0.3 MB, not 0.5, and is
held in reserve. Out of scope: the seed as compressed text (L1 step c), events registered only in fishing mode, a faster
proof step (X4), A7, A8 and F8.

Sources: **[Addon]** this repository as of 1.12.0; **[Client]** the author's export of the client's interface files (build
1.60.1); **[Counted]** counted with a Lua parser over the files; **[Web]** warcraft.wiki.gg and Blizzard's forum, read on
2026-12-30; **[Assumed]** an estimate, not checked.

## 1. The question

The addon grew to 103 Lua files, a bundled catch database of 832 KB and an exchange between players. The goal: it uses
little memory, never causes a visible stutter and costs a player who is not fishing next to nothing, with every feature
kept. This document collects what costs what, who pays it and how often, what could be done, and how to measure it.

## 2. How the client measures an addon

- **The profiler is always on** [Client, Web]: `C_AddOnProfiler.GetAddOnMetric(name, metric)` gives an addon's time in
  milliseconds per tick: `SessionAverageTime`, `RecentAverageTime` (the last 60 ticks), `PeakTime`, `LastTime`, and the
  number of ticks over 1, 5, 10, 50, 100, 500 and 1000 ms (`CountTimeOver1Ms` ...). `GetOverallMetric` is all addons
  together, `GetApplicationMetric` the whole client, `GetTopKAddOnsForMetric(metric, k)` the heaviest addons. The wiki does
  not define a tick; a rendered frame is assumed.
- **The client can blame an addon by name** [Client]: `Blizzard_AddOnPerformance` asks
  `C_AddOnProfiler.CheckForPerformanceMessage()` every 10 s out of combat and shows a chat warning that names the addon, or
  a dialog that offers to disable it and reload. The thresholds are the CVars `addonPerformanceMsgWarning`,
  `addonPerformanceMsgError` and `addonPerformanceMsgOverall`, "a percentage of application performance"; their default on
  the wiki is 0 [Web], and what Forever sets is not known (section 7, command 7). The addon list shows each addon's CPU
  share and memory to every player.
- **Memory**: `UpdateAddOnMemoryUsage()` then `GetAddOnMemoryUsage("OneKeyFishing")` (KB) [Client].
- **Inside the addon**: `debugprofilestop()` (ms), already used for the frame budgets. `C_AddOnProfiler.MeasureCall` is
  documented as allowed for untainted code only [Web], so it is probably closed to addons [Assumed].
- **The client has what a smaller bundled database would need** [Client]: `C_EncodingUtil.DecompressString`,
  `DeserializeCBOR`, `DecodeBase64` (the exchange already uses the encoding half).
- **General rules of the community** [Web]: keep `OnUpdate` to what the eye sees, reuse tables instead of making garbage
  in paths that run often, never call `collectgarbage` (the addon does not). Large saved data costs load time; libraries
  such as Archivist keep it compressed and decode on demand.

## 3. The baseline

### 3.1 Files [Counted]

| What | Size |
|---|---|
| All Lua | 2,590 KB |
| `CatchDB/SeedData.lua` | 832 KB |
| `Locales/` (ten files) | 504 KB |
| Everything else | 1,262 KB |
| `Media/` (sounds at nine volume steps, textures) | 640 KB |

### 3.2 Memory built at every login and `/reload` [Counted, Assumed]

The bytes follow the layout of Lua 5.1 on 64 bits (a table 64 bytes, an array slot 16, a hash node 40, the hash part
rounded up to a power of two). The game's own number may differ; command 1 of section 7 gives it.

| What | Tables | Estimate |
|---|---|---|
| The seed (`ns.SeedData`) | 26,857 | 5.0 MB |
| of it: the cells (1,809 places on 49 maps) | 24,003 | 4.1 MB |
| of it: 16,000 two-number item entries (`{ id, n }`) | 16,011 | 1.5 MB |
| of it: `absorbed` and `proofs` (1,391 IDs each) | 2,784 | 0.8 MB |
| The author's account data (447 stored records, the own one included, 3,234 places, a 1.15 MB file) | 33,650 | 5.9 MB |
| The author's character data (180 zone buckets) | 562 | 0.25 MB |
| The index of the other players' cells (about 3,090 cells, built at login) | 3,100 | 1.5 to 2 MB |
| The default catalog index (built 10 s after login) | 1,600 | about 2 MB |
| `GameData/` (25 files) | 150 | 0.1 MB |
| The active translation (1,140 strings) | 1 | 0.1 MB |

Together about 15 MB before the code itself, of which a new player with an empty store pays about 7 MB (the seed and the
catalog index). The cap of the store (`MAX_OTHER_PLACES` 20,000 places) allows about six times the author's records and
their index.

The nine translations that are not used are freed: each is a function, `ns.SetLanguage` runs one and drops them all
(`Core/Localization.lua`). They cost parse time and about 1 MB of garbage once [Assumed].

### 3.3 Measured in game (the author's client, 2026-12-30)

| When | `GetAddOnMemoryUsage` |
|---|---|
| Right after a `/reload` | 35,644 KB |
| The same session after a forced collection (`collectgarbage()` twice, from chat, for the measurement only) | 22,620 KB |

- **About 13 MB of what a login allocates is garbage**: the unused translations, the chunks the seed and the saved data
  were built from, and whatever the modules build and drop while loading. The game collects it step by step, so a login
  is followed by a stretch of collector work.
- **22.6 MB stay.** The 15 MB of section 3.2 explain two thirds; the other 7.6 MB are the code (functions and their
  constants of 1,262 KB of source), the frames' Lua side and the session tables not counted above [Assumed].

The profiler, a few minutes after that `/reload`, standing still without fishing mode (the zone was not noted):

| Metric | Value |
|---|---|
| `SessionAverageTime` | 0.044 ms a tick |
| `RecentAverageTime` (the last 60 ticks) | 0.0018 ms a tick |
| `PeakTime` | 45.65 ms |
| `LastTime` | 0 |

The slow ticks of the same session (counted since the login or `/reload`):

| Ticks over | Count |
|---|---|
| 1 ms | 3,736 |
| 5 ms | 184 |
| 10 ms | 54 |
| 50 ms, 100 ms, 500 ms | 0 |

- **At rest the last 60 ticks cost next to nothing** (0.002 ms a tick), but the session is not quiet: 3,736 ticks took
  more than 1 ms, 184 more than 5 ms and 54 more than 10 ms, the worst 45.65 ms.
- **The pattern fits the work in frame steps** [Assumed]: thousands of ticks between 1 and 5 ms are what the 3 ms steps
  of the catalog and the best places and the 4 ms chain walks produce (the seed chain check of every login, L4; the
  merges of received records, X2); the ticks over 10 ms are what has no budget (L2, L3, F1, A3). Which of them it was is
  not known: the counts carry no time.
- The session average of 0.044 ms a tick over at least 3.7 s of addon time means 85,000 ticks or more, so the session
  was longer or the frame rate higher than assumed.
- **At rest no slow tick comes**: in the next 60 s, standing still without fishing mode and with no window of the
  addon open, the counts over 1, 5 and 10 ms did not move (command 8). Every slow tick above came earlier: after the
  login, or while the author played.
- **A `/reload` and two quiet minutes add 663 ticks over 1 ms, 28 over 5 ms and 8 over 10 ms** (command 9: the counts
  went from 3,736 / 184 / 54 to 4,399 / 212 / 62). The peak stayed 45.65 ms and the average 0.044 ms, so in Forever the
  profiler counts since the login, not since the `/reload`, and the reload's own worst tick was below 45.65 ms.
- **The seed chain check explains those ticks** (L4) [Counted]: of the author's 446 stored records of other players the
  seed holds 180 in part, and the check walks 8,016 chain links for them after every login and `/reload` (the longest
  chain 1,654 links), in chunks within 4 ms a tick. 8,016 links over about 660 ticks is 12 links a tick, or 0.33 ms a
  link: the code's 0.3 ms a proof step holds. That is about 2.5 s of SHA-256 after each login, spread over some 11 s at
  60 frames a second, to learn what the last login already learned. It grows with the store (the cap is six times the
  author's) and with each release whose seed takes in more players.
- **Ten minutes of fishing add 169 ticks over 1 ms, 16 over 5 ms and 9 over 10 ms**, none over 50 ms (command 8 with
  600 s, fishing mode on, sharing on). Nine ticks over 10 ms in ten minutes is about one a minute, the rhythm of the
  seq bump (F1), whose walk of 0 to 63 links at 0.33 ms passes 10 ms about half the time; the catalog's rebuild at a
  tooltip (A3) and a received record's merge (X2) fall in the same band, and the counts cannot tell them apart
  [Assumed]. The 169 ticks over 1 ms are about six a cast: the bag walks, the settle and the loot (F2, F4).
- So the measurement ranks the work: L4 first (the largest measured cost, paid by every player with stored records at
  every login), then the ticks over 10 ms and memory; the steady cost of a quiet tick last. Fishing itself is in good
  shape: about one tick over 10 ms a minute and none that a player would see as a freeze.

### 3.4 What runs [Addon]

- No `C_Timer.NewTicker`, no `collectgarbage`. Repeating work is an `OnUpdate` of a shown frame or a chain of
  `C_Timer.After`.
- One event frame; each handler runs through `ns.Safe` (an `xpcall`, no allocation on the normal path). No event is ever
  unregistered: all of them stay for the session, fishing or not.
- Frame budgets exist: the catalog index and the best places (3 ms a step), the chain walks of the exchange (4 ms), the
  pool knowledge (200 records a step), the area walk (2,000 IDs a step). Each chain has its own budget; none is shared.

## 4. Findings

Ranked inside each group by frequency times work. "Risk" is the risk of the candidate change, not of the finding.

### 4.1 Every player, all session, also without fishing

| # | Finding | Where | Candidate | Risk |
|---|---|---|---|---|
| A1 | **The pool spots on the minimap are placed 20 times a second**, whenever "pool map" is on (the default) and the player's zone has a spot (16 zones of the bundled data; 144 spots in Stranglethorn). Each run asks the game for the position, the map size, the radius, a CVar and the facing, builds a table, and for every spot calls `Hide` or `ClearAllPoints` + `SetPoint` + `Show`, also when the player stands still: about 2,900 spot passes a second in Stranglethorn. | `UI/PoolMapLayer.lua` `PlaceMinimap`, `UI/Widgets.lua` `ns.MinimapView` | Skip the pass when position, facing, radius and minimap width did not change; one reused view table; touch a texture only when its state or offset changes; keep the spots near the player in a short list refreshed on a slower step. The contest layer has the same loop (contest day only). | Low |
| A2 | **Unit events for every unit.** `UNIT_SPELLCAST_CHANNEL_START`, `_CHANNEL_STOP` (two handlers), `_STOP`, `_INTERRUPTED`, `UNIT_INVENTORY_CHANGED` (two handlers) and `PLAYER_FLAGS_CHANGED` are registered for all units and dropped in Lua at `unit ~= "player"`. In a raid, a battleground or a city that is many dispatches a second. | `Fishing/Gear.lua:865`, `Fishing/Action.lua:342`, `Fishing/Bags.lua:56`, `UI/Indicator.lua:276`, `Catch/Stats.lua:374` | `ns.RegisterUnitEvent(..., "player")`, as `UNIT_AURA` already does. Both handlers of an event move in one change (the core refuses a mix). | Low |
| A3 | **The item tooltip hook.** Every item tooltip asks `Catalog.TooltipLines`. It is one lookup while nothing changed, but the first tooltip after any catch or received record rebuilds synchronously: the list of maps, up to four map views, then `RebuildItems`, which makes all 1,232 place tables anew and sorts 338 lists (about 0.9 MB of garbage for one changed map). | `UI/ItemHooks.lua`, `Catalog/Catalog.lua` `Freshen`, `RebuildItems` | Patch only the changed map's places; let the tooltip answer from the stale index and refresh a frame later; cache the seed's map set. | Medium |
| A4 | **Work at each fight's end.** 13 handlers of `PLAYER_REGEN_ENABLED`. `Contest.Check` runs with the helper off, asks the realm's clock three to four times (new tables each) and arms a new 15-minute timer every time without cancelling the old one; the Luremaster, the skill and the camp are read again. | `Contest/Notices.lua`, `Contest/Schedule.lua`, `Fishing/Luremaster.lua`, `Fishing/Skill.lua` | One `Contest.Current()` per check; re-arm the timer only for an earlier moment; leave the notice half when the helper is off. | Low |
| A5 | **Item data bursts.** `GET_ITEM_INFO_RECEIVED` has ten handlers, `ITEM_DATA_LOAD_RESULT` five. The receipt's handler scans two lists per event; the statistics window marks itself dirty for item, quest and spell data although it may never have been opened (three of those events are registered for this alone). | `Catch/Receipt.lua:367`, `UI/StatsFrame.lua:1086` | A set of awaited item IDs; mark dirty only while the window is shown. | Low |
| A6 | **The indicator outside fishing mode.** Eight events reach `Indicator.Update`, which hides the frame again each time; `LOOT_CLOSED` always starts a 1.2 s timer and the player's `UNIT_INVENTORY_CHANGED` a 0.5 s one. | `UI/Indicator.lua:264` | Test the mode before the timers. | Low |
| A7 | **The camp bonus read on every aura change** of the player outside fights, with or without fishing mode. | `Fishing/Camp.lua:309` | Read only in fishing mode or once a frame. The notice "a bonus has ended" depends on the state kept outside the mode. | Medium |
| A8 | **The channel's polls.** A player who left General keeps a 5 s poll for the whole session (it runs `Update` and `FixOrder`, about 25 small tables with the channel joined); the pause timer of a fight or an instance runs with sharing off too. | `Exchange/Channel.lua` `PollGeneral`, `Exchange/Comm.lua` `UpdatePause` | Let the poll only watch for General; run the rest on a change. | Medium (much behaviour there was confirmed in game) |

Checked and fine in this group: the chat filters and `CHAT_MSG_ADDON` for foreign prefixes (no allocation), `CVAR_UPDATE`,
the minimap button, the hooks on item clicks, the fish-line handlers, the contest's slow ticker.

### 4.2 At login and `/reload`

| # | Finding | Where | Candidate | Risk |
|---|---|---|---|---|
| L1 | **The seed**: 832 KB parsed and 26,857 tables built, about 5 MB held all session, for every player. | `CatchDB/SeedData.lua`, written by `npm run harvest` | Three steps of growing size: (a) `absorbed` and `proofs` in one table keyed `id@epoch` (about 0.5 MB, 2,780 tables); (b) item entries as flat arrays `{ id, n, id, n }` in the seed only (about 1 MB, 16,000 tables; the seed's readers change, the record format of the exchange does not); (c) a compressed string per map, decoded on demand and released after its view is built (up to 4 MB). | (a) low, (b) medium, (c) high: many readers walk the seed with `pairs`, and the default index touches every map |
| L2 | **The index of other players' cells is built whole in one frame** at `PLAYER_LOGIN` (the pool knowledge asks for it), with sharing off too. Per cell three pattern matches and an entry of eight fields: about as much memory again as the stored records; 10 to 15 ms at 5,000 cells, 40 to 60 ms at the cap [Assumed]. | `CatchDB/Pools.lua:198`, `CatchDB/Index.lua` `IndexRecord` | The pool walk needs record keys only; one shared source table per record and build instead of repeated fields; build in frame steps. | Medium |
| L3 | **The mark build of a new chain has no budget**: 64 SHA-256 steps a frame for 64 frames, about 19 ms each, 1.2 s of stutter. It comes at the first run, at each roll, and at the first login after a release whose seed took the player's record in (1,391 IDs in the seed). | `CatchDB/CatchDB.lua` `BuildMarkStep` | The time budget the other walks use. | Low |
| L4 | **The seed chain check is repeated at every login**: three full passes over the store, then a background walk over every unit the seed holds in part, up to 4,096 links each; nothing remembers a finished check. | `Exchange/ShareGame.lua:217`, `Exchange/Share.lua` | One pass; a saved "verified" mark per unit, seq and proof. | Medium (a new saved field, a trust question) |
| L5 | **The default catalog index is built 10 s after the first loading screen for everyone**, also with the tooltip chances off and no window ever opened: every map's view, about 2 MB kept. In frame steps of 3 ms; `/okf debug` prints its real time. | `Catalog/Catalog.lua:279` | Build at the first read when the tooltip setting is off. | Low |
| L6 | **Frames built at login that most sessions never show**: six settings pages (about 30 check buttons, 50 texts), the transfer and Extravaganza pages; the whole statistics window with four tabs at the first fishing mode though only the compact view shows. | `UI/Settings.lua`, `UI/StatsFrame.lua` `Create` | Build a page's content at its first show. | Low to medium |
| L7 | The calendar is opened for everyone at login, with the contest helper off too. | `Contest/Schedule.lua:192` | Only with the helper on. | Low |

### 4.3 In fishing mode

| # | Finding | Where | Candidate | Risk |
|---|---|---|---|---|
| F1 | **The own proof is recomputed in one frame about once a minute**: the first settled cast 60 s after the last seq bump walks from the next mark down, 0 to 63 SHA-256 steps in pure Lua, about 10 ms on average and 19 ms at worst by the code's own figure of 0.3 ms a step. It lands in the frame of the loot, with sharing off too. | `CatchDB/CatchDB.lua` `ProofFor`, `BumpSeq` | Keep the 63 links of the current gap in session memory, built once in frame steps; a bump becomes a lookup and the work per gap falls from about 2,000 steps to 63. The proofs stay the same. | Low |
| F2 | **Full bag walks**: the key's `PreClick` runs on key down and key up, and the indicator asks again on five more events, so one cast makes six to eight walks of every bag slot, each with a new info table per item; no cache. | `Fishing/Action.lua` `Resolve`, `Fishing/Bags.lua` `FindContainer`, `Core/Data.lua` `ForEachBagItem` | Ask the slot's item ID first and the info table only for a known container; cache the answer until the bags, the loot or the skip lists change; one indicator update per frame. `PreClick` also rewrites unchanged attributes. | Low for the ID test, medium for the cache (a stale slot would use the wrong item) |
| F3 | **Every pool catch drops the spot cache of every map** and the rebuild compares the points pairwise, asking the game for the map's size in each comparison: up to about 10,000 calls in Stranglethorn, at each Tastyfish catch of the Extravaganza. The same change redraws the closed world map's pins and builds a table per spot for its icon. | `Pools/Knowledge.lua` `P.Changed`, `P.Yards`, `Pools.Spots`; `UI/PoolMapLayer.lua` `Refresh` | Read the map's size once; drop only the changed map; no change when a mark only raised a count; draw a map's canvas when it is shown. | Low |
| F4 | **What a settled cast invalidates**: the whole query cache; the catalog's item lists (A3) at the next reader, which with the Rarity order of Best catches is every cast; the problem report is rebuilt per cast (cheap with an empty error log). | `CatchDB/CatchDB.lua` `Settle`, `CatchDB/Report.lua` | The map-wise patch of A3; skip the report while its inputs are unchanged. | Low to medium |
| F5 | **The cast bar runs every frame** of the channel: `UnitChannelInfo`, the range, the value and a formatted text. | `UI/Indicator.lua:117` | Read the channel once per cast; set the text when the second changes. | Low |
| F6 | **The pool poll** (5 times a second) makes five to six tables per read while the mouse rests on a pool. | `Pools/Hover.lua` | Remember the last text's answer; one place per read. | Low |
| F7 | **Each second**: the indicator and the compact view ask the contest's clock (two to three tables a call). | `UI/Indicator.lua`, `UI/StatsCompact.lua` | One answer per second. | Low |
| F8 | `Prices.Get` caches nothing: an item info call and a guarded Auctionator call each time; `CountSources` and `GetLastScanTime` walk everything per call. | `Catch/Prices.lua` | A memo dropped on the price, setting and item data messages. | Medium (a vendor price arrives late) |

Checked and fine: cast start and stop (a handful of small tables), `Luremaster.Sort` (kept per cast), the loot handlers,
the toast's `OnUpdate` (removes itself), the one-shot timers of gear, sound and camp.

### 4.4 When data arrives (the exchange)

| # | Finding | Where | Candidate | Risk |
|---|---|---|---|---|
| X1 | **The node's summary is rebuilt after every own seq change** (once a minute while fishing, at the next message heard): a pass over the store with a pattern match per record, the own record cleaned twice (a 25-entry set built per knowledge entry), checked, and encoded (CBOR, Deflate, Base64) though no peer may ever ask for it; every bucket hashed again. | `Exchange/ShareNode.lua:62`, `Exchange/Share.lua` | A constant set; test for cells without cleaning; rehash only the own bucket; encode the own record at the first request. | Low for the first two, medium for the rest |
| X2 | **A received record's merge**: only the chain walk has a budget; decode, check, deep copy, the change message and the eviction pass share one frame. A long chain is up to 4,096 steps over about 300 frames. | `Exchange/ShareProtocol.lua:418` | Split the frame; see X5. | Medium |
| X3 | **Sending**: up to 25 records checked and encoded in one frame with no cache, although a stored record never changes; a whisper part rebuilds three chat-line patterns (a 32 KB record is about 135 parts). | `Exchange/ShareProtocol.lua:278`, `Exchange/Comm.lua:291` | A weak cache per stored record; the patterns per target. | Low |
| X4 | **SHA-256**: a rotation is a Lua function with a modulo, 576 calls a block, about 2,850 library calls a block; ten short strings per proof step. | `Core/Data.lua:104` | A one-block path for the 16-character links with the rotations written out. | Low to medium (the game's `bit` library needs one check) |
| X5 | **The budgets add up**: the merge, the seed check, the import, the mark build, two catalog and two ranking steps, the pool walk and the area walk can meet in one frame. | several | One shared frame budget for background work. | Low |

Fine: the paced send queue, the traffic budget, the roster handler, import and export in frame steps.

### 4.5 Only with a window or the map open

- **`BuildView`** (`CatchDB/Views.lua:699`) copies the items twice, computes the same weight factors twice and asks
  `Reporters` in every build though it depends on the map alone; a scratch table and a cache per map stamp would cut the
  garbage of each redraw. `QueryCells` builds one view per spot (up to 39) in one frame on a zone's expand.
- **`CatchDB.PoolPlaces`** walks all 1,809 seed cells with a pattern match for one map, ten maps in a row for the best
  places after a full bump; the seed index by prefix is there and unused here.
- The best places tab asks the whole ranking every second to read its state; the catalog search redraws on every key
  press; the world map's pool pin redraws on every step of a zoom and polls the cursor 10 times a second.
- Fine: the tabs' dirty flags with one shared 1 s tick, the scroll lists (rows from the game's pool), the contest window.

### 4.6 What grows

| What | Bound | Note |
|---|---|---|
| `charDB.stats.zones` | none | A bucket per map and localized subzone text, each with three item tables; walking with the mode on and opening the statistics window save empty ones. 180 buckets, 68 KB for the author. |
| Other players' records | 20,000 places | 1.06 MB saved for the author at 3,090 places; the cap is about 6 MB saved, about 30 MB in memory with the index [Assumed]. |
| Frozen own records | none | One per roll (500 places or seq 4096), kept until a seed holds it; slow. |
| `mapCache`, the catalog's `spots` | a session | A view per map and filter key (up to 360 keys); `spots` is never emptied. |
| Session peers, `ignored`, `flooded` | a session | Not pruned; channel peers are capped at 300. |

Bounded and fine: prices and scans (by the catalog), the error log (30), the pools' points (400) and names, the receipt's
open groups (7 days).

## 5. What is already right

`ns.Safe` without allocation; translations filled for one language only; `GameData` without load-time logic; the seed's
indexes built on first use; frame steps in the catalog, the best places, the chain walks, the import and the pool
knowledge; dirty flags and one shared tick in the statistics window; `UNIT_AURA` for the player only; the hidden poll
frame outside fishing mode; no tickers; SHA-256 with reused tables and local `bit` functions.

## 6. Candidate batches, in the proposed order

1. **Measure first** (section 7): the numbers decide whether batches 3 and 4 are worth their risk.
2. **Cheap and safe** (no behaviour change, small diffs): A1, A2, A4, A5, A6, L7, F3, F5, F6, F7, the ID test of F2, the
   report key of F4, the constant set of X1, X3, the `Reporters` cache and `PoolPlaces` through the seed index. This removes
   nearly all of what a player who is not fishing pays.
3. **The login check and the stutter**: L4 (measured: 8,016 links, about 2.5 s after every login of the author), then the
   single frames above 10 ms: F1, L3, X5, the map-wise `RebuildItems` of A3, L2 in frame steps, the cache of
   F2.
4. **Memory**: L1 (a) and (b), a slimmer index (L2), L5, L6; L1 (c) only if the in-game number says the seed is the
   largest part and (a) and (b) are not enough.
5. **Structural, optional**: events registered only in fishing mode (needs an unregister in the core), X4 (it would also
   shorten L4, F1 and L3), A8.

What must hold in every batch: no game action moves off a key press (the candidates touch no secure path except the
`PreClick` bag lookup, which must still resolve on the press); the record format of the exchange and the proofs stay
byte for byte; the addon stays free of Lua 5.1 / 5.3 differences; a change of the seed's layout is written by the harvest
and read by tests against the old numbers.

## 7. Measuring in game

Each line is one chat command (all under 255 characters; counted). Commands 1 to 3, 8 (also over 600 s of fishing) and 9 were taken on 2026-12-30 (section 3.3). Take them after a `/reload`, again after ten minutes
in a city without fishing, and again after ten minutes of fishing; batch 2 is judged by the city numbers, batch 3 by
`PeakTime` and the counts over 10 ms.

1. Memory (97):
   `/run UpdateAddOnMemoryUsage() print(("OKF %.0f KB"):format(GetAddOnMemoryUsage("OneKeyFishing")))`
2. Time per tick (196):
   `/run local P,E,n=C_AddOnProfiler,Enum.AddOnProfilerMetric,"OneKeyFishing" for _,k in ipairs{"SessionAverageTime","RecentAverageTime","PeakTime","LastTime"} do print(k,P.GetAddOnMetric(n,E[k])) end`
3. Slow ticks (187):
   `/run local P,E,n=C_AddOnProfiler,Enum.AddOnProfilerMetric,"OneKeyFishing" for _,k in ipairs{1,5,10,50,100,500} do print(">"..k.." ms:",P.GetAddOnMetric(n,E["CountTimeOver"..k.."Ms"])) end`
4. Against all addons and the client (186):
   `/run local P,m=C_AddOnProfiler,Enum.AddOnProfilerMetric.SessionAverageTime print("okf",P.GetAddOnMetric("OneKeyFishing",m),"addons",P.GetOverallMetric(m),"app",P.GetApplicationMetric(m))`
5. The heaviest addons (151):
   `/run for i,r in ipairs(C_AddOnProfiler.GetTopKAddOnsForMetric(Enum.AddOnProfilerMetric.SessionAverageTime,5)) do print(i,r.addOnName,r.metricValue) end`
6. Garbage in 30 s (187):
   `/run local function m() UpdateAddOnMemoryUsage() return GetAddOnMemoryUsage("OneKeyFishing") end local a=m() C_Timer.After(30,function() print(("OKF %+.1f KB in 30 s"):format(m()-a)) end)`
7. The profiler and the client's thresholds (148):
   `/dump C_AddOnProfiler.IsEnabled(), GetCVar("addonPerformanceMsgWarning"), GetCVar("addonPerformanceMsgError"), GetCVar("addonPerformanceMsgOverall")`
8. The slow ticks of the next 60 s, over 1, 5 and 10 ms (246):
   `/run local P,E=C_AddOnProfiler,Enum.AddOnProfilerMetric local function c(k) return P.GetAddOnMetric("OneKeyFishing",E["CountTimeOver"..k.."Ms"]) end local a,b,d=c(1),c(5),c(10) C_Timer.After(60,function() print("60 s:",c(1)-a,c(5)-b,c(10)-d) end)`
9. Two minutes after a `/reload`, without moving: the ticks over 1, 5 and 10 ms, the peak, the average (237):
   `/run local P,E=C_AddOnProfiler,Enum.AddOnProfilerMetric local function g(k) return P.GetAddOnMetric("OneKeyFishing",E[k]) end print(g("CountTimeOver1Ms"),g("CountTimeOver5Ms"),g("CountTimeOver10Ms"),g("PeakTime"),g("SessionAverageTime"))`

Also: `/okf debug` prints the catalog index's build time and longest step; the addon list of the game shows the addon's
CPU share and memory.

## 8. Open questions

- The cost of a proof step is about 0.33 ms by the ticks after a `/reload` (section 3.3), an indirect figure; a line in
  `/okf debug` could time it directly (the addon's namespace is private, so a `/run` cannot).
- Whether Forever shows the slow-addon warning at all (command 7), and at what share.
- The field names of `GetTopKAddOnsForMetric`'s rows (command 5 assumes `addOnName`, `metricValue`).
- How much of the memory is code (1,262 KB of source besides the seed and the translations): command 1 minus section 3.2.
- Whether `C_AddOnProfiler.MeasureCall` is open to addons in Forever.

## 9. Sources

- [Web] `https://warcraft.wiki.gg/wiki/API_C_AddOnProfiler.GetAddOnMetric`,
  `https://warcraft.wiki.gg/wiki/API_C_AddOnProfiler.CheckForPerformanceMessage`,
  `https://warcraft.wiki.gg/wiki/API_C_AddOnProfiler.MeasureCall`,
  `https://warcraft.wiki.gg/wiki/Console_variables/Complete_list`
- [Web] `https://us.forums.blizzard.com/en/wow/t/addon-profiler-forced-on-now/2096273` (Blizzard: the profiler "did not
  contribute to decreased performance"; it cannot be turned off since 11.1.5)
- [Web] `https://addonstudio.org/wiki/WoW:HOWTO:_Use_Tables_Without_Generating_Extra_Garbage`,
  `https://github.com/Stanzilla/Archivist`
- [Client] `Blizzard_AddOnPerformance/AddOnPerformance.lua`, `Blizzard_APIDocumentationGenerated/`
  (`AddOnProfilerDocumentation.lua`, `PerformanceDocumentation.lua`, `EncodingUtilDocumentation.lua`),
  `Blizzard_SharedXML/BenchmarkUtil.lua`
