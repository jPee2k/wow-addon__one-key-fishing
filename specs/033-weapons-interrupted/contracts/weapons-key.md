# Contract: the toggle key in a fight (the weapons button), the death and the revival

Functions and behaviour between `Fishing/Gear.lua`, `Fishing/Action.lua`, `Fishing/Mode.lua` and `Core/Debug.lua`
(all layer 1 or the report). No new message; `MODE_CHANGED`, `ACTION_STATE` and the rest keep their arguments.

## Gear

- **G1** `Gear.WeaponsToReturn() -> mainID | nil, offID | nil`: the item IDs the toggle key's press brings back, from
  the gear record (data-model.md table), only for a slot that still holds what the addon put there (the restore's
  rule: a weapon the player put on by hand is theirs) or whose swap still waits for the game's answer, and only for
  an item still owned (`GetItemCount`; review round 3). `nil, nil` without a main-hand record with a `previous` item.
- **G2** `Gear.WeaponsDeferred() -> boolean`: a weapon slot waits for the current cast's end (`deferredSlots` is
  `true` or holds 16 or 17).
- **G3** `RestoreSlots` (every path: `Gear.Restore`, `Gear.RestoreWeapons`, the queued restore, the fight's end, the
  cast's end, the login) asks nothing of the game while `ns.IsPlayerDead()` (dead or a ghost, not Feign Death); a
  queued restore that meets the death is replaced by the revival's full restore; it sets `restoreAfterRevival`
  and keeps the records and the queued action.
- **G4** At `PLAYER_UNGHOST` and `PLAYER_ALIVE`, when `restoreAfterRevival` is set, the character is not dead or a
  ghost and fishing mode is off: the flag is cleared and a full restore runs (in the lockdown it waits for the fight's
  end). A ghost's `PLAYER_ALIVE` (the release) changes nothing.
- **G5** `Gear.DescribeWait() -> string | nil`: `"revival"`, `"the fight's end"`, `"the cast's end"` or nil, for the
  report.

## Action

- **A1** While the mode is on, and after it while `Gear.WeaponsToReturn()` still has a main hand (an exit with the line
  out, a death: review round 1), every toggle key is overridden by
  `SetOverrideBindingClick(OneKeyFishingToggleOwner, true, key, "OneKeyFishingWeaponsButton", "LeftButton")`; out of
  the mode the toggle keys run their own binding (`OneKeyFishing_ToggleMode`). The fight's `_onstate-combat` leaves
  these overrides alone.
- **A2** `Action.RefreshWeapons()`: out of combat sets the button's `macrotext` to the text of research R2 from
  `Gear.WeaponsToReturn()` and the client's name of the Fishing spell (nil when there is nothing to bring back); in
  the lockdown does nothing. Called by `Action.Enable`, `PLAYER_EQUIPMENT_CHANGED`, `PLAYER_REGEN_DISABLED`,
  `PLAYER_REGEN_ENABLED`.
- **A3** `PostClick` of the button runs `Mode.Toggle()` once per press (clicks on the down edge only).
- **A4** `UPDATE_BINDINGS` out of combat with the mode on re-binds the toggle keys when they changed.
- **A5** `Action.DescribeWeapons() -> string`: the bound toggle keys and what a press in a fight brings back, for the
  report.

## Mode

- **M1** `PLAYER_DEAD` with the mode on calls `Mode.Exit()`, whatever `exitOnCombat` says.
- **M2** `Enter` while `UnitIsDeadOrGhost("player")` prints `L["Cannot enter fishing mode while dead."]` and changes
  nothing (no binding, gear, camera or CVar).
- **M3** At `PLAYER_REGEN_DISABLED` with the mode on and `exitOnCombat` on: after `Gear.RestoreWeapons()`, when
  `ns.Action.IsChanneling()` (a Fishing channel), `Gear.WeaponsDeferred()`, `Gear.WeaponsToReturn()` has a main hand
  and a toggle key is bound, the line is
  `L["Press %s to take your weapons back."]` with `GetBindingText` of the first toggle key; otherwise the line of
  today. With `exitOnCombat` off, no line.

## Report

- **R1** "Mode": `toggle key in a fight: <keys> -> main <id>, off <id>, stops Fishing` or `-> nothing`.
- **R2** "Gear": `restore waits for: <G5>` when one is owed.
