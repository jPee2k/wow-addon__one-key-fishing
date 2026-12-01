---

description: "Task list for spec 033: the weapons when fishing mode is interrupted"
---

# Tasks: The Weapons When Fishing Mode Is Interrupted

**Input**: `specs/033-weapons-interrupted/` (spec with the clarification of 2026-11-30, plan, research R1-R12,
data-model, contracts/weapons-key.md, quickstart, verification V89-V92)

**Tests**: included (CLAUDE.md, constitution V: Gear, Action and Mode logic gets a test when it changes; each new
behaviour test fails on the code of 1.8.1). Tests run in fengari (Lua 5.3); the addon stays free of 5.1/5.3
differences.

**Paths**: addon files under `OneKeyFishing/`, tests under `tests/<area>/`, documents in the repository root.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**: US1 my weapons come back after I die while fishing, US2 one press in a fight gives me my weapons, US3
  no fishing mode while dead

## Architecture rules for this change (CLAUDE.md, constitution I, III, V, VI)

- **Everything stays in layer 1** (`Fishing/Gear.lua`, `Fishing/Action.lua`, `Fishing/Mode.lua`) plus the report
  (`Core/Debug.lua`); modules talk by function calls (`Gear.WeaponsToReturn`, `Gear.WeaponsDeferred`,
  `Gear.DescribeWait`, `Action.RefreshWeapons`, `Action.DescribeWeapons`). **No new message, saved field, setting or
  module**; no `DB_SCHEMA` bump.
- **Every equip is the player's key press**: the game's own `/equipslot` in the secure button's macro text. The addon
  never ends a cast itself (`SpellStopCasting` is blocked for addon code) and never equips on an event in a fight.
- **Attributes and bindings only out of combat**: `Action.RefreshWeapons()` and every `SetOverrideBindingClick` /
  `ClearOverrideBindings` / `SetAttribute` check `InCombatLockdown()` first.
- **The macro text** (research R2, verbatim):
  `/stopcasting [combat,channeling:<C_Spell.GetSpellName(fishingSpellID)>]`, `/equipslot [combat] 16 item:<mainID>`,
  `/equipslot [combat] 17 item:<offID>`, joined by `"\n"`. The main-hand line only when slot 16's record has a
  `previous` item; the off-hand line only with the main-hand line and slot 17's `previous` item; the `/stopcasting`
  line only with an equip line; none: `macrotext` nil.
- **The button** (research R4): `CreateFrame("Button", "OneKeyFishingWeaponsButton", UIParent,
  "SecureActionButtonTemplate")`, `RegisterForClicks("AnyDown")`, attributes `type = "macro"` and `useOnKeyDown =
  true`; `PostClick` runs `ns.Mode.Toggle()`. Its owner: `CreateFrame("Frame", "OneKeyFishingToggleOwner", UIParent)`,
  no state driver. Both in `Fishing/Action.lua` (already in `FRAMES_OUTSIDE_UI`).
- **Order in `RestoreSlots`** (data-model.md): dead or a ghost → lockdown → the wait for answers → a cast → the slots.
- **Texts**: `L["Cannot enter fishing mode while dead."]`, `L["Press %s to take your weapons back."]`; nine
  translations each in the same change; no `L[...]` while the files load.
- **New API global**: `UnitIsDeadOrGhost` (`.luacheckrc` `read_globals`).
- **VERIFY markers**: `-- VERIFY(V89): <what>` at the off-hand line of the macro text, `-- VERIFY(V90): <what>` at the
  revival handler in `Fishing/Gear.lua`, `-- VERIFY(V91): <what>` at the `/stopcasting` line.

---

## Phase 1: Setup

- [X] T001 Run `npm run check` and `npm test` on `033-weapons-interrupted` before any change and note the counts
  (files, globals, tests passed) for T040

---

## Phase 2: Foundational (stubs and the new global)

