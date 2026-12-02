---

description: "Task list for spec 034: a settings page for the notifications"
---

# Tasks: A Settings Page for the Notifications

**Input**: `specs/034-notification-settings/` (spec with the clarifications of 2026-12-01, plan, research R1-R12,
data-model, contracts/notifications.md, quickstart, verification V93-V94)

**Tests**: included (CLAUDE.md, constitution V: logic that can run without the game gets a test; each new behaviour
test fails on the code of 1.8.2). Tests run in fengari (Lua 5.3); the addon stays free of 5.1/5.3 differences.

**Paths**: addon files under `OneKeyFishing/`, tests under `tests/<area>/`, documents in the repository root.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**: US1 one page for what the addon shows on my screen, US2 my toasts stay where I put them, US3 notices look
  alike and warnings can be heard

## Architecture rules for this change (CLAUDE.md, constitution I-VI)

- **Layers**: the page and the toasts stay in `UI/` (layer 3); the warning sound's rule in `Fishing/Sound.lua` (layer
  1), called from `UI/Toast.lua`; the sound kit in `GameData/SoundKits.lua` (layer 0, data only); `/okf toasts` in
  `Core/Commands.lua`. **No new message.** `SETTINGS_CHANGED("warningSound")` comes only from
  `Sound.SetWarningEnabled` (the only writer of `settings.warningSound`); the notice switches are plain
  `CreateSettingCheckbox` rows that fire `SETTINGS_CHANGED(key)`.
- **Saved fields** (data-model.md, verbatim): `settings.missToasts` boolean, default `true`, "`false` when the saved
  `toasts` is `false` and the field is missing"; `settings.trophyToasts` boolean, default `true`;
  `settings.warningSound` boolean, default `false`; `toastPos` "`{ point, relativePoint, x, y }` or nil", "valid only as
  two strings and two numbers; anything else counts as nil". **No `DB_SCHEMA` bump**; no key renamed.
- **Kinds and colours** (research R2, verbatim): `default` `1, 0.82, 0`; `gain` `0.1, 1, 0.1`; `warning`
  `1, 0.125, 0.125`; nil is `default`. Applied with `SetTextColor`, never as a colour code in a string.
- **The default place** (research R6): `{ "TOP", "TOP", 0, -220 }` on `UIParent`.
- **No game menu** (spec 029), no `L[...]` while the files load, every new text with nine translations in the same
  change (the ten files of `OneKeyFishing/Locales/`).
- **New API globals** (`.luacheckrc` `read_globals`): `SettingsPanel`, `PlaySound`. Removed when unused:
  `RaidNotice_AddMessage`, `RaidWarningFrame`, `ChatTypeInfo`.
- **VERIFY markers**: `-- VERIFY(V93): <what>` at the default place in `UI/Toast.lua`; `-- VERIFY(V94): <what>` at the
  `SettingsPanel:Close(true)` call and the reopen after "Done".
- **A new file** (`GameData/SoundKits.lua`) needs a game restart, not just `/reload` (say so in the checklist).

---

## Phase 1: Setup

- [X] T001 Run `npm run check` and `npm test` on `034-notification-settings` before any change and note the counts
  (files, globals, tests passed) for T052

---

## Phase 2: Foundational (stubs, saved fields, the sound switch)

**Purpose**: the state and stubs every story's tests need.

**⚠️ CRITICAL**: no user story work begins before this phase is done.

- [X] T002 In `tests/wow.lua` (and its header comment): `settings_order = {}`, the names in the order
  `Settings.RegisterCanvasLayoutCategory` / `RegisterCanvasLayoutSubcategory` registered them (next to
  `settings_pages`); `settings_closed = {}` and a global `SettingsPanel` frame (hidden by default) whose `Close(self,
  skip)` records `skip` in `settings_closed` and hides it; `sound_kits = {}` and `PlaySound(kit)` that appends the kit
  and returns true; `Frame:GetPoint(i)` returning the `i`-th recorded `SetPoint` arguments (the first without `i`), as
  the game gives `point, relativeTo, relativePoint, x, y`; `Frame:EnableMouse(on)` storing `frame.mouse` and
  `Frame:IsMouseEnabled()` reading it (false until set). Each test file runs in a fresh Lua state, so no reset helper is
  needed
