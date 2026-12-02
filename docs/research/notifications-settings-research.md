# A settings page for the notifications (research for spec 034)

**Status**: research done and decisions agreed with the author on 2026-12-01 (section 5); the spike's two checks
(section 6) passed the same day (section 7). Built in spec 034
([specs/034-notification-settings](../../specs/034-notification-settings/spec.md)) on these decisions and the
clarifications of 2026-12-01 (the refused map pin plays no sound; "Done" opens the page again; with the trophy switch
off the trophy is in the catch line), for 1.8.3.

Pre-spec research for the ROADMAP item "A settings page for the notifications" (removed from the ROADMAP on
2026-12-01): one page for every notice shown on the screen, the switches spread over other pages moved there, the
toasts given a place of their own, and one style for every notice.

Sources: **[Addon]** this repository (`UI/Toast.lua`, `UI/Indicator.lua`, `UI/Settings.lua`, `Fishing/Sound.lua`,
`Fishing/Skill.lua`, `Fishing/Camp.lua`, `Fishing/Luremaster.lua`, `Core/MapPin.lua`, `Core/Core.lua`, as of 1.8.2;
[notifications.md](../notifications.md)); **[Client]** the author's interface export (build 1.60.1, see
[forever-api.md](../forever-api.md)), paths relative to its `Interface/AddOns/`; **[Game]** seen by the author in play.

## 1. Scope

The notices this research is about are the **informational texts on the screen**: the toasts and the raid warning.
Chat lines, popups, tooltips and the copy window keep their channels and are not on the new page. The indicator is the
fishing key's state, not a notice; its settings stay on the main page (D25). The sounds of fishing mode stay on the
"Sound effects" page (D9).

## 2. How it works today [Addon]

### The notices on the screen

Eleven notices: ten toasts (`UI/Toast.lua`) and one raid warning (`Fishing/Skill.lua`).

| # | Notice | Source (message) | Colour today | Switch (page) | Saved key |
|---|---|---|---|---|---|
| 1 | "Caught: %s" | `Catch/Catch.lua` (`FISH_CAUGHT`) | white | "Show catch notifications" (main) | `settings.toasts` |
| 2 | "Nothing caught" (not for a cast cut short, spec 032) | `Catch/Catch.lua` (`FISH_MISSED`) | red `1, 0.4, 0.4` | the same | `settings.toasts` |
| 3 | "New trophy: %s (%d/%d)" | `CatchDB` (`ITEM_FIRST_CAUGHT`, spec 023) | gold | none (`always`) | — |
| 4 | "You can learn %s Fishing now." | `Fishing/Skill.lua` (`SKILL_WARNING`, quiet) | gold | "Remind me about the next Fishing rank" (main) | `settings.skillCapWarning` |
| 5 | "Fishing skill capped (%d/%d): learn %s Fishing to go on." (+ the level line) | `Fishing/Skill.lua` (`SKILL_WARNING`, loud) | orange `1, 0.55, 0.1` | the same | `settings.skillCapWarning` |
| 6 | "The Fishing Rack / Hut bonus ends in 5 minutes." | `Fishing/Camp.lua` (`CAMP_BONUS_WARNING`, spec 020) | gold | "Warn when a camp bonus is ending" (main) | `settings.campBonusWarning` |
| 7 | "The Fishing Rack / Hut bonus has ended." | the same | gold | the same | `settings.campBonusWarning` |
| 8 | "Luremaster works only with a lure on the pole, and there is none in your bags." | `Fishing/Luremaster.lua` (`LURE_WARNING`, spec 028) | gold | "Warn when Luremaster has no lure" (main) | `settings.luremasterWarning` |
| 9 | "Map pin: %s. Open the world map to see it." | `Core/MapPin.lua` (`MAP_PIN_SET`) | white | none (answers a click) | — |
| 10 | "The game did not accept the map pin." | `Core/MapPin.lua` (`MAP_PIN_SET(nil)`) | red | none | — |
| 11 | raid warning: the text of #5, once per rank | `Fishing/Skill.lua` (`RaidNotice_AddMessage`) | the game's raid warning colour | "Remind me about the next Fishing rank" | `settings.skillCapWarning` |

Notices 4 and 5 also print a chat line with the trainer's map link (`ns.Print`, kept: D26).

### The toast frame

- A container of 400 x 20 px anchored `BOTTOM` to the indicator's `TOP` (`+10`), strata `MEDIUM`, four font strings
  (`GameFontNormalLarge`) that rise 24 px and fade over 3 s; a new line pushes the shown ones up 18 px.
- `ns.Toast(text, r, g, b, always)`: without `always` the toast follows `settings.toasts`. Every notice but the catch
  and the miss passes `always`, because it has a switch of its own or answers a click.
