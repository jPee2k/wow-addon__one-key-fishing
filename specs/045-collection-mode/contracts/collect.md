# Contract: the module, the command, the texts

## `ns.Collect` (`Collect/Mode.lua`)

| Function | What |
|---|---|
| `IsActive()`, `Remaining()`, `Minutes()` | the state, the seconds left (0 when off), the length |
| `Start(minutes)` | turns it on, or gives a running mode a new end; false with a chat line while sharing is off |
| `Stop(reason)` | ends it; `reason` is `"time"`, `"sharing"` or nil (the player) |
| `Toggle()`, `SetMinutes(minutes)` | the page and the menu; a new length does not move a running end |
| `StatusText()` | the state as the page shows it; `/okf share` puts the mode's name before it |

`Collect/Reminder.lua` hangs on it through `Collect.private` (`OnStart`, `OnStop`, `OnCheck`, `Test`, `State`, `Get`, `Log`);
only the files of `Collect/` and the tests read that table. `Test` and the three `On...` functions are optional: `Mode.lua` works
without `Reminder.lua`. `Collect/Page.lua` uses the public functions only.

It fires `SETTINGS_CHANGED("collect")` at a start, an end and a new length; the page follows it. No new message.

## The command

One entry in `ns.COMMANDS`, in the sorted place between `catalog` and `config`: `{ name = "collect", ... }`.

| Input | Does |
|---|---|
| `/okf collect` | turns the mode on or off |
| `/okf collect 90` | on for 90 minutes (30 to 720) |
| `/okf collect stop` | off |
| `/okf collect alarm` | a test call 10 s later; needs the mode on; dropped when it ends meanwhile |
| `/okf collect log` | the log's lines (English) |
| another word | one English line with the words above |

## Where it shows

- The minimap menu, last: a plain button, `Start collecting (2 h 00 min)` or `Stop collecting (1 h 12 min left)`.
- The settings page "Collection mode", last, made at its first show: what it does (two sentences), the checkbox
  (disabled while sharing is off and the mode is off), the length with `-30 min` and `+30 min`, the state. The state is
  redrawn once a second only while the page is shown and the mode is on; otherwise at `SETTINGS_CHANGED`.
- `/okf share`: one line, `Collection mode: ` and the state, in the addon's language. `/okf debug`: a section
  "Collection mode" (English): the state, the length, the gap in force, the held sound settings, the log.

## The texts

All are keys of `Collect/Locales/enUS.lua`; the English text is the key.

| Place | Text |
|---|---|
| page title | `Collection mode` |
| page | `Asks other players for their catch records more often than usual and sends only your own.`, `Meant for preparing the bundled database.` (two keys: a key fits one line) |
| page | `While it is on, the addon reminds you before the game logs you out for inactivity.` |
| checkbox | `Collect catch records` |
| length | `Length: %s`, `-30 min`, `+30 min` |
| a time | `%d h %02d min` |
| state | `Off.`, `On, %s left. New records: %d, reminders: %d.` |
| `/okf share` | `Collection mode: %s` |
| menu | `Start collecting (%s)`, `Stop collecting (%s left)` |
| chat | `Collection mode is on for %s.` |
| end, by time | `Collection mode has ended: its time is over. New records: %d, reminders: %d.` |
| end, by the player | `Collection mode is off. New records: %d, reminders: %d.` |
| end, by sharing | `Collection mode has ended: sharing was turned off. New records: %d, reminders: %d.` |
| chat | `Turn on the shared database first.` |
| call | `You have been away for a while: the game logs you out in about 5 minutes. Move your character to stay.` |
| call, the beginning or the time left not known | `You have been away for a while: the game may log you out soon. Move your character to stay.` |
| call | `The game is logging you out for inactivity. Press Cancel in its window to stay.` |
| test | `This is a test of the reminder.`, `The test rings in 10 seconds: put the game in the background.` |
| test | `Turn on collection mode first.` |

`Off.` is a key of its own: the addon's `Off` is a filter's answer ("No" in several languages). Any key the addon already
has is taken from the addon's list, not repeated. The calls say what the
player can do; the addon does none of it.