**Purpose**: the game state every story's tests need.

**⚠️ CRITICAL**: no user story work begins before this phase is done.

- [X] T002 In `tests/wow.lua` add, in the "Fishing mode in a fight" block (next to `equip_calls = {}`) and its
  header comment: `player_dead = false`, `player_ghost = false`; `UnitIsDead(unit)`, `UnitIsGhost(unit)` and
  `UnitIsDeadOrGhost(unit)` answering them for `"player"` (false for other units); `spell_names = {}` and
  `C_Spell.GetSpellName(spellID)` returning `spell_names[spellID]`. Each test file runs in a fresh Lua state, so no
  reset helper is needed
- [X] T003 [P] Add `UnitIsDeadOrGhost` to `read_globals` in `.luacheckrc`
- [X] T026 Amend `.specify/memory/constitution.md` Principles I and III to 1.6.0 through `/speckit-constitution`
  (analysis C1, done 2026-11-30 before any code): a death may end fishing mode and a swap may finish at the revival;
  no equip while dead; in a fight the weapons return on the player's press of the toggle key through the addon's
  secure button; the addon never ends a cast itself. The Sync Impact Report comment was removed after
  the final review (2026-12-01)
- [X] T027a Update the hard rule of `CLAUDE.md` to match (a death, a revival, the toggle key in a fight; done
  2026-11-30)

**Checkpoint**: `npm run check` and `npm test` pass unchanged.

---

## Phase 3: User Story 1 - My weapons come back after I die while fishing (Priority: P1) 🎯 MVP

**Goal**: a death ends fishing mode; nothing is asked of the game while dead or a ghost; the revival restores the
gear (FR-001 to FR-005, FR-007).

**Independent Test**: `tests/fishing/gear_death_test.lua` and the death cases of `tests/fishing/mode_death_test.lua`;
in game, die in fishing mode and revive at the corpse: the weapons are back within 3 s.

### Tests (write first; they fail on 1.8.1)

- [X] T004 [P] [US1] Create `tests/fishing/gear_death_test.lua` (fishing mode off, `owe_gear()`): (a) `player_dead =
  true`, `ns.Gear.Restore()` → no equip call, `ns.charDB.gearSwap` keeps its three entries, no `restoring` mark set;
  (b) `player_dead, player_ghost = false, true`, `fire("PLAYER_ALIVE")` → still no equip call; (c) `player_ghost =
  false`, `fire("PLAYER_UNGHOST")` → one equip call per owed slot; (d) a fresh owe, dead, restore, then alive and
  `in_combat = true`, `fire("PLAYER_UNGHOST")` → no equip call; `in_combat = false`, `fire("PLAYER_REGEN_ENABLED")`
  → the equips; (e) `PLAYER_ALIVE` with the character alive (a resurrection before the release) restores;
  (f) `ns.Gear.RestoreWeapons()` while dead asks nothing; (g) a revival with nothing owed asks nothing;
  (h) `enter_world(false, true)` while dead with gear owed: no equip until `PLAYER_UNGHOST`; (i) a restore deferred by
  a cast (`channel_info` set, `ns.Gear.Restore()`), then a death, then the channel's stop and `advance(0.3)` → no
  equip call; `PLAYER_UNGHOST` alive → the equips
- [X] T005 [P] [US1] Create `tests/fishing/mode_death_test.lua` with the death cases (M1): (a) fishing mode on out of
  combat, `player_dead = true`, `fire("PLAYER_DEAD")` → `ns.Mode.IsActive()` false, the line "Fishing mode OFF." and
  the saved CVars restored; (b) mode on, `in_combat = true`, `fire("PLAYER_DEAD")` → still active and
  `ns.Mode.IsExiting()` true; then `in_combat = false`, `fire("PLAYER_REGEN_ENABLED")` → off; (c) the same with
  `ns.db.settings.exitOnCombat = false`; (d) `PLAYER_DEAD` with the mode off changes nothing