- The indicator: `db.indicatorPos` (account-wide, `{ point, relativePoint, x, y }`, nil = `CENTER 0 -180`), dragged
  with `StartMoving` / `StopMovingOrSizing`, locked by `settings.lockIndicator` (the mouse is off), reset by
  `Indicator.ResetPosition()` (a main page button and the minimap menu). The toasts move with it; they have no place,
  lock or reset of their own.

### What hurts

1. The four switches of the notices sit among 17 feature switches in the main page's two columns.
2. The toasts cannot be placed apart from the indicator.
3. Six colours (white, gold, orange, two reds, the raid warning's), no rule for which one a notice gets.
4. "Show catch notifications" switches the catch and the miss together; the trophy notice cannot be switched off.
5. **The raid warning depends on a deprecation fallback.** `RaidNotice_AddMessage` exists in Forever only in
   `Blizzard_DeprecatedRaidWarning/Deprecated_RaidWarning.lua`, which returns at once unless the CVar
   `loadDeprecationFallbacks` is on; `Skill.lua` checks that the function exists, so it stays silent. Even shown, the
   frame's `AddMessage` plays no sound ([notifications.md](../notifications.md) says "with its sound": wrong).
   Correction (checklist of 2026-12-02): the CVar `loadDeprecationFallbacks` is `1` in the author's client
   (`/okf debug`, Luremaster section), so the fallback is loaded and the raid warning did show there; it is gone for
   one style of notice (D18), not because it was dead.
6. A warning has no sound: a camp bonus that ends while the player looks away is missed.

## 3. What the client export says [Client]

### The Settings panel

- `Blizzard_Settings_Shared/Blizzard_Settings.lua`: `RegisterCanvasLayoutCategory` (:162),
  `RegisterCanvasLayoutSubcategory` (:166), `OpenToCategory(categoryID, scrollToElementName)` (:144), whose body is
  `C_SettingsUtil.OpenSettingsPanel` (documented `HasRestrictions = true`). Registration goes through a forbidden
  attribute delegate (`Blizzard_SettingsInbound.lua`) that rejects function values except proxy getters and setters.
- Subcategories nest without a limit in the code (`Blizzard_Category.lua:92`, `Blizzard_CategoryList.lua:408-426`),
  but Blizzard uses no third level. The addon's pages stay one level under the main page.
- `Settings.CreateDropdown` builds a MenuUtil dropdown (`WowStyle2DropdownTemplate`, `Blizzard_Menu/MenuTemplates.xml`):
  a game menu, which the addon never opens (spec 029). The page keeps plain canvas widgets and the addon's own menus.
- `SettingsPanel` is a UI panel (`area="center"`); `Open` runs `ShowUIPanel`, closing runs `HideUIPanel`, both refused
  for addon code in combat (`UIParentPanelManager.lua:853-861`): "Settings cannot be opened in combat." stays.
- Closing: `SettingsPanelMixin:Close(skip)` (`Blizzard_SettingsPanel.lua:256`) shows the discard popup when game
  settings are unapplied, else `ExitWithCommit(skip)`: `Commit`, then `HideUIPanel(self)` when `skip` is true, or
  `TransitionBackOpeningPanel()`, which opens the game menu (`ToggleGameMenu`) unless Edit Mode is active (:295-302).
  The panel's close button and Escape take the second path. So a button that closes the panel to show the toast
  sample calls `SettingsPanel:Close(true)`; whether that is clean for addon code is spike check S1.
- `Settings.CreateDropdownCheckbox` returns an undefined global (`optionDescription` for `optionsDescription`, :521):
  another reason to stay with canvas pages.

### Edit Mode

- Present in Forever (`Blizzard_EditMode`, `Camelot/` overrides). A system is one of 31 fixed `Enum.EditModeSystem`
  values and is saved with `C_EditMode.SaveLayouts`: an addon frame cannot be one.
- An addon can follow it through `EventRegistry` "EditMode.Enter" / "EditMode.Exit" and
  `EditModeManagerFrame:IsEditModeActive()`. Not used (D5): the placement mode of the addon's own page needs no game
  frame.
- `RaidWarningFrame` is an Edit Mode system itself (`Blizzard_RaidWarning/RaidWarning.xml:12`); its own API is
  `RaidWarningUtil.AddMessage(text, colorInfo, displayTime, messageType)` and plays no sound (the sound comes only with
  `CHAT_MSG_RAID_WARNING`, `RaidWarning.lua:88`). Not used any more (D18).

### Other screen texts and sounds

- `UIErrorsFrame:AddExternalErrorMessage` / `AddExternalWarningMessage` (`Blizzard_UIErrorsFrame/Mainline/
  UIErrorsFrame.lua:166, 170`) exist; not used (the toasts carry every notice, D13).
- `PlaySound(soundKitID, uiSoundSubType, forceNoDuplicates, runFinishCallback, overridePriority, volumeOverride)`
  (`SoundDocumentation.lua:52`); `SOUNDKIT.RAID_WARNING = 8959` (`Blizzard_SharedXML/Mainline/SoundKitConstants.lua:84`).
  A sound kit plays on the game's "Sound Effects" channel at the game's volume.

### Dragging

`StartMoving`, `StopMovingOrSizing`, `SetClampedToScreen` and `SetPoint` are documented `IsProtectedFunction`, which
binds them only on protected frames; the indicator, a plain frame, is dragged that way since 1.0.0, and the statistics
window saves its dropped place from `GetLeft` / `GetTop` (V84, [forever-api.md](../forever-api.md)). Blizzard's
stopwatch saves its place in its own saved variables (`Blizzard_TimeManager.lua:606-622`), as the addon does.

### Known traps that apply ([forever-api.md](../forever-api.md), CLAUDE.md)

- No game menu (`MenuUtil`, `DropdownButton`): the addon's own menus only (spec 029).
- `HideUIPanel` from addon code in combat returns at once; the addon's windows hide their close button's frame with
  `frame:Hide()`.
- A canvas page left selected when the panel closes gets `OnShow` again when the panel reopens on it (V85).
- No `L[...]` lookup while the files load; colour codes stay outside the strings.

## 4. Options considered

- **A. One page with groups, the channels fixed in code** (chosen, D1): sections for the toasts' place, the catches,
  the warnings and a link to the sounds. Saved keys unchanged; new fields only.
- **B. A, plus a channel per notice** (toast, chat, raid warning, off) through the addon's own radio menu: the switches'
  booleans would become channel values, a `DB_SCHEMA` 2 migration, about 15 more texts in nine translations, and a
  catch in a raid warning would be noise. Not taken.
- **C. Minimum**: move the four switches, give the toasts a place. Leaves the colours and the trophy as they are. Not
  taken.
- **Placement**: a "Move" button with a sample (chosen, D5), the game's Edit Mode (an addon frame is not a system; only
  the Enter/Exit callbacks), or both. A lock switch like `lockIndicator` was weighed against the placement mode (D6).

