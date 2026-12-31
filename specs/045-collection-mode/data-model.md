# Data Model: Collection Mode (spec 045)

## The switch

`OKF_COLLECT` in the environment or in `.env`: `1` adds the mode; anything else, or none, does not. Read by
`tools/install.mjs` only.

## The saved state: `OneKeyFishingDB.collect`

Made at the first start of the mode or change of its length; not in the addon's defaults, no schema bump. Never sent and
never exported.

| Field | What | Lifetime |
|---|---|---|
| `minutes` | the length, 30 to 720, default 120 | kept |
| `endsAt` | the end on the `GetTime()` clock, which a `/reload` keeps; nil: off | cleared at the end and at a login |
| `startRecords` | the records held at the start | from the start to the next one; cleared at a login |
| `reminders` | the calls since the start (a test is not counted) | as above |
| `away` | true while the character is marked as away | cleared when the mark goes, at the end, at a login |
| `nextCall` | when the next call is due; nil once it came | as `away` |
| `known` | true while `nextCall` is the one 20 minutes after a mark whose event was seen: its text names the 5 minutes | set and cleared with `nextCall` |
| `background` | the player's "Sound in Background" while the mode holds it on | until put back |
| `backgroundLeft` | true once the player turned that setting off by hand while the mode is on: the mode leaves it alone | cleared at the end and at a login |
| `loud` | `{ [cvar] = the player's value }` during a call | until put back, about 8 s |
| `log` | the last 40 `{ t = time(), e = event, r = records held }` | kept |

A value of a wrong type counts as missing.

## States of the mode

```text
off --Start (sharing on)--> on --time over | Stop | sharing off--> off
on  --/reload--> on (time left)          on --login--> off
on  --Start again--> on (new end, the counts go on)
```

- Start: the counts, the session rules, "Sound in Background", the hooks (once a session), the 10 s check, a log entry,
  a chat line, `SETTINGS_CHANGED("collect")`.
- End: the ordinary rules, the player's sound settings, a log entry, a chat line with the reason and the counts,
  `SETTINGS_CHANGED("collect")`. Sharing turned off ends it at once, by `SETTINGS_CHANGED("shareDB")`.
- The check runs while the mode is on and arms itself again only then.

## States of an absence (only while the mode is on)

| From | Event | To |
|---|---|---|
| here | the away mark's event | away, `nextCall` = now + 20 min, `known` |
| here | the check, a start or a `/reload` finds a mark of unknown age | away, `nextCall` = now + 1 min |
| away | `nextCall` reached | call; `nextCall` = nil |
| here or away | the logout's countdown, not the player's own | call; away, `nextCall` = now + 25 min, not `known` |
| away | the mark goes (event or check) | here |
| away | `/reload` | away, `nextCall` and `known` kept |

A call by `nextCall` says "about 5 minutes" when `known`; else it uses the text without a number, because the time left
is not known. The countdown calls also when the mark was not noticed yet; the next check finds a character that is back.

Log events: `start`, `end`, `away`, `back`, `reminder`, `countdown` (the game's logout, or the player's own), `exit`
(`PLAYER_LOGOUT`, also a `/reload`).

## Sound settings

| Setting | Held | Put back |
|---|---|---|
| `Sound_EnableSoundWhenGameIsInBG` | while the mode is on | at its end; at the end of fishing mode when that holds the same setting then; at a logout |
| `Sound_EnableAllSound`, `Sound_MasterVolume` | during a call | about 8 s after the last call; at the end of the mode, whose rings stop too; at a logout |

- The game writes saved variables only at a logout, a `/reload` or the exit, after the put-back: a crash leaves no saved
  value, so the next login has nothing to put back (its own put-back is only a guard).
- The player's value is saved before the first change, and a second call keeps the first saved values.
- A setting is put back only while it holds the mode's value (numbers compared as numbers: `1` and `1.0`).
- At `PLAYER_LOGOUT` (also a `/reload`) every held setting is put back whatever else is on: fishing mode is still active
  then, but its own handler has already run, so the rule "wait for the end of fishing mode" does not apply.
- Fishing mode's end, or its switch turned off, may turn the background setting off while the mode is on: it is set
  again, and that value is the player's.
- Turned off by the player's hand while the mode is on, the background setting stays off until the next start of the mode,
  through a `/reload` and fishing mode's end too (`backgroundLeft`), whichever of the two modes had turned it on. Looked
  for at each check, at `ACTION_STATE` (sent by fishing mode's exit before its restore) and at a logout; what is off at
  `MODE_CHANGED` was turned off by fishing mode's restore.

## The network

Nothing changes in the form of the messages, the stored records or their checks. The session rules in force (in memory
only, gone at a `/reload`, set again by a resumed mode; [contracts/session-rules.md](contracts/session-rules.md)):

| Rule | Ordinary | While the mode is on |
|---|---|---|
| `gap` | 120 s | 25 s |
| `strangerChance` | nil (the formula) | 1 |
| `offerOthers` | true: every unit listed and given | false: only the own units listed, and given while at least half of the budget stays free (`Node:HasRoom`) |
| `budget` | 51,200 bytes an hour | 204,800 bytes an hour |

The bytes sent in the last hour are counted on through a change of the budget, both ways.