### Implementation

- [X] T006 [US1] In `OneKeyFishing/Fishing/Gear.lua` `RestoreSlots(onlySlots)`: first check
  `UnitIsDeadOrGhost("player")`; when true set the new local `restoreAfterRevival = true` (only when
  `ns.charDB.gearSwap` is not nil) and return before anything else (no `Ask`, no record or `queued` change). Comment:
  the game refuses an equip while dead or a ghost (UI_ERROR_MESSAGE 174, no answer: spike of 2026-11-30)
- [X] T007 [US1] In `OneKeyFishing/Fishing/Gear.lua` register `PLAYER_UNGHOST` and `PLAYER_ALIVE` to one handler:
  when `restoreAfterRevival` and not `UnitIsDeadOrGhost("player")` and not `ns.Mode.IsActive()`, clear the flag and
  call `RestoreSlots(nil)` (in the lockdown it becomes `restoreAfterCombat`). Mark it `-- VERIFY(V90): a revival by
  the spirit healer or another player's resurrection fires one of these with the character alive`
- [X] T008 [US1] In `OneKeyFishing/Fishing/Gear.lua` add `Gear.DescribeWait()` (contract G5): `"revival"` when
  `restoreAfterRevival`, `"the fight's end"` when `restoreAfterCombat`, `"the cast's end"` when `deferredSlots`, else
  nil
- [X] T009 [US1] In `OneKeyFishing/Fishing/Mode.lua` register `PLAYER_DEAD`: with `active`, call `Mode.Exit()` (in the
  lockdown it sets the pending exit and prints its line once; out of combat it leaves at once). Comment: the death
  comes before the fight's end, still in the lockdown (spike S7); it ends the mode whatever `exitOnCombat` says (D2)

**Checkpoint**: T004 and T005 pass; every older test passes.

---

## Phase 4: User Story 2 - One press in a fight gives me my weapons (Priority: P1)

**Goal**: the toggle keys, while fishing mode is on, click the weapons button; one press in a fight ends a Fishing
cast and brings the weapons back; the mode leaves after the fight; the hint names the key (FR-008 to FR-018a).

**Independent Test**: `tests/fishing/weapons_key_test.lua`, the hint cases of `tests/fishing/mode_combat_test.lua`,
the guard of `tests/fishing/gear_combat_test.lua`; in game, a press in a fight with and without a cast.

### Tests (write first; they fail on 1.8.1)

- [X] T010 [P] [US2] Create `tests/fishing/weapons_key_test.lua`: `bindings["ONEKEYFISHING_TOGGLE"] = { "SHIFT-`",
  "F8" }`, `spell_names[7620] = "Fishing"`, `OneKeyFishingToggleOwner` and `OneKeyFishingWeaponsButton` read as
  globals. (a) mode off: no override on the toggle owner; (b) `enter_fishing_mode()` → both keys
  `"CLICK OneKeyFishingWeaponsButton:LeftButton"`; the button's `type` "macro", `useOnKeyDown` true; (c) records of a
  mace and a shield (`gearSwap[16] = { previous = "|Hitem:1415|h", equipped = 6256 }`, `[17] = { previous =
  "|Hitem:2212|h", equipped = false }`) and `fire("PLAYER_EQUIPMENT_CHANGED", 16, false)` → `macrotext` is the three
  lines of research R2 with `Fishing`, 1415 and 2212; (d) only slot 16 → two lines; (e) slot 16 `previous = false`
  with slot 17 → nil; (f) no records → nil; (g) `in_combat = true`, records changed and the event fired → the text
  unchanged; (h) `scripts.PostClick` out of combat → the mode is off and both overrides gone; (i) mode on, `in_combat
  = true`, `PostClick` → still active, `IsExiting()` true, one "Leaving fishing mode after combat." line, the same
  with `ns.db.settings.exitOnCombat = false` (FR-013); (j) the
  fishing key's combat snippet (run as in `key_combat_test.lua`) leaves the toggle owner's overrides; (k)
  `bindings` changed to `{ "F7" }`, `fire("UPDATE_BINDINGS")` out of combat → F7 bound, SHIFT-` and F8 free;
  (l) `ns.Action.DescribeWeapons()` names the keys and `main 1415, off 2212, stops Fishing`, or `nothing`
