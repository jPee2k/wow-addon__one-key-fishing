# Checklist: the notifications settings page

**Feature**: one "Notifications" page for every notice on the screen, the toasts' own place and its placement mode,
three colours, the warning sound, no raid warning
([specs/034-notification-settings](../../specs/034-notification-settings/spec.md)).

**Closes**: SC-001 to SC-006 of the spec, and V93 to V95
([verification](../../specs/034-notification-settings/verification.md)). The game facts the design rests on were seen
in the spike of 2026-12-01 ([research](../research/notifications-settings-research.md), section 7):
`SettingsPanel:Close(true)` from addon code and `PlaySound(8959)` are not checked again here.

**Needs**: one character with Fishing that has played 1.8.2 (its settings are the "before" values), water, a weak mob
for a fight, about 30 minutes. Helpful: a Fishing Rack or Hut (the camp bonus notices), the Luremaster talent without
a lure, a trophy not caught yet, a character at a skill cap.

## Setup

- [ ] Before installing, note in 1.8.2's Options → AddOns → OneKeyFishing the four switches: Show catch notifications
  ____, Remind me about the next Fishing rank ____, Warn when a camp bonus is ending ____, Warn when Luremaster has no
  lure ____.
- [ ] `npm run install-addon` in this repository, then **restart the game** (a new file, `GameData/SoundKits.lua`,
  was added to the TOC: `/reload` is not enough).
- [ ] Log in out of combat.

## Steps

### The page (US1; SC-001, SC-004)

- [ ] **1.** Options → AddOns → OneKeyFishing: the list reads Fishing gear, Shared database, **Notifications**, Sound
  effects, Auction prices, Import and export. The main page's Features no longer has the four switches; "Lock the
  indicator position" and "Reset indicator position" are still there.
- [ ] **2.** Open **Notifications**: Position (Move notifications), Catches (three switches), Warnings (three
  switches), Sound effects (a state line and a button). The four switches noted in Setup have the same values;
  "Show a notice when nothing is caught" is off (off by default since 2026-12-02); "Show a notice for a new trophy"
  is on. Every label fits (no text over another). ____
- [ ] **3.** The state line says the fishing sounds and the warning sound are on or off as they are; **Sound
  effects** opens that page, which has **Play a sound with warnings** (unticked) at its bottom with its note. Tick it,
  go back to Notifications: the line says the warning sound is on.

### The toasts' place (US2; V93, V94, SC-003, SC-005)

- [ ] **4. (V94)** On Notifications press **Move notifications**: the settings close, **no game menu opens**, no
  "Interface action failed"; a dark sample with "Drag to place the notifications." and three lines (yellow, green,
  red) and **Done** / **Reset** shows at the top of the screen. ____
- [ ] **4a. (V94)** Open Options → Keybindings, change one binding (note it ____), do not close the panel, go to
  AddOns → OneKeyFishing → Notifications and press **Move notifications**: the panel closes without errors; press
  **Done**, open Keybindings again: the changed binding is there. Put the binding back as it was. ____
- [ ] **5. (V93)** Where the sample sits by default, it covers none of the game's own centre texts: change zone (the
  zone name), try something the game refuses (an error line in red at the top). Note your resolution and UI scale.
  ____
- [ ] **5a. (V93)** With **Reset** done (the default place), fish in fishing mode with the camera zoom: catch and
  recast at once a few times. The rising "Caught: ..." lines never hide the new bobber or its splash. ____
- [ ] **6. (V95)** Drag the sample to each edge of the screen in turn: it stops with the whole sample (and its
  buttons) still on the screen. Drag it to another place, release it: it stays. **Reset**: it goes back to the
  top. Drag it somewhere else again and press **Done**: the sample hides and the Notifications page opens again
  (V94).
  Close the settings; cast and catch: the catch line shows at the new place, the indicator stays where it was.
- [ ] **7.** `/reload`: catch again, the place is kept. Log out and in on another character (with the new build):
  the same place.
