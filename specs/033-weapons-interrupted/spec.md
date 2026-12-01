# Feature Specification: The Weapons When Fishing Mode Is Interrupted

**Feature Branch**: `033-weapons-interrupted` (off `develop`)

**Created**: 2026-11-30

**Status**: Draft; research, decisions and the in-game spike done on 2026-11-30 (below)

**Input**: Three bugs where the fishing pole stays in the player's hands after fishing mode is interrupted (the former
ROADMAP item "The weapons when fishing mode is interrupted"): after a death; after a fight that starts during a Fishing
channel; and when the player wants to leave the mode in a fight with the toggle key. Research, the options and the
author's decisions D1 to D13: [fishing-mode-combat-research.md](../../docs/research/fishing-mode-combat-research.md); the
spike's facts: its section 7 and [forever-api.md](../../docs/forever-api.md), "Weapons in a fight, a death, a
revival".

## What is known (spike of 2026-11-30)

| # | What was checked | Result |
|---|---|---|
| S1 | The toggle-style key bound to a hidden secure button, out of combat | Nothing is equipped; the button acts once per key press |
| S2 | The same key pressed once in a fight, the pole in hand, the weapons in the bags | Both weapons back in the hands within 150 ms; nothing blocked |
| S3 | The same during a Fishing channel in a fight | One press ends the Fishing channel and brings both weapons back |
| S6 | An equip while dead and as a ghost | Refused: "You can't do that when you're dead." (error type 174), no answer of the slots |
| S7 | A death in fishing mode, in a fight | The death comes first (still in the fight's lockdown), the fight's end in the same moment; fishing mode's exit asks for the weapons, the game refuses (S6), and the pole stays: the bug reproduced |
| S8 | The release and the revival at the corpse | The release makes the character a ghost (`PLAYER_ALIVE` as a ghost); the revival at the corpse makes it alive (`PLAYER_UNGHOST`); nothing restores the weapons today, an equip right after works |
| S9 | The Fishing channel named in the client's language | Matched for Apprentice Fishing in an English client |

Not checked: two identical one-handed weapons (S5), a revival by the spirit healer or by another player, other Fishing
ranks and other client languages (S9).

## Decisions of the author, 2026-11-30

(Numbers as in the research, section 5.)

- **D1**: one spec for the three cases, after the spike; released as **1.8.2** after its in-game checklist.
- **D2**: a death always ends fishing mode, in a fight or out of one, whatever "Leave fishing mode when attacked" says.
  The game settings and the camera come back at once; the gear once the character is alive again.
- **D3**: while the character is dead or a ghost, the gear's restore asks nothing of the game; it waits and is done
  when the character is alive again (a revival in a fight: after that fight).
- **D4**: entering fishing mode while dead or a ghost is refused with a line, as in a fight.
- **D5**: the key that enters and leaves fishing mode (its one or two keys or key combinations), pressed in a fight,
  brings the weapons back at once and leaves the mode after the fight. The player creates nothing (no macro of
  their own).
- **D6**: the fishing key does not change in a fight.
- **D7**: the press stops only a Fishing channel, never another spell the player is casting.
- **D8**: the press works the same whatever "Leave fishing mode when attacked" says.
- **D9**: if the main hand was empty before fishing mode, the press brings nothing back; the pole stays until the
  fight ends; the press still leaves the mode.
- **D10**: a restore the game never answered stays visible in `/okf debug` and is tried again at the moment its known
  reason ends (the cast's end, the fight's end, the revival); no new chat line for it.
- **D11**: when a fight starts during a Fishing channel with "Leave fishing mode when attacked" on, so the weapons
  could not come back, the chat line names the key to press: "Press %s to take your weapons back."; without a bound
  key, the line of today. **D12**: no such line with the setting off.

## Clarifications

### Session 2026-11-30

- Q: What happens when a fight starts during a Fishing channel with "Leave fishing mode when attacked" on? → A: B:
  check in game first whether addon code may stop the cast outside a key press (`SpellStopCasting` from a timer); if
  it may, the fight's start ends the Fishing channel and puts the weapons back by itself (the rest after the fight,
  the mode off); if not, D11 stays (the hint and one press of the toggle key). **Checked the same day**:
  `SpellStopCasting` is a function for addon code, but called from a timer it is blocked ("\*\*\* ForceTaint_Strong
  \*\*\* has been blocked from an action only available to the Blizzard UI."): only the game's own code (a key
  binding, `/stopcasting` from a secure button) may end a cast. So D11 stays: without a channel the weapons come back
  by themselves at the fight's start, as today; during a channel the hint and one press.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - My weapons come back after I die while fishing (Priority: P1)