- [X] T011 [P] [US2] Extend `tests/fishing/mode_combat_test.lua` (M3): mode on, `exitOnCombat` on, records of a mace,
  `channel_info` of a Fishing channel, `bindings["ONEKEYFISHING_TOGGLE"] = { "F8" }`, `fire("PLAYER_REGEN_DISABLED")`
  → a chat line containing the `GetBindingText("F8")` text and not "Leaving fishing mode after combat."; without a
  toggle key → the old line; without a channel (the weapons come back) → the old line; another cast
  (`UnitCastingInfo` overridden in the test to return a spell, no Fishing channel) → the old line; `exitOnCombat` off →
  no line
- [X] T012 [P] [US2] Extend `tests/fishing/gear_combat_test.lua` (R9 guard): `owe_gear()` with fishing mode on and
  leaving, `in_combat = true`, the press's result simulated (`inventory[16], inventory[17] = 101, 102` and
  `PLAYER_EQUIPMENT_CHANGED` for both), then `in_combat = false`, `fire("PLAYER_REGEN_ENABLED")` → equip calls only
  for the head slot, the weapon records dropped

### Implementation

- [X] T013 [US2] In `OneKeyFishing/Fishing/Gear.lua` add `Gear.WeaponsToReturn()` (contract G1): from
  `ns.charDB.gearSwap`, `ns.ItemIDFromLink(entry.previous)` of slot 16 when its `previous` is a link, then of slot 17
  only with a main hand; returns `mainID, offID` or nil
- [X] T014 [US2] In `OneKeyFishing/Fishing/Gear.lua` add `Gear.WeaponsDeferred()` (contract G2): true when
  `deferredSlots == true` or it holds the main hand or the off hand
- [X] T015 [US2] In `OneKeyFishing/Fishing/Action.lua` create the weapons button and its owner (the architecture rules
  above), with a header comment on why (spike S1-S3: an override set out of combat stays through the fight; the game's
  `/equipslot` from a secure click works in the lockdown; `_onstate-combat` clears only `OneKeyFishingBindingOwner`)
- [X] T016 [US2] In `OneKeyFishing/Fishing/Action.lua` add `Action.RefreshWeapons()` (contract A2): nothing in the
  lockdown; else build the macro text of research R2 from `ns.Gear.WeaponsToReturn()` and
  `C_Spell.GetSpellName(fishingSpellID or ns.GetFishingSpellID())`, and set `macrotext` only when it changed. Marks:
  `-- VERIFY(V91): ...` at the `/stopcasting` line, `-- VERIFY(V89): ...` at the off-hand line. Call it from
  `Action.Enable` and from handlers of `PLAYER_EQUIPMENT_CHANGED`, `PLAYER_REGEN_DISABLED` (Action's existing handler,
  before `paused`) and `PLAYER_REGEN_ENABLED`
- [X] T017 [US2] In `OneKeyFishing/Fishing/Action.lua` bind the toggle keys (contract A1, A4): a local
  `toggleKeys` read from `GetBindingKey("ONEKEYFISHING_TOGGLE")`; `BindToggle()` clears the toggle owner's overrides
  and sets `SetOverrideBindingClick(toggleOwner, true, key, "OneKeyFishingWeaponsButton", "LeftButton")` per key;
  called by `Action.Enable`; `Action.Disable` clears them out of combat; the `UPDATE_BINDINGS` handler re-binds when
  the toggle keys changed (out of combat, mode on)
