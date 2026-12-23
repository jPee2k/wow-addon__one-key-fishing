# Research: Reports for the Author

Spec: [spec.md](spec.md). The decisions of the author (quiz of 2026-12-23) are in the spec; this file settles how they
are built. Each item: Decision, Rationale, Alternatives considered.

## R1. The report is a field `r` of the own record

**Decision**: The own catch record gains a field `r` ([data-model.md](data-model.md)), written by `CatchDB` and carried
by the exchange like `k` of spec 040: no new message, no new limit, no protocol version change.

**Rationale**: The author's choice. The record already reaches the author through every path the exchange has
(guild, group, friends, the public channel's sessions, the export string of spec 027), and `npm run harvest` already
reads the records the author's client holds. A client before 041 drops `r` when it relays (its `CleanRecord` copies a
fixed field list), which costs nothing but the report on that path.

**Alternatives considered**: a message of its own (new protocol, limits, relaying rules; rejected by the author); a
field in the record's cells (the report is not about a place).

## R2. Where the report is built and when it is written

**Decision**: A new file `CatchDB/Report.lua` (TOC after `CatchDB/Pools.lua`), part of the one module `ns.CatchDB`,
holds the build: `P.BuildReport()` returns the report table or nil when it is empty (no auction item and no reported
error entry). `CatchDB.lua`'s `Settle` calls a new `WriteReport()` next to `WriteKnowledge()`: when `P.BuildReport`
exists (the file is new: loaded only after a game restart, as `Pools/` was in 040) it builds the report, makes its
signature (a plain serialization of its fields in a fixed order) and writes `own.r` only when the record or the
signature changed since the last write (`reportWritten = { record, signature }`, as `knowledgeWritten`); nil removes
it. `CatchDB.DescribeReport()` gives the debug line (R10).

**Rationale**: The record's version step moves only at a settled cast (FR-002); writing at that moment rides the change
on that step, exactly as `k` does, so a peer that holds the step holds the same report. The build reads the error log
(Core, layer 0), the scan guard (`Catch/Auction.lua`, layer 1) and `GameData.AuctionUnanswered` (layer 0): all below
`CatchDB` (layer 2). A file of its own keeps `CatchDB.lua` from growing and puts the rules in one place; the cost is
the guard for the restart rule (CLAUDE.md: a file an update adds loads only after a game restart).

**Alternatives considered**: building in `Core/` (Core would have to know the record and the scan guard, a layer
break); a timer or the error event writing the record (it would change a record without a version step, which no peer
would take); building in `Exchange/` at send time (the export and the saved record would differ from what was sent).

## R3. Which error entries are the addon's own

**Decision**: An entry is reported when its context is one of the game-named blocks (`ADDON_ACTION_FORBIDDEN`,
`ADDON_ACTION_BLOCKED`: the game named this addon) or `INTERFACE_ACTION_BLOCKED` (recorded only when the addon was the
closest addon on the stack), or when the first stack line in any addon's folder (Blizzard's own folders skipped) is in
the addon's own folder. Core's existing `AddonLine(stack)` already answers the last rule for blocked actions; it is
exposed as `ns.AddonStackLine(stack)` (read only, no change of its logic) and used by the build.

**Rationale**: FR-006 asks for "a stack line of the addon's own folder"; the spec's acceptance scenario 2.4 means the
failing code, not the addon's dispatch on the way (every `ns.On` handler runs through `Core/Core.lua`). Code loaded
after the addon through the extension points (spec 027) fails in its own folder first, so its entries stay out, and
its folder name never reaches a record. The folder test compares the whole folder name (`folder == ADDON_NAME`), so a
folder whose name begins with the addon's is another addon. A game-named block is the addon's by the game's own word,
even when its stack shows only the event's delivery (spec 029).

**Alternatives considered**: any stack line in the folder (every handler error of another addon's `ns.On` listener
would count, through Core's dispatch lines); only Lua errors (the blocked actions are the hardest bugs to see, and the
author chose to report them).

## R4. Cleaning an entry

**Decision**: Two helpers in `Core/Data.lua` (layer 0, pure functions, shared by the build, the exchange and mirrored
in the harvest):

