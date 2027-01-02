# Research: The Stranglethorn Fishing Extravaganza Helper

**Feature**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md) | **Facts and the author's decisions**: sections 1 to 17 of
[extravaganza-research.md](../../docs/research/extravaganza-research.md) (cited below as §n)

Each entry: the decision, why, what else was weighed. [Addon] marks a fact read from the code of 1.9.0, [export] one
read from the client's FrameXML and API documentation (build 70685, identical to 71346 for these files, §12).

## R1. Where the helper lives: a new area `Contest/`, layer 2, plus `GameData/Extravaganza.lua`

- **Decision**: a new folder `Contest/` in layer 2 (Data) with one module `ns.Contest` in four files, after
  `Catalog/BestCatches.lua` in the TOC:
  - `Contest/Schedule.lua`: the realm clock, the next contest, the phase, the calendar's correction, the time texts;
  - `Contest/Progress.lua`: the Tastyfish count, the pace, the win and the title, the winners heard, the checklist;
  - `Contest/Notices.lua`: the thresholds, the contest notices, the toasts' messages, the pin at 40, the held notices;
  - `Contest/Map.lua`: the contest map (the fine grid) and the place sums for the window's list.
  They share internals through `Contest.private`. The game data (IDs, points, the schedule's numbers, the rewards) go
  into one data file `GameData/Extravaganza.lua` (layer 0). The frames are three new files of `UI/` (R14 to R17).
  `tools/addon.mjs` gets `Contest` in the layer table (2); `docs/architecture/contest.md` and `tests/contest/` are new.
- **Why**: CLAUDE.md asks a new area for a new folder with its document and tests. The helper needs the catch database
  and the catalog (the contest map, the places, the skill for Tastyfish: layer 2), so it cannot sit in `Fishing/`
  (layer 1). Its notices are its own rules, not the catch's or the gear's. Four files keep each part testable alone
  (the schedule without the bags, the map without the clock).
- **Alternatives**: `Fishing/Extravaganza.lua` (layer 1 could not read `CatchDB` or `Catalog`); one file (about 900
  lines, four jobs); a split over two layers (the schedule in layer 1, the map in layer 2): nothing in layer 1 needs the
  schedule, so the split buys nothing.

## R2. The schedule from the realm clock

- **Decision**: the realm's wall time is `C_DateAndTime.GetCurrentCalendarTime()` (year, month, monthDay, weekday 1 =
  Sunday, hour, minute) [export]; the epoch is `GetServerTime()`. `Schedule` computes the realm's offset (realm wall time
  as if UTC, minus the epoch, rounded to the minute) once per check, and from it the epoch of the next Sunday 14:00, the
  end (start + 2 h) and the turn-in end (start + 3 h). The **contest ID** is the start's epoch: it names "this contest"
  in the saved state (R9). Phases: `"before"` (more than 0 s to the start), `"on"` (start to end), `"turnin"` (end to
  turn-in end); after the turn-in end the next Sunday's contest is "before". The numbers (weekday, hour, 2 h, 1 h, the
  map day's 13:00) come from `GameData.Extravaganza.SCHEDULE`.
- **Why**: §11 and FR-001: independent of the clock's local-time display; the epoch math makes a countdown right across
  midnight and in any realm zone (ForeverFishing does the same, §12). The tests drive both calls from `tests/wow.lua`.
- **Alternatives**: `GetGameTime()` (hour and minute only, no date); the local clock (FishingForever's midnight bug,
  §12).

## R3. The calendar only corrects the time

- **Decision**: at login and on `CALENDAR_UPDATE_EVENT_LIST`, out of chat lockdown (`C_ChatInfo.InChatMessagingLockdown`
  false; `GetDayEvent` is `SecretInChatMessagingLockdown`, §12), `Schedule` reads the next contest's Sunday: month offset
  from `C_Calendar.GetMonthInfo(0)` (never `SetAbsMonth` while `CalendarFrame` is shown, §12), `GetNumDayEvents` and
  `GetDayEvent` for that day, and takes an event with `calendarType == "HOLIDAY"` and `eventID == 301` (V107). When one is
  found, its `startTime` and `endTime` (realm wall times) replace the clock's start and end for that contest. None found
  changes nothing (FR-002). `C_Calendar.OpenCalendar()` is called once at login to load the month, as Blizzard's minimap
  button does: one light request to the server per login (constitution I, "server-facing work MUST stay light"). Every value read is checked with `ns.IsSecret`.