- [X] T018 [US2] In `OneKeyFishing/Fishing/Action.lua` set the button's `PostClick` to `ns.Mode.Toggle()` (contract
  A3) and add `Action.DescribeWeapons()` (contract A5)
- [X] T019 [US2] Add `L["Press %s to take your weapons back."]` to `OneKeyFishing/Locales/enUS.lua` and its nine
  translations to `deDE`, `esES`, `esMX`, `frFR`, `koKR`, `ptBR`, `ukUA`, `zhCN`, `zhTW` (`OneKeyFishing/Locales/`),
  next to "Leaving fishing mode after combat."
- [X] T020 [US2] In `OneKeyFishing/Fishing/Mode.lua`'s `PLAYER_REGEN_DISABLED` handler (contract M3): after
  `ns.Gear.RestoreWeapons()`, when `ns.Action.IsChanneling()` and `ns.Gear.WeaponsDeferred()` and
  `ns.Gear.WeaponsToReturn()` and the first key of `GetBindingKey("ONEKEYFISHING_TOGGLE")`, print
  `L["Press %s to take your weapons back."]:format(GetBindingText(key))` through `PrintHint`; otherwise the line of
  today

**Checkpoint**: T010 to T012 pass; every older test passes (`key_combat_test.lua`, `mode_combat_test.lua`,
`gear_in_flight_test.lua` unchanged).

---

## Phase 5: User Story 3 - No fishing mode while dead (Priority: P2)

**Goal**: the entry is refused while dead or a ghost (FR-006).

**Independent Test**: the entry cases of `tests/fishing/mode_death_test.lua`.

- [X] T021 [US3] Extend `tests/fishing/mode_death_test.lua` (M2): `player_ghost = true`, `ns.Mode.Enter()` → not
  active, no override on either owner, no equip call, no CVar saved, the line "Cannot enter fishing mode while dead.";
  alive again → enters; a `/reload` resume (`ns.charDB.resumeMode = true`, `enter_world(false, true)`, `advance(1)`)
  while dead → not active, the line once
- [X] T022 [US3] Add `L["Cannot enter fishing mode while dead."]` to `OneKeyFishing/Locales/enUS.lua` and its nine
  translations in the other locale files, next to "Cannot enter fishing mode in combat."
- [X] T023 [US3] In `OneKeyFishing/Fishing/Mode.lua` `Enter(owned)`: after the lockdown check, when
  `UnitIsDeadOrGhost("player")` print `L["Cannot enter fishing mode while dead."]` and return (before
  `Gear.HasRoomForPole`)

**Checkpoint**: T021 passes.

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T024 [P] In `OneKeyFishing/Core/Debug.lua`: the "Mode" section adds `toggle key in a fight: %s`
  (`ns.Action.DescribeWeapons()`), the "Gear" section adds `restore waits for: %s` when `ns.Gear.DescribeWait()`
  gives one (report R1, R2)
- [X] T025 [P] Extend `tests/core/report_sections_test.lua` for both report lines
- [X] T027 [P] Update `CLAUDE.md` (the hard rule is done in T027a): the module table's jobs of `Fishing/Action.lua` (the
  toggle key in a fight, the weapons button), `Fishing/Gear.lua` (the revival), `Fishing/Mode.lua` (death, no entry
  while dead); the Forever API traps: an equip is refused while dead or a ghost (type 174), the release fires
  `PLAYER_ALIVE` as a ghost and the corpse revival `PLAYER_UNGHOST`, `PLAYER_DEAD` comes in the lockdown before
  `PLAYER_REGEN_ENABLED`, `SpellStopCasting` is blocked for addon code, `/equipslot` from a secure button works in a
  fight
