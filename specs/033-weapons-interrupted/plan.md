# Implementation Plan: The Weapons When Fishing Mode Is Interrupted

**Branch**: `033-weapons-interrupted` | **Date**: 2026-11-30 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/033-weapons-interrupted/spec.md`

## Summary

The fishing pole stays in the hands after a death, after a fight that starts during a Fishing channel, and when the
player wants out of the mode in a fight. Three changes in `Fishing/`, on the facts of the spike of 2026-11-30:

- **The toggle key in a fight (the weapons button)** (R1-R4): while fishing mode is on, the toggle keys are overridden
  (under an owner the fight's secure handler does not clear) to a hidden secure button whose macro text, written out of
  combat from the gear record, ends a Fishing channel and equips the recorded weapons, each line only in a fight.
  `PostClick` runs the toggle, so out of combat nothing changes and in a fight the mode leaves after it. The restore at
  the fight's end already skips the slots the press changed (R9).
- **The death** (R5-R7): `PLAYER_DEAD` ends the mode; `RestoreSlots` asks nothing while dead or a ghost and keeps the
  restore for the revival (`PLAYER_UNGHOST`, or `PLAYER_ALIVE` alive); the entry is refused while dead.
- **The hint** (R8): a fight that starts during a cast, with "Leave fishing mode when attacked" on, names the toggle
  key ("Press %s to take your weapons back."). The addon cannot end the cast itself (`SpellStopCasting` is blocked for
  addon code).

Released as 1.8.2 after the in-game checklist.

## Technical Context

**Language/Version**: Lua 5.1 (WoW Forever client 1.60.1, Interface 16001); tests in fengari (Lua 5.3)

**Primary Dependencies**: the WoW API: `SecureActionButtonTemplate` (`type = "macro"`, `macrotext`, `useOnKeyDown`),
`SetOverrideBindingClick` / `ClearOverrideBindings`, `GetBindingKey`, `GetBindingText`, `C_Spell.GetSpellName`,
`UnitIsDeadOrGhost` (new global for `.luacheckrc`), the events `PLAYER_DEAD`, `PLAYER_ALIVE`, `PLAYER_UNGHOST`; the
secure commands `/stopcasting` and `/equipslot` run by the game's own code. No library.

**Storage**: none new; `OneKeyFishingCharDB.gearSwap` read as it is. No `DB_SCHEMA` bump.

**Testing**: `npm test` (fengari, `tests/wow.lua` stubs: new `player_dead`, `player_ghost`, `spell_names`), `npm run
check` (luacheck, layers, locales, docs, frames outside `UI/`: `Fishing/Action.lua` is already listed)

**Target Platform**: WoW Forever (Mainline API), Windows and macOS clients

**Project Type**: game add-on (single folder `OneKeyFishing/`)

**Performance Goals**: none new: one attribute write when the gear record changes out of combat; a press runs the
game's own secure commands

**Constraints**: every equip on the player's key press (add-on policy); attributes and bindings only out of combat;
no new message; nine translations for each of the two new texts; no `L[...]` at load

**Scale/Scope**: `Fishing/Action.lua`, `Fishing/Gear.lua`, `Fishing/Mode.lua`, `Core/Debug.lua`, ten locale files,
`.luacheckrc`, `tests/wow.lua`, three new test files and three extended; the constitution, `CLAUDE.md`,
`docs/architecture/fishing-mode.md`, `docs/forever-api.md`, the manual, `CHANGELOG.md`, a checklist

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Policy | Every equip in a fight comes from the player's key press on a secure button running the game's `/equipslot`; the addon never ends a cast by itself (blocked anyway). A death ending the mode and a revival finishing the restore are triggers Principle I did not list: **amended to 1.6.0 on 2026-11-30** (`/speckit-constitution`, before any code), with the hard rule of `CLAUDE.md` | Pass (after the amendment) |
| II. Language-independent data | Items by ID (`item:<ID>`). The macro condition `[channeling:...]` takes a name, as a tooltip gives only text: the name is the client's own, read by the spell's ID (`C_Spell.GetSpellName(fishingSpellID)`), never a literal, the rule's exception for text only the client gives; if the game takes `[channeling:<spellID>]` (V91's check), the ID is used instead. Two new texts through `ns.L` with nine translations; the report stays English | Pass |
| III. Safe, restorable state | No new saved field; the gear record is kept until the restore lands, also through a death, a `/reload` and a login; only slots still holding the addon's item are restored. **Amended in 1.6.0** (R11): a death ends fishing mode and the gear returns at the revival, no equip while dead; in a fight the toggle key's press returns the weapons through the addon's secure button | Pass |
| IV. Verified Forever API | The design rests on the spike of 2026-11-30 (S1-S3, S6-S9, `SpellStopCasting` blocked), recorded in `docs/forever-api.md`; `UnitIsDeadOrGhost` added to `.luacheckrc`; V89-V92 open with an in-game checklist (V92 added in review) | Pass |
| V. Checked and tested | New tests for the key, the death and the revival, the entry, the hint, the report; each fails on 1.8.1 ([quickstart.md](quickstart.md)) | Pass |
| VI. Simple boundaries | All in layer 1 (`Fishing/`), joined by function calls (`Gear.WeaponsToReturn`, `Gear.WeaponsDeferred`); no new module, message, setting or frame in the UI | Pass |

**Post-design re-check (after Phase 1)**: unchanged, all pass. No complexity to justify.

## Project Structure

### Documentation (this feature)

```text
specs/033-weapons-interrupted/
├── spec.md                    # the spec, clarified 2026-11-30
├── plan.md                    # this file
├── research.md                # Phase 0: R1-R12
├── data-model.md              # Phase 1: the record, the restore's states, the button
├── contracts/weapons-key.md   # Phase 1: G1-G5, A1-A5, M1-M3, the report
├── quickstart.md              # Phase 1: the tests, the in-game steps
├── verification.md            # V89-V92 (open)
├── checklists/requirements.md
└── tasks.md                   # /speckit-tasks
```

### Source Code (repository root)

```text
OneKeyFishing/
├── Fishing/Action.lua         # the weapons button and owner, the toggle keys, RefreshWeapons, DescribeWeapons
├── Fishing/Gear.lua           # WeaponsToReturn, WeaponsDeferred, DescribeWait; no equip while dead; the revival
├── Fishing/Mode.lua           # PLAYER_DEAD exits; no entry while dead; the hint at the fight's start
├── Core/Debug.lua             # the two report lines
└── Locales/*.lua              # two new texts, ten files
.luacheckrc                    # UnitIsDeadOrGhost
tests/
├── wow.lua                    # player_dead, player_ghost, spell_names
├── fishing/weapons_key_test.lua, gear_death_test.lua, mode_death_test.lua (new)
├── fishing/mode_combat_test.lua, gear_combat_test.lua (extended)
└── core/report_sections_test.lua (extended)
docs/: architecture/fishing-mode.md, forever-api.md, checklists/weapons-interrupted.md (+ README order),
       fishing-mode-combat-research.md (status)
.specify/memory/constitution.md, CLAUDE.md, OneKeyFishing/README.md, CHANGELOG.md
```

**Structure Decision**: the existing single add-on folder; the feature stays inside `Fishing/` (layer 1) and the
report, as the fishing key's secure button already does (`Fishing/Action.lua` is on the list of files allowed to
create frames).

## Complexity Tracking

None.
