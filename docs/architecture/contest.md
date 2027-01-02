# Architecture: the Stranglethorn Fishing Extravaganza helper

The area `Contest/` (layer 2, spec 025): one module `ns.Contest` in four files, `Contest/Schedule.lua`,
`Contest/Progress.lua`, `Contest/Notices.lua`, `Contest/Map.lua` (TOC order), sharing internals through
`Contest.private`. Its frames are in `UI/` ([ui.md](ui.md): `UI/ContestMapLayer.lua`, `UI/ContestWindow.lua`,
`UI/ContestSettings.lua`, and lines of `UI/Indicator.lua`, `UI/StatsCompact.lua`, `UI/Minimap.lua`); its game data in
`GameData/Extravaganza.lua` ([game-data.md](game-data.md)); its command `/okf event` in `Core/Commands.lua`; its
`/okf debug` section in `Core/Debug.lua`. The spec, model and contracts are in `specs/025-fishing-extravaganza/`
(`data-model.md`, `contracts/contest.md`); the research behind it in
[extravaganza-research.md](../research/extravaganza-research.md); the in-game checklist is
[extravaganza.md](../checklists/extravaganza.md). Tests: `tests/contest/`, the contest tests of `tests/ui/` (`*_contest_test.lua`, `contest_tabs_test.lua`,
`extravaganza_page_test.lua`), `tests/core/command_event_test.lua` and `tests/catchdb/each_counted_record_test.lua`.

The module uses layers 0 to 2 only (`Fishing/Skill`, `Fishing/Bags`, `Fishing/Gear`, `Fishing/Mode`,
`Fishing/Luremaster`, `CatchDB`, `Catalog`, `Core/MapPin`; it hears `FISH_CAUGHT`); the UI listens to its messages and calls its
functions. A file an update adds loads only after a game restart, so every UI reader and the command check `ns.Contest` (and `ns.ContestWindow`) first.

## The schedule (`Contest/Schedule.lua`)

- The realm's clock: `GetServerTime()` (the epoch) and `C_DateAndTime.GetCurrentCalendarTime()` (the realm's wall
  time); their difference, rounded to the nearest quarter hour (the two clocks need not turn the minute together), is
  the realm's offset (one beyond 14 hours, a placeholder time at a login, is no clock). No clock, no contest:
  `Contest.Current()` gives nil and every reader shows nothing (the window says "The realm's time is not known yet").
- `Contest.Current(now)`: the contest running (phase `"on"` or `"turnin"`) or the next one, from
  `GameData.Extravaganza.SCHEDULE` (Sunday 14:00 to 16:00 realm time, one hour of turn-in, the "contest day" from
  13:00). Its `id` is the scheduled start in the realm's wall time
  (not an epoch: a daylight saving change on the Sunday keeps it); `start`, `stop`, `turnInEnd`, `dayFrom`, `phase`, `now`,
  `fromCalendar`. One table answers every call of a realm second (read only; dropped with every calendar correction), and
  a check hands its contest on, so it is worked out once a check (spec 044). `Contest.Phase()` is its phase (`"before"`, `"on"`, `"turnin"`), nil without a clock.
  Known limit: the epochs use the offset in force now, and the addon has no time zone data, so before a daylight
  saving change on the contest's Sunday (about 2:00) the countdown and the day-before notice can be an hour off; the
  start notice and the phases are right once the clock has changed.
- The calendar's correction (research R3, `VERIFY(V107)`): `Contest.OpenCalendar()` asks the game for the month
  (`C_Calendar.OpenCalendar`) once a session, after `PlaceMonth` put the game's calendar on the current month when it stands
  elsewhere (November 2004 until the player first opens it, `VERIFY(V134)`; never under an open calendar window), at the login or its switch when the helper is on, else when the player opens
  the contest window; until then the schedule is the clock's (spec 044). On `CALENDAR_UPDATE_EVENT_LIST` and at `Contest.Check()` for a contest new to the session
  (`private.ReadCalendarFor`), the contest Sunday's day events are read; holiday 301 of type `HOLIDAY` replaces the
  start and the end of that contest (`corrections[id]`, kept in the realm's wall time and turned into epochs with the
  offset in force when the contest is read, so a daylight saving change moves them with the clock); not listed drops
  it. Skipped in the chat
  lockdown. The last answer is kept for `/okf debug` (`Contest.Describe()`).
