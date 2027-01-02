---

description: "Task list for spec 045: collection mode (an optional build)"
---

# Tasks: Collection Mode (an Optional Build)

**Input**: `specs/045-collection-mode/` (spec, plan, research R1-R15, data-model, contracts/build.md,
contracts/collect.md, contracts/session-rules.md, quickstart)

**Tests**: included (CLAUDE.md, constitution V). A test task comes before its code and fails without it. While building,
run only the test files a task adds or edits (`npm test -- <filter>`), one run at a time; the full `npm test` runs once,
in T038, alone. `npm run check` runs after every task that changes a file.

**Numbers**: T001 to T037 were the first build; the change of 2026-12-31 added T041 to T056, which come before T038 to
T040. The phases are in the order of work.

**Paths**: the mode under `Collect/`, tests under `tests/collect/` and `tests/tools/`, tools under `tools/`.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: different files, no dependency on an unfinished task of its phase (test runs are still taken one by one)
- **[Story]**: US1 gather fast, US2 no released package holds it, US3 the reminder, US4 the languages

## Rules for this change

- **Under `OneKeyFishing/` only the five files of `Exchange/` that T045 to T047 name change** (FR-021; the fifth,
  `ShareNode.lua`, allowed by the author on 2026-12-31). A need for another
  one stops the work: ask the author. With no rule set, the exchange sends what it sent before.
- **The addon only calls the player** (FR-013): no input, no stop of a logout, no change of the away mark.
- **Off costs nothing** (FR-020): no timer and no poll while the mode is off, no hook before its first use, no frame
  before the page's first show.
- Every visible text through `ns.L`, none looked up while the files load; help, report and log are English.
- The mode's documents name no other repository and carry over no other history (research R11).
- Nothing is installed into the game before T039's condition.

## Phase 1: Setup

- [X] T001 With `/speckit-constitution` amend `.specify/memory/constitution.md` to 1.11.0 with the text of plan.md,
  "Constitution Check" (approved by the author on 2026-12-31): the bullet in Principle VI after the libraries, the
  addition in Technical Constraints, the sync report, the version line (Last Amended 2026-12-31)
- [X] T002 [P] Add `Collect` to the `ignore` list of `.pkgmeta`, and the commented `# OKF_COLLECT=1` with one sentence
  and the path `docs/architecture/collect.md` to `.env.example`

## Phase 2: Foundational (blocks every story)

- [X] T003 Write `tests/tools/collect_build_test.mjs`, first part: `envValue` (environment before file, quotes, none),
  `collectFiles` on a temporary root (the order of contracts/build.md; no folder and a part of the files give what
  exists; an unknown Lua file is an error), `collectMissing`, `collectToc` with LF and with CRLF
- [X] T004 In `tools/addon.mjs` add `envValue(name)` and use it in `addonsDir`; add `COLLECT_DIR`, `collectFiles(root)`,
  `collectMissing(root)` and `collectToc(tocText, files)` as contracts/build.md says; T003 passes