A player fishes in fishing mode and dies (a mob, a fall, drowning). Today fishing mode ends but the pole stays in the
hands after the revival, and only a new entry into the mode, a loading screen or a new login brings the weapons back.
After this feature the death ends fishing mode, the game settings and the camera come back at once, and the weapons
(and the rest of the gear the mode changed) come back as soon as the character is alive again.

**Why this priority**: the player revives and fights on with a fishing pole: a lost fight, a second death. It is the
bug the author met at Azshara (2026-11-29).

**Independent Test**: in the tests, a death with the gear owed asks nothing of the game while dead or a ghost, and the
revival asks for the owed slots; in game, die in fishing mode and revive at the corpse: the weapons are back within a
few seconds.

**Acceptance Scenarios**:

1. **Given** fishing mode on with the pole in hand and "Leave fishing mode when attacked" on, **When** the character
   dies in a fight, **Then** fishing mode ends (its line "Fishing mode OFF."), the game settings and the camera come
   back, and nothing is asked of the game while the character is dead or a ghost.
2. **Given** the same, **When** the character revives at the corpse, **Then** the weapons and the rest of the gear the
   mode changed are back in their slots within a few seconds, without a key press.
3. **Given** fishing mode on and "Leave fishing mode when attacked" off, **When** the character dies in a fight,
   **Then** fishing mode ends as in scenario 1 (D2), and the gear comes back at the revival.
4. **Given** fishing mode on, **When** the character dies out of a fight (a fall, drowning), **Then** fishing mode ends
   at once, and the gear comes back at the revival.
5. **Given** a death and a revival that comes in a new fight, **When** the character is alive in that fight, **Then**
   the gear comes back when that fight ends (weapons included: equipping is protected in a fight).