- [X] T003 [P] Add `SettingsPanel` and `PlaySound` to `read_globals` in `.luacheckrc`
- [X] T004 In `OneKeyFishing/Core/Core.lua` `DB_DEFAULTS`: `settings.missToasts = true` (comment: "Nothing caught",
  spec 034; its first value comes from `toasts`), `settings.trophyToasts = true`, `settings.warningSound = false`
  (comment: written only by `Sound.SetWarningEnabled`), top-level `toastPos = nil` (comment: `{ point, relativePoint,
  x, y }`, `UI/Toast.lua`). In the `ADDON_LOADED` handler, after `Migrate` and before `ApplyDefaults`: when
  `OneKeyFishingDB.settings` is a table, its `toasts == false` and its `missToasts == nil`, set `missToasts = false`
  (comment: research R4, no `DB_SCHEMA` bump)
- [X] T005 [P] Extend `tests/core/migrations_test.lua` (contract D1, D2): a saved `settings = { toasts = false }` loads
  with `missToasts == false`; `{ toasts = true }` and an empty saved table load with `true`; a saved
  `{ toasts = false, missToasts = true }` keeps `true`; `trophyToasts == true`, `warningSound == false`, `toastPos ==
  nil`, `schema` unchanged
- [X] T006 In `OneKeyFishing/Fishing/Sound.lua` add `Sound.IsWarningEnabled()` (`settings.warningSound == true`) and
  `Sound.SetWarningEnabled(value)` (the only writer: `settings.warningSound = value == true`, then
  `ns.Fire("SETTINGS_CHANGED", "warningSound")`; contract S1, S2), next to `IsEnabled` / `SetEnabled`

**Checkpoint**: `npm run check` and `npm test` pass unchanged (T005 passes).

---

## Phase 3: User Story 1 - One page for what the addon shows on my screen (Priority: P1) 🎯 MVP

**Goal**: the "Notifications" page with the catches, warnings and sounds groups; the four switches moved from the
main page; the miss and trophy switches (FR-001 to FR-007).

**Independent Test**: `tests/ui/notifications_page_test.lua` and `tests/ui/toast_switches_test.lua`; in game, open
Options -> AddOns -> OneKeyFishing -> Notifications.

### Tests (write first; they fail on 1.8.2)

- [X] T007 [P] [US1] Create `tests/ui/notifications_page_test.lua` (`load_addon()`, then `fire("PLAYER_LOGIN")` as the
  other page tests do): (a) `settings_order` has `L["Notifications"]` right after `L["Shared database"]` and right
  before `L["Sound effects"]`; (b) on show, the page has a checkbox per key `toasts`, `missToasts`, `trophyToasts`,
  `skillCapWarning`, `campBonusWarning`, `luremasterWarning`, each showing the saved value and, on click, writing it and
  firing `SETTINGS_CHANGED(key)`; (c) the main page (`settings_pages["OneKeyFishing"]`) has no checkbox whose label is
  one of the four moved labels, and still has "Lock the indicator position" and "Reset indicator position"; (d) the
  state line reads `L["Fishing sounds: %s. Warning sound: %s."]` with `L["Off"]`, `L["Off"]`, and after
  `ns.Sound.SetEnabled(true)` and `ns.Sound.SetWarningEnabled(true)` with `L["On"]`, `L["On"]` while shown; (e) the
  "Sound effects" button opens the "Sound effects" category (`settings_opened`)
- [X] T008 [P] [US1] Create `tests/ui/toast_switches_test.lua` (by `find_frame` of the shown line, as
  `toast_cut_test.lua`): (a) `toasts` on, `missToasts` off: a catch shows "Caught: ...", a miss shows no "Nothing
  caught"; (b) `toasts` off, `missToasts` on: the other way round; (c) `trophyToasts` on: a new trophy shows "New
  trophy: ..." with `toasts` off too; (d) `trophyToasts` off, `toasts` on: no trophy line, the trophy's link is in the
  "Caught: ..." line; (e) `trophyToasts` off, `toasts` off: nothing

### Implementation

