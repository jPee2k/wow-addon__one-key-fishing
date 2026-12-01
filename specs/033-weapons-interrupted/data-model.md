# Data Model: The Weapons When Fishing Mode Is Interrupted

Nothing saved changes: no new field, no `DB_SCHEMA` bump. The new state lives in memory and is rebuilt after a
`/reload` from the saved gear record and the character's state.

## The gear record (saved, unchanged)

`OneKeyFishingCharDB.gearSwap[slot] = { previous = <item link> | false, equipped = <itemID> | false, restoring =
true | nil }`, written before a swap (constitution III). Read by the new `Gear.WeaponsToReturn()`:

| Record | Press brings back |
|---|---|
| slot 16 with a `previous` link | its item ID into slot 16 |
| slot 17 with a `previous` link, and slot 16's line present | its item ID into slot 17 |
| slot 16 absent, or `previous = false` (an empty hand) | nothing (D9), slot 17 ignored |

## Gear (memory, `Fishing/Gear.lua`)

| State | Values | Set | Cleared |
|---|---|---|---|
| `restoreAfterRevival` (new) | boolean | `RestoreSlots` while `UnitIsDeadOrGhost("player")` | the revival (`PLAYER_UNGHOST` / `PLAYER_ALIVE` with the character alive, fishing mode off), when it runs the restore |
| `restoreAfterCombat` | boolean | `RestoreSlots` in the lockdown (also the revival's restore in a fight) | the fight's end's full restore |
| `deferredSlots` | nil, true, a set | `RestoreSlots` while casting | the cast's end; read by the new `Gear.WeaponsDeferred()` |

The order in `RestoreSlots`: dead or a ghost → lockdown → the wait for answers → a cast → the slots.

## The restore's states for one owed record

```
owed ──dead/ghost──▶ waits for revival ──alive, mode off──▶ owed (run again)
owed ──lockdown────▶ waits for the fight's end ──fight ends──▶ owed
owed ──casting─────▶ waits for the cast's end ──cast ends──▶ owed
owed ──asked───────▶ answered (record dropped) | refused (record kept with `restoring`, retried by the next path)
```

## Action (memory, `Fishing/Action.lua`)

| Item | What |
|---|---|
| `OneKeyFishingWeaponsButton` (new) | `SecureActionButtonTemplate`, `type = "macro"`, `useOnKeyDown = true`, clicks `AnyDown`; `macrotext` from R2 or nil; `PostClick` → `Mode.Toggle()` |
| `OneKeyFishingToggleOwner` (new) | plain frame owning the toggle keys' overrides (no state driver) |
| toggle keys | `GetBindingKey("ONEKEYFISHING_TOGGLE")`, one or two; bound while the mode is on, re-read on `UPDATE_BINDINGS` out of combat |
| weapons text | the last `macrotext` set; rebuilt out of combat only (R3) |

## Mode (memory, `Fishing/Mode.lua`)

- `PLAYER_DEAD` with the mode on → `Mode.Exit()` (pending exit in the lockdown).
- `Enter` refused while dead or a ghost.
- The fight's start line: the hint (R8: a Fishing channel defers the weapons) or the line of today.
