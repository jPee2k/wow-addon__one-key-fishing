# Implementation Plan: A Settings Page for the Notifications

**Branch**: `034-notification-settings` | **Date**: 2026-12-01 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/034-notification-settings/spec.md`

## Summary

One settings page "Notifications" for every notice shown on the screen, one style for them, an optional warning
sound, and a place of their own for the toasts. Built on the author's decisions D1-D26 and the spike S1-S2
([notifications-settings-research.md](../../docs/research/notifications-settings-research.md)); the design choices
are R1-R12 in [research.md](research.md).

- **The page** (R1, R10): `UI/Settings.lua` builds "Notifications" between "Shared database" and "Sound effects":
  Position ("Move notifications"), Catches (the catch, the miss, the trophy), Warnings (rank, camp bonus, Luremaster),
  Sound effects (the state line and a button). The four switches leave the main page with their keys.
- **One style** (R2, R3, R9): `ns.Toast(text, kind)` with three kinds (default yellow, gain green, warning red) instead
  of a colour per call; the handlers of `UI/Toast.lua` check the catch, miss and trophy switches; the skill cap's raid
  warning is removed.
- **The warning sound** (R5): `Fishing/Sound.lua` gains a switch (`settings.warningSound`, off) on the "Sound effects"
  page and `Sound.PlayWarning()` (sound kit 8959 from a new `GameData/SoundKits.lua`, not in a fight, once per second),
  called by the toast for a red notice of an event.
- **The toasts' place** (R6-R8): the container hangs from `UIParent` by `db.toastPos` (default `BOTTOM` at `CENTER 0
  150`); `ns.Toasts.StartPlacement` (the page's button, `/okf toasts`) closes the Settings panel and shows a draggable
  sample with "Done" and "Reset"; Escape and a fight end it.
- **Saved data** (R4): three new switches and `db.toastPos`, filled by `ApplyDefaults`; the miss switch starts from
  `toasts` without a `DB_SCHEMA` bump.

Released as 1.8.3 after the in-game checklist.

## Technical Context

**Language/Version**: Lua 5.1 (WoW Forever client 1.60.1, Interface 16001); tests in fengari (Lua 5.3)

**Primary Dependencies**: the WoW API: `Settings.RegisterCanvasLayoutSubcategory`, `Settings.OpenToCategory`,
`SettingsPanel:Close(true)` (S1; new global for `.luacheckrc`), `PlaySound(soundKitID)` (S2; new global),
`UISpecialFrames`, `StartMoving` / `StopMovingOrSizing` / `SetClampedToScreen` on a plain frame, `BackdropTemplate`.
No library.

**Storage**: `OneKeyFishingDB.settings.missToasts`, `.trophyToasts`, `.warningSound`, `OneKeyFishingDB.toastPos` (new;
filled by `ApplyDefaults`; `missToasts` off). No `DB_SCHEMA` bump.

**Testing**: `npm test` (fengari, `tests/wow.lua` stubs: new `SettingsPanel` with a close log, `PlaySound` log; the raid
warning stub removed), `npm run check` (luacheck, layers, locales, docs, the manual's commands)

**Target Platform**: WoW Forever (Mainline API), Windows and macOS clients

**Project Type**: game add-on (single folder `OneKeyFishing/`)

**Performance Goals**: none new: a toast is one font string as today; the page redraws its state line on show and on
two `SETTINGS_CHANGED` keys

**Constraints**: no game menu (spec 029); no `L[...]` at load; colours outside the strings; every text in ten
languages; no game action in the placement mode (policy); the Settings panel does not open in a fight

**Scale/Scope**: `UI/Toast.lua`, `UI/Settings.lua`, `Fishing/Sound.lua`, `Fishing/Skill.lua`, `Core/Core.lua`,
`Core/Commands.lua`, `Core/Debug.lua`, `GameData/SoundKits.lua` (new), the TOC, ten locale files, `.luacheckrc`,
`tests/wow.lua`; five new test files and about nine extended or updated; the docs, the manual, `CHANGELOG.md`, a
checklist

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Policy | Notices and a sound only; no cast, hook, use or equip; the placement mode moves an addon frame on the player's drag. Closing the Settings panel is a UI call on the player's click (S1: no blocked action) | Pass |
| II. Language-independent data | The sound kit by ID (8959) in `GameData`; no game text is matched. Sixteen new texts through `ns.L` with nine translations each; colours outside the strings; the report and `/okf toasts`'s description stay English | Pass |
| III. Safe, restorable state | No game setting is changed; new saved fields are added, none renamed or reshaped (no bump, R4); a bad saved place falls back to the default; every player's earlier choice of the four moved switches is kept | Pass |
| IV. Verified Forever API | `SettingsPanel:Close(true)` and `PlaySound(8959)` checked in game (S1, S2, 2026-12-01); the deprecated raid warning call is removed; V93 (the default place) and V94 (the button's close and the reopen) are left for the checklist; `.luacheckrc` gains the two globals | Pass |
| V. Checked and tested | New tests for the page, the kinds and switches, the place and the placement mode, the warning sound and the first value of the miss switch; each fails on 1.8.2 ([quickstart.md](quickstart.md)) | Pass |
| VI. Simple boundaries | The page and the toasts stay in `UI/` (layer 3); the sound's rule in `Fishing/Sound.lua` (layer 1), called from the UI; the sound kit in `GameData` (layer 0); `/okf toasts` in `Core/Commands.lua`; no new message; the writer rule `Sound.SetWarningEnabled` like `Sound.SetEnabled` | Pass |

**Post-design re-check (after Phase 1)**: unchanged, all pass. No complexity to justify.

## Project Structure

### Documentation (this feature)

```text
specs/034-notification-settings/
├── spec.md                      # the spec, clarified 2026-12-01
├── plan.md                      # this file
├── research.md                  # Phase 0: R1-R12
├── data-model.md                # Phase 1: the saved fields, the kinds, the placement mode's states
├── contracts/notifications.md   # Phase 1: functions, the page, the command, the report
├── quickstart.md                # Phase 1: the tests, the in-game steps
├── verification.md              # V93, V94 (open)
├── checklists/requirements.md
└── tasks.md                     # /speckit-tasks
```

### Source Code (repository root)

```text
OneKeyFishing/
├── GameData/SoundKits.lua       # new: SoundKits.warning = 8959
├── OneKeyFishing.toc            # the new GameData file
├── Core/Core.lua                # defaults (missToasts off, trophyToasts, warningSound, toastPos)
├── Core/Commands.lua            # /okf toasts
├── Core/Debug.lua               # the toasts' place and the new switches
├── Fishing/Sound.lua            # IsWarningEnabled, SetWarningEnabled, PlayWarning
├── Fishing/Skill.lua            # the raid warning removed
├── UI/Toast.lua                 # kinds and colours, the switches, the place, the placement mode (ns.Toasts)
├── UI/Settings.lua              # the Notifications page, the moved switches, the warning sound's switch
└── Locales/*.lua                # sixteen new texts, ten files
.luacheckrc                      # SettingsPanel, PlaySound in; RaidNotice_AddMessage, RaidWarningFrame, ChatTypeInfo out
tests/
├── wow.lua                      # SettingsPanel, PlaySound stubs; the raid warning stub removed
├── ui/notifications_page_test.lua, toast_switches_test.lua, toast_kinds_test.lua, toast_place_test.lua (new)
├── fishing/warning_sound_test.lua (new)
├── fishing/next_rank_test.lua, ui/sound_page_test.lua, core/migrations_test.lua,
│   core/report_sections_test.lua (extended)
└── ui/trophy_toast_test.lua, ui/toast_bonus_test.lua, fishing/cap_warning_test.lua, core/pin_set_test.lua,
    fishing/luremaster_notice_test.lua (updated to the new switches and ns.Toast(text, kind))
docs/: notifications.md, architecture/ui.md, core.md, fishing-mode.md, game-data.md, checklists/notification-settings.md
       (+ README order), research/notifications-settings-research.md (status)
CLAUDE.md, OneKeyFishing/README.md, CHANGELOG.md
```

**Structure Decision**: the existing single add-on folder; the page in `UI/Settings.lua` (R1), the toasts' place and
placement mode in `UI/Toast.lua`, the sound's rule in `Fishing/Sound.lua`, one new data file in `GameData/`.

## Complexity Tracking

None.