- [X] T009 [US1] In `OneKeyFishing/UI/Toast.lua`: `ns.Toast` stops reading `settings.toasts`; the `FISH_CAUGHT`
  handler shows the catch line only with `settings.toasts` and treats the cast's new trophies as ordinary items when
  `settings.trophyToasts` is not true (the trophy line only with it on); the `FISH_MISSED` handler needs
  `settings.missToasts` (still none for a cast cut short). Every other caller keeps showing its toast (the `always`
  argument is removed in T028)
- [X] T010 [US1] Update `tests/ui/trophy_toast_test.lua` and `tests/ui/toast_bonus_test.lua` to the switches of T009
  (the trophy follows `trophyToasts`, not an `always` flag; the camp notice shows with `toasts` off), without weakening
  what they prove
- [X] T011 [US1] In `OneKeyFishing/UI/Settings.lua` remove `toasts`, `skillCapWarning`, `campBonusWarning`,
  `luremasterWarning` from `Toggles()` (13 rows remain) and update the file's header comment (the page list)
- [X] T012 [US1] In `OneKeyFishing/UI/Settings.lua` add `CreateNotificationsPage()` (contract P2, without the
  "Position" group, which US2 adds): title `L["Notifications"]`; header `L["Catches"]` with
  `CreateSettingCheckbox` rows `toasts` (`L["Show catch notifications"]`), `missToasts` (`L["Show a notice when nothing
  is caught"]`), `trophyToasts` (`L["Show a notice for a new trophy"]`); header `L["Warnings"]` with `skillCapWarning`,
  `campBonusWarning`, `luremasterWarning` (their existing labels); header `L["Sound effects"]` with the state line
  `L["Fishing sounds: %s. Warning sound: %s."]` (`L["On"]` / `L["Off"]` from `ns.Sound.IsEnabled()` and
  `ns.Sound.IsWarningEnabled()`) and a button `L["Sound effects"]` running `SettingsUI.OpenSounds()`. The state line is
  redrawn on show and on `SETTINGS_CHANGED` of `fishingSounds` and `warningSound` while `page:IsVisible()`. Labels wrap
  in their column as on the other pages
- [X] T013 [US1] In `OneKeyFishing/UI/Settings.lua`'s `PLAYER_LOGIN` registration: create the page hidden and register
  it between "Shared database" and "Sound effects" (`notificationsCategory`); add `SettingsUI.OpenNotifications()`
  (contract P3) next to `OpenSounds`
- [X] T014 [US1] Add to `OneKeyFishing/Locales/enUS.lua` and the nine other locale files: "Notifications", "Warnings",
  "Show a notice when nothing is caught", "Show a notice for a new trophy", "Fishing sounds: %s. Warning sound: %s."

**Checkpoint**: T005, T007, T008 pass; every older test passes.

---

## Phase 4: User Story 2 - My toasts stay where I put them (Priority: P1)

**Goal**: the toasts' own place, the placement mode with its sample, "Move notifications" and `/okf toasts`
(FR-014 to FR-020).

**Independent Test**: `tests/ui/toast_place_test.lua`; in game, move the sample, `/reload`, catch a fish.

### Tests (write first; they fail on 1.8.2)