- **Update 2027-01-02**: until the player first opens it, the calendar stands on November 2004, so the contest's month was
  never loaded (`calendar: month not loaded`). The addon now calls `SetAbsMonth` with the current month once a session, as
  the calendar window does when it opens, and still never while `CalendarFrame` is shown (V134).
- **Why**: §13: the weekly holiday filter (`calendarShowWeeklyHolidays`) most likely hides the event from the API, so its
  absence proves nothing; a listed event at another time is Blizzard's change and wins.
- **Alternatives**: the calendar as the main source (fails for every player who hid weekly holidays); no calendar (a
  moved contest would be missed).

## R4. Times shown as the player's clock shows them

- **Decision**: `Contest.TimeText(epoch)` gives the clock's text: with `GetCVarBool("timeMgrUseLocalTime")` the local
  time (`date("*t", epoch)`), else the realm wall time (epoch plus the realm offset of R2); 24 hours with
  `timeMgrUseMilitaryTime`, else "2:00 PM". `Contest.DayText` adds the weekday. As built after the review of
  2026-12-11: the weekday names and the 12 hour formats are the addon's texts (`ns.L`), not the client's globals
  (`CALENDAR_WEEKDAY_NAMES`, `TIME_TWELVEHOURPM`), which follow the client's language, not the addon's.
  Countdowns: `Contest.CountdownText(seconds)`: "in 2 d 5 h", "in 3 h 20 min", "in 30 min" through `ns.L`.
- **Why**: FR-003; the two CVars are the game clock's own settings (`GameTime_GetTime`, §12). Weekday names from the
  client avoid nine new texts.
- **Alternatives**: always realm time (the player's clock may show local time); `GameTime_GetTime` itself (formats only
  now, not another time).

## R5. Notices before the start: thresholds once per account and contest

- **Decision**: thresholds `d1` (24 h), `h1` (1 h), `m30`, `m5` before the start. A check runs at login (after 5 s, as
  `Skill.lua` does [Addon]), on a 15 s ticker while a threshold is within the next hour, and on each held notice's
  release (R8). Per realm and contest ID the account keeps the keys shown (`db.contest[realm].shown`). Due = the time left is at or under
  a threshold not shown yet. When several are due at once (a login), only the **nearest** one is shown, with the true
  time left ("in 3 h"), and every due key is marked shown, so the missed ones are not caught up (FR-005). Each is a toast
  (`default` kind; `m5` the `warning` kind: red with the warning sound by its switch) and a chat line with the window's
  link (R13).
- **Why**: §11, §13, FR-004, FR-005. A ticker only within the last hour keeps the cost at nothing the rest of the week
  (the `d1` threshold is caught by the login check or by a ticker of 15 min).
- **Alternatives**: `C_Timer.After` per threshold (a `/reload` drops them, and a fight would need a second path).

## R6. Notices during the contest, and the first winner

- **Decision**: `start` at the start (a login during the contest shows it if not shown yet for this contest, instead of
  the missed thresholds); `first` at the first yell of Riggle counted as a winner; `end` at the end ("The schools are
  gone; Riggle takes fish until 17:00", the time by R4). A winner yell: `CHAT_MSG_MONSTER_YELL` whose 12th value (the
  sender's GUID) is not secret and names NPC 15077 (`Creature-0-...-15077-...`, the NPC ID read by `strsplit`, V109),
  heard from the start + 5 min to the end. The 5 minutes keep the start yell out (no one reaches 40 in 5 minutes); the
  end yells come at or after the end. Each counted yell adds one to the character's winners heard (the window shows them,
  "on your layer"); the first sets `first` for the account's contest and shows "The first winner is announced" with
  the warning kind (red, warning sound by its switch).
- **Why**: §13, §16 (no number in the toast); the yell texts are not in the client's data, so time decides (§6, §12).
- **Alternatives**: matching the English text (breaks every other language, constitution II); counting every yell
  (the start yell would be a "winner").

## R7. Only characters with Fishing