- [ ] **8.** `/okf toasts`: the sample shows; press **Done**: nothing opens. Open Options and type `/okf toasts`:
  the panel stays open and the sample shows over it; **Done**. In Options change a graphics setting without
  **Apply**, then press **Move notifications**: the panel stays open (no "discard changes?" popup), the sample shows
  over it. Escape now goes to the game's panel first (its own discard question, your choice); **Done** ends the
  placement. Revert your graphics change. `/okf toasts` again, then Escape: the
  sample hides, nothing opens, the game menu does not open with the same Escape (note what happens) ____.
- [ ] **9.** `/okf toasts`, drag the sample and, while it is up, let a mob attack you: the sample hides at the fight's
  start, the place is where you dropped it. In the fight `/okf toasts`: "Notifications cannot be moved in combat.",
  nothing shows. Outside the placement mode, click the world through a notification while one is shown: the click
  reaches the world (targets, the camera turns).
- [ ] **9a. (V94)** After steps 4 to 8 (the panel closed and opened by the addon), without a `/reload`: pull a mob and,
  in the fight, open the character frame (C) and the world map (M), and set a raid marker on the mob from its unit
  menu (right-click its portrait). Expected: all three work, no "Interface action failed"; after the fight
  `/okf debug`'s "Errors and blocked actions" is empty. ____

### Colours and the warning sound (US3; SC-002, SC-006)

- [ ] **10.** With the warning sound **off**: a catch (yellow "Caught: ..."), a miss (yellow "Nothing caught"), a map
  pin from the catalog (yellow) and, if you can, a refused pin (red); a new trophy (green) if one is left; a rank you
  can learn (green) or a cap (red) if a character is at one; no sound with any of them.
- [ ] **11.** In fishing mode at a Fishing Rack or Hut, the camp bonus notices (red) 5 minutes before the end and at
  the end; with the Luremaster talent and no lure, its notice (red) at the first cast. With the warning sound **off**:
  no sound. ____
- [ ] **12.** Turn **Play a sound with warnings** on and repeat one red notice of step 11 (or a cap): the game's raid
  warning sound plays once. A yellow or green notice: no sound. In a fight a red notice shows without the sound (if
  one comes there). With "Play fishing sounds" off the warning sound still plays. ____
- [ ] **13.** With "Show a notice when nothing is caught" off (the default) a miss shows nothing, a catch still
  shows; switch it on: a miss shows "Nothing caught". Switch off
  "Show a notice for a new trophy" (if a trophy is left): the trophy shows in the catch line.
- [ ] **14.** At a skill cap (if a character is at one): no large raid warning in the middle of the screen; the red
  notification and the chat line say it.

### Report

- [ ] **15.** `/okf debug`: the "Addon settings" section lists `missToasts`, `toasts`, `trophyToasts`,
  `warningSound` and `toasts place: ...` (default, or the four values of your place); no error in "Errors and blocked
  actions". ____

## Results

- Date: 2026-12-02 Client language: enUS (interface ukUA) Build: 71139 Resolution and UI scale: 2560x1440, 80 %.
- Passed: steps 1 to 9a (V93, V94, V95), 10 (catch, miss and map pin yellow, a rank green, none with a sound), 11 and
  12 (the Fishing Hut's "ends in 5 minutes" and "has ended" red with the warning sound; Luremaster without a lure red
  with the sound, once per fishing mode), 13 (the miss switch), 14 (the cap at 75: the red notification, the chat line
  and the sound, no raid warning) and 15. Not run: a new trophy and its switch (none left to catch), a refused map pin,
  a red notice in a fight.
- Problems found and fixed: the default place (the centre, 40 px up) covered the character's name, moved to the top of
  the screen (`TOP`, 220 px down, under the game's raid warning place); "Nothing caught" now starts off for everyone
  (the game shows "No fish are hooked." itself); the toasts went under the addon's windows and the Settings panel
  (`HIGH`), now `DIALOG` (seen over the statistics window).
