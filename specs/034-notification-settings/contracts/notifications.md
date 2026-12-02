# Contract: The Notifications

The functions, the page and the command this feature adds or changes. States: [data-model.md](../data-model.md).

## Toasts (`UI/Toast.lua`, layer 3)

- **T1** `ns.Toast(text, kind)`: shows one line in the colour of `kind` (`"default"`, `"gain"`, `"warning"`; nil is
  `"default"`). It checks no switch (the callers do). Up to four lines, rising and fading in 3 s, as today. The
  `always` and `r, g, b` arguments are gone.
- **T2** The handlers, each checking its own switch (research R3): `FISH_CAUGHT` (the catch line with `toasts`; a new
  trophy with `trophyToasts`, else in the catch line), `FISH_MISSED` (`missToasts`; never for a cast cut short),
  `SKILL_WARNING` (loud: `warning` + `Sound.PlayWarning()`; quiet: `gain`), `CAMP_BONUS_WARNING` and `LURE_WARNING`
  (`warning` + `Sound.PlayWarning()`), `MAP_PIN_SET` (a place: `default`; nil: `warning`, no sound). The messages and
  their arguments are unchanged.
- **T3** `ns.Toasts.ApplyPosition()`: anchors the container to `UIParent` from a valid `ns.db.toastPos`, else the
  default `TOP` at `TOP 0 -220`; run at `PLAYER_LOGIN`. At file load (no `ns.db` yet) the container takes the
  default place. The indicator's place never moves it.
- **T4** `ns.Toasts.ResetPosition()`: `ns.db.toastPos = nil`, then `ApplyPosition`.
- **T5** `ns.Toasts.StartPlacement(fromPage)`, `ns.Toasts.StopPlacement(reopen)`, `ns.Toasts.IsPlacing()`: the
  placement mode of the data model. `StopPlacement(true)` opens the page only when the mode was started (or started
  again) with `fromPage` and no fight is on; only a start from the page closes a shown Settings panel (`SettingsPanel:Close(true)`), and not while
  `SettingsPanel:HasUnappliedSettings()` is true; a second start keeps the sample.
- **T6** The container and its lines never take the mouse; in the placement mode the sample does and moves the
  container.

## The warning sound (`Fishing/Sound.lua`, layer 1)

- **S1** `Sound.IsWarningEnabled()`: `settings.warningSound == true`.
- **S2** `Sound.SetWarningEnabled(value)`: the only writer of `settings.warningSound`; fires
  `SETTINGS_CHANGED("warningSound")`.
- **S3** `Sound.PlayWarning()`: `PlaySound(ns.GameData.SoundKits.warning)` when S1 is true, `ns.Mode.InFight()` is
  false and no warning sound played in the last second; in fishing mode or not; independent of `fishingSounds` and
  the volume.

## Game data (`GameData/SoundKits.lua`, layer 0)

- **G1** `ns.GameData.SoundKits = { warning = 8959 }` (`SOUNDKIT.RAID_WARNING`), data only.

## The settings pages (`UI/Settings.lua`)

- **P1** The subcategories in order: Fishing gear, Shared database, **Notifications**, Sound effects, Auction prices,
  then the pages added by other files.
- **P2** "Notifications", top to bottom: "Position" with the button "Move notifications" (`StartPlacement(true)`);
  "Catches" with `toasts`, `missToasts`, `trophyToasts`; "Warnings" with `skillCapWarning`, `campBonusWarning`,
  `luremasterWarning` (each a checkbox that writes its key and fires `SETTINGS_CHANGED(key)`); "Sound effects" with
  "Fishing sounds: %s. Warning sound: %s." and the button "Sound effects" (`SettingsUI.OpenSounds()`).
- **P3** `SettingsUI.OpenNotifications()` opens the page (refused in combat with the existing line, like the others).
- **P4** The main page's Features no longer list the four moved keys; the indicator's rows and "Reset indicator
  position" stay.
- **P5** "Sound effects" gains, at its bottom, "Play a sound with warnings" (S1 / S2) and its note.

## The command (`Core/Commands.lua`)

- **C1** `/okf toasts` - "move the notifications (drag the sample, then Done)": runs `ns.Toasts.StartPlacement(false)`;
  listed in the player manual's command table.

## The saved data (`Core/Core.lua`)

- **D1** Defaults: `settings.missToasts = false`, `settings.trophyToasts = true`, `settings.warningSound = false`,
  `toastPos = nil`.
- **D2** (dropped on 2026-12-02: the miss switch starts off for everyone, so no first value from `toasts`.)

## The report (`Core/Debug.lua`)

- **R1** In the "Addon settings" section, after the settings (which list `toasts`, `missToasts`, `trophyToasts` and
  `warningSound` with the others): a line `toasts place: default` or `toasts place: <point> <relativePoint> <x> <y>`.