- **Decision**: every notice and toast of the contest asks `Contest.Enabled()`: the main switch on and the character
  knows Fishing (`ns.Skill` already reads the profession by skill line 356 [Addon]; a character without it gives no
  rank). The window, the map areas and the counter do not ask for Fishing (the counter needs fishing mode or Tastyfish
  anyway).
- **Why**: §13 (FR-007); the map is a guide any character may look at.
- **Alternatives**: a switch (rejected by the author, §13).

## R8. Held in instances and fights

- **Decision**: a notice due while `IsInInstance()` is true (dungeon, raid, battleground, arena, scenario) or
  `InCombatLockdown()` is true is not shown; the check runs again at `PLAYER_REGEN_ENABLED` and
  `ZONE_CHANGED_NEW_AREA` / `PLAYER_ENTERING_WORLD`, and the notice is then computed anew from the clock: a threshold
  becomes "in N min" with the time left at that moment, or is dropped (marked shown) when the contest it announces has
  started or ended; a contest notice (`start`, `first`) is shown only while the contest is on; the `end` notice only within
  5 minutes after the end (held by an instance or a fight that long, or missed at a login in the turn-in hour, it is
  marked shown without a toast: no reminder in the turn-in hour, §13; the window still says until when Riggle takes
  fish). Toasts of the player's
  own actions (40, a rare fish, the win) are not held: they answer a catch or a turn-in in the open world.
- **Why**: §13; the "held" state is no table of its own: a notice not shown yet is simply still due at the next check.
- **Alternatives**: a queue of held notices (a second state to keep right after a `/reload`).

## R9. Saved state

- **Decision**: account (`OneKeyFishingDB.contest`): `{ id = <start epoch>, shown = { d1, h1, m30, m5, start, first,
  ["end"] } }`, replaced by a new table when the contest ID changes. Character (`OneKeyFishingCharDB.contest`): `{ id,
  pinned, fished, winners, won, titleUntil }`: the pin done (R11), the seconds fished in this contest (R10), the winners
  heard, the turn-in done, the title's end as an epoch. Settings (`OneKeyFishingDB.settings`): eight new keys (R18). New
  keys with defaults only: no `DB_SCHEMA` bump ([data-model.md](data-model.md)).
