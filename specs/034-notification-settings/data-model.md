# Data Model: A Settings Page for the Notifications

Phase 1 of [plan.md](plan.md). Saved fields are in `OneKeyFishingDB` (account-wide); nothing new per character.

## Saved fields

| Field | Type | Default | Written by | Read by | Rule |
|---|---|---|---|---|---|
| `settings.toasts` (exists) | boolean | `true` | the page's checkbox (`SETTINGS_CHANGED("toasts")`) | `UI/Toast.lua` (`FISH_CAUGHT`) | now switches only the catch line |
| `settings.missToasts` (new) | boolean | `false` (the game shows "No fish are hooked." itself; checklist of 2026-12-02) | the page's checkbox | `UI/Toast.lua` (`FISH_MISSED`) | none |
| `settings.trophyToasts` (new) | boolean | `true` | the page's checkbox | `UI/Toast.lua` (`FISH_CAUGHT` after `ITEM_FIRST_CAUGHT`) | off: the trophy is shown in the catch line |
| `settings.skillCapWarning`, `campBonusWarning`, `luremasterWarning` (exist) | boolean | `true` | the page's checkboxes (moved) | `Fishing/Skill.lua`, `Camp.lua`, `Luremaster.lua` (unchanged) | keys and values unchanged |
| `settings.warningSound` (new) | boolean | `false` | only `Sound.SetWarningEnabled` (`SETTINGS_CHANGED("warningSound")`) | `Fishing/Sound.lua` | independent of `fishingSounds` and `soundVolume` |
| `toastPos` (new, top level like `indicatorPos`) | `{ point, relativePoint, x, y }` or nil | nil (the default place) | `UI/Toast.lua` on a drop; `Toasts.ResetPosition` clears it | `UI/Toast.lua` | valid only as two strings and two numbers; anything else counts as nil |

No field is renamed, moved or reshaped: no `DB_SCHEMA` bump (R4).

## A notice's kind (not saved)

| Kind | Colour (r, g, b) | Notices | Warning sound |
|---|---|---|---|
| `default` | `1, 0.82, 0` | the catch, "Nothing caught", the map pin set | no |
| `gain` | `0.1, 1, 0.1` | a new trophy, a rank can be learned | no |
| `warning` | `1, 0.125, 0.125` | the skill cap, a camp bonus ending or ended, Luremaster without a lure, the map pin refused | yes for the event warnings (cap, camp bonus, Luremaster), when `warningSound` is on and no fight; never for the refused pin |

## The placement mode (not saved)

States: **off** (nothing takes the mouse) and **on** (the sample shown; dragging it moves the container).

| From | Event | To | Effect |
|---|---|---|---|
| off | `StartPlacement(fromPage)` out of a fight | on | from the page only, the Settings panel closed when shown and with nothing unapplied (`SettingsPanel:Close(true)`); the sample shown over everything, taking the mouse and the drag (it moves the container); `fromPage` remembered |
| off | `StartPlacement` in a fight | off | the chat line "Notifications cannot be moved in combat." |
| on | `StartPlacement` | on | the sample stays; from the page a shown Settings panel is closed (as above), and "Done" opens it again (review round 1) |
| on | a drop | on | `toastPos` saved from the container's point |
| on | "Reset" | on | `toastPos` cleared, the container at the default place |
| on | "Done" | off | the sample hidden; when `fromPage` and no fight, the "Notifications" page opens |
| on | Escape (the sample in `UISpecialFrames`) | off | the sample hidden, nothing opens |
| on | `PLAYER_REGEN_DISABLED` | off | a drag stopped and saved; the sample hidden, nothing opens |
| on | the Settings panel opened again | on | the sample stays shown until "Done", Escape or a fight |
| on | Escape during a drag | off | the drag stopped and its place saved first; then as Escape |

## The warning sound's throttle (not saved)

`Sound.PlayWarning()` remembers the time of its last sound (`GetTime()`); a second call within 1 second plays nothing.
