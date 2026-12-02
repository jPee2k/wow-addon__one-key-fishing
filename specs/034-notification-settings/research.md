# Research: A Settings Page for the Notifications

Phase 0 of [plan.md](plan.md). The facts of the client and the author's decisions are in
[notifications-settings-research.md](../../docs/research/notifications-settings-research.md) (D1-D26, the spike S1-S2);
this file settles how the addon builds them. No question of the spec is left open.

## R1. Where the page is built

- **Decision**: `CreateNotificationsPage()` in `UI/Settings.lua`, registered in the `PLAYER_LOGIN` registration between
  "Shared database" and "Sound effects"; `SettingsUI.OpenNotifications()` opens it.
- **Rationale**: the page needs the file's local widgets (`CreateCheckbox`, `CreateSettingCheckbox`, `CreateNote`,
  `CreateText`) and a fixed place among the addon's own pages (FR-001, D22). `SettingsUI.AddPage` registers after the
  addon's pages (it is the extension point for other files), so it cannot put the page before "Sound effects".
- **Alternatives**: a new file `UI/NotificationsPage.lua` through `AddPage` (wrong order, and the helpers would have to
  be exported); a new file called by `Settings.lua` (a new file and a TOC change for about 120 lines).

## R2. The notices' kinds and colours

- **Decision**: `ns.Toast(text, kind)`, `kind` one of `"default"` (yellow `1, 0.82, 0`), `"gain"` (green `0.1, 1, 0.1`),
  `"warning"` (red `1, 0.125, 0.125`), nil meaning `"default"`. The colours are constants of `UI/Toast.lua`; the line is
  coloured with `SetTextColor`, so no colour code enters a translation (FR-010) and item links keep theirs. The
  `always` argument goes: each handler of `UI/Toast.lua` checks its own switch.
- **Rationale**: the three values are the game's usual yellow, green and red font colours (`NORMAL_FONT_COLOR`,
  `GREEN_FONT_COLOR`, `RED_FONT_COLOR`), written as numbers so no global is read. One table maps a kind to its colour;
  the tests read it back from the font string.
- **Alternatives**: keep `r, g, b` at each call (the six colours of today came from that); read the game's colour
  objects (globals the tests would need to stub, no gain).

## R3. Which switch each notice follows

| Notice | Kind | Switch (checked in) | Warning sound |
|---|---|---|---|
| the catch | default | `settings.toasts` (`UI/Toast.lua`, `FISH_CAUGHT`) | no |
| "Nothing caught" | default | `settings.missToasts` (new; `FISH_MISSED`) | no |
| a new trophy | gain | `settings.trophyToasts` (new; `FISH_CAUGHT` after `ITEM_FIRST_CAUGHT`); off: the trophy joins the catch line | no |
| a rank can be learned | gain | `settings.skillCapWarning` (`Fishing/Skill.lua`, as today) | no |
| the skill cap | warning | `settings.skillCapWarning` (as today) | yes |
| a camp bonus ends or ended | warning | `settings.campBonusWarning` (`Fishing/Camp.lua`, as today) | yes |
| Luremaster without a lure | warning | `settings.luremasterWarning` (`Fishing/Luremaster.lua`, as today) | yes |
| the map pin set | default | none | no |
| the map pin refused | warning | none | no (Clarifications) |

The sources keep checking their switches before they fire (unchanged layer 1 code); only the catch, the miss and the
trophy are checked by the toast's handlers.

## R4. The miss switch's first value (superseded 2026-12-02: off for everyone)

- **Decision**: no `DB_SCHEMA` bump. In `Core/Core.lua`'s `ADDON_LOADED`, before `ApplyDefaults`, a saved
  `settings.toasts == false` with no `settings.missToasts` sets `missToasts = false`; `ApplyDefaults` then fills `true`
  for everyone else (a new install, a player with the catch line on).