- The texts: `TimeText` (the time as the player's game clock shows it: realm or local time, 24 or 12 hours), `DayText` (weekday and time),
  `CountdownText` ("in 2 d 5 h" down to "now"), `private.HoursMinutes` ("1:12"); `Status()` (`{ phase, text, line }`:
  the window's line and the minimap menu's entry), `StatusLine()` (`/okf event`'s chat line), `TooltipLine()` (the
  minimap tooltip, within a day before the start, during the contest and the turn-in hour).
- The switches: `IsOn()` (the main switch), `Enabled()` (the main switch and a character with Fishing: the notices and
  toasts), `InZone()` (map 1434 or a map under it), `AreasShown()` (`contestAreas`, on contest day or always).
- `private.State(contest)`: the account's `{ [realm] = { id, shown } }` (per realm: other time zones, other weeks at
  times) and the character's `{ id, pinned, pinOwed, reached, fished, winners, won, titleUntil }`, each replaced when its
  contest ID changes; `titleUntil` is carried while ahead. It returns this realm's account table and the character's.
- `Contest.Describe()`: the lines of `/okf debug`'s "Contest" section, read without changing the state.

## The notices (`Contest/Notices.lua`)

- Each notice is a chat line with the window's link (`addon:OneKeyFishing:event`, research R13) and
  `CONTEST_NOTICE(text, kind, sound, castID)` for the toast; the switches are checked here, the views only show.
- `Contest.Check()`: at login (after 5 s), entering the world after a loading screen (not the login's or a
  `/reload`'s own, which wait for the delay), a zone change, the end of a fight, the calendar's answer and on its own
  ticker: 15 minutes, 15 seconds within the last hour and during the contest, never later than the next threshold (a
  timer pending for that moment or an earlier one stays, else a token drops it, so timers do not pile up); without the realm's clock, 15 seconds for at most 8 checks in a row. It fires `CONTEST_CHANGED("phase")` when the phase changes.
- Before the start (research R5): the thresholds `d1`, `h1`, `m30`, `m5` once per account, realm and contest; every due one
  is marked, the nearest shown with the true time left (`m5` is a warning); a missed one is never caught up. During
  (R6, R8): the start and the first winner while the contest is on, the end at most 5 minutes late, else dropped.
  These notices wait in an instance and in a fight (`Held`); `contestBefore` / `contestDuring` off keeps them quiet.
- The winners (`VERIFY(V109)`): `CHAT_MSG_MONSTER_YELL` of Riggle Bassbait (NPC 15077 by the GUID, a secret GUID
  skipped) while the contest is on, from 5 minutes after the start (`WINNER_AFTER`) to a minute before its end
  (`WINNER_BEFORE`: the end's yell may come a moment early), counts a winner heard on the player's layer. The
  rewards a rare fish's notice names are asked at login (`C_Item.RequestLoadItemDataByID`), so it shows their links.
- The player's own events are never held: 40 Tastyfish (`private.Reached`, from `Progress.lua`): once a contest
  (`reached`) and never after the win, the loud toast with the rare sound and, with `contestPin`, the automatic pin on Riggle (`MapPin.Set(target, name, true)`, once per
  contest, `pinned` set before the call; after a fight when 40 came in one: `pinOwed`, saved, so a `/reload` in the
  fight still pins at the next check). A rare contest fish (`FISH_CAUGHT` with an
  item of `RARE`): the toast with the fish's link, Fishbot 5000 and the reward, the first of a loot asks for the
  rare sound with the cast's ID (`Fishing/Sound.lua` plays it once a cast, with the catch's own). The win (`QUEST_TURNED_IN` 8193, `VERIFY(V111)`): `won` set, the toast with the
  warning sound, and the title's aura read then and 1, 3 and 10 s later (`private.ReadTitleSoon`: the aura may come
  after the quest's and the title's events). These come with catch notifications off: the main switch only.

## The progress (`Contest/Progress.lua`)

- The Tastyfish in the bags by `C_Item.GetItemCount` on `BAG_UPDATE_DELAYED`: `CONTEST_CHANGED("progress")` on a
  change, `private.Reached` on the crossing to 40 (the count at the login is the start, never a crossing).
