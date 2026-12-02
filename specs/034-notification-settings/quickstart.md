# Quickstart: A Settings Page for the Notifications

How to see the feature work. Contract: [contracts/notifications.md](contracts/notifications.md); states:
[data-model.md](data-model.md).

## Tests (`npm test`)

Run `npm run check` and `npm test` (Node.js 18+). New stubs in `tests/wow.lua`: `SettingsPanel` (`IsShown`, `Close`
logging its argument in `settings_closed`), `PlaySound` (logging the kit in `sound_kits`); the raid warning stub
(`RaidNotice_AddMessage`, `raid_warnings`) is removed.

| Test file | What it proves | Fails on 1.8.2 because |
|---|---|---|
| `tests/ui/notifications_page_test.lua` (new) | P1-P5: the page's place between "Shared database" and "Sound effects"; its six switches write their keys; the main page lacks the four; the state line follows `fishingSounds` and `warningSound`; the button opens "Sound effects"; "Move notifications" starts the placement mode from the page | no such page |
| `tests/ui/toast_switches_test.lua` (new) | T2: the catch and the miss each follow their own switch; the trophy follows `trophyToasts`, and with it off the trophy is in the catch line | one switch for catch and miss, the trophy always |
| `tests/ui/toast_kinds_test.lua` (new) | T1, T2: each notice's colour (catch, miss, trophy, rank, cap, camp bonus, Luremaster, map pin set and refused) | six colours |
| `tests/ui/toast_place_test.lua` (new) | T3-T6: the default place on `UIParent`, not the indicator; a saved place after login; a bad saved value gives the default; the indicator's reset leaves it; the placement mode: closes a shown Settings panel, shows the sample, saves a drop, "Reset" clears, "Done" reopens the page only from the page, Escape (hide) reopens nothing, a fight ends it, `/okf toasts` in a fight is refused with the line; no mouse outside the mode | the toasts hang from the indicator; no placement mode |
| `tests/fishing/warning_sound_test.lua` (new) | S1-S3, G1: no sound with the switch off; 8959 with it on, in and out of fishing mode; none in a fight; one for two warnings in the same second; `SetWarningEnabled` fires `SETTINGS_CHANGED("warningSound")`; the camp bonus, Luremaster and cap toasts ask for it, the refused pin and the gains do not | no warning sound |
| `tests/fishing/next_rank_test.lua` (extended) | R9: the cap shows its red toast and chat line, once per rank, and no raid warning | the raid warning is sent |
| `tests/ui/sound_page_test.lua` (extended) | P5: the warning sound's checkbox reads and writes through `Sound` | no such checkbox |
| `tests/ui/trophy_toast_test.lua`, `tests/ui/toast_bonus_test.lua`, `tests/fishing/cap_warning_test.lua`, `tests/core/pin_set_test.lua`, `tests/fishing/luremaster_notice_test.lua` (updated) | the same notices under the new switches and the new `ns.Toast(text, kind)` | (guards) |
| `tests/core/migrations_test.lua` (extended) | D1: the new fields' defaults (the miss off, also after 1.8.2), the player's choice kept, no schema bump | no such fields |
| `tests/core/report_sections_test.lua` (extended) | R1 of the report | no such line |

## In game

The checklist `docs/checklists/notification-settings.md` (written with the tasks):

1. Options -> AddOns -> OneKeyFishing: "Notifications" sits between "Shared database" and "Sound effects"; the main
   page has no notice switches; the values chosen before the update are kept.
2. "Move notifications": the panel closes without the game menu; the sample shows at the upper centre; drag it,
   "Reset", drag again, "Done": the page opens again. `/okf toasts`, Escape: nothing opens. `/reload`, relog, another
   character: the place stays.
3. A fight during the placement mode ends it; `/okf toasts` in a fight is refused.
4. Each notice in its colour: a catch, a miss, a trophy (if one is left), a rank, a camp bonus's 5 minutes and end, the
   Luremaster notice, a map pin; the cap if a character is at one.
5. "Play a sound with warnings" on: a red notice of an event sounds once, not in a fight; off: silent.
6. V93 and V94 ([verification.md](verification.md)).
