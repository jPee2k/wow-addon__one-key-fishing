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
| `Contest.CounterLines(counter?)` | `line1, line2, color2, color1` for the indicator (`line2` nil after the win: "Master Angler" alone) |
| `Contest.CounterText(counter?)` | the one-line form for the compact view (`counter`: a `Counter()` the caller already read) |
| `Contest.TitleUntil()` | the title's end (epoch) while ahead and the title known (`IsTitleKnown(37)`), else nil; the compact view shows its line whenever this is set, with the main switch and `contestCompact` on, outside the contest and Stranglethorn Vale too |
| `Contest.RareHeld()` | `{ { itemID, count, reward } }` of the rare contest fish in the bags |
| `Contest.Winners()` | the winner yells heard in this contest |
| `Contest.Checklist()` | data-model "The checklist" |

### Map (`Contest/Map.lua`)

| Function | Returns |
|---|---|
| `Contest.Squares()` | `squares, best, grid`: the contest map (empty without data) |
| `Contest.Band(t, best)` | `"green"`, `"yellow"`, `"orange"`, `"red"` |
| `Contest.Places()` | the window's list: rows of `Catalog.GroupSpots` with `tasty` (sum of the squares in the spot's cell), `band`, a pin target; sorted by `band` (green first), then by `tasty`, uncovered spots last |

### Notices (`Contest/Notices.lua`)

No function for the views. `Contest.Check()` runs the notices' check (the tests call it; the module calls it on its
events and ticker).

### Debug

`Contest.Describe()`: lines for `/okf debug`'s "Contest" section: the contest's epochs and source (clock or calendar),
the phase, `shown`, the character's state, the map's squares and best, the last calendar answer (the switches are in
the report's settings section).

## Changes to other modules

| Function | Change |
|---|---|
| `CatchDB.EachCountedRecord(mapID, fn)` (new, `CatchDB/Views.lua`) | `fn(cells, id, inSeed, own)` once per player ID (`inSeed`: the seed holds an older epoch of that player, counted only above the seed's players; `own`: the character's own ID, never capped): the other players' counted records not absorbed by the seed (`CountedOthers()`, through the index's entries of `mapID`), and the own record with the frozen own records; `cells` that player's cells on `mapID`, the reset filter applied (the sources of the views' `"all"`) |
| `CatchDB.CappedSum(amounts, base, players)` (new, `CatchDB/Views.lua`) | the capped total: the other players' `amounts` (`id -> number`) summed with the views' player weights (`WeightFactors`); `base` (the seed's and the own amount) is never capped but counts in the whole, `players` is all the players (the seed's included; default the amounts') |
| `MapPin.Set(target, placeName, auto)` (`Core/MapPin.lua`) | a third argument: `auto` true fires `MAP_PIN_SET(placeName, true)`, and `UI/Toast.lua` shows no "pin set" toast for it; a refused automatic pin fires `MAP_PIN_SET(nil, true)`, silent too; a refused click stays `MAP_PIN_SET(nil)` with its red line |

## Messages (CLAUDE.md lists them)

| Message | Arguments | Fired by | Heard by |
|---|---|---|---|
| `CONTEST_NOTICE` | `text, kind, sound, castID`: `castID` the cast of a rare fish's notice (nil for the others); `kind` `"default"`, `"gain"` or `"warning"`; `sound` `"rare"`, `"warning"` or nil | `Contest/Notices.lua` (notices, 40, rare fish, win); the module checks the switches before it fires | `UI/Toast.lua` (the toast; the warning sound for the `warning` kind or `sound == "warning"`), `Fishing/Sound.lua` (the rare sound for `"rare"`, by its own rule) |
| `CONTEST_CHANGED` | `what`: `"phase"`, `"progress"`, `"map"` | `Contest` | the window, the map layer, the indicator (the compact view follows on its 1 s tick, the minimap tooltip when it opens) |

The chat line is printed by `Contest/Notices.lua` itself (`ns.Print`), with the window's link at its end.

## The chat link

`|cff33ff99|Haddon:OneKeyFishing:event|h[<L["Extravaganza"]>]|h|r`: a click runs the game's `SetItemRef` event
(`EventRegistry`); `UI/ContestWindow.lua` opens the window on a link whose data is `OneKeyFishing:event`, and ignores the
rest.

## UI entry points

| Function | Job |
|---|---|
| `ns.ContestWindow.Open(tab?)` (before a game restart after the update, `/okf event` prints "Restart the game to finish the update." instead) | open, never close: on `tab` (1 "Contest", 2 "Guide"; the chat link and `/okf event` give 1), else on the tab shown last this session (the minimap menu) |
| `ns.ContestWindow.Refresh(retain?)` | redraw the shown tab (retain keeps the list's scroll); on `CONTEST_CHANGED` and every second on "Contest" |
| `ns.ContestLayer.Refresh()` | redraw the world map's, the zone map's and the minimap's areas |
| `ns.ContestLayer.COLORS` | the bands' colours (band -> `{ r, g, b }`): the map, the window's list, the settings page's legend |

## The seed table

`ns.SeedData.contest` in data-model "In the seed"; `tools/harvest.mjs` exports `contestSquares(store)` (the table from the
included contributions) and checks it in `seedProblems`.

## Settings page

`UI/ContestSettings.lua` adds the page "Extravaganza" through `ns.SettingsUI.AddPage` (the last page, after "Import and
export"); rows in the order of data-model
"Settings"; the main switch greys the rest. The areas' tooltip: the legend ("Where players of the addon caught the most
Speckled Tastyfish in the contest: green the most, red the fewest; paler where only one player fished").

## Texts (enUS keys, nine translations each)

The page's labels and tooltips; the window's tabs, headings, status, progress, checklist rows and advice, "No contest data yet" (the place list
without a square), the guide's
paragraphs (rules, preparation, rare fish, coin and prizes, NPCs); the notices ("Stranglethorn Fishing Extravaganza %s",
"The Extravaganza has begun", "The first winner is announced", "The schools are gone; Riggle Bassbait takes fish until
%s", "40 Speckled Tastyfish: bring them to Riggle Bassbait", "Rare fish: %s! Fishbot 5000 gives %s for it. Expires in 4
h", "Rare fish: %s! Expires in 4 h", "You are this week's Master Angler!"); the counter's lines; the countdown parts;
the minimap entry and tooltip; the command's description stays English (Commands are not localized).
