# Research: The Weapons When Fishing Mode Is Interrupted

Phase 0 of [plan.md](plan.md). The game facts come from the spike of 2026-11-30
([fishing-mode-combat-research.md](../../docs/research/fishing-mode-combat-research.md) section 7,
[forever-api.md](../../docs/forever-api.md) "Weapons in a fight, a death, a revival"); the decisions D1-D12 from the
author's quiz (the spec). Each item: decision, rationale, alternatives.

## R1. The weapons in a fight: a standing override of the toggle key (option B)

- **Decision**: while fishing mode is on, every key of `ONEKEYFISHING_TOGGLE` is bound by `SetOverrideBindingClick` to
  a new hidden secure button `OneKeyFishingWeaponsButton` (`SecureActionButtonTemplate`, `type = "macro"`), under a
  new plain owner frame `OneKeyFishingToggleOwner` that has no state driver, so the fight's `_onstate-combat`
  (`ClearBindings` of `OneKeyFishingBindingOwner`) does not touch it. The overrides are set by `Action.Enable` and
  cleared by `Action.Disable`, both out of combat, as the fishing key's.
- **Rationale**: S2 and S3: an override set before the fight stays through it, and one press in the lockdown equips
  both weapons, also during a channel (W1). Nothing changes bindings inside a fight.
- **Alternatives**: option A, `SetBindingClick` inside `_onstate-combat` (not needed: B works, and A swaps bindings in
  the lockdown); `type = "item"` buttons chained by `type = "click"` (cannot end the channel); an equipment set
  (visible to the player). Rejected in the research, section 4.

## R2. The button's macro text

- **Decision**: built out of combat from the gear record (`charDB.gearSwap`):

  ```
  /stopcasting [combat,channeling:<C_Spell.GetSpellName(fishing spell)>]
  /equipslot [combat] 16 item:<main hand ID>
  /equipslot [combat] 17 item:<off hand ID>
  ```

  The main-hand line only when slot 16's record has a `previous` item; the off-hand line only with the main-hand line
  and slot 17's record having a `previous` item; the `/stopcasting` line only with at least one equip line (FR-015);
  no line at all: `macrotext` nil (the click equips nothing, `PostClick` still runs). Item IDs from the record's links
  (`ns.ItemIDFromLink`); a bare number would be read as an inventory slot (`SecureCmdItemParse`), so `item:<ID>`.
- **Rationale**: S3 (one press ends the channel and equips), S9 (the name matched), S1 (the `[combat]` lines do
  nothing out of combat), D7 (only the Fishing channel), D9 (an empty main hand brings nothing). The condition takes a
  name, so the name is the client's own, read by the spell's ID (constitution II's exception for text only the client
  gives); the in-game checklist also tries `[channeling:<spellID>]`, and if the game takes it, the ID replaces the
  name (V91).
- **Alternatives**: plain `/stopcasting` (stops any spell: D7 rejects it); the off-hand line without the main hand (a
  shield into the off hand while a two-handed pole is held is not checked, and D9 says nothing comes back).

## R3. When the macro text is rebuilt

- **Decision**: `Action.RefreshWeapons()` out of combat only, at `Action.Enable`, at `PLAYER_EQUIPMENT_CHANGED`, at
  `PLAYER_REGEN_DISABLED` (before the lockdown: Action's handler runs before Mode's, TOC order) and at
  `PLAYER_REGEN_ENABLED`. It reads `Gear.WeaponsToReturn()` and the spell name, and sets the attribute only when the
  text changed. In the lockdown it does nothing; the text of the fight's start stays.
- **Rationale**: the records change at an entry, a restore and a hand change, each answered by
  `PLAYER_EQUIPMENT_CHANGED` (the record is written before the call); a refresh at the fight's start is the last one
  before the lockdown. No new message (`CLAUDE.md`: a new message must be listed; a function call inside layer 1 is
  enough).
- **Alternatives**: Gear calling Action after every write (more call sites, same result); a new message.

## R4. The press itself: `PostClick` and the click's edge

- **Decision**: `RegisterForClicks("AnyDown")` and the attribute `useOnKeyDown` true; `PostClick` runs `Mode.Toggle()`
  (the body of the toggle binding). Out of combat it leaves the mode as today; in the lockdown `Mode.Exit` sets the
  pending exit and prints "Leaving fishing mode after combat." once, as today.
- **Rationale**: W2 (one click and one `PostClick` per press, also held); the toggle key's own binding body runs on
  the down edge, so nothing changes for the player.
- **Alternatives**: `AnyUp` (a press would act on release, unlike the binding today).

## R5. A death ends fishing mode