- The time fished in this contest (`fished`) grows while the contest is on, fishing mode is active and the player is
  in Stranglethorn (`Accrue`, on `MODE_CHANGED` and every check; a mark never counts past the contest's end). `Counter()`: count, goal, left, won, late and the forecast, from 3 Tastyfish and 300
  s fished: `(goal - count) / (count / fished)`. `CounterLines(counter?)` / `CounterText(counter?)` (a `Counter()` the caller has, else read): the indicator's and the compact
  view's lines ("Master Angler" after the win, "Bring them to Riggle" in green at 40, the forecast in red when late).
  `ShowsCounter(view)`: the row's switch, the contest on, the player in Stranglethorn Vale.
- The title (`VERIFY(V111)`): `titleUntil` from the aura `AURA`'s end, read out of combat only (login,
  `KNOWN_TITLES_UPDATE`, `PLAYER_REGEN_ENABLED`, the turn-in) with the title known (`IsTitleKnown(37)`), turned from
  the `GetTime` clock into the realm's epoch. `TitleUntil()` answers while it is ahead and the title known.
- `Checklist()`: skill (against the lowest skill of the catalog's Tastyfish spots; 225 advised), pole, lure (on the
  pole or in the bags; the text counts the lures in the bags), four free bag slots (`Bags.FreeSlots`). `RareHeld()`, `Winners()`.

## The contest map (`Contest/Map.lua`)

- A grid of 50 x 50 squares over map 1434. A cell is a contest point when Speckled Tastyfish are at least half its
  catches; its point is the casts' summed point over its casts and misses (`px / n`, `py / n`); the same rule as
  `tools/harvest.mjs` `contestPoint`.
- The seed's `contest` table (`npm run harvest`: `{ map, grid, squares = { [index] = { t, p } } }`, weighted with
  the reset filter and the player weights of the store) is the base; the run-time part adds the points of every
  record the views count (`CatchDB.EachCountedRecord(1434, fn)`: the own record and the counted others', per player)
  through `CatchDB.CappedSum`, the same weights the views use: the seed's and the own points never capped, the
  others' from five players on (the seed's `p` included). `p` is the players behind a square; a player of whom
  the seed holds an older epoch counts only above the seed's own `p` (the views' rule).
- Built on first use and again when `CatchDB.MapStamp(1434)` changed; the walk reads the others through map 1434's
  entries of the index (`byPrefix`) and the own records, so it needs no frame steps. `FISH_CAUGHT`, `FISH_MISSED` and
  `SHARED_DATA_CHANGED` rebuild a built map after a frame and fire `CONTEST_CHANGED("map")`.
- `Squares()` (`squares, best, grid`), `Band(t, best)`: green from 0.75 of the best, yellow
  from 0.5, orange from 0.25, red below (research R19). `Places()`: the catalog's Tastyfish spots on map 1434, each
  with the Tastyfish of the squares inside its cell (`tasty`) and the band of its best square, grouped by subzone
  (`Catalog.GroupSpots`), sorted by band, then by `tasty`, spots without a square last.

## Messages

| Message | Sent by | Heard by |
|---|---|---|
| `CONTEST_NOTICE(text, kind, sound, castID)` | `Notices.lua` | `UI/Toast.lua` (the toast; the warning sound for the warning kind or `sound == "warning"`), `Fishing/Sound.lua` (the rare sound for `"rare"`, once a cast with `castID`: a rare fish's notice) |
| `CONTEST_CHANGED(what)` | `"phase"` (`Notices.lua`), `"progress"` (`Progress.lua`, `Notices.lua`), `"map"` (`Map.lua`) | the window, the map layer, the indicator (the compact view follows on its 1 s tick, the minimap tooltip when it opens) |
| `MAP_PIN_SET(name, true)` | `Core/MapPin.lua` for the automatic pin | `UI/Toast.lua` stays silent for it |

## Saved state

- Settings (`OneKeyFishingDB.settings`, written by the "Extravaganza" page, each with `SETTINGS_CHANGED(key)`):
  `contestHelper`, `contestBefore`, `contestDuring`, `contestIndicator`, `contestCompact`, `contestPin`,
  `contestAreas` (all on), `contestAreasWhen` (`"day"` or `"always"`).
- `OneKeyFishingDB.contest`: `{ [realm] = { id, shown } }`, the notices given or dropped for each realm's contest.
- `OneKeyFishingCharDB.contest`: `{ id, pinned, pinOwed, reached, fished, winners, won, titleUntil }`.
- No migration: the keys are new, `ApplyDefaults` fills them, and `private.State` replaces a table of another contest.
