# Contract: the contest helper

**Feature**: [spec.md](../spec.md) | **Research**: [research.md](../research.md) | **Data**: [data-model.md](../data-model.md)

What the other files may call or hear. `Contest.private` holds the rest (the tests read it too); no file of another
folder reads it.

## `ns.Contest` (layer 2, `Contest/*.lua`)

### Schedule (`Contest/Schedule.lua`)

| Function | Returns |
|---|---|
| `Contest.Current(now?)` | the contest of data-model "The contest": the running one (phase `"on"` or `"turnin"`) or the next; `now` an epoch for the tests |
| `Contest.Phase()` | `"before"`, `"on"` or `"turnin"` |
| `Contest.TimeText(epoch)` | the time as the player's game clock shows it (realm or local, 12 or 24 h) |
| `Contest.DayText(epoch)` | the weekday and the time ("Sunday 14:00") |
| `Contest.CountdownText(seconds)` | "in 2 d 5 h", "in 3 h 20 min", "in 30 min", "in 1 min" |
| `Contest.Status()` | `{ phase, text, line }`: the window's status (`text`) and the minimap menu's entry (`line`: "Extravaganza: in 2 d 5 h", "Extravaganza: on, 1:12 left", "Extravaganza: turn in until 17:00") |
| `Contest.StatusLine()` | the chat line of `/okf event`: the countdown, or "Tastyfish N/40, 1:12 left" during the contest |
| `Contest.TooltipLine()` | the minimap tooltip's line, or nil outside the 24 h before the start, the contest and the turn-in hour, or with the main switch off |

### Switches

| Function | Returns |
|---|---|
| `Contest.IsOn()` | the main switch |
| `Contest.Enabled()` | the main switch and the character knows Fishing: notices and toasts |
| `Contest.InZone()` | the player is on map 1434 (or a map under it) |
| `Contest.ShowsCounter(view)` | `view` `"indicator"` or `"compact"`: main switch, its row, phase `"on"`, `InZone()` |
| `Contest.AreasShown()` | main switch, `contestAreas`, and `"always"` or the contest day's window |

### Progress (`Contest/Progress.lua`)

| Function | Returns |
|---|---|
| `Contest.Counter()` | data-model "The counter" |
| `Contest.CounterLines()` | `line1, line2, color2` for the indicator (`line2` nil after the win: "Master Angler" alone) |
| `Contest.CounterText()` | the one-line form for the compact view |
| `Contest.TitleUntil()` | the title's end (epoch) while ahead and the title known (`IsTitleKnown(37)`), else nil; the compact view shows its line whenever this is set, with the main switch and `contestCompact` on, outside the contest and Stranglethorn Vale too |
| `Contest.RareHeld()` | `{ { itemID, count, reward } }` of the rare contest fish in the bags |
| `Contest.Winners()` | the winner yells heard in this contest |
| `Contest.Checklist()` | data-model "The checklist" |

### Map (`Contest/Map.lua`)

| Function | Returns |
|---|---|
| `Contest.Squares()` | `squares, best, grid, version`: the contest map (empty while it builds) |
| `Contest.Band(t, best)` | `"green"`, `"yellow"`, `"orange"`, `"red"` |
| `Contest.Places()` | the window's list: rows of `Catalog.GroupSpots` with `tasty` (sum of the squares in the spot's cell), `band`, a pin target; sorted by `band` (green first), then by `tasty`, uncovered spots last |
| `Contest.MapVersion()` | grows with each build |

### Notices (`Contest/Notices.lua`)

No function for the views. `Contest.Check()` runs the notices' check (the tests call it; the module calls it on its
events and ticker).

### Debug

`Contest.Describe()`: lines for `/okf debug`'s "Contest" section: the contest's epochs and source (clock or calendar),
the phase, `shown`, the character's state, the map's squares and best, the last calendar answer.

## Changes to other modules

| Function | Change |
|---|---|
| `CatchDB.EachCountedRecord(mapID, fn)` (new, `CatchDB/Views.lua`) | `fn(cells)` per counted record of another player not absorbed by the seed (`CountedOthers()`), and for the own record; `cells` that record's cells on `mapID` |
| `MapPin.Set(target, placeName, auto)` (`Core/MapPin.lua`) | a third argument: `auto` true fires `MAP_PIN_SET(placeName, true)`, and `UI/Toast.lua` shows no "pin set" toast for it; a refusal stays `MAP_PIN_SET(nil)` with its red line |

## Messages (CLAUDE.md lists them)

| Message | Arguments | Fired by | Heard by |
|---|---|---|---|
| `CONTEST_NOTICE` | `text, kind, sound`: `kind` `"default"`, `"gain"` or `"warning"`; `sound` `"rare"`, `"warning"` or nil | `Contest/Notices.lua` (notices, 40, rare fish, win); the module checks the switches before it fires | `UI/Toast.lua` (the toast; the warning sound for the `warning` kind or `sound == "warning"`), `Fishing/Sound.lua` (the rare sound for `"rare"`, by its own rule) |
| `CONTEST_CHANGED` | `what`: `"phase"`, `"progress"`, `"map"` | `Contest` | the window, the map layer, the indicator, the compact view, the minimap tooltip |

The chat line is printed by `Contest/Notices.lua` itself (`ns.Print`), with the window's link at its end.

## The chat link

`|cff33ff99|Haddon:OneKeyFishing:event|h[<L["Extravaganza"]>]|h|r`: a click runs the game's `SetItemRef` event
(`EventRegistry`); `UI/ContestWindow.lua` opens the window on a link whose data is `OneKeyFishing:event`, and ignores the
rest.

## UI entry points

| Function | Job |
|---|---|
| `ns.ContestWindow.Toggle(tab?)` | open (on `tab` `"contest"` or `"guide"`, else the last) or close the window |
| `ns.ContestWindow.Open(tab?)` | open, never close (the chat link, `/okf event`) |
| `ns.ContestLayer.Refresh()` | redraw the world map's, the zone map's and the minimap's areas |

## The seed table

`ns.SeedData.contest` in data-model "In the seed"; `tools/harvest.mjs` exports `contestSquares(store)` (the table from the
included contributions) and checks it in `seedProblems`.

## Settings page

`UI/ContestSettings.lua` adds the page "Extravaganza" through `ns.SettingsUI.AddPage`; rows in the order of data-model
"Settings"; the main switch greys the rest. The areas' tooltip: the legend ("Where players of the addon caught the most
Speckled Tastyfish in the contest: green the most, red the fewest; paler where only one player fished").

## Texts (enUS keys, nine translations each)

The page's labels and tooltips; the window's tabs, headings, status, progress, checklist rows and advice, the guide's
paragraphs (rules, preparation, rare fish, coin and prizes, NPCs); the notices ("Stranglethorn Fishing Extravaganza %s",
"The Extravaganza has begun", "The first winner is announced", "The schools are gone; Riggle Bassbait takes fish until
%s", "40 Speckled Tastyfish: bring them to Riggle Bassbait", "Rare fish: %s! Fishbot 5000 gives %s for it. Expires in 4
h", "Rare fish: %s! Expires in 4 h", "You are this week's Master Angler!"); the counter's lines; the countdown parts;
the minimap entry and tooltip; the command's description stays English (Commands are not localized).
