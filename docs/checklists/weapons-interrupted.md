# Checklist: the weapons when fishing mode is interrupted

**Feature**: a death ends fishing mode and the gear comes back at the revival; in a fight the toggle key puts the
weapons back at once, also while the line is out; no entry while dead
([specs/033-weapons-interrupted](../../specs/033-weapons-interrupted/spec.md)).

**Closes**: SC-001 to SC-005 of the spec, and V89 to V92 where the character allows
([verification](../../specs/033-weapons-interrupted/verification.md)). The game facts the design rests on were seen in
the spike of 2026-11-30 ([research](../research/fishing-mode-combat-research.md), section 7): they are not checked again here.

**Needs**: one character with Fishing, a one-handed weapon and an off-hand item, the two-handed Fishing Pole in the
bags, water with mobs near (one weak for the fights, one strong or a fall for a death), a bound toggle key (here
written **T**: your "Toggle fishing mode" key), about 40 minutes. Optional: a character that wears two identical
one-handed weapons (V89), the spirit healer and a friend who can resurrect (V90), another Fishing rank or client
language (V91).

## Setup

- [ ] `npm run install-addon` in this repository (it replaces any other build of the addon in the AddOns folder),
  then restart the game or `/reload` (no file was added to the TOC).
- [ ] Log in out of combat, fishing mode off, the weapon and the off-hand item in hand.
- [ ] Options → AddOns → OneKeyFishing: **Leave fishing mode when attacked** ticked (the default).

## Steps

### Out of combat (SC-004)

- [ ] **1.** Press **T**: fishing mode ON, the pole in hand. Press **T** again: OFF, the weapons back, as in 1.8.1.
  Enter again and run `/okf debug`: the "Mode" section has `toggle key in a fight: <your keys> -> main <id>, off <id>,
  stops Fishing`. ____

### A fight with "Leave fishing mode when attacked" on

- [ ] **2. No cast.** In fishing mode, do not cast; let a weak mob attack you. Expected: the weapons come back at the
  fight's start, "Leaving fishing mode after combat." once. Kill the mob: fishing mode OFF, the other gear back.
  ____
- [ ] **3. The line out (SC-002).** Enter fishing mode, cast, and let a mob attack you while the bobber is out.
  Expected: the pole stays, and the chat says "Press <your key> to take your weapons back.". Press **T** once:
  the bobber goes and both items are in your hands within a second; no "Interface action failed". Kill the mob:
  fishing mode OFF; `/okf debug` shows `pending restore: none` and no `restore waits for` line. ____
- [ ] **4. A second press.** Repeat step 3, then press **T** a second time in the same fight. Expected: nothing more
  happens (no line, no error). ____

### A fight with the setting off (FR-013)

- [ ] **5.** Untick **Leave fishing mode when attacked**. Enter fishing mode, no cast, let a mob attack you. Expected:
  the pole stays, no line. Press **T** once: the weapons are back at once, "Leaving fishing mode after combat.". Kill
  the mob: fishing mode OFF. Tick the setting again. ____

### A death (SC-001, SC-005)

- [ ] **6. In a fight.** Enter fishing mode, cast, and die in a fight without pressing **T**. Expected: fishing mode
  OFF; the pole stays while dead. `/okf debug`: `restore waits for: revival`. Release your spirit: still the pole,
  no red error line from the addon. Revive at the corpse. Expected: within 3 s the weapon and the off-hand item are
  back, with no key press; `/okf debug` shows `pending restore: none`. ____
- [ ] **7. Out of a fight** (optional: a fall or drowning). In fishing mode, die without a fight. Expected: fishing
  mode OFF at once; the gear back at the revival. ____
- [ ] **8. No entry while dead.** While dead or a ghost, press **T**. Expected: "Cannot enter fishing mode while
  dead.", nothing equipped. After the revival **T** enters as usual. ____

### What the game decides (V89 to V92, optional)

- [ ] **9. V90.** A revival by the spirit healer, and (with a friend) a resurrection accepted before the release:
  each brings the gear back within 3 s. ____
- [ ] **10. V91.** Make a macro `/stopcasting [channeling:7620]`, cast Fishing, press the macro: does the cast end
  (then the ID works and can replace the name)? With another Fishing rank or client language: step 3 again. ____
- [ ] **11. V89.** A character that wears two identical one-handed weapons: step 3; both hands are filled by one
  press. ____

- [ ] **11a. V92** (a hunter, optional). In fishing mode with **Leave fishing mode when attacked** on, cast Feign
  Death in a fight. Expected: after the fight the gear comes back as usual; `/okf debug` never shows `restore waits
  for: revival`. ____

### The blocked actions

- [ ] **12.** `/okf debug` at the end: "Errors and blocked actions" says `none` (SC-003). ____

## Results

- Date: 2026-12-01 Client language: enUS (interface ukUA) Build: 71139 Character: paladin, level 10, Apprentice
  Fishing (7620), a one-handed weapon and a shield.
- Passed: steps 0 to 7 and 12 (the toggle key out of combat and in a fight with and without the line out, the setting
  on and off, a second press, a death in a fight with the corpse revival, drowning with the spirit healer, no entry
  while dead or a ghost, no blocked action). Step 10: `[channeling:7620]` does nothing, the name works. Steps 9 (a
  player's resurrection), 11 (two one-handers) and 11a (Feign Death) not run: V89, V90 (in part), V91 (in part) and
  V92 accepted by the author.
- Problems found: none.