- **Rationale**: the field is new, nothing is renamed, moved or reshaped (the rule for a bump, CLAUDE.md); a bump would
  make 1.8.2 call the data "from a newer version" after a downgrade. The fill runs at every load but acts only while
  the field is missing, so it happens once (spec Assumptions).
- **Alternatives**: a migration `MIGRATIONS.db[2]` (same effect, plus the downgrade warning); default `true` for
  everyone (breaks SC-004 for players who turned the catch line off).

## R5. The warning sound

- **Decision**: `Fishing/Sound.lua` owns it: `Sound.IsWarningEnabled()`, `Sound.SetWarningEnabled(value)` (the only
  writer of `settings.warningSound`, fires `SETTINGS_CHANGED("warningSound")`), `Sound.PlayWarning()`: plays
  `PlaySound(GameData.SoundKits.warning)` (8959, a new `GameData/SoundKits.lua`) when the switch is on and
  `ns.Mode.InFight()` is false, at most once per second (two camp notices of one check share one sound). `UI/Toast.lua`
  calls it after showing a red notice of an event (R3).
- **Rationale**: the sound's rules (the switch, the fight) sit with the addon's other sounds; `Mode.InFight()` is set
  from `PLAYER_REGEN_DISABLED` in and out of fishing mode (`Fishing/Mode.lua:252`), before the lockdown. A sound kit
  needs no file and follows the game's sound effects volume (S2). The ID is game data, so it lives in `GameData`.