- [X] T028 [P] Update `docs/architecture/fishing-mode.md` (Action: the weapons button, its owner, the macro text, when
  it is rebuilt; Mode: the death, the refused entry, the hint; Gear: the revival, the order in `RestoreSlots`,
  `WeaponsToReturn`, `WeaponsDeferred`, `DescribeWait`; replace the sentence "An attack during a cast defers the swap
  past that moment, so the weapons come back after the fight: the game's limit")
- [X] T029 [P] Update `docs/notifications.md` with the two new chat lines (text, source, setting)
- [X] T030 [P] Update the player manual `OneKeyFishing/README.md`: the "Safe in combat" paragraph (the toggle key in a
  fight brings the weapons back at once, also during a cast; the hint), a death ends fishing mode and the gear comes
  back after the revival, the entry refused while dead; the troubleshooting entry for the pole in hand
- [X] T031 [P] Add `## [Unreleased]` to `CHANGELOG.md` with `### Fixed` (the weapons after a death; a fight during a
  cast) and `### Changed` (the toggle key in a fight brings the weapons back; a death ends fishing mode; no entry while
  dead)
- [X] T032 [P] Write `docs/checklists/weapons-interrupted.md` from the template of `docs/checklists/README.md`
  (quickstart "In game" steps 1-6, V89-V91, the existing settings to tick or untick), and add it to the order in
  `docs/checklists/README.md`
- [X] T033 [P] Update `docs/research/fishing-mode-combat-research.md`: a status line at the top (built in spec 033, the
  decisions as the spec and its clarification)
- [X] T034 Run `npm run check`: no new problem; the `VERIFY` markers listed (V89-V91; V92 added in review)
- [X] T035 Run `npm test`: every test passes; the new tests fail when T006/T007, T009, T016-T018, T020 and T023 are
  reverted one at a time (check at least the death and the key)
- [X] T036 Dead code and duplicate check on the changed files (every new function has a caller; no second copy of the
  toggle-key reading between `Action.lua` and `Mode.lua`: one helper)
- [X] T037 Run `npm run dev`: the package builds with the new frames (113 files)
- [X] T038 Check the change for text that does not belong in a public repository before any commit
- [X] T039 Hand the in-game checklist `docs/checklists/weapons-interrupted.md` to the author; record the results in
  `verification.md` (V89-V92: Confirmed, Accepted or Open) and `docs/forever-api.md`
- [X] T040 Compare the counts with T001 (files, globals +1, tests passed + the new ones) and report them

---

## Dependencies & Execution Order

- **Phase 1 → Phase 2 → stories.** T002 (stubs) blocks every test task; T003 blocks `npm run check` with the new
  global.
- **US1 (Phase 3)** needs only Phase 2. **US2 (Phase 4)** needs Phase 2; T020 needs T014 and T013; T016 needs T013.
  **US3 (Phase 5)** needs Phase 2; T021 extends the file T005 creates (after T005).
- **Within a story**: tests first (they fail), then the implementation tasks in order (same files are sequential:
  T006 → T007 → T008 in `Gear.lua`; T013 → T014 in `Gear.lua`; T015 → T016 → T017 → T018 in `Action.lua`; T009, T020,
  T023 in `Mode.lua` in any order but not in parallel).
- **Polish** after the stories it documents; T034-T036 after all code; T039 last before the release.

## Parallel Examples

- After T002: T004, T005 (US1 tests) and T010, T011, T012 (US2 tests) are different files.
- US1's `Gear.lua` work (T006-T008) and US2's `Action.lua` work (T015-T018) can run side by side; `Gear.lua` tasks of
  both stories run one after the other.
- Polish: T024-T033 touch different files.

## Implementation Strategy

- **MVP**: Phase 1, Phase 2, US1 (the death): the bug the author met first, small and self-contained.
- **Then US2** (the toggle key in a fight and the hint), the larger change; then **US3** (two lines and a text).
- **Then Polish**, the checklist in game (T039), and the release of 1.8.2 by `docs/publishing.md` after the merge
  into `develop`.
- Commit only when the author asks (one commit after the review cycle).
