# Checklist: Reports for the author

**Feature**: with catch sharing on, the own catch record carries a small problem report for the author: the addon's
version, the auction items the auction house did not answer and up to 10 of the addon's own error entries, cleaned of
anything personal and of other addons; `/okf debug` names what it carries; `npm run harvest` prints the reports of its
input and a patch report ([specs/041-author-reports](../../specs/041-author-reports/spec.md)).

**Closes**: V131 ([verification](../../specs/041-author-reports/verification.md)), FR-010 and FR-017 in game.

**Needs**: one character with Fishing and the shared catch database on; helpful: an entry in the error log of this
version (the last section of `/okf debug`); a friend's saved file or the author's own for step 4; about 15 minutes.

## Setup

- [ ] `npm run install-addon` (or `npm run link` once), then **restart the game**: a new file (`CatchDB/Report.lua`)
  was added to the TOC, which a `/reload` does not load.
- [ ] Log in on the character; **Options → AddOns → OneKeyFishing → Shared database**, **Use the shared catch
  database** on.

## Steps

1. **The debug line** (FR-010, research R10)
   - [x] `/okf debug`, section "Shared database": its first line is `report: none` or `report: <n> error(s), <m>
     auction item(s) in the own record; sent: yes` (never `report: not loaded (restart the game)` after the restart).
     Noted: 2026-12-23, `report: none` (no error entries, no unanswered auction items).

2. **The error entries** (FR-005 to FR-008; V131), only when the last section of `/okf debug`, "Errors and blocked
   actions", lists an entry of this version
   - Skipped on 2026-12-23: the error log was empty ("Errors and blocked actions: none").
   - [ ] Fish one cast that ends (a catch or a miss). `/okf debug` again: the line counts the addon's own entries (at
     most 10). Noted: ____
   - [ ] Log out, open `WTF/Account/<account>/SavedVariables/OneKeyFishing.lua`, find `["r"]` in the own record
     (`["shared"]` → `["records"]` → the record whose key is `["myID"]`'s value): each entry of `["e"]` has the
     context `["x"]`, the message `["m"]` with the file as `<path>.lua:<n>` (for example `Catch/Stats.lua:120`, no
     `Interface/AddOns/`), its stack lines `["s"]` in the same form, the count `["n"]`; no name, no chat text, no other
     addon's folder (V131). Paste one entry: ____

3. **Sharing off** (FR-003)
   - [x] Turn **Use the shared catch database** off. `/okf debug`: the line ends `sent: no (sharing off)`. Turn it on
     again: `sent: yes`. Noted: 2026-12-23, with no report in the record the line stayed `report: none` both ways
     (state `off`, then `active`); the `sent:` texts are proved by `tests/catchdb/problem_report_test.lua`.

4. **The harvest** (FR-012 to FR-014)
   - [ ] Run `npm run harvest -- <a saved file with records that carry a report>` (a friend's, or the own one of step
     2). The output has the section "Problem reports" with the version, and the errors or items of step 2; the
     section "Patch report" shows only when the data holds more than one game version. `seed/contributions.json` holds
     no `"r"`. If the run was only for this check, `git restore seed/contributions.json
     OneKeyFishing/CatchDB/SeedData.lua`. Noted: 2026-12-23, run on the author's saved data (318 records, every one
     1.11.0 or older and of game version 1.60.1): exit 0, no "Problem reports" section (no record carries `r` yet), no
     "Patch report" (one game version), `seed/contributions.json` holds no `"r"`; both files restored. The sections
     themselves are proved by `tests/tools/harvest_test.mjs`; seen in real data after the release.

## Results

- Date: 2026-12-23
- Client language: enUS
- Build: 1.60.1 (71619)
- Problems found: none; step 2 (V131) not run: the error log was empty
