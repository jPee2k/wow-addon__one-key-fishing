# Contract: the exchange's session rules (the change of 2026-12-31)

Extends `specs/027-import-export/contracts/extension-points.md`, "Session rules". With no rule set, the exchange sends
exactly what it sent before.

## `budget`, a new rule

```lua
ns.Share.SetSessionRules({ gap = 25, strangerChance = 1, offerOthers = false, budget = 200 * 1024 })
ns.Share.ResetSessionRules()
local rules = ns.Share.SessionRules() -- a copy: { gap, strangerChance, offerOthers, budget }
```

- Whole bytes this client may send in 60 minutes. A value outside 51,200 (the ordinary one, the default) to 204,800 is
  brought to the nearest of them; a value that is no number changes nothing.
- It holds at once for the next message. The bytes already counted stay counted, so after `ResetSessionRules` a client
  over 51,200 sends nothing but `BYE` until the hour has rolled on.
- `Share` hands the value to `Comm.SetBudget` and keeps what that returns: the bounds are in `Comm.lua` only. Both
  `SetSessionRules` (when it is given a number) and `ResetSessionRules` call it.
- The pace, the back-off, the pauses, the session size and the pause per peer do not change.

`Exchange/Comm.lua`:

| Function | What |
|---|---|
| `Comm.SetBudget(bytes)` | sets the budget in force, brought within the bounds, and returns it; nil for the ordinary one. Called by `Share` only |
| `Comm.GetBudget()` | the budget in force |
| `Comm.BUDGET` | stays the ordinary 51,200: the receiving limits (`MESSAGE_LIMIT`, `PART_FLOOD_LIMIT`) are derived from it and do not move |

`Comm.CanSend`, the decision at a message's first part and the traffic line of `/okf debug` use `Comm.GetBudget()`. The
session rules line of `/okf debug` names the budget.

## `offerOthers = false`, what it means

- Before: a `WANT` is answered with the own units only, and the `DIFF` still names every unit of the differing parts.
- Now: the `DIFF` names the units of the own ID only, as initiator and as responder. Its first word, the letters of the
  differing parts, is unchanged. The `SUM` and the `HELLO` hash stay over all units.
- The peer: needs no change in any released version. It asks for no record of another player, which it would not get, and does not renew the `seen` of
  the records both hold.
- An own record is given only when at least half of the budget in force is still free after it; else the answer has no
  record and the session ends as usual, with the `BYE` it has today. The `DIFF` still names it, so the peer asks again in
  a later session.
- `Node:HasRoom(bytes)` (`Exchange/ShareNode.lua`) is that check: `env.canSend(bytes + rules.budget / 2)` with
  `offerOthers = false`, `env.canSend(bytes)` else. `Node:SendRecords` asks it before a record goes, `Node:Idle` for the
  room a held back record waits for. The mark holds, as today, only while neither side's hash changed: a record gathered
  from a third player lifts it, and after the pause per peer one more session of about 0.7 KB may move nothing.
  `session.heldBack` and `peer.idle.room` keep the record's size alone, as today, so a change of the rules needs no
  change of them.
- With the ordinary budget of 51,200 an own record over about 20 KB never goes under this rule: who sets
  `offerOthers = false` for long raises `budget` too, as the mode does.
- `session.ownOnly` (set with the `DIFF`) and `peer.idle.ownOnly` note that the others' records were not even listed. With
  `offerOthers = true` again such a mark no longer holds, so the peer gets those records in the next session, though
  neither side's data changed.
- A `SUM` from a peer with such a mark and a held back record is refused (`BYE limit`) only when its hashes are still those
  the mark was made for: they may be newer than the peer's last `HELLO`. A mark of the ordinary rules refuses as before.
- With `offerOthers = true` the `DIFF` and the records given are unchanged, byte for byte.