6. **Given** a player who changed the weapons by hand after the revival (before the restore ran), **When** the restore
   runs, **Then** it leaves those slots alone (only what still holds the addon's item is restored, as today).

---

### User Story 2 - One press in a fight gives me my weapons (Priority: P1)

A player fishes and a mob attacks. With a cast running, today the pole stays in the hands for the whole fight, whatever
the player does. With "Leave fishing mode when attacked" off, the pole stays too, and the toggle key only says
"Leaving fishing mode after combat.". After this feature the key that enters and leaves fishing mode, pressed once in
the fight, ends a running Fishing cast and puts the weapons back in the hands at once; fishing mode ends after the
fight, with the rest of the gear, the settings and the camera.

**Why this priority**: a fight with a pole in hand is the second bug the author met (2026-11-30), and the toggle key is
the key the player already knows for leaving the mode.

**Independent Test**: in the tests, the key's binding and its button follow the mode and the saved weapons, and a
press in a fight sets the exit after the fight; in game, a press in a fight, with and without a running cast, brings
both weapons back at once (S2, S3).

**Acceptance Scenarios**:

1. **Given** fishing mode on, the pole in hand, a fight under way and no cast, **When** the player presses the toggle
   key once, **Then** the weapons worn before the mode are back in their hands within a second, and fishing mode ends
   when the fight ends.
2. **Given** fishing mode on and a Fishing cast running when the fight starts, **When** the player presses the toggle
   key once, **Then** the cast ends and the weapons are back in the same press.
3. **Given** a fight and the player casting another spell (not Fishing), **When** the player presses the toggle key,
   **Then** that spell is not interrupted by the press.
4. **Given** "Leave fishing mode when attacked" on or off, **When** the player presses the toggle key in a fight,
   **Then** the result is the same (D8).
5. **Given** the press in a fight brought the weapons back, **When** the fight ends, **Then** the hat and the other
   fishing items come back, the weapons stay as they are (nothing is equipped twice), and the line "Fishing mode OFF."
   is shown.
6. **Given** fishing mode off, or out of a fight, **When** the player presses the toggle key, **Then** it enters or
   leaves fishing mode exactly as today.
7. **Given** a fight that starts during a Fishing cast with "Leave fishing mode when attacked" on and a toggle key
   bound, **When** the fight starts, **Then** the chat line says which key to press to take the weapons back (D11);
   with the setting off, no such line (D12).

---

### User Story 3 - No fishing mode while dead (Priority: P2)

A player, dead or a ghost, presses the toggle key. Today fishing mode would start and ask the game for the pole, which
the game refuses, leaving a gear record the addon then waits on. After this feature the entry is refused with a line,
as it is in a fight.

**Why this priority**: it closes the other half of the death bug (a record that never gets an answer); a dead
character cannot fish anyway.

**Independent Test**: in the tests, `Mode.Enter` while dead or a ghost changes nothing and prints the line; in game,
the toggle key as a ghost.

**Acceptance Scenarios**:

1. **Given** the character dead or a ghost, **When** the player presses the toggle key (or uses any way to enter),
   **Then** fishing mode stays off, nothing is equipped, and the line "Cannot enter fishing mode while dead." is
   shown.
2. **Given** the character alive again, **When** the player presses the toggle key, **Then** fishing mode starts as
   today.

---

### Edge Cases

- **A death while the restore of the weapons waits for the cast's end or the fight's end**: the death replaces that
  wait; the restore runs at the revival (or after the fight the revival lands in).
- **A login, a `/reload` or a loading screen while dead or a ghost with gear owed**: the restore waits for the
  revival, as after a death.
- **A revival by the spirit healer or by another player before the release**: the character is alive again in both;
  the restore runs (not checked in game: a verification row).
- **The release of the spirit**: the character is a ghost, still not alive: the restore keeps waiting.
- **No weapon in the main hand before fishing mode** (D9): no weapon to bring back; the press only leaves the mode
  after the fight, and stops no cast.
- **A two-handed weapon before fishing mode**: one weapon comes back to the main hand.
- **Two identical one-handed weapons**: both hands are filled by one press (not checked in game: a verification row).
- **A weapon gone from the bags** (destroyed, mailed, banked) before the press: that weapon is not equipped; the press
  still brings the other one and leaves the mode after the fight.
- **The fishing gear setting off** (the mode equips nothing): the press brings nothing back and stops no cast; it only
  leaves the mode after the fight, as the key does today.
- **The toggle key rebound while fishing mode is on**: the new keys work at the next moment out of combat; in a fight
  the keys bound before it stay in use.
- **Leaving fishing mode with the line out, then a fight before the cast ends** (review round 1): the toggle key still
  brings the weapons back with one press, as long as they are owed; out of combat it toggles as usual.
- **A hunter's Feign Death** (review round 1): not a death; the gear's restore and the entry go on as usual.
- **The weapons the player swapped by hand during fishing mode**: the press brings back the items the addon recorded
  (the ones worn when the mode put the pole on); a slot the player changed by hand is the player's and is left alone by
  the restore after the fight, as today.
- **The press twice in one fight**: the second press equips nothing new and stops no cast unless Fishing is being cast
  again.
- **A fight that ends while dead** (the death ends it): the exit after the fight happens at once; the gear waits for the
  revival.
- **The keyboard language switched** while the toggle key is a punctuation key: the key's known limit (forever-api.md);
  nothing new.

## Requirements *(mandatory)*

### Functional Requirements

**The death (User Stories 1 and 3)**

- **FR-001**: A death of the character MUST end fishing mode, in a fight or out of one, whatever "Leave fishing mode
  when attacked" says. In a fight the exit happens when the fight ends (the death ends it in the same moment).
- **FR-002**: While the character is dead or a ghost, the addon MUST NOT ask the game to equip anything for fishing
  mode's restore (the game refuses it); the restore MUST be kept, with every record it needs.
- **FR-003**: When the character is alive again (the revival at the corpse, the spirit healer, another player's
  resurrection), the kept restore MUST run without a key press; in a fight it MUST wait for that fight's end, as every
  restore does.
- **FR-004**: The restore at the revival MUST follow the existing rules: only a slot that still holds what the addon put
  there is restored; the records survive a `/reload` and a logout until the restore is done.
- **FR-005**: A restore owed at a login, a `/reload` or a loading screen while the character is dead or a ghost MUST
  wait for the revival in the same way.
- **FR-006**: Entering fishing mode while the character is dead or a ghost MUST be refused, with nothing changed, and
  the line "Cannot enter fishing mode while dead." (a new text in every interface language).
- **FR-007**: A restore the game refused or never answered MUST stay visible in `/okf debug` (as today), and MUST be
  tried again when its known reason ends: the cast's end, the fight's end, the revival. No new chat line.

**The toggle key in a fight (User Story 2)**

- **FR-008**: While fishing mode is on, a press of the toggle key in a fight MUST bring back, within that one press, the
  main-hand and off-hand items the mode took off, without a macro or any setup of the player's.
- **FR-009**: When a Fishing cast is running, that same press MUST end it first, so the weapons come back in the same
  press. The press MUST NOT end any other spell.
- **FR-010**: The press in a fight MUST also set fishing mode to end when the fight ends (as the key does today); the
  rest of the gear, the game settings and the camera come back then.
- **FR-011**: A weapon the press brought back MUST NOT be equipped again by the restore after the fight, and the restore
  MUST still bring back every other slot the mode changed.
- **FR-012**: Out of a fight, and while fishing mode is off, the toggle key MUST work exactly as today (enter, leave,
  every message). The fishing key MUST NOT change (D6).
- **FR-013**: The press MUST work the same with "Leave fishing mode when attacked" on or off (D8).
- **FR-014**: The weapons the press brings back MUST follow the gear the mode recorded, and MUST be kept up to date
  whenever those records change out of a fight (an entry, a restore, a slot the player changed by hand). Nothing of it
  may be changed in a fight (the game forbids it); a record changed in a fight is caught up after it.
- **FR-015**: With no main-hand weapon recorded (the hand was empty, or the gear setting is off), the press MUST bring
  nothing back and end no cast; it only sets the exit after the fight (D9).
- **FR-016**: Both keys of the toggle binding (one or two, with or without modifier keys) MUST work this way; a toggle
  key rebound while fishing mode is on MUST be picked up out of a fight.
- **FR-017**: Every equip MUST happen on the player's own key press (Blizzard's add-on policy): nothing is equipped in
  a fight by any event of the game.