- **Why**: FR-005 (per account) and the edge cases (a `/reload` keeps the pace, the pin's once, the winners heard).
- **Alternatives**: one table for both (the pin and the pace are the character's, the notices the account's).

## R10. The counter and the pace

- **Decision**: the count is `C_Item.GetItemCount(19807)` (the bags; the helper's `GetItemCount` fallback as in
  `Fishing/Bags.lua` [Addon]), read on `BAG_UPDATE_DELAYED` and at login. The fishing time of the contest grows while
  fishing mode is on and the phase is `"on"` (`MODE_CHANGED`, and the 1 s tick of R15 adds the elapsed seconds, saved in
  `charDB.contest.fished`). The forecast exists with 3 or more held and 300 s or more fished: `(40 - count) / (count /
  fished)` seconds; it is "late" when now + forecast is after the end. `Contest.Counter()` returns `{ count, goal = 40,
  left, forecast, late, won }` for the three views, so they cannot drift apart. In Stranglethorn Vale: the player's map
  (`C_Map.GetBestMapForUnit("player")`, its parent chain) is 1434, the coast's caves included (CLAUDE.md, "Places").
- **Why**: §13 (3 fish and 5 minutes; red when late); a pace from the fishing time, not the wall time, ignores the walk
  to the coast and a break at Riggle.
- **Alternatives**: the catch events (miss the Tastyfish given by another way and the coin bags that take some); the
  wall time since the first catch (a break makes the forecast wrong).

## R11. The pin on Riggle at 40

- **Decision**: when the count first reaches 40 in a contest (phase `"on"` or `"turnin"`), with the main switch and
  "Pin Riggle at 40" on: `MapPin.Set(Riggle's point, L["Riggle Bassbait"])` and `charDB.contest.pinned = true`, before
  the call, so a refused or replaced pin is never retried. `MapPin.Set` shows its "replace" popup over a player's own
  pin (§13: "the game asks"); the popup is the addon's, no protected call. In a fight it waits for
  `PLAYER_REGEN_ENABLED` (the popup and `C_Map.SetUserWaypoint` are not protected, but the popup would stand over the
  fight). Removed by the player, the pin stays removed (`pinned` is true); the window's Riggle row pins on a click.
  The automatic pin passes `MapPin.Set(target, placeName, true)` (a new third argument `auto`), which fires
  `MAP_PIN_SET(placeName, true)`: `UI/Toast.lua` shows no "pin set" toast for it (the 40 toast already says to go to
  Riggle); a refusal of the automatic pin is silent too (`MAP_PIN_SET(nil, true)`; as built after the review of
  2026-12-11: the player clicked nothing), a refused click keeps its red line. A click keeps today's behaviour.
- **Why**: FR-012; `MapPin.Set` already sets the minimap's arrow (super tracking) [Addon]. Not a game action
  (constitution I lists casts, hooks, lures, items and gear): a map waypoint is the player's own marker in the UI, set
  once in answer to the count in the bags, as the next-rank pin of spec 024 is offered; no timed or chained action
  follows it.
- **Alternatives**: no popup (would replace a pin the player chose without asking: the author chose "the game asks").

## R12. The loud toasts: 40, a rare contest fish, the win

- **Decision**: a new message `CONTEST_NOTICE (text, kind, sound)`: Contest fires it, `UI/Toast.lua` shows the toast in
  the kind's colour (`gain` for 40, the rare fish and the win; `warning` for the 5 minute threshold and the first
  winner, which plays the warning sound as every red notice does [Addon]), and `Fishing/Sound.lua` plays the rare loot
  sound for `sound == "rare"` under its own rule (fishing mode, fishing sounds on) [Addon]. The 40 toast asks for
  `"rare"`; the first rare fish toast of a loot asks for `"rare"` with the cast's ID, and `Fishing/Sound.lua` plays
  the rare sound once a cast, whether the catch itself already asked for it (an Uncommon or better item, a new
  trophy) or not (as built after the review of 2026-12-11: Rockhide Strongfish 19808 is hidden, its quality not in the
  client's data); the win asks for `"warning"`, which `UI/Toast.lua` plays through `Sound.PlayWarning` even with the
  `gain` kind. The rare fish: `FISH_CAUGHT` with an item of `GameData.Extravaganza.RARE` (the item link of the loot names
  it, so the hidden Rockhide Strongfish has its name too, memory "hidden items"); the reward by
  `C_Item.GetItemNameByID`, an item link when it is loaded. The win: `QUEST_TURNED_IN` with quest 8193 (not secret,
  §12) sets `won` and fires the toast. These toasts come with catch notifications off (they are under the main switch
  only, FR-013).
- **Why**: §13 (the sounds by event); one message with a kind and a sound keeps the toast and the sound modules free of
  contest rules.
- **Alternatives**: one message per toast (four messages for the same job); Contest calling `ns.Toast` (layer 2 may not
  name a UI module).

## R13. Opening the window from a notice: the chat line's link, not the toast

- **Decision**: the toasts never take the mouse (spec 034 FR-018: clicks reach the world; the container has
  `EnableMouse(false)` [Addon]). A clickable toast would swallow clicks on the world under it for its 3 seconds, in the
  middle of the screen. Instead every contest notice's chat line ends with a link `|Haddon:OneKeyFishing:event|h[...]|h`
  that opens the window. The client routes `addon` links to `EventRegistry:TriggerEvent("SetItemRef", link, ...)`
  ([export] `ItemRefHandlersShared.lua`, `LinkTypes.AddOn`), so `UI/ContestWindow.lua` registers
  `EventRegistry:RegisterCallback("SetItemRef", ...)` and opens on its own link. V112: the click opens the window and
  leaves nothing tainted.
- **Why**: the spec's "a click on a contest toast" would break spec 034's rule; the chat line carries every notice too
  (§13), and a link is what the player knows from the game's own links. Confirmed by the author on 2026-12-09 (the spec's
  wording is updated to "the link in a contest notice's chat line").
- **Alternatives**: a clickable toast (steals world clicks); a toast that takes the mouse only for contest notices (the
  same problem while it shows).

## R14. The window: `UI/ContestWindow.lua`, two tabs