## 5. The author's decisions, 2026-12-01

The page:

- **D1** Variant A: one canvas subcategory "Notifications", sections of switches; the channels stay fixed in code.
- **D2** Its groups: the toasts' place, catches, warnings, sounds.
- **D8** The four switches (`toasts`, `skillCapWarning`, `campBonusWarning`, `luremasterWarning`) move from the main
  page to the new one with their saved keys unchanged; no copies stay on the main page (13 switches remain there).
- **D9** Sounds: the "Sound effects" page stays as it is; the new page shows a line with the sounds' state and a button
  that opens "Sound effects".
- **D22** The page sits before "Sound effects": Fishing gear, Shared database, Notifications, Sound effects, Auction
  prices, Import and export.
- **D25** The indicator's switches and "Reset indicator position" stay on the main page.

The catches:

- **D21** "Nothing caught" gets a switch of its own (a new key, e.g. `settings.missToasts`; the checklist of 2026-12-02
  made it off by default, the game shows "No fish are hooked." itself, and dropped the rest of this decision); a player who
  switched `toasts` off keeps the miss off too: the new key starts from `toasts`. "Show catch notifications" then
  switches only the catch line.
- **D2 (catches)** "New trophy" gets a switch of its own (a new key, default on); today it is always shown.
- The map pin's two answers stay without a switch (they answer the player's click).

The style:

- **D13** One style for every notice on the screen: the toast, at most three colours: **red** a warning, **yellow** the
  default, **green** a gain.
- **D15** The colour of each notice:

  | Colour | Notices |
  |---|---|
  | yellow | 1 the catch, 2 the miss, 9 the map pin |
  | green | 3 a new trophy, 4 a rank can be learned |
  | red (with the warning sound) | 5 the skill cap, 6 a camp bonus ends in 5 minutes, 7 a camp bonus has ended, 8 Luremaster without a lure, 10 the map pin refused |

- **D18** The raid warning goes: the skill cap is a red toast with the warning sound and its chat line. This replaces
  **D3** (fix the raid warning inside spec 034), and with it the in-game check of `loadDeprecationFallbacks`.