- [X] T015 [P] [US2] Create `tests/ui/toast_place_test.lua` (contract T3-T6, data-model "The placement mode"): (a) after
  `load_addon()` the container's point is `TOP` on `UIParent`'s `TOP` at `0, -220`, not on the indicator; (b) a
  saved `toastPos = { "TOP", "TOP", 10, -200 }` before the login is applied; (c) a saved `toastPos` of `"x"`, `{}` or
  `{ "TOP", "TOP", "a", 1 }` gives the default; (d) `ns.Indicator.ResetPosition()` leaves the container's point; (e)
  `ns.Toasts.StartPlacement(true)` with `SettingsPanel` shown → `settings_closed[1] == true`, the sample shown and
  taking the mouse (`IsMouseEnabled()`), `IsPlacing()` true; (f) the sample's `OnDragStart` then `OnDragStop` scripts
  save `ns.db.toastPos` as four values; (g) "Reset" → `toastPos` nil and the default point; (h) "Done" → the sample
  hidden, the "Notifications" category in `settings_opened`; (i) started with `false` (and by
  `SlashCmdList.ONEKEYFISHING("toasts")`), "Done" opens nothing; (j) the sample hidden directly (Escape) → the mode off,
  nothing opened; (k) `fire("PLAYER_REGEN_DISABLED")` during the mode → off, nothing opened, the place kept; (l)
  `in_combat = true`, `SlashCmdList.ONEKEYFISHING("toasts")` → no sample, the chat line
  `L["Notifications cannot be moved in combat."]`; (m) outside the mode neither the container nor the sample takes the
  mouse (`IsMouseEnabled()` false or hidden); (n) the sample's frame name is in `UISpecialFrames`; (o)
  `SlashCmdList.ONEKEYFISHING("toasts")` while placing → still placing, no second `settings_closed` entry, the sample
  shown; (p) `SettingsPanel:Show()` while placing (the panel opened again) → the sample stays shown and the mode stays
  on

### Implementation

- [X] T016 [US2] In `OneKeyFishing/UI/Toast.lua` create the module table `ns.Toasts` and the place (contract T3, T4):
  the container anchored to `UIParent` (no anchor to `ns.Indicator.frame`), `SetClampedToScreen(true)`,
  `EnableMouse(false)`; `DEFAULT_POSITION = { "TOP", "TOP", 0, -220 }` with
  `-- VERIFY(V93): the default place keeps clear of the game's centre texts`; a local `ValidPosition(value)` (a table of
  two strings and two numbers); `Toasts.ApplyPosition()`, `Toasts.ResetPosition()`. At file load the container takes the
  default place without reading `ns.db` (it is nil until `ADDON_LOADED`); `ApplyPosition` reads `ns.db.toastPos` at
  `PLAYER_LOGIN`
- [X] T017 [US2] In `OneKeyFishing/UI/Toast.lua` build the sample (created on the first start, not at load): a frame
  named `OneKeyFishingToastSample` with `BackdropTemplate` on the container covering the lines' rising area, the
  instruction `L["Drag to place the notifications."]`, three lines `L["A notice"]`, `L["Good news"]`, `L["A warning"]`
  in the default, gain and warning colours, buttons `L["Done"]` and `L["Reset"]` (`ns.CreateButton`); added to
  `UISpecialFrames`; the sample takes the mouse and `RegisterForDrag("LeftButton")`, and its `OnDragStart` /
  `OnDragStop` move the container (`StartMoving` / `StopMovingOrSizing`) and save the place (the player grabs the
  sample, not the 400 x 20 container); its `OnHide` ends the mode without reopening (a drag in progress is stopped and
  saved first); `SetClampRectInsets` so the whole sample stays on the screen
- [X] T018 [US2] In `OneKeyFishing/UI/Toast.lua` add `Toasts.StartPlacement(fromPage)`, `Toasts.StopPlacement(reopen)`,
  `Toasts.IsPlacing()` (contract T5, data-model "The placement mode"): refused in a fight (`ns.Mode.InFight()` or
  `InCombatLockdown()`) with `ns.Print(L["Notifications cannot be moved in combat."])`; a second start does nothing;
  `SettingsPanel:Close(true)` when `SettingsPanel and SettingsPanel:IsShown()` (constitution IV: a guarded call;
  `-- VERIFY(V94): ...`); the container's `SetMovable(true)`; the drop saves `{ point, relativePoint, x, y }` from the
  container's `GetPoint()` (one local function, used by the sample's `OnDragStop`, its `OnHide` and the fight); the
  sample (the only frame taking the mouse) is shown only while placing, the container never takes the mouse; "Done" →
  `StopPlacement(true)`, opening `ns.SettingsUI.OpenNotifications()` only when started from the page and not in a fight;
  `PLAYER_REGEN_DISABLED` → a drag in progress stopped and saved, then `StopPlacement(false)`
- [X] T019 [US2] In `OneKeyFishing/UI/Settings.lua`'s `CreateNotificationsPage()` add the first group: header
  `L["Position"]` and the button `L["Move notifications"]` running `ns.Toasts.StartPlacement(true)`; extend T007's test
  with the button (the placement mode starts, the panel close is asked)