- **Decision**: Mode listens to `PLAYER_DEAD`: with the mode on it calls `Mode.Exit()`. In the lockdown (S7: the
  death comes before the fight's end, in the same frame) that sets the pending exit, and the `PLAYER_REGEN_ENABLED` of
  the same frame leaves the mode; out of a fight it leaves at once. The camera and the CVars come back at that exit;
  the gear restore defers (R6).
- **Rationale**: D2, S7; the existing exit path does everything, only its trigger is new.
- **Alternatives**: exit at `PLAYER_REGEN_ENABLED` only (misses a death out of a fight and the setting off).

## R6. No equip while dead or a ghost; the restore at the revival

- **Decision**: `RestoreSlots` checks `UnitIsDeadOrGhost("player")` first: when true it sets `restoreAfterRevival`
  (a local of Gear, not saved) and returns without asking the game and without touching the records or a queued
  action. Gear listens to `PLAYER_UNGHOST` and `PLAYER_ALIVE`: when `restoreAfterRevival` is set, the character is not
  dead or a ghost and fishing mode is off, it clears the flag and runs `RestoreSlots(nil)` (in the lockdown that
  becomes `restoreAfterCombat`, done at the fight's end, R6 of spec 009). A login, `/reload` or loading screen while
  dead reaches `RestoreSlots` through `PLAYER_ENTERING_WORLD` and defers the same way; nothing new is saved.
- **Rationale**: S6 (refused with type 174, no answer), S8 (the release fires `PLAYER_ALIVE` as a ghost, the corpse
  revival `PLAYER_UNGHOST` alive); D3, D10.
- **Alternatives**: retry on a timer (polls while dead); read the type 174 error (a sign after the fact; the state is
  known before the call); a saved flag (the state is read again at every login).
- **Not checked**: the spirit healer and a resurrection by another player (V90).

## R7. No entry while dead

- **Decision**: `Enter` refuses while `UnitIsDeadOrGhost("player")`, before anything changes, with
  `L["Cannot enter fishing mode while dead."]`. The resume after a `/reload` while dead is refused the same way; the
  login path then restores the gear at the revival (R6).
- **Rationale**: D4; the equip of the pole would be refused and leave a record that waits.

## R8. The hint at a fight's start

- **Decision**: in Mode's `PLAYER_REGEN_DISABLED` handler, with the mode on and "Leave fishing mode when attacked" on,
  after `Gear.RestoreWeapons()`: if a Fishing channel runs (`ns.Action.IsChanneling()`), the weapons are still owed
  because of it (`Gear.WeaponsDeferred()`, true when `deferredSlots` holds a weapon slot), `Gear.WeaponsToReturn()` has
  a main hand and a toggle key is bound, the line is `L["Press %s to take your weapons back."]` with
  `GetBindingText(key)` of the first toggle key; otherwise "Leaving fishing mode after combat." as today. Setting off:
  no line (D12).
- **Rationale**: D11; the press works (S3); the addon cannot end the channel itself (`SpellStopCasting` from addon
  code is blocked, clarification of 2026-11-30). Only a Fishing channel: the press ends no other cast (D7), so a hint
  during a mount's cast or another spell would promise what the press does not do (analysis I1).

## R9. The restore after the press

- **Decision**: no change. After the press the weapon slots no longer hold what the addon put there, so the full
  restore at the fight's end drops their records (`stillOurs` false) and restores the other slots.
- **Rationale**: FR-011; the existing rule of spec 009. A test proves it (one press's equips, then the fight's end: no
  equip call for 16 and 17, one for the head).

## R10. `/okf debug`

- **Decision**: the "Mode" section gains a line `toggle key in a fight: ...` from `Action.DescribeWeapons()`: the toggle
  keys bound to the weapons button and what a press in a fight brings back (`main 1415, off 2212, stops Fishing` or
  `nothing`); the "Gear" section gains `restore waits for: revival` / `the fight's end` / `the cast's end` when one is
  owed.
- **Rationale**: FR-020; the author's bug reports start from `/okf debug`.

## R11. Rules and documents

- **Decision**: constitution Principles I and III, version 1.5.5 → 1.6.0 (MINOR: guidance expanded), amended on
  2026-11-30 before any code (analysis C1): a death may end fishing mode and a swap may finish at the revival
  (Principle I's list of triggers); a death ends fishing mode, no equip while dead, the gear comes back at the revival;
  in a fight the toggle key's press brings the weapons back through the addon's secure button (weapons only, on the
  player's key press; the addon never ends a cast itself). `CLAUDE.md`'s hard rule changed with it (a death, a
  revival, the toggle key in a fight); its Forever API traps gain the death facts and
  `SpellStopCasting`; `docs/architecture/fishing-mode.md` (Action, Mode, Gear), the manual and `CHANGELOG.md`
  (`[Unreleased]`, 1.8.2). No new module, message or saved field.

## R12. What only the game can confirm

- **V89**: two identical one-handed weapons: one press puts one in each hand (`/equipslot 16 item:X` and
  `/equipslot 17 item:X` in one press). If wrong: the second hand stays empty until the fight's end (the restore then
  brings it).
- **V90**: a revival by the spirit healer, and a resurrection by another player before the release, fire
  `PLAYER_UNGHOST` or `PLAYER_ALIVE` with the character alive. If wrong: the gear comes back at the next loading
  screen, login or entry, as in 1.8.1.
- **V91**: `[channeling:<name>]` with the client's name of the Fishing spell matches the channel of every rank and
  client language (and whether `[channeling:<spellID>]` works, which would replace the name). If wrong: the press does
  not end the channel and the equip fails until the channel ends (as without the feature); the weapons then come back at
  the next press.