- [X] T005 In `tools/check.mjs` accept Lua files under `Collect/` and hold them to the addon's code rules: syntax, line
  length, ASCII (its translations excepted), declared globals (their use counts for `.luacheckrc`), packager keywords,
  `SetFont`, no `<Module>.private` of the addon; `CreateFrame` is allowed there. Add `tests/collect/` to the naming rule
  of test files (`TEST_FOLDERS` knows only the addon's folders, so the module names come from `Collect/`)
- [X] T006 In `tests/run.mjs` hand the Lua tests `COLLECT_FILES` (`../Collect/<file>` in load order, the files that
  exist); in `tests/wow.lua` add `load_addon_with_collect(beforeLogin)` and a way for `login_with` to load those files
  after `TOC_FILES`; the plain `load_addon` stays without them

**Checkpoint**: the folder can exist, is checked, and can be loaded by a test.

## Phase 3: User Story 1 - Gather fast (P1)

**Goal**: the mode turned on and off by the command, the menu and the page, with its session rules and its time.

**Independent test**: `npm test -- collect/mode_state`, `collect/toggle_page`, `collect/rate`.

- [X] T007 [P] [US1] Write `tests/collect/mode_state_test.lua`: off at first; on sets the rules `{ gap = 25,
  strangerChance = 1, offerOthers = false }`, off resets them; end by time, by the player and by sharing turned off,
  each with its own chat line and counts, sharing at once and not at the next check; refused while sharing is off; a
  start while on gives a new end and keeps the counts; a `/reload` keeps it, a login ends it; lengths 30 to 720, default
  120; saved values of a wrong type count as missing; the command's four forms of this story (none, minutes, `stop`,
  `log`; `alarm` is T019's) and an unknown word; its sorted place in `ns.COMMANDS`; the line of `/okf share`, which
  names the mode, and the section of `/okf debug`; the log keeps the last 40 events; a login of the plain addon with a
  saved `collect` table neither fails nor changes it
- [X] T008 [P] [US1] Write `tests/collect/toggle_page_test.lua`: the page is the last one and is built at its first
  show; the checkbox, the length buttons, the state's text; the checkbox is disabled while sharing and the mode are off;
  the page follows `SETTINGS_CHANGED("collect")`, and shown with the mode off it runs no timer and no `OnUpdate`; the
  menu's last entry says what a click does and does it
- [X] T009 [US1] Create `Collect/Locales/enUS.lua`: `ns.Collect = {}`, the keys of the page, the menu and the mode's
  chat lines (contracts/collect.md, "The texts"; no key the addon already lists)
- [X] T010 [US1] Create `Collect/Mode.lua`: the saved state of data-model.md (without the fields of the reminder), the
  public functions of contracts/collect.md, the 10 s check that arms itself only while on, start, end, `/reload` and
  login, the log, `Collect.private` with its hook points
- [X] T011 [US1] In `Collect/Mode.lua` add the entry of `/okf collect` (minutes, `stop`, `log`, the English line for
  another word), `Share.AddStatusLine` and `Debug.AddSection`; T007 passes
- [X] T012 [US1] Create `Collect/Page.lua`: the page through `SettingsUI.CreatePage` and `SettingsUI.AddPage` at
  `PLAYER_LOGIN`, redrawn once a second only while shown with the mode on, and the entry through
  `ns.MinimapMenu.AddEntries`; T008 passes
- [X] T013 [US1] Move the network harness of `tests/exchange/channel/sim_test.lua` into
  `tests/exchange/channel/sim_net.lua`, loaded by both users (as `tests/fishing/gear_bonus_data.lua` is), its rules
  settable per node; run `sim_test`: the same results as before the move
- [X] T014 [US1] Write `tests/collect/rate_test.lua` on that harness: in one simulated hour the collecting node gains at
  least 2.5 times the records of an ordinary node (SC-003, changed on 2026-12-31), sends only its own record, starts at least 25 s apart, one
  session at a time, keeps the 30 minutes before the same player (the pause of the channel's peers; 10 in a group), and
  no node of the network passes its hourly budget. Written and measured (3.0 times); it is done when T049 has the new bar

**Checkpoint**: the mode works in tests; nothing can install it yet.

## Phase 4: User Story 2 - No released package holds it (P1)

**Goal**: only `npm run install-addon` with the switch adds the mode, and the check guards that.

**Independent test**: `npm test -- collect_build`.

- [X] T015 [US2] Extend `tests/tools/collect_build_test.mjs`: the package list of the real TOC holds no `Collect/` and no
  tool that makes a package or a link knows the switch; an installation into a temporary folder without the switch equals the
  source file by file, with it differs only by `Collect/` and the TOC's added lines, and without it again leaves nothing
  behind (a made-up complete `Collect/` in a temporary root: the real one is complete only after US4); an incomplete set
  is refused and the target stays as it was; each guard error of contracts/build.md on a small example, naming the file
- [X] T016 [US2] In `tools/addon.mjs` add `installFiles(source, target, collect)` (empties the target, copies, adds the
  mode, refuses an incomplete set by `collectMissing` before it touches the target) and use it in `tools/install.mjs`,
  which reads the switch and prints one of the two lines of contracts/build.md
- [X] T017 [US2] In `tools/addon.mjs` add `collectProblems(...)` (a TOC line under `Collect/`, a folder
  `OneKeyFishing/Collect`, `.pkgmeta` without the entry, an addon file that names `ns.Collect`) and report them in
  `tools/check.mjs`; T015 passes
- [X] T018 [US2] By hand: with `OKF_COLLECT=1` in the environment run `npm run dev` and compare the file list and hashes
  of `dist/OneKeyFishing` with a run without it: identical (SC-001). `npm run install-addon` is not run here

**Checkpoint**: both P1 stories done.

## Phase 5: User Story 3 - The player is called back (P2)

**Goal**: the reminder before the game's logout, with the player's sound settings always given back.

**Independent test**: `npm test -- collect/away_call`, `collect/sound_settings`, `collect/idle_cost`.

- [X] T019 [P] [US3] Write `tests/collect/away_call_test.lua`, the calls: 20 minutes after the mark, once per absence;
  none when the mark went before; only the own character's mark; at `PLAYER_CAMPING`, also when the mark was not noticed
  yet, then 25 minutes later; none for the player's own logout or exit; a mark first seen by the check or at a start
  calls a minute later, with the text without a number; a `/reload` keeps the time and the right one of the two texts, a
  loading screen changes nothing; no `FlashClientIcon` or a refused sound still gives the chat line; the test call of
  `/okf collect alarm` after 10 s, uncounted, needing the mode, dropped when it ends meanwhile. Add the stubs it needs
  to `tests/wow.lua`: `Logout`, `Quit`, `FlashClientIcon`, a settable away mark, a refused `PlaySound`
- [X] T020 [P] [US3] Write `tests/collect/sound_settings_test.lua`, the table of data-model.md, "Sound settings": the
  saved values before the first change; back after the call, at each end of the mode, at a logout, a `/reload` and the
  login with values still saved; a value changed by hand stays; `1` and `1.0` are equal; a second call keeps the first saved
  values; fishing mode started before and after the mode, ended before and after it, still on at a logout and a
  `/reload`, and its switch turned off meanwhile
- [X] T021 [P] [US3] Write `tests/collect/idle_cost_test.lua`: with the mode never turned on, and after its end, no
  timer of the mode, no hook on `Logout` or `Quit` before the first start, no `UnitIsAFK` call from `Collect/`, no frame
  before the page's first show
- [X] T022 [US3] Create `Collect/Reminder.lua`: the absence of data-model.md, the events (`PLAYER_FLAGS_CHANGED` through
  `ns.RegisterUnitEvent`), the hooks at the first start of a session, the call (icon, sound 8960 three times 1.5 s
  apart, chat line); add its texts to `Collect/Locales/enUS.lua` and `FlashClientIcon` to `.luacheckrc`; T019 passes but
  for the test call (T024)
- [X] T023 [US3] In `Collect/Reminder.lua` add the sound settings: "Sound in Background" for the whole mode, the game's
  sound and master volume for a call, the put-back rules, `PLAYER_LOGOUT`, `MODE_CHANGED`; T020 passes
- [X] T024 [US3] Add `/okf collect alarm` in `Collect/Mode.lua`, the reminders in the page's state, the status line, the
  end's chat line and the report section (the held sound settings); T019 and T021 pass, `collect/mode_state` and
  `collect/toggle_page` still do

**Checkpoint**: the behaviour is complete, in English.

## Phase 6: User Story 4 - The player's language (P2)

**Goal**: every text of the mode in all ten languages, none of it in a release.

**Independent test**: `npm test -- collect/texts`; `npm run check` fails when a key is missing.

- [X] T025 [US4] Write `tests/collect/texts_test.lua`: for each of the ten languages every key has a text with the same
  `%` marks in the same order; the page, the menu entry and the chat lines come in the chosen language; the addon's own
  texts of that language are still there; no lookup while the files load
- [X] T026 [US4] Add `ns.Collect.Translate(code, fill)` to `Collect/Locales/enUS.lua` (research R4: it wraps the
  language's fill, the addon's first)
- [X] T027 [P] [US4] Write `Collect/Locales/ukUA.lua` (the author reviews it)
- [X] T028 [P] [US4] Write `Collect/Locales/deDE.lua`, `Collect/Locales/frFR.lua`, `Collect/Locales/esES.lua`,
  `Collect/Locales/esMX.lua` and `Collect/Locales/ptBR.lua`, with the words the addon's own locale files use
- [X] T029 [P] [US4] Write `Collect/Locales/koKR.lua`, `Collect/Locales/zhCN.lua` and `Collect/Locales/zhTW.lua`,
  likewise
- [X] T030 [US4] In `tools/addon.mjs` add `collectTextProblems(...)` (contracts/build.md, "Texts": unknown, unused,
  repeated and missing keys, naming key and language), report them and `collectMissing` in `tools/check.mjs`, and test
  each on a small example in `tests/tools/collect_build_test.mjs`; T025 passes

**Checkpoint**: all four stories done.

## Phase 7: Documents, review, commit

- [X] T031 [P] Write `docs/architecture/collect.md`: what the mode does, its effect on other players (research R5, with
  both pauses), the switch, the reminder and what it never does, the sound rules, the files, the tests (FR-019)
- [X] T032 [P] Update `CLAUDE.md`: `Collect/` in the project section, the layers, the module table, the commands'
  exception, the check, the constitution's version
- [X] T033 [P] Update `docs/architecture/core.md` (Layers; the saved field `collect`), `docs/architecture/exchange.md`
  (who uses the session rules), `docs/development.md` (the switch, the test folder), `docs/languages.md` (the mode's
  texts), `docs/README.md` and `README.md` (layout)
- [X] T034 [P] Add the facts of research R6 and R7 (away after 5 minutes, the logout 25 minutes later with 20 s, the
  icon, the muted background) to `docs/forever-api.md`, dated 2026-11-26
- [X] T035 [P] Write `docs/checklists/collection-mode.md` from quickstart.md, "In the game" (SC-004's two measurements
  included), and list it in `docs/checklists/README.md`
- [X] T036 Check that `OneKeyFishing/README.md` and `CHANGELOG.md` do not mention the mode, `git diff --stat` shows no
  file under `OneKeyFishing/`, and a search of the change finds no name of another repository or account
- [X] T037 Review rounds over the whole change until no real finding is left; then dead code, duplicates and texts that
  no code uses

## Phase 8: User Story 1 again - the sending limit does not stop the gathering (P1)

**Goal**: an hour of collecting with a large database goes on to its end; the ordinary exchange does not change (plan.md
"Changed on 2026-12-31", research R12 to R15, contracts/session-rules.md).

**Independent test**: `npm test -- collect/rate`: the node with 500 records of its own realm gathers for the whole
simulated hour, with no message dropped for the budget and room for one more session at its end.

- [X] T041 [US1] In `tests/exchange/channel/sim_net.lua` give the harness, each off unless a network asks for it: a node's
  own budget (its `rules.budget`, else `Comm.BUDGET`), the whisper pace (a part of 240 bytes every 0.5 s, each part
  calling the receiver's `Node:Heard`) and `env.busy` (true while the node's whispers are still going out), and a count
  of the messages dropped per node. `Net.BusiestHour(info)` gives the busiest hour of one node, without an argument that
  of all, as now. In a network with the pace a part counts into the hour when it goes out, and
  `env.canSend(bytes)` is the sum of `Comm.CanSend`: the hour's bytes, the bytes still queued, `bytes` with 10 % for the
  part headers and one more message of 255, within the node's budget. Run `sim_test`: the same numbers as before
- [X] T042 [P] [US1] Test the list in `tests/exchange/share/own_list_test.lua`: with `offerOthers = false` a `DIFF` has the
  units of the own ID only (every epoch held of it), as initiator and as responder; its first word is unchanged; the
  other side's records still arrive and it asks for no other player's record; an own record goes only when at least
  half of the budget is still free after it, else the session ends as usual and the other side's records are kept; a peer
  that lacks only that record gets no second session while neither side's data changed and there is no room for it, may
  get one after a change of either side (a record gathered from a third player), in which the record is held back again,
  and gets the record once there is room, also when the room comes from the ordinary rules being back; with `offerOthers = true` the `DIFF` text is exactly the one built
  from every unit of the differing parts, and the records go up to the whole budget
- [X] T043 [P] [US1] Test the budget in `tests/exchange/comm/raised_budget_test.lua`: `Comm.SetBudget` within "51,200 (the
  ordinary one, the default) to 204,800", nil for the ordinary one, a value that is no number changes nothing,
  the budget in force returned; `CanSend` and a message's first part follow it at once; the pace stays 0.5 s; back at the ordinary one with more than
  that sent only `BYE` goes out until the hour has rolled on; `Comm.BUDGET`, `Share.MESSAGE_LIMIT` and the part flood
  limit do not move; `Comm.Describe` names the budget in force
- [X] T044 [US1] Extend the test "Share.SetSessionRules clamps, ResetSessionRules restores" in
  `tests/exchange/share/protocol_test.lua`: `budget` in `SetSessionRules`, `SessionRules` (a copy) and `ResetSessionRules`,
  its bounds, the other rules untouched by it, the line of `Share.Describe`
- [X] T045 [US1] In `OneKeyFishing/Exchange/Comm.lua` add `Comm.SetBudget(bytes)` and `Comm.GetBudget()` (bounds 1 and 4
  times `BUDGET`, here only; `SetBudget` returns the budget in force), used by `Comm.CanSend`, `Deliver` and `Comm.Describe`; `Comm.BUDGET` stays; T043 passes
- [X] T046 [US1] Add the rule `budget` to `P.DefaultRules` in `OneKeyFishing/Exchange/Share.lua` and to
  `Share.SetSessionRules`, `ResetSessionRules`, `SessionRules` and `RulesLine` in `OneKeyFishing/Exchange/ShareGame.lua`
  (with its comment); `SetSessionRules` and `ResetSessionRules` hand it to `Comm.SetBudget` and keep what that returns;
  T044 passes
- [X] T047 [US1] In `Node:SendDiff` of `OneKeyFishing/Exchange/ShareProtocol.lua` name the units of the own ID only when
  `self.rules.offerOthers == false`; in `OneKeyFishing/Exchange/ShareNode.lua` add `Node:HasRoom(bytes)`
  (contracts/session-rules.md: with that rule half of `self.rules.budget` on top) and use it in `Node:Idle` for
  `idle.room`; in `Node:SendRecords` ask it instead of `self.env.canSend(#text)`, `session.heldBack` staying `#text`; T042
  and `exchange/share/protocol_test` pass
- [X] T048 [US1] In `Collect/Mode.lua` add `budget = 200 * 1024` to the rules and the budget to the debug section; extend
  `tests/collect/mode_state_test.lua` (on, off, a `/reload`, sharing off)
- [X] T049 [US1] Extend `tests/collect/rate_test.lua` for the new SC-003: a second network with the whisper pace, whose
  collecting node holds 500 records the others lack, one hour: no message of it dropped for the budget, sessions until
  the last ten minutes, its `env.canSend()` still true at the end (a used up budget drops nothing, it only starts no
  session), no peer ignores it, no ordinary node over 51,200 bytes (`Net.BusiestHour(info)` of
  each); the same with an own record of at least 25 KB, which at least one player gets: there the collecting node sends
  more than 51,200 bytes and at most 204,800 in the hour, and starts a session after it passed the 51,200 (spec.md, User
  Story 1, scenario 8); the first network's bar is 2.5 times. Each network at most about 30 s, the file
  under 90 s. T014 is done with it
- [X] T050 [US1] Check that the ordinary exchange is the same (FR-021): `own_list_test`, `raised_budget_test`,
  `protocol_test` and `sim_test` pass, one run each; `sim_test` prints the numbers it printed before T045; `git diff --
  tests/exchange` changes no expectation of an existing test but T044's; `git diff --stat -- OneKeyFishing` names
  `Comm.lua`, `Share.lua`, `ShareGame.lua`, `ShareNode.lua` and `ShareProtocol.lua` of `Exchange/` only. The other
  exchange tests run in T038's full run (constitution V: no whole area in between)

- [X] T055 [US1] Change step 7 of `docs/checklists/collection-mode.md` (the hour on the realm where 50 KB ended after 20
  minutes; `/okf debug`: the traffic, "send results" with `0` only) and its setup (spec 044's measurements come later, the
  baseline with 1.12.0 from CurseForge). Write the same order where spec 044 still asks for the baseline before any
  install: the setup of "Before any code" in `docs/checklists/performance.md` (the installed build replaced by 1.12.0
  from CurseForge, not through an `npm run link` folder; `/okf debug` names 1.12.0; then the build without
  `OKF_COLLECT`) and T005 of `specs/044-performance/tasks.md` (the author's decision of 2026-12-31)

**Checkpoint**: the mode is ready for the author's installation.

## Phase 9: Documents, review, commit

- [X] T051 [P] Update `docs/architecture/exchange.md` (the rule `budget`, the list and the own record with
  `offerOthers = false`, `Node:HasRoom`, `Comm.SetBudget`) and `docs/architecture/collect.md`: the rules' table; "Everything
  else stays" without the 50 KB an hour; "The effect on other players" (others' records are no longer listed, so nobody
  asks for them; a held back own record comes later); "The rate" with the numbers measured in T049 instead of the 5 times
  and "open"; the silence of up to an hour after the mode's end, usual on another realm with a long own record
- [X] T052 [P] Update `specs/027-import-export/contracts/extension-points.md`: the rule `budget`, the list and the own record, "Not settable"
  without the budget, a reference to `specs/045-collection-mode/contracts/session-rules.md`
- [X] T053 [P] Update `CLAUDE.md`, "Cross-module rules": the send budget is raised by the session rule only, never by a
  direct call of `Comm.SetBudget` outside `Exchange/`; `Comm.BUDGET` stays the ordinary one, because the receiving limits
  come from it
- [X] T054 [P] Add to `docs/tech-debt.md`, "Open items" (low): `UnitIsAFK` in `OneKeyFishing/Catch/Stats.lua`
  (`ShouldTimerRun`) is tested without `ns.IsSecret`, an error in the chat lockdown with fishing mode and "pause while
  away" on; and to `docs/forever-api.md` the API facts of research R12 (no hourly limit in the export, the Retail rules
  as V10 assumes them, the pace against ChatThrottleLib's) and `UnitIsAFK` as a secret value
- [X] T056 Put the numbers measured in T049 into `specs/045-collection-mode/research.md` R13; then a review round over the
  change of phases 8 and 9 until no real finding is left, dead code, duplicates, and T036's search again (now with the
  five files of `Exchange/`). When this changes code after T039 has begun, name the checklist steps to repeat