- **Alternatives**: play in each source module (three copies of the rule); a message `WARNING_SOUND` (a new message for
  one caller); `PlaySoundFile` with a file of the addon (D16 chose the game's sound).

## R6. The toasts' place

- **Decision**: the container (`UI/Toast.lua`) is anchored to `UIParent` from `db.toastPos` (`{ point, relativePoint, x,
  y }`, as `db.indicatorPos`) or the default `{ "TOP", "TOP", 0, -220 }` (the default at load, the saved place at
  `PLAYER_LOGIN`, once `ns.db` exists); a saved value that is not a table of two strings and two numbers counts as none.
  `SetClampedToScreen(true)` keeps it on the screen. `Toasts.ResetPosition()` clears the field.
- **Rationale**: the same shape and code path as the indicator (`ApplyPosition`), which survives `/reload` and relogs
  since 1.0.0; account-wide (D10). The default hangs the container 220 px under the screen's top, in the raid warning's band (`CENTER +150` at first,
  `CENTER +40` after review round 2, which sat on the character's name in the checklist of 2026-12-02; the author's own
  place was TOP -223). Before, review round 2 moved it below the game's
  error line and zone text at the top), the rising lines up to
  about 250 px (VERIFY V93: clear of the game's centre texts).
- **Alternatives**: `GetLeft` / `GetTop` with a `TOPLEFT` anchor (the statistics window's way, V84; the indicator's
  `GetPoint` is enough for a frame of fixed size).

## R7. The placement mode

- **Decision**: `ns.Toasts.StartPlacement(fromPage)`: refused in a fight (`Mode.InFight()` or `InCombatLockdown()`) with
  the chat line "Notifications cannot be moved in combat."; otherwise closes the Settings panel when shown
  (`SettingsPanel:Close(true)`, S1), shows a named sample frame (a backdrop over the area the lines use, an instruction
  line and three sample lines in the three colours, "Done" and "Reset"), the sample takes the mouse and the drag and
  moves the container (the container itself never takes the mouse). A drop saves `db.toastPos` at once. `StopPlacement`
  hides the sample and disables the mouse; "Done" calls it and, when `fromPage` and out of a fight,
  `SettingsUI.OpenNotifications()`. The sample is in `UISpecialFrames`, so Escape hides it; its `OnHide` ends the mode
  without reopening. `PLAYER_REGEN_DISABLED` hides it (a drag in progress is stopped and saved first).
- **Rationale**: FR-016 to FR-020 and the clarifications; Escape through `UISpecialFrames` is the way the addon's
  windows close (verified 2026-11-18); a frame hidden at `PLAYER_REGEN_DISABLED` runs before the lockdown, and the
  container is not protected anyway. The sample sits on the container, so what the player drags is where the lines
  show.
- **Alternatives**: a lock switch (D6 chose none); the game's Edit Mode (an addon frame is not a system).

## R8. Who opens what

- **Decision**: `/okf toasts` in `Core/Commands.lua` runs `ns.Toasts.StartPlacement(false)` (the entry that may open a
  window); the page's "Move" button runs `StartPlacement(true)`. `UI/Toast.lua` calls `ns.SettingsUI.OpenNotifications`
  at runtime only (both layer 3; `Settings.lua` loads after it).
- **Rationale**: the layers and the rule that slash commands are declared only in `Commands.lua`.

## R9. The skill cap without the raid warning

- **Decision**: delete the `RaidNotice_AddMessage` call of `Fishing/Skill.lua`; the cap keeps its toast (now red, with
  the warning sound) and its chat line, once per rank as today. `.luacheckrc` drops `RaidNotice_AddMessage`,
  `RaidWarningFrame` and `ChatTypeInfo` (no other user) and adds `SettingsPanel` and `PlaySound`; `tests/wow.lua` drops
  its raid warning stub and gains `SettingsPanel` and `PlaySound` stubs.
- **Rationale**: D18; the call only works with a deprecation fallback (research section 3).

## R10. The pages after the move

- **Decision**: `Toggles()` of the main page loses `toasts`, `skillCapWarning`, `campBonusWarning`,
  `luremasterWarning` (13 rows, 7 and 6 per column). The "Sound effects" page gains "Play a sound with warnings" and
  its note at the bottom (after the splash focus), checked through `Sound.IsWarningEnabled` / `SetWarningEnabled`.
  The new page, top to bottom: title; "Position" with "Move notifications"; "Catches" with "Show catch notifications",
  "Show a notice when nothing is caught", "Show a notice for a new trophy"; "Warnings" with the three warning
  switches; "Sound effects" with the state line ("Fishing sounds: %s. Warning sound: %s.", `L["On"]` / `L["Off"]`)
  and a button "Sound effects" that opens that page. The state line follows `SETTINGS_CHANGED` of `fishingSounds`
  and `warningSound` and is redrawn on show.
- **Rationale**: FR-001 to FR-007, D8, D9, D17, D25; existing keys reused where they fit ("Catches", "Sound effects",
  "On", "Off").

## R11. The texts

New English keys (each with nine translations, FR-022): "Notifications", "Position", "Warnings", "Move notifications",
"Show a notice when nothing is caught", "Show a notice for a new trophy", "Fishing sounds: %s. Warning sound: %s.",
"Play a sound with warnings", the warning sound's note ("Red warnings (skill cap, camp bonus, Luremaster) play the game's
warning sound. Silent in a fight."), the sample's "Drag to place the notifications.", "A notice",
"Good news", "A warning", "Done", "Reset", "Notifications cannot be moved in combat." (16). Reused: "Catches", "Sound
effects", "On", "Off", the moved switches' labels. `/okf toasts`'s description stays English (commands are not
localized).

## R12. The report and the documents

- `/okf debug` (`Core/Debug.lua`, which reads `ns.db` directly): a line with the toasts' place (`default` or the four
  values) and the switches `toasts`, `missToasts`, `trophyToasts`, `warningSound` next to the existing
  `skillCapWarning` line.
- Documents (FR-023): `docs/notifications.md` (the colours, the switches, no raid warning, the sound), `docs/
  architecture/ui.md` (the page, the toasts' place and placement mode), `core.md` (the new saved fields, `toastPos`),
  `fishing-mode.md` (the warning sound in `Sound.lua`), `game-data.md` (`SoundKits`), `CLAUDE.md` (the module table's
  Toast line, the `Sound.SetWarningEnabled` writer rule, `GameData` list, the features with a `verification.md`),
  the player manual (the page, `/okf toasts`, the sound), `CHANGELOG.md`, a checklist `docs/checklists/
  notification-settings.md`.