- [X] T020 [US2] In `OneKeyFishing/Core/Commands.lua` add `toasts` - "move the notifications (drag the sample, then
  Done)" running `ns.Toasts.StartPlacement(false)` (sorted by name), and its row in the command table of the player
  manual `OneKeyFishing/README.md` in the same task (`npm run check` requires it)
- [X] T021 [US2] Add to `OneKeyFishing/Locales/enUS.lua` and the nine other locale files: "Position", "Move
  notifications", "Drag to place the notifications.", "A notice", "Good news", "A warning", "Done", "Reset",
  "Notifications cannot be moved in combat."

**Checkpoint**: T015 passes; every older test passes (the indicator's tests unchanged).

---

## Phase 5: User Story 3 - Notices look alike and warnings can be heard (Priority: P2)

**Goal**: three kinds and colours, the warning sound, the raid warning removed (FR-008 to FR-013).

**Independent Test**: `tests/ui/toast_kinds_test.lua`, `tests/fishing/warning_sound_test.lua`, the cap cases of
`tests/fishing/next_rank_test.lua`; in game, each notice with the sound on and off.

### Tests (write first; they fail on 1.8.2)

- [X] T022 [P] [US3] Create `tests/ui/toast_kinds_test.lua` (the colour read back from the shown line's `textColor`, the
  stub's record of `SetTextColor`): the catch, "Nothing caught" and the map pin set are `1, 0.82, 0`; a new trophy and
  "You can learn ..." are `0.1, 1, 0.1`; the cap (`SKILL_WARNING` loud), both camp bonus notices, the Luremaster notice
  and the refused map pin are `1, 0.125, 0.125`
- [X] T023 [P] [US3] Create `tests/fishing/warning_sound_test.lua` (contract S1-S3, G1): (a) the switch off:
  `CAMP_BONUS_WARNING` → `sound_kits` empty; (b) on: `CAMP_BONUS_WARNING`, `LURE_WARNING` and `SKILL_WARNING(text,
  true)` each add `8959` (with `advance(1.1)` between), out of fishing mode too; (c) `fire("PLAYER_REGEN_DISABLED")`
  then a warning → nothing; after `PLAYER_REGEN_ENABLED` → the sound; (d) two warnings without `advance` → one sound;
  (e) `SKILL_WARNING(text, false)`, `MAP_PIN_SET(nil)`, `MAP_PIN_SET("x")`, a catch and a miss → no sound; (f)
  `SetWarningEnabled(true)` fires `SETTINGS_CHANGED` with `"warningSound"`; (g) `ns.db.settings.fishingSounds` off and
  `soundVolume = 0` do not silence it
- [X] T024 [P] [US3] Extend `tests/fishing/next_rank_test.lua`: the test sets its own spy global
  `RaidNotice_AddMessage` (and `RaidWarningFrame`, `ChatTypeInfo`) that counts its calls, before `load_addon()`; the cap
  shows its toast and chat line once per rank and the spy counts 0 calls (it counts 1 on 1.8.2); the old
  `raid_warnings` assertions go
- [X] T025 [P] [US3] Extend `tests/ui/sound_page_test.lua`: the "Sound effects" page has "Play a sound with warnings"
  at its bottom, unchecked by default, checked after `ns.Sound.SetWarningEnabled(true)`, and its click calls the
  setter (`settings.warningSound` true and `SETTINGS_CHANGED("warningSound")`)

### Implementation

- [X] T026 [P] [US3] Create `OneKeyFishing/GameData/SoundKits.lua` (`GameData.SoundKits = { warning = 8959 }`, comment:
  `SOUNDKIT.RAID_WARNING`, the game's warning sound, S2) in the style of `GameData/Icons.lua`, and add it to
  `OneKeyFishing/OneKeyFishing.toc` with the other `GameData` files
- [X] T027 [US3] In `OneKeyFishing/Fishing/Sound.lua` add `Sound.PlayWarning()` (contract S3): nothing unless
  `Sound.IsWarningEnabled()` and not `ns.Mode.InFight()`; nothing within 1 second of the last warning sound
  (`GetTime()`); nothing when `type(PlaySound) ~= "function"` (constitution IV: a guarded call); else
  `PlaySound(ns.GameData.SoundKits.warning)`. Header comment: the game's sound kit, its own switch,
  not the fishing sounds' volume or mode
- [X] T028 [US3] In `OneKeyFishing/UI/Toast.lua` replace `ns.Toast(text, r, g, b, always)` by `ns.Toast(text, kind)`
  (contract T1) with a local table of the three colours; map every handler (contract T2): catch `default`, miss
  `default`, trophy `gain`, `SKILL_WARNING` loud `warning` + `ns.Sound.PlayWarning()`, quiet `gain`,
  `CAMP_BONUS_WARNING` and `LURE_WARNING` `warning` + `ns.Sound.PlayWarning()`, `MAP_PIN_SET` place `default`, nil
  `warning` without sound; update the file's header comment
- [X] T029 [US3] In `OneKeyFishing/Fishing/Skill.lua` remove the `RaidNotice_AddMessage` block and its comment;
  remove `RaidNotice_AddMessage`, `RaidWarningFrame`, `ChatTypeInfo` from `.luacheckrc` (after checking no other file
  uses them) and the raid warning stub (`raid_warnings`, `RaidNotice_AddMessage`, `RaidWarningFrame`, `ChatTypeInfo`)
  from `tests/wow.lua` and its header comment
- [X] T030 [US3] Update the tests that wrap `ns.Toast` or pass the old arguments (`tests/fishing/cap_warning_test.lua`,
  `tests/core/pin_set_test.lua`, `tests/fishing/luremaster_notice_test.lua`, `tests/ui/trophy_toast_test.lua`) to the
  new signature, keeping what they prove; in `luremaster_notice_test.lua` replace the write of the key
  `settings.showToasts`, which never existed, by the switch that test means (`luremasterWarning` or none)
- [X] T031 [US3] In `OneKeyFishing/UI/Settings.lua`'s `CreateSoundPage()` add at the bottom (after the splash focus
  note) the checkbox `L["Play a sound with warnings"]` (`ns.Sound.IsWarningEnabled` / `ns.Sound.SetWarningEnabled`) with
  its note `L["Red warnings (skill cap, camp bonus, Luremaster) play the game's warning sound. Silent in a fight."]`; remove `page.below` (no reader anywhere: dead code); the checkbox follows
  `SETTINGS_CHANGED("warningSound")`
- [X] T032 [US3] Add to `OneKeyFishing/Locales/enUS.lua` and the nine other locale files: "Play a sound with
  warnings" and its note

**Checkpoint**: T022 to T025 pass; every older test passes.

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T033 [P] In `OneKeyFishing/Core/Debug.lua` (report R1): in the "Addon settings" section, after the settings
  (which already list `toasts`, `missToasts`, `trophyToasts`, `warningSound`), `toasts place: default` or
  `toasts place: <point> <relativePoint> <x> <y>` from `ns.db.toastPos`
- [X] T034 [P] Extend `tests/core/report_sections_test.lua` for the line, with no saved place and with one
- [X] T035 [P] Update `docs/notifications.md`: the colours (three, the kinds), the switches of each notice, the
  "Nothing caught" and trophy switches, the warning sound (a new row in "Sound" and in "Every notice"), the raid
  warning channel and row removed (and "with its sound"), the toasts' own place and `/okf toasts`
- [X] T036 [P] Update `docs/architecture/ui.md` (Settings: the "Notifications" page and its groups, the moved switches,
  the warning sound's row on "Sound effects"; Toast: `ns.Toast(text, kind)`, the switches per handler, the place,
  `ns.Toasts` and the placement mode), `docs/architecture/core.md` (the saved fields `missToasts`, `trophyToasts`,
  `warningSound` with its writer, `toastPos` next to `indicatorPos`; the first value of `missToasts`),
  `docs/architecture/fishing-mode.md` (Sound: the warning sound and its rules), `docs/architecture/game-data.md`
  (`SoundKits`)
- [X] T037 [P] Update `CLAUDE.md`: the module table (`GameData` list with `SoundKits`; `UI/Toast.lua` with the place
  and the placement mode; `Fishing/Sound.lua` with the warning sound), the cross-module rule "the warning sound by
  `Sound.SetWarningEnabled`, never a write of `settings.warningSound`", the features with a `verification.md` (034),
  and the Forever API traps (`RaidNotice_AddMessage` is a deprecation fallback, off unless `loadDeprecationFallbacks`;
  `SettingsPanel:Close(true)` closes the panel without the game menu; `PlaySound(8959)` follows the game's sound
  effects)
- [X] T038 [P] Update `docs/forever-api.md` with the spike's facts S1 and S2 and the raid warning fact (section 3 of
  the research)
- [X] T039 [P] Update the player manual `OneKeyFishing/README.md`: the "Notifications" page, the moved switches, the
  three colours, the warning sound on "Sound effects", the toasts' place, "Move notifications" and `/okf toasts`
  (the row is added in T020), the cap without a raid warning
- [X] T040 [P] Add `## [Unreleased]` to `CHANGELOG.md` with `### Added` (the page, the miss and trophy switches, the
  warning sound, the toasts' place and `/okf toasts`) and `### Changed` (the switches moved, three colours, the toasts
  move from above the indicator to the upper centre, the cap without a raid warning)
- [X] T041 [P] Write `docs/checklists/notification-settings.md` from the template of `docs/checklists/README.md`
  (quickstart "In game" steps 1-6, V93-V94, a game restart for the new file), and add it to the order in
  `docs/checklists/README.md`
- [X] T042 [P] Update `docs/research/notifications-settings-research.md`: the status line (built in spec 034)
- [X] T043 Run `npm run check`: no new problem; the `VERIFY` markers listed (V93, V94)
- [X] T044 Run `npm test`: every test passes; the new tests fail when T004, T009, T016, T018, T027 and T028 are
  reverted one at a time (check at least the miss switch, the place and the sound)
- [X] T045 Dead code and duplicate check on the changed files (every new function has a caller; the `always`
  argument and the `r, g, b` calls gone; no second copy of the colour table or the place's validation)
- [X] T046 Run `npm run dev`: the package builds with the new file
- [X] T047 Check the change for text that does not belong in a public repository before any commit
- [X] T048 Hand the in-game checklist `docs/checklists/notification-settings.md` to the author; record the results in
  `verification.md` (V93, V94: Confirmed, Accepted or Open) and `docs/forever-api.md`
- [X] T049 Compare the counts with T001 (files +1, globals +2 -3, tests passed + the new ones) and report them

---

## Dependencies & Execution Order

- **Phase 1 → Phase 2 → stories.** T002 (stubs) blocks every test task; T004 (defaults) blocks T008 and T012; T006
  (the sound switch) blocks T012's state line.
- **US1 (Phase 3)** needs only Phase 2. **US2 (Phase 4)** needs Phase 2 and T012-T013 (T019 adds to the page,
  T018 opens it). **US3 (Phase 5)** needs Phase 2; T028 changes the file T009 and T016-T018 changed (after them);
  T027 needs T026.
- **Within a story**: tests first (they fail), then the implementation tasks; tasks on one file run one after the
  other (`UI/Toast.lua`: T009 → T016 → T017 → T018 → T028; `UI/Settings.lua`: T011 → T012 → T013 → T019 → T031;
  the locale files: T014 → T021 → T032).
- **Polish** after the stories it documents; T043-T045 after all code; T048 last before the release.

## Parallel Examples

- After T002: T005 (core), T007, T008 (US1 tests), T015 (US2 test), T022-T025 (US3 tests) are different files.
- T026 (`GameData`) can run beside any story's `UI/` work.
- Polish: T033-T042 touch different files.

## Implementation Strategy

- **MVP**: Phase 1, Phase 2, US1 (the page and the switches): the player finds every notice switch in one place.
- **Then US2** (the toasts' place and the placement mode), then **US3** (kinds, colours, the warning sound, no raid
  warning).
- **Then Polish**, the checklist in game (T048), and the release of 1.8.3 by `docs/publishing.md` after the merge into
  `develop`.
- Code only after the author's "go"; commit only when the author asks (one commit after the review cycle).