**The hint (D11, D12)**

- **FR-018**: When a fight starts during a Fishing cast while fishing mode is on and "Leave fishing mode when attacked"
  is on, so the weapons cannot come back at the fight's start, the chat line MUST be "Press %s to take your weapons
  back." with the first toggle key's name (a new text in every interface language); without a bound toggle key, the
  line of today, "Leaving fishing mode after combat.". With the setting off, no new line.
- **FR-018a**: Fishing mode MUST NOT try to end a cast by itself (the game blocks addon code from it, Clarifications):
  during a channel the weapons come back only by the toggle key's press (FR-008, FR-009).

**Rules and documents**

- **FR-019**: Constitution Principles I and III and the hard rule of `CLAUDE.md` MUST be amended (done in 1.6.0 on
  2026-11-30, before any code): a death ends fishing mode; a revival finishes the gear's restore; the toggle key in a
  fight brings the weapons back through the addon's secure button (weapons only, on the player's key press); the
  addon never ends a cast itself.
- **FR-020**: The player manual and `CHANGELOG.md` (`[Unreleased]`, for 1.8.2) MUST describe the death, the toggle key
  in a fight and the refused entry; `/okf debug` MUST show whether a restore waits for a revival and what the toggle
  key's press would bring back.

### Key Entities

- **The gear record** (exists): per slot the item worn before fishing mode and the one the mode put there, kept in the
  character's saved data until the restore is done. New: whether the restore waits for a revival.
- **The weapons of the press** (new, not saved): the main-hand and off-hand items the toggle key's press brings back in
  a fight, derived out of combat from the gear record, and the name of the Fishing channel it may end.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: After a death in fishing mode and a revival out of a fight, the weapons are back in the hands within 3
  seconds, with no key press, in every checklist run (a death in a fight, out of one, with the setting on and off).
- **SC-002**: In a fight, with or without a running Fishing cast, one press of the toggle key puts both weapons back in
  the hands within 1 second in every checklist run.
- **SC-003**: No action blocked by the game ("Interface action failed", or a blocked action in `/okf debug`) in any
  step of the checklist.
- **SC-004**: Out of a fight the toggle key behaves as in 1.8.1 in every existing test and checklist step: 0
  regressions.
- **SC-005**: No step of the checklist leaves a gear record waiting in `/okf debug` once the character is alive and out
  of a fight.

## Assumptions

- A revival by the spirit healer, and a resurrection by another player accepted before the release, make the character
  alive the same way the corpse revival does (a revival event with the character not dead or a ghost); not checked in
  game (a verification row).
- One press equips two identical one-handed weapons into both hands; not checked (the author's character cannot wear
  two; a verification row, or accepted).
- The Fishing channel's name, taken from the client's own data in the client's language, matches the channel of every
  Fishing rank and every client language; checked for Apprentice Fishing in English only (a verification row).
- The press's weapons come from the gear record, not from a scan of the bags: the addon brings back only what it took.
- Out of scope: armor in a fight (the game forbids it), any automatic stop of a cast, a key of its own for the
  weapons, the fishing key in a fight, the camera and settings in a fight (unchanged).
- Release: patch 1.8.2, after the in-game checklist (`docs/checklists/`), on its own branch off `develop`.