- `ns.ReportText(text, maxBytes)`: every byte outside printable ASCII (0x20 to 0x7E) becomes `?`; every file path in
  an addon folder (`AddOns/<folder>/<path>.lua` after any prefix, `/` or `\`, also inside `[string "@..."]`) becomes
  `<path>.lua` with `/` when the folder is the addon's own, else `?`; every other file path (a `<anything>.lua:<n>` not
  inside an addon folder, such as `Interface/FrameXML/...`) becomes `?` (FR-007); every quoted string (`'...'`, `"..."`, and the
  game's `` `...' ``) whose content is not an identifier (`^[%a_][%w_%.:]*$`, at most 40 bytes) becomes `'?'`; runs of
  spaces become one; the result is cut to `maxBytes` (160 for a message, 64 for a context). Added by the first review
  round: a chunk name holding quotes is masked whole (up to its `"]`); a drive path (`C:/...`, the player's folders)
  becomes `?` up to where a path ends (`:`, a quote, `<`, `>`, `]`); a path through another addon's folder becomes `?`
  whatever its file (`.tga`, `.xml`) and also when the folder name has spaces; an opening quote that nothing closes
  masks the rest of the text; an apostrophe is no quote only in a contraction (a letter before it, one or two letters
  after it: `can't`, `you're`). Added by the second round: a pair is kept only when it holds an identifier and touches no
  word character on either side; any other pair masks everything through the last quote of the text (a stray quote
  before a value, a possessive or the empty pair of Lua's `near ''...`, can no longer shift the pairs and leave the value
  bare); a network path (`\\server\...`) becomes `?` like a drive path; a path holding `..` is no own path; the cut text
  is cleaned once more and cut again, so the result is idempotent also when the cut falls inside a quote or a path.
  Every pass is linear in the text (plain finds and maximal runs, no backtracking over a
  long run), so a received report costs its receiver no more than its length; `Share.CleanReport` also looks at no
  more than 30 entries and 256 items of a list, valid or not.
- `ns.ReportStackLine(line)`: the `<path>.lua:<n>` of a stack line in the addon's own folder, else nil. Only a line
  whose path stands at its start counts (after spaces, an optional `[string "@` or the modern client's `[` of
  `[<path>.lua]:<n>`, and the game's `Interface/AddOns/` prefix): the state line a blocked action's entry starts with (`in combat: yes, ..., addon line: <path>`) is not a
  stack line and gives nil.

An entry becomes `{ x = context, m = message, s = { up to 4 lines }, n = count }`: the context and message through
`ReportText`, the stack lines through `ReportStackLine` (the lines that give nil dropped; the first 4 kept, in stack
order). The error part takes the log's entries from the newest (the log is ordered by last occurrence, the newest
last), skips those R3 refuses, and stops at 10 entries or when the next entry would take the part over 2,048 bytes
(the sum of the byte lengths of every string in the part).

**Rationale**: The addon's own messages are Lua runtime errors (`attempt to index a nil value (field 'x')`, `bad
argument #1 to 'SetText'`), the game's API errors and four `error`/`assert` texts that hold only event names and
locale codes (searched on 2026-12-23: `Core/Core.lua` 166 and 178, `Core/Localization.lua` 33, `UI/StatsFrame.lua`
238). Identifiers in quotes carry the meaning and stay; anything else in quotes (a value the code put into a message)
is masked, which is where a name or a chat text could hide. Non-ASCII bytes are masked because names of other
languages and chat texts are where UTF-8 comes from; the addon's code and its messages are ASCII (constitution). The
message starts with the failing file and line (`Interface/AddOns/OneKeyFishing/Catch/Stats.lua:120: attempt to
index a nil value`, the form recorded in spec 006), which becomes `Catch/Stats.lua:120: ...`. The same helpers run
again on a received report (R6), so a forged record cannot pass raw text through honest relays; the cleaning is
idempotent.

**Alternatives considered**: dropping the message (the author chose to keep it cleaned); an allow-list of message
forms (every new Lua or API message would be lost until the list grew).

## R5. The auction part

**Decision**: `Catch/Auction.lua` gains `Auction.UnansweredItems()`: the item IDs of the scan guard of the running
version (read only, as `Auction.Describe` reads it: an earlier version's guard counts as empty), sorted, without the
items of `GameData.AuctionUnanswered`, at most 16 (the lowest IDs kept). The build puts them into `r.u`.

**Rationale**: The guard is the scan's memory of unanswered items, kept for the account and emptied on a new version
(research R8 of spec 018), so a report never carries an item of an older version. An item of the bundled list is
never searched, so it can never be reported again; the 16 lowest keep the order stable, so the report does not change
with every scan. A guard holding more than a few items is itself a sign of a jammed house (one jam stops the scan).

**Alternatives considered**: the guard's group (`own`, `bundled`, `shared`) with each item (the author does not need it
to decide, and it costs bytes); every guard item (a damaged saved file could hold many).

## R6. The exchange carries the report

**Decision**:
- `Exchange/Share.lua` gains `Share.CleanReport(r)` ([contracts/report-format.md](contracts/report-format.md)): fresh
  tables of the known fields, each checked and cut by the rules of the format, the texts through `ReportText` and
  `ReportStackLine` again; nil when nothing is left. `CleanRecord` (received and imported records) and
  `Store.ForSending` (what goes out, the own record included) copy `r = CleanReport(record.r)`.
- `CatchDB.CheckRecord` does not look at `r`: a report never refuses a record (FR-011). The harvest's `checkRecord`
  likewise.
- `OwnSendable` (`ShareNode.lua`): when the encoded own record is over `MAX_RECORD_BYTES`, `r` is dropped first and the
  record encoded again; then `k`, as today (FR-009).
- The export string (spec 027) is made by `OwnSendable`, so it carries `r` while sharing is on; with sharing off the
  export (which still holds every own unit: the live record and those a roll kept, each of which may carry an `r`)
  leaves `r` out of all of them (`Exchange/ShareTransfer.lua` asks `Share.IsEnabled()` when it encodes an own unit), so switching sharing off stops the report on every path (FR-003). An imported record
  keeps its `r` through `CleanRecord`.

**Rationale**: The store keeps only fields the code names, so `r` must be named on both paths; cleaning on both keeps
the rule in force whoever made the record. Ignoring `r` in the check means a later version's wider report never costs
a record (the lesson of `k`, where a broken shape still refuses).

**Alternatives considered**: refusing a record with a broken `r` (a report is diagnostics; losing a player's catches
for it is the wrong trade); keeping `r` raw on receive (a forged record would spread raw text).

## R7. Size

**Decision**: The error part at most 2,048 bytes of strings (R4) and the auction part at most 16 IDs; with the field
names, the format and the addon version the report stays under 2.5 KB before compression (SC-004).

**Rationale**: A record is at most 32 KB encoded, 500 busy places encode in about 23 KB without `l` and 30 KB with `l`
everywhere (spec 028, P17), and `k` adds under 4 KB; `r` goes first when the record is over (R6). The typical report is
empty (no error, no unanswered item) and then the field is absent. Received records keep their `r` in the saved
variables: with 3,245 contribution units in `seed/contributions.json` today, a worst case of every record at the cap
would add about 8 MB to the author's saved file; a realistic one (a few entries in a small share of the records) adds
tens of KB. Accepted: the record's store already caps places (20,000), and the cap per report bounds the worst case.

**Alternatives considered**: a smaller cap (the author chose 10 entries and 2 KB); a separate cap on the stored
reports of others (more code for a case not seen).

## R8. The harvest reads and prints the reports

**Decision**: In `tools/harvest.mjs`:
- `cleanReport(r)` mirrors `Share.CleanReport` (the same rules and helpers in JS: `reportText`, `reportStackLine`).
- While reading the input, every accepted record's `cleanReport(record.r)` goes into a run-local map by contribution
  ID, keeping the copy of the newest unit (the highest epoch, then the highest seq); `seed/contributions.json` keeps
  the cleaned record without `r` (FR-012).
- The IDs of `store.blocked` and the units of `store.disputed` are left out (FR-015).
- Addon versions are ordered as `x.y.z` (numbers); the two newest present in the reports are "current"; every other
  version, and a version that is not `x.y.z` (`dev`), is "older" (spec edge case).
- The section "Problem reports" follows the outlier report
  ([contracts/harvest-report.md](contracts/harvest-report.md)): the auction items of the current versions with the
  number of distinct IDs, the largest first, `candidate` at 3 or more; the error entries of each current version
  grouped by context, message and first stack line with the distinct IDs and the summed count, the most players first;
  one line for the older versions. Nothing is printed when no report came.

**Rationale**: Reports describe the clients as they are now; the stored contributions keep units the seed absorbed,
whose reports are history, and the file is public. A contribution ID counts once per item or error (spec edge case:
the same player in several files or epochs).

**Alternatives considered**: keeping reports in a git-ignored file across runs (rejected by the author); counting per
unit (one player with two epochs would count twice).

## R9. The patch report and its thresholds

**Decision**: `patchReport(store, newest)` in `tools/harvest.mjs`, run in every harvest, prints nothing while the
included contributions hold one game version. Per map whose reset is not the newest version, "before" is every build
older than the newest (and not before the map's reset), "after" is the newest:

- **Share change**: per place (the full place key `<mapID>:<range>:<cell>`) with at least 100 catches before and 50
  after, the total variation distance between the item shares (the catches of each item, from the cell's `i`) before
  and after; the map's score is the mean over those places weighted by the catches after. A map is listed when its
  score is at least 0.4, with at least 200 catches after over those places from at least 3 contributions.
- **New items**: an item with no catch before anywhere on the map, at least 10 catches after from at least 3
  contributions, while the map has at least 2,000 catches before.
- Each listed map: its score, the places compared, the catches before and after, the contributions after, its new
  items (ID and catches), and `npm run harvest -- --reset <mapID>`; the largest score first.

**Rationale**: The stored contributions hold one game version only (`1.60.1`, 3,234 of 3,245 units checked on
2026-12-23), so no real patch can be measured. The thresholds are set against the noise instead: the contributions of
each map were split at random into a "before" group (70 %) and an "after" group (30 %), 40 times, and the score above
computed for each split (scratch measurement of 2026-12-23):
- per map as a whole (no places), the noise is large (95th percentile 0.29, 99th 0.44), since players fish different
  waters of a map; per place it is smaller and stable over the catch thresholds;
- with the rules above (places of 100 / 50 catches, a map of 200 catches after from 3 contributions): median 0.08, 95th
  percentile 0.24, 99th 0.33, and 6 of 1,450 splits at 0.4 or more (0.4 %);
- new items: with 3 catches from 2 contributions after and 500 before, 189 of 1,648 splits showed a "new" item (rare
  items); with 10 catches from 3 contributions and 2,000 before, 7 of 1,312 (0.5 %).

With 49 maps, a harvest without a patch lists about one map in four runs by chance; a patch that removes or replaces
a fish moves the shares far beyond 0.4. The numbers are constants at the top of the tool, named in the report's
heading, so the author can tune them.

**Alternatives considered**: the outlier report's numbers (0.5 per contribution and place: built for one contribution
against the rest, not for two periods); per map without places (too noisy, above); weighting contributions by the
seed's caps (the 3-contribution rule already keeps one heavy player from deciding a map).

## R10. What the player sees

**Decision**: `/okf debug`, section "Shared database", one line from `CatchDB.DescribeReport()`:
`report: <n> error(s), <m> auction item(s) in the own record; sent: yes` or `...; sent: no (sharing off)` (read from
`Share.IsEnabled()`), or `report: none` when the record carries none, or `report: not loaded (restart the game)` when
`CatchDB/Report.lua` is not loaded. English, not translated (the debug report's rule). The manual
(`OneKeyFishing/README.md`, the catch exchange part) gets a paragraph: what the report holds, what it never holds,
that sharing off stops it, and that `/okf debug` shows it. `CHANGELOG.md` gets one line under `[Unreleased]`.

**Rationale**: FR-010, FR-017, SC-007: no setting, no translated text.

**Alternatives considered**: a line in `/okf share` (rejected by the author).

## R11. What only the game can confirm

**Decision**: One marker, `VERIFY(V131)` at `ns.ReportStackLine` / `ns.ReportText`: in WoW Forever the error log's
message and stack lines name the addon's files as `Interface/AddOns/OneKeyFishing/<path>.lua:<n>` (or with `\`, or
inside `[string "@..."]`, or in the modern client's `[...]` of a stack line), which the cleaning turns into `<path>.lua:<n>`. The form was seen in spec 006 and in the
blocked-action entries of spec 029, but never against this rule; the checklist compares the debug report's error
entries with the debug line and the record in the saved file. If it is wrong, the reported entries have no stack lines
and the messages a `?` where the file was: the reports still group by context and message, with less to read.

**Rationale**: Constitution IV and the CLAUDE.md marker rule.

## R12. Tests

**Decision** (only the new or changed files run while building; the full `npm test` once at the end):
- `tests/core/report_text_test.lua`: `ns.ReportText` and `ns.ReportStackLine` (the path forms, quoted identifiers kept,
  values masked, non-ASCII masked, the cut, idempotence, another addon's folder and a folder that begins with the
  addon's name).
- `tests/catchdb/problem_report_test.lua`: the build (the R3 rule with handler errors, game-named blocks, an extension point's
  error; the newest 10 and the 2,048-byte budget; the auction part with the version wipe and the bundled list), the
  write at a settled cast only when changed, nil when empty, the debug line, the missing file.
- `tests/exchange/share/report_field_test.lua`: `CleanReport` (shape, limits, re-cleaning a forged text), `CleanRecord` and
  `ForSending` keep it, `CheckRecord` ignores it, `OwnSendable` drops `r` before `k`, the export string carries it, a
  client without the field (a record relayed without `r`) is accepted.
- `tests/tools/harvest_test.mjs`: the reports (newest copy per ID, blocked and disputed out, the two newest versions,
  `dev` among the older, the candidate mark at 3, nothing written into `contributions.json`), `cleanReport` against the
  same fixtures as the Lua tests, and the patch report (one version: nothing; a share change; a new item; a reset map
  left out; the thresholds at their edges).

**Rationale**: Constitution V; the test layout of [docs/development.md](../../docs/development.md).