- **Decision**: a window of its own (`ns.CreateWindow`, `ns.SetupWindow` with a global name for Escape [Addon]), about
  560 x 520, never opened by itself: `ContestWindow.Open(tab)` from the minimap menu (the last tab), `/okf event` and the chat link ("Contest").
  Tabs "Contest" and "Guide" (the window's own two tab buttons, the last one kept for the session). "Contest": status
  (`Contest.Status()`: phase, countdown, start text), progress (`Contest.Counter()`, rare fish held, winners heard "on
  your layer", "Master Angler until"), the checklist (`Contest.Checklist()`: four rows `{ ok, text, advice }`), "Where to
  fish" (R16). "Guide": static paragraphs through `ns.L`, the item rows (icon, link on a click, tooltip by
  `ns.ShowItemTooltip`) for the rewards, the coin, Jang's prizes and the coin bags, and the three NPC rows with pins. A
  1 s tick while shown refreshes the status and the counter.
- **Why**: §13, §16 (two tabs); the window's helpers exist [Addon].
- **Alternatives**: a fourth tab of the statistics window (rejected by the author, §13; the tab row would not fit, §12).

## R15. The counter in the indicator and the compact view

- **Decision**: `UI/Indicator.lua` gains two font strings under `frame.timer` (in its place when the session timer is
  off), filled on its 1 s tick from `Contest.Counter()` when `Contest.ShowsCounter("indicator")` (main switch, the row's
  switch, phase `"on"`, the player in Stranglethorn Vale): line 1 "Tastyfish 23/40" (white; green at 40 or more; "Master
  Angler" after the win, one line), line 2 "~0:18 to 40 · 1:12" (the forecast red when late), "1:12 left" before a
  forecast, "Bring them to Riggle" (green) at 40. `UI/StatsCompact.lua` gains one line under its numbers with the same
  texts joined, and "Master Angler until <date, time>" while `titleUntil` is ahead; both from `Contest` functions, so the
  three views read the same numbers.
- **Why**: §13 (variant B), §16 (after a win, past 40).
- **Alternatives**: a frame of its own for the counter (a second thing to place; the author chose the indicator).

## R16. "Where to fish": the catalog's places sorted by the contest map

- **Decision**: `Contest.Places()` takes the catalog's spots of Speckled Tastyfish on map 1434 (`Catalog.Spots(19807,
  1434, filter)` with the default filter, grouped by `Catalog.GroupSpots` [Addon]) and gives each spot the contest map's
  Tastyfish summed over the squares inside its cell, the band of its best square (R19), and a pin target; groups sum
  their spots. Sorted by the band (green, yellow, orange, red), then by the sum, highest first, so a greener place
  never stands below a redder one (SC-005). The window draws them with `UI/PlaceList.lua` (the pin buttons exist
  [Addon]); the NPC rows come first. Spots the contest map does not cover (no square inside) go last.
- **Why**: §16 and §17: the list and the map rank alike (SC-005).
- **Alternatives**: the catalog's chance (diluted by the week's fishing, §14); the sum alone (a place of many orange
  squares could stand above one green square, against the map's colours).

## R17. The contest map: the fine grid and its data

- **Decision**:
  - Grid: 50 x 50 squares on map 1434 (2 % of the map, about 130 x 85 yd, §17); a square's index is `row * 50 + col`
    (0-based, from the point's `x`, `y` in 0..1).
  - A **contest point**: one player's cell on map 1434 (any skill range) whose Tastyfish (`i[19807][1]`, the catches)
    are at least half its catches `c`, at the player's own point (`px / n / 1000`, `py / n / 1000`, `n = c + m`, as
    `CatchDB/Views.lua` reads a point [Addon]). A cell without `px` adds nothing. A cell fished both in and out of the
    contest by the same player counts only when the contest catches are at least half (the 50 % rule's edge, §17: its
    point then lies mostly at the schools).
  - Weights: per square, the catalog's cap (from 5 players, no player above 1/5 of the square's Tastyfish; `WEIGHT_FROM`,
    `WEIGHT_SHARE` [Addon]), so one long session cannot paint the coast alone.
  - The **seed** carries `contest = { map = 1434, grid = 50, squares = { [index] = { t = <weighted Tastyfish, one
    decimal>, p = <players> } } }`, written by `npm run harvest` from the contributions it includes (blocked ones out,
    resets honoured), without IDs, names or epochs. `seedProblems` checks it when present (an older seed without it is
    valid). An older client ignores the key.
  - At run time `Contest/Map.lua` starts from the seed's squares and adds, by the same rule, the cells of the records
    the views count that the seed does not hold (`CountedOthers()` and the own record, the rule of `CatchDB/Index.lua`
    [Addon]; the absorbed units are skipped by `CatchDB.IsAbsorbed`). The summed views (`QueryCells`, `Query`) give no
    per-record cells, and no other folder may read `CatchDB.private`, so `CatchDB/Views.lua` gains
    `CatchDB.EachCountedRecord(mapID, fn)`: `fn(cells, id)` (as built: `fn(cells, id, inSeed, own)`) once per player ID, for the counted records of other
    players that the seed does not absorb (`CountedOthers()`) and for the own records, with that player's cells on
    `mapID`, and `CatchDB.CappedSum(amounts, base, players)`, the views' player weights. The run-time part is weighted
    per square as the views weight (the seed's and the own points never capped, all the square's players counted;
    as built after the review of 2026-12-11) and added to the seed's square (`p` grows by them). Built on first use and again when
    `CatchDB.MapStamp(1434)` changes [Addon]; as built (2026-12-11) no frame steps are needed: the others are read
    through the index's entries of map 1434 (`byPrefix`), a few hundred cells at most.
- **Why**: §17; counts, not chances (§14); the run-time weighting cannot see the seed's players, so it is applied to the
  added part only (a small error the author accepted with "no exchange change").
- **Alternatives**: one circle per cell (the cell's average point lands on land, §16); 25 x 25 (too coarse: a square
  then spans a bay).

## R18. The settings page "Extravaganza": `UI/ContestSettings.lua`

- **Decision**: a page of its own through `SettingsUI.AddPage` (as `UI/TransferPage.lua` does [Addon]), the last page,
  after "Import and export": `AddPage` appends after the addon's own pages in TOC order, and `UI/ContestSettings.lua`
  comes after `UI/TransferPage.lua`. A place right after "Auction prices" would need a change in `UI/Settings.lua`
  for no player need. Rows (account settings, all on by default): `contestHelper` (the main switch), `contestBefore`,
  `contestDuring`, `contestIndicator`, `contestCompact`, `contestPin`, `contestAreas`, and `contestAreasWhen` (`"day"`
  default, `"always"`) as two radio rows. Each row writes its key and fires `SETTINGS_CHANGED(key)`, as the main page's
  toggles do [Addon]; the main switch greys the others (their values kept). The areas' row tooltip holds the legend.
- **Why**: §13, §15, FR-024, FR-025. A separate file keeps `UI/Settings.lua` (about 970 lines) from growing.
- **Alternatives**: a section of the main page (the author chose a page of its own).

## R19. Bands and paleness

- **Decision**: against the best square's `t`: green `>= 0.75`, yellow `>= 0.5`, orange `>= 0.25`, red below; paler
  (half the alpha) when `p == 1`. `Contest.Band(t, best)` gives the band for the map and the list.
- **Why**: §15, §17.

## R20. Drawing on the world map and the zone map: `UI/ContestMapLayer.lua`

- **Decision**: the safe pattern of §14: at `PLAYER_LOGIN`, out of combat, `WorldMapFrame:AddDataProvider(provider)`
  once (and on `ADDON_LOADED` of `Blizzard_BattlefieldMap`, `BattlefieldMapFrame:AddDataProvider` of a second
  provider). The provider (a table on `MapCanvasDataProviderMixin`) acquires **one** pin in `OnAdded` from its own pin
  template (`CreateFromMixins(MapCanvasPinMixin)`, mouse off, `CheckMouseButtonPassthrough` a no-op, frame level
  `PIN_FRAME_LEVEL_FOG_OF_WAR`) and never again; `RefreshAllData`, `OnMapChanged`, `OnCanvasSizeChanged` and a
  `CONTEST_CHANGED` / `SETTINGS_CHANGED` redraw only that pin's textures (a pool of its own). Drawn only when the shown map
  is 1434 (no parent map: the continent is out, §15). Each area: a texture of the shipped soft spot
  (`Media/Textures/contest_area.tga`, a white radial gradient 64 x 64, written by a new `tools/textures.mjs`, `npm run
  textures`; `mediaProblems` in `tools/addon.mjs`, which accepts only `.ogg` today, gets a rule for `Media/Textures/*.tga`), `SetVertexColor` by band, `BLEND`, size 1.6 squares (so
  neighbours run together), centred on the square. No hook on `WorldMapFrame`, no map, zoom or pan set (FR-022).
- **Why**: §14 (the reports of tainted maps in Forever; HereBeDragons' no-op). V113.
- **Alternatives**: pins per area (each `AcquirePin` dirties the canvas and calls the protected pass-through);
  `hooksecurefunc` on the map (the reported taint).

## R21. Drawing on the minimap

- **Decision**: in `UI/ContestMapLayer.lua`: a child frame of `Minimap` with `SetClipsChildren(true)` and the mask
  texture `ui-hud-minimap-frame-generic-mask` (re-applied when `rotateMinimap` changes, `CVAR_UPDATE`); shown only on
  map 1434 with the areas allowed. Scale from `C_Minimap.GetViewRadius()` (yards) over the map's size
  (`C_Map.GetMapWorldSize(1434)`); the player's point from `C_Map.GetPlayerMapPosition(1434, "player")`; with
  `rotateMinimap` the offsets turn by `-GetPlayerFacing()` (nil: no turn). Textures rebuilt on `MINIMAP_UPDATE_ZOOM`, a
  zone change, a data or setting change; their positions moved on an `OnUpdate` throttled to 0.05 s, only the areas
  within the view radius shown. V114.
- **Why**: §14 (the hybrid minimap's own pattern; nothing protected).
- **Alternatives**: HereBeDragons (a library for one overlay; the addon uses none).

## R22. When the areas show

- **Decision**: `Contest.AreasShown()`: the main switch and `contestAreas` on, and `contestAreasWhen == "always"` or the
  realm's Sunday from 13:00 to the contest's end (the calendar's end when it corrected it). The map layer asks it on each
  redraw and on a 60 s ticker (the day's window opens and closes without a message).
- **Why**: §15.

## R23. The minimap menu, its tooltip and `/okf event`

- **Decision**: `UI/Minimap.lua`'s own menu gets "Extravaganza: in 2 d 5 h" / "Extravaganza: on, 1:12 left" /
  "Extravaganza: turn in until 17:00" (text built when the menu opens) after "Best places", only with the main switch on;
  the tooltip a line within 24 h before the start and during the contest and the turn-in hour. `Core/Commands.lua`: `event`
  ("Open the Stranglethorn Fishing Extravaganza window"), which prints `Contest.StatusLine()` and opens the window, with
  the main switch off too. `/okf debug` gets a "Contest" section in `Core/Debug.lua` (`Contest.Describe()`: the schedule,
  the calendar's answer, the saved state, the map's size).
- **Why**: §11, §13, FR-018. The manual lists the new command (`npm run check`).

## R24. Game data by ID: `GameData/Extravaganza.lua`

- **Decision**: data only (constitution II, `npm run check`): `HOLIDAY = 301`, `QUEST = 8193`, `TITLE_MASK = 37`,
  `AURA = 1299323`, `MAP = 1434`, `TASTYFISH = 19807`, `GOAL = 40`, `RARE = { [19803] = 19969, [19805] = 19972,
  [19806] = 19971, [19808] = false }`, `NPCS = { riggle = { id = 15077, x, y }, jang = ..., fishbot = ... }` (the points
  of §2 and §12, V110), `PRIZES` (276272-276275, 19979), `COIN = 274026`, `COIN_BAGS` (276278-276280 with 1, 5, 10),
  `POLE = 19970`, `SKILL_ADVISED = 225`, `FREE_SLOTS = 4`, `SCHEDULE = { weekday = 1, hour = 14, minute = 0, hours = 2,
  turnIn = 1, dayFrom = 13 }`, `THRESHOLDS`, `WINNER_AFTER = 300`, `GRID = 50` (as built after the review of
  2026-12-11, the helper's tuning, `dayFrom` to `GRID` and `FREE_SLOTS`, lives in `Contest/`; GameData keeps the game's facts).
- **Why**: one place for every number of the contest; the tests read the same table.

## R25. What is not built

Spec 038 (the auction house button); a summary or a history; other players' wins; layer advice; marks for the rare
fish on the map; an opacity slider; a colour-blind mode (§16: the legend and the paleness).
