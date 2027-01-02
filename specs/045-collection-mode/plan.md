# Implementation Plan: Collection Mode (an Optional Build)

**Branch**: `044-performance` (a separate commit) | **Date**: 2026-12-31 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/045-collection-mode/spec.md`

## Summary

A folder `Collect/` in the repository root holds the mode: its state and session rules, the reminder, its settings page
and its texts in ten languages. `tools/install.mjs` copies it into the installed addon and adds its lines to the
installed TOC when `.env` or the environment says `OKF_COLLECT=1`. Nothing else reads the folder: `dist/`, the release
and the CurseForge package are made without it. The mode hangs on the extension points that exist (session rules, status
line, report section, menu entries, settings page), on `ns.COMMANDS` and on `ns.translations`. Decisions with their
reasons: [research.md](research.md).

**Changed on 2026-12-31, after the first build** (T001 to T037): in the game the collecting client stopped after 20
minutes at the exchange's 50 KB an hour. The addon gets three small changes in its session rules, the only ones under
`OneKeyFishing/` (research R12 to R15, [contracts/session-rules.md](contracts/session-rules.md)):

1. a node that offers only its own records (`offerOthers = false`) lists only those in its `DIFF`: a session costs about
   0.7 KB instead of up to 8 KB with the maintainer's 509 records;
2. a session rule `budget`, from the ordinary 50 KB to at most 200 KB an hour; the mode sets 200 KB;
3. with `offerOthers = false` an own record goes only while half of the budget stays free after it. On another realm
   everybody lacks it: at 10 KB it would end the gathering after about 19 sessions, at 32 KB after 6. The same check says
   when a peer that lacks only that record is asked again, so no session is repeated for nothing while neither side's
   data changed (research R15).

The ordinary budget stays 50 KB for every player (research R14).

## Technical Context

**Language/Version**: Lua 5.1 in the game (tests: fengari, Lua 5.3); Node.js 18+ (ES modules) for the tools

**Primary Dependencies**: the addon's namespace; no new package

**Storage**: `OneKeyFishingDB.collect` (account-wide, made by the mode at its first start;
[data-model.md](data-model.md))

**Testing**: `npm test` (`tests/collect/*_test.lua` with the stubs of `tests/wow.lua`; `tests/tools/*_test.mjs`)

**Target Platform**: World of Warcraft Forever, Interface 16001

**Project Type**: a game addon with build tools

**Performance Goals**: off: no timer, no poll, no frame before the page's first show, no hook before the first use; on:
one check every 10 s, and the open page once a second. An hour of collecting with 500 records held is not stopped by the
sending limit (SC-003)

**Constraints**: a release changes only by the three points above, which nothing in it uses; the messages keep their form, so
every released version understands them; no peer's flood limit is reached; ASCII and 120 characters a line but in the translations; secure and
protected calls: none

**Scale/Scope**: 3 Lua files, 10 locale files, 3 tools touched, about 20 texts; 5 files of `OneKeyFishing/Exchange/`, about 50 lines

## Constitution Check

| Principle | Verdict |
|---|---|
| I. Policy | Pass. No game action, no input, no reaction in the player's place: the reminder flashes, rings and writes. The exchange keeps its queue, its pace (a whisper every 0.5 s), its back-off and its pauses; the hourly budget stays a budget, 200 KB while collecting. At the pace's most, 510 bytes a second, it is under the 800 that ChatThrottleLib holds safe (R12). "No locked features": the shipped addon has none, the mode is not in it, and it is open code anyone may build |
| II. Language | Pass. Every visible text through `ns.L`, ten languages; commands, help, report and log English |
| III. Restorable state | Pass. Each sound CVar is saved before its change, put back only while it holds the addon's value, at the end and at a logout; a crash is a known limit (the game writes no saved variables then) |
| IV. Verified API | Pass. `FlashClientIcon` is guarded; the away and logout timings were seen on 2026-11-26 and go into `docs/forever-api.md`. The pace per second does not grow, so V10 (accepted) covers the budget; the checklist reads the send results after an hour |
| V. Checked and tested | Pass. `npm run check` covers `Collect/`; the full test run once, before the commit |
| VI. Module boundaries | Passes with amendment 1.11.0 (below, made): a frame, a command and Lua files outside `OneKeyFishing/` |

**Amendment 1.11.0 (MINOR), approved by the author on 2026-12-31**, added to Principle VI after the libraries:

> - A part that only the maintainer needs MAY live in its own folder in the repository root (`Collect/`, spec 045). It
>   is never released: only `npm run install-addon` adds it, and only when the git-ignored `.env` or the environment
>   asks for it; `npm run check` keeps it out of the TOC and the package. It loads after every file of the addon, no
>   file of the addon names it, and it MAY hold its own frames, its own translation files (`Locales/<code>.lua`, UTF-8
>   like the addon's) and add its own commands to `ns.COMMANDS`. Every other rule of this constitution holds for it. A
>   feature for players MUST NOT be built this way.

and to Technical Constraints: "Shipped files live in `OneKeyFishing/`" gets "(an optional part of Principle VI is not
shipped)".

**After the design** (also of the change of 2026-12-31): no other deviation; the verdicts stand. The new rule is general
(it names no collection mode), like the three of spec 027, so "no file of the addon names it" holds; no new amendment.

## Project Structure

### Documentation (this feature)

```text
specs/045-collection-mode/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/build.md       # the switch, the installed copy, the check
├── contracts/collect.md     # the module, the command, the texts
├── contracts/session-rules.md # the changes of the exchange
├── checklists/requirements.md
└── tasks.md                 # /speckit-tasks
```

### Source Code (repository root)

```text
Collect/                     # new, never released
├── Locales/enUS.lua         # the keys
├── Locales/<code>.lua       # nine translations
├── Mode.lua                 # ns.Collect: state, session rules, end, log, command, status line, report section
├── Reminder.lua             # the away stretch, the logout's countdown, the call, the sound settings
└── Page.lua                 # the settings page and the menu entry
tools/addon.mjs              # envValue (shared with addonsDir), the collect* functions, installFiles
tools/install.mjs            # adds the folder to the installed copy, says so
tools/check.mjs              # the code, text and package rules for Collect/
.env.example, .pkgmeta, .luacheckrc
tests/run.mjs, tests/wow.lua # COLLECT_FILES, load_addon_with_collect
tests/collect/               # mode state, away call, sound settings, page, texts, cost, rate
tests/tools/collect_build_test.mjs
OneKeyFishing/Exchange/Comm.lua          # Comm.SetBudget, Comm.GetBudget; Comm.BUDGET stays the ordinary one
OneKeyFishing/Exchange/Share.lua         # the default rule
OneKeyFishing/Exchange/ShareGame.lua     # the rule `budget` in Set/Reset/SessionRules and in /okf debug
OneKeyFishing/Exchange/ShareNode.lua     # Node:HasRoom, the one check of the room for a record; Node:Idle asks it
OneKeyFishing/Exchange/ShareProtocol.lua # with offerOthers = false: SendDiff lists the own units only, SendRecords asks Node:HasRoom
tests/exchange/channel/sim_net.lua       # a node's own budget, the whisper pace, "still sending"
tests/exchange/share/, tests/exchange/comm/ # the rule and the list
docs/architecture/collect.md # new; core.md, exchange.md, development.md, forever-api.md, docs/README.md, CLAUDE.md
docs/checklists/collection-mode.md
```

**Structure Decision**: a root folder, because the release packager takes the whole `OneKeyFishing/` folder: a file in
there ships whether the TOC lists it or not. Three files by job; ten small locale files, so the existing rules of the
check (ASCII, keys) apply as they are.

## Order of work

The order of tasks.md:

1. The constitution's amendment, the ignore entry, the tools' functions, the check of the code, the test harness.
2. `Mode.lua` with the English keys, the command, the status line and the report section; `Page.lua` and the menu entry;
   the rate test (SC-003).
3. The install and the guards of the package.
4. `Reminder.lua` with the sound settings; the cost test (FR-020).
5. The nine translations and the check of the texts.
6. Documents and the in-game checklist.
7. Review rounds, dead code and duplicates, `npm run check`, the full `npm test` once, alone.

Steps 1 to 6 are built, 7 was done for them once. The change of 2026-12-31 comes next, before the commit:

8. The harness: a budget per node, the whisper pace and "still sending"; the numbers of `sim_test.lua` must not move.
9. Tests first, then the rule `budget`, `Node:SendDiff`, `Node:HasRoom` with its two callers (`Node:SendRecords`,
   `Node:Idle`); an ordinary node's messages stay byte for byte the same.
10. `Collect/Mode.lua` sets the budget, its report shows it; the rate test proves the new SC-003, and the measured numbers
    go into research R13 and `collect.md`.
11. The checklist (the send results after an hour): from here on the author can install and gather.
12. Documents: `exchange.md`, `collect.md`, `CLAUDE.md` (the session rules), the contract of spec 027.
13. Step 7 again for the whole change; what it changes after the author has begun in the game is checked there again.

In the game: the author installs the build with the switch when it is ready. The measurements of spec 044 follow later,
with 1.12.0 from CurseForge for the baseline (decided 2026-12-31).

## Found on the way

| Finding | What happens with it |
|---|---|
| `UnitIsAFK` answers with a secret value in the chat lockdown (a boss fight in an instance), and testing it raises an error | Fixed in `Collect/Reminder.lua` with a test. The same unguarded test is in the addon, `Catch/Stats.lua` (`ShouldTimerRun`, only in fishing mode with "pause while away"): not part of this feature, a line for `docs/tech-debt.md` |
| A crash leaves no saved file, so the sound settings cannot come back after one | A known limit in spec.md; the promise is gone |
| A channel stranger heard during a session or within 25 s of a start is not remembered | Written down in FR-008 and `collect.md`. A queue for strangers is a possible later gain: with the short list the players heard are the limit (research R13) |
| The mode can be on while the exchange has not started (the first notice never closed) | A known limit in `collect.md` |
| The hour's traffic is counted in memory, so a `/reload` starts it at 0 | Left as it is: the peers keep their own counts. Until the change is built it is the way past the 50 KB |
| Records spread by themselves only inside one faction's channel (and most likely one realm); Battle.net friends and a player with characters on both realms are the bridges | No change: it is why the maintainer collects on other realms and why the harvest stays needed. While collecting, the client is no such bridge |

## Risks

| Risk | Answer |
|---|---|
| The folder slips into a release | It is outside the packaged folder; `.pkgmeta` ignores it; the check refuses a missing ignore entry, a TOC line and a copy inside `OneKeyFishing/`; a test proves that the package list holds nothing of it and that no packaging tool knows the switch |
| The addon's next change breaks the mode unseen | `tests/collect/` runs on the real addon in every `npm test`, also in CI |
| The mode is on when the build without it comes | A logout or a reload already puts the sound settings back; the session rules live in memory only |
| The raised budget meets a limit of the game nobody knows | Same pace, same back-off: a throttle holds the queue 2 to 8 s; `/okf debug` counts the send results, and the checklist reads them after an hour |
| Peers ignore the collecting client as a flooder | They count per sender: 1,160 units of 240 bytes an hour, about 278 KB, more than the whole raised budget even if one peer got all of it; tested with a peer on the ordinary limits |
| The mode ends with more than 50 KB sent in the last hour | The ordinary budget holds at once: the client sends nothing more until the hour has rolled on. Rare with an empty own record (18 KB an hour in the simulation), usual on another realm with a long one, which may take up to about 90 KB. Nothing is lost: it is for an hour at most; written in spec.md, Edge Cases, and `collect.md` |
| Two owners of "Sound in Background" (fishing mode too) | The rules of data-model.md, "Sound settings", with a test for each order of start and end |

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|---|---|---|
| Lua files, a frame and a command outside `OneKeyFishing/` (Principle VI) | The code must be in the public repository and in no release | Inside `OneKeyFishing/` the packager ships it to every player; behind a key in the game it is a locked feature (Principle I) and protects nothing |
