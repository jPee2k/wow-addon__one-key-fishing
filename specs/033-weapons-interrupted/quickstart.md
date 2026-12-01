# Quickstart: The Weapons When Fishing Mode Is Interrupted

How to see the feature work. Contracts: [contracts/weapons-key.md](contracts/weapons-key.md); states:
[data-model.md](data-model.md).

## Tests (`npm test`)

Run `npm run check` and `npm test` (Node.js 18+). New stubs in `tests/wow.lua`: `player_dead`, `player_ghost`
(`UnitIsDead`, `UnitIsGhost`, `UnitIsDeadOrGhost`), `C_Spell.GetSpellName` from `spell_names[spellID]`.

| Test file | What it proves | Fails on 1.8.1 because |
|---|---|---|
| `tests/fishing/weapons_key_test.lua` | A1-A5: the toggle keys are overridden while the mode is on and freed at its end; the macro text for a mace and a shield, a two-hander, an empty main hand, no gear setting, the spell name of the client; rebuilt out of combat, untouched in the lockdown; `PostClick` toggles once (out of combat leaves, in a fight sets the pending exit); the fight's `_onstate-combat` leaves the toggle overrides; rebinding after `UPDATE_BINDINGS` | no weapons button |
| `tests/fishing/gear_death_test.lua` | G3, G4: no equip while dead or a ghost, the records kept; the release (`PLAYER_ALIVE` as a ghost) changes nothing; `PLAYER_UNGHOST` restores; a revival in the lockdown waits for the fight's end; a login while dead waits for the revival | the restore asks while dead and never again |
| `tests/fishing/mode_death_test.lua` | M1, M2: a death ends the mode in a fight (at the fight's end) and out of one (at once), with the setting off too; the entry and the `/reload` resume are refused while dead, with the line | the mode stays on; the entry is taken |
| `tests/fishing/mode_combat_test.lua` (extended) | M3: the hint with the key's text during a Fishing channel, the old line during another cast, without a channel or without a key, no line with the setting off | the old line only |
| `tests/fishing/gear_combat_test.lua` (extended) | R9: after the press's equips (slots changed, `PLAYER_EQUIPMENT_CHANGED`), the fight's end restores the head only | (guard: passes on 1.8.1 too) |
| `tests/core/report_sections_test.lua` (extended) | R1, R2 of the report | no such lines |

## In game

The checklist `docs/checklists/weapons-interrupted.md` (written with the tasks): with "Leave fishing mode when
attacked" on and off,

1. A fight without a cast: the weapons come back at its start (as 1.8.1).
2. A fight during a cast: the hint names the toggle key; one press ends the cast and brings the weapons; after the
   fight the hat comes back and the mode is off.
3. The toggle key out of combat: enters and leaves as in 1.8.1.
4. A death in a fight and out of one: the mode ends; nothing is asked while dead; the revival at the corpse brings the
   weapons back within 3 s; `/okf debug` shows no pending restore after it.
5. The toggle key as a ghost: "Cannot enter fishing mode while dead.".
6. V89 to V92 when a character, a rank, a client language or a hunter allows it.