- [X] T038 Remove the temporary sync report at the top of `.specify/memory/constitution.md`; `npm run check`, then the full
  `npm test` once, alone. When the author asks for the commit: one separate commit on `044-performance`, no push

## Phase 10: In the game (the author)

- [ ] T039 After phase 8 (T055 included) and with the author's word: `OKF_COLLECT=1` in `.env`, `npm run install-addon`, a restart, then
  the steps of `docs/checklists/collection-mode.md`, one per message. The measurements of spec 044 come later: the
  baseline with 1.12.0 from CurseForge, then a build without the mode (the author, 2026-12-31). Changed on 2027-01-02
  (the author left the order to the plan): spec 044's two measurements first, then this checklist
- [ ] T040 Write the results into `docs/checklists/collection-mode.md` and new facts into `docs/forever-api.md`; fix
  what failed, with a test

## Dependencies

- Phase 1 → Phase 2 → US1. US2 tests with a made-up `Collect/` and needs only Phase 2. US3 needs US1
  (`Collect.private`). US4 needs the final English texts, so it comes after US3. Phase 7 after all stories.
- Phase 8 after phase 7: T041 first; T042 to T044 before T045 to T047; T048 after T046; T049 after T041, T047 and T048;
  T050, then T055 last. Phase 9 after phase 8, T056 after T051 to T054, T038 last. Phase 10 needs phase 8; it does not wait for the
  commit.
- Within a story: tests, then code, in the order of the IDs.

## Parallel work

- US1: T007 and T008. US3: T019, T020 and T021. US4: T027, T028 and T029. Phase 7: T031 to T035.
- Phase 8: T042 and T043 (different files). Phase 9: T051 to T054.
- US2 and US3 touch different files and can be built side by side after US1.

## Strategy

- **MVP**: phases 1 to 4 (US1 and US2): a gathering that no release can hold. US1 alone is not a stopping point, because
  its guard is US2.
- Then the reminder, then the languages. Then phase 8, the part the author waits for in the game. One commit for
  everything, after T038.