- **D26** The chat lines of the rank and the cap (with the trainer's map link) stay next to the toast.

The warning sound:

- **D14** A red notice plays a sound when the player turned it on.
- **D16** The game's sound kit, no file of the addon: it follows the game's sound effects volume, not the addon's
  slider.
- **D19** `SOUNDKIT.RAID_WARNING`, by its ID **8959**.
- **D17** Its switch is new, on the "Sound effects" page, **off** by default (a new key, e.g.
  `settings.warningSound`), independent of "Play fishing sounds".
- **D20** Silent in a fight, like the fishing sounds; the toast still shows.
- **D23** Played whenever the switch is on and no fight is on, in fishing mode or not (the rank notices come outside
  it too).

The toasts' place:

- **D4** The toasts get a place of their own, independent of the indicator.
- **D7** The default place (and the place after "Reset"): upper centre, above the character and below the raid warning's
  area (about `CENTER 0 +150`; the plan fixes the numbers).
- **D5** A "Move" button on the page closes the Settings panel and shows a sample (a frame with two or three sample
  lines) with "Done" and "Reset"; a drag saves the place. No Edit Mode.
- **D6** The placement mode is the lock: outside it the toasts never take the mouse and cannot be dragged. No lock
  switch, no new field for it.
- **D10** The place is saved in `db.toastPos` (account-wide, like `db.indicatorPos`: `{ point, relativePoint, x, y }`,
  nil = the default place).
- **D11** A fight ends the placement mode: `PLAYER_REGEN_DISABLED` hides the sample, the last dropped place is kept, and
  the fight's toasts show there.
- **D24** `/okf toasts` starts the placement mode too (refused in combat, like the settings); it needs its line in the
  player manual.

The release:

- **D12** Released as **1.8.3**.

### What follows for the spec and the plan

- **Saved fields** (new, filled by `ApplyDefaults` unless said otherwise): `db.toastPos`, the trophy's switch, the
  miss's switch (it starts from `toasts`: either a `DB_SCHEMA` 2 migration or a fill before `ApplyDefaults`; the plan
  decides), the warning sound's switch. No key is renamed or removed.
- **Code that goes**: the `RaidNotice_AddMessage` call of `Fishing/Skill.lua` (and the globals `.luacheckrc` lists for
  it only); the toast container's anchor to the indicator; the four rows of the main page's `Toggles()`.
- **Messages**: none new is needed; the toast keeps listening to the same messages. Who plays the warning sound (the
  toast module, on a red notice, or `Fishing/Sound.lua` through a function) is the plan's choice within the layers
  (`UI/Toast.lua` is layer 3 and may call `ns.Sound`).
- **Texts** (English keys in `Locales/enUS.lua`, nine translations each, about 10 to 12): the page title
  "Notifications", the section headers, the trophy and miss switches, the "Move" button, the sample's text, "Done",
  "Reset", the sounds' state line and its button, the warning sound's switch, the refusal of `/okf toasts` in combat
  (the existing "Settings cannot be opened in combat." may serve). The plan reuses existing keys where they fit.
- **Docs**: [notifications.md](../notifications.md) (the colours, the raid warning row goes, "with its sound"),
  `docs/architecture/ui.md`, `core.md` (the saved fields), CLAUDE.md (the module table's Toast line), the player
  manual and `CHANGELOG.md`.

## 6. What is left to check in game

The spike needs no code of the addon: two `/run` lines, each under 255 characters.

| # | Check | How | Decides |
|---|---|---|---|
| S1 | `SettingsPanel:Close(true)` from addon code closes the panel without the game menu, the discard popup or "Interface action failed", and the game's settings and key bindings still save afterwards | open Options -> AddOns -> OneKeyFishing, open the chat with Enter, `/run SettingsPanel:Close(true)`; then reopen Options, change a key binding and close normally | D5's way to clear the screen; if it fails, the sample shows on top of the open panel instead |
| S2 | `PlaySound(8959)` plays the raid warning sound in Forever, on the "Sound Effects" volume | `/run PlaySound(8959)` with the game's sound effects on, then with them off | D16, D19 |

Later, in the feature's checklist (`docs/checklists/`): the sample and the drag, the place after a `/reload` and a
relog, "Reset", the placement mode ended by a fight, the colours of each notice, the warning sound on and off and in a
fight, the moved switches keeping their values, `/okf toasts` in combat.

## 7. The spike's results, 2026-12-01

- **S1 passed** (**[Game]**): with the Settings panel open on the addon's page, `/run SettingsPanel:Close(true)` from
  the chat closed the panel; no game menu, no discard popup, no "Interface action failed", no error. Afterwards a key
  binding changed in Options -> Keybindings and the panel closed normally: the binding was saved, no error. D5's
  "Move" button closes the panel this way.
- **S2 passed** (**[Game]**): `/run PlaySound(8959)` played the raid warning sound; with "Sound Effects" unchecked in
  Options -> Audio the same line was silent. The sound kit follows the game's sound effects channel (D16, D19).
