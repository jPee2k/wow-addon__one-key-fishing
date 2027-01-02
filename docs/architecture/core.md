# Architecture: core

Localization, the core services, saved variables, slash commands and the shared helpers. The module map and the
message list are in `CLAUDE.md`; languages and translation file rules are in [languages.md](../languages.md).

## Layers

WoW addons follow the pattern Ace3 formalized and the large addons use: a core plus feature modules over a message
bus. Here it is layered, one folder per area, so that MVC maps onto it: the model is the data and its rules
(`CatchDB/`, `Catalog/`, the statistics and prices of `Catch/`, the exchange's records and protocol); the
controller is what turns game events and key presses into model changes and game actions (`Fishing/`, catch
detection and auction scans, the transport and the channel, `Core/Commands.lua`); the view is `UI/`; the message
bus `ns.On` / `ns.Fire` is the observer: model and controller announce, the view listens, nothing below knows a
frame.

| Layer | Folders | May use the module tables (`ns.<Name>`) of |
|---|---|---|
| below 0 | `Libs/`: third-party libraries (constitution 1.8.0, spec 038), loaded first, outside the layer rule | (their own globals) |
| 0 Core | `Core/` (Localization, Core, Data, MapPin), `Locales/`, `GameData/` (the game data model, [game-data.md](game-data.md)) | nothing above |
| 1 Game | `Fishing/`, `Catch/`, `Pools/` (spec 040, [pools.md](pools.md)): the game's state and actions | layers 0-1 |
| 2 Data | `CatchDB/`, `Exchange/`, `Catalog/`: the catch data, its exchange and index | layers 0-2 |
| 3 View | `UI/`: every frame | everything |
| above, never released | `Collect/` in the repository root (constitution 1.11.0, spec 045, [collect.md](collect.md)): only in a copy installed with `OKF_COLLECT=1` | everything; no file of the addon names it |

- Entries: `Core/Commands.lua` is the one place a command opens a window (it sees everything); `Core/Debug.lua`
  reads every module but the UI and returns text that `Commands.lua` shows.
- Chat output (`ns.Print`) and the game's popup (`ns.ShowPopup`) stay in Core as infrastructure any layer may use:
  they are not addon frames.
- `npm run check` enforces the rule: what a file defines at the start of a line (`ns.Name = ...`,
  `function ns.Name(`) belongs to its folder's layer, and a file may name only what its layer and the layers below
  define. `CreateFrame` outside `UI/` is allowed only where `tools/addon.mjs` (`FRAMES_OUTSIDE_UI`) lists it: the
  event frame, the secure button and its state handler, the scanning tooltip, the fishing pools' poll frame
  (`Pools/Hover.lua`, spec 040: hidden, shown only in fishing mode).
- Third-party libraries (`Libs/<Library>/`, named with their source, commit and license in `Libs/README.md`): unchanged
  copies from the library's own repository under a license that allows redistribution, never from another addon's
  files, kept byte for byte (`.gitattributes`); loaded first in the TOC, below layer 0, so any layer may use them, and
  outside the layer rule. The addon uses a library only through its public functions, every call that can raise an
  error guarded (`pcall`, or `ns.Safe` where an error belongs in the error log). Today LibStub and LibAHTab-1-0, used
  by `UI/AuctionTab.lua` (the Fish tab) and read by `Core/Debug.lua` (whether the tab was made).
- Lifecycle: a module registers its own `ADDON_LOADED` / `PLAYER_LOGIN` handlers with `ns.RegisterEvent` (no
  `OnInitialize` / `OnEnable` framework); handlers of one event run in TOC order.
- A new feature goes into the module of its area (layer 1 or 2) and `UI/`, joined by messages and module
  functions; a new area adds a folder, its document here and its folder in `tests/`.

## Core/Localization.lua (loaded first)

- `ns.L` is keyed by the English text: the effective translation, then English, then the key.
- The registry `ns.AddTranslation(code, nativeName, fill)`, `ns.GetLanguages()` (menu order),
  `ns.ResolveLanguage(preference, clientLocale)`, `ns.NeedsLanguageHint` (a client without a translation, left on
  `"auto"`, is told once in English that other languages exist; `settings.languageHintShown`) and
  `ns.SetLanguage(code)`.
- `ns.ClientLocale()` (spec 040): the client's locale with the aliases of shipped languages (`enGB` as `enUS`, `ptPT`
  as `ptBR`), for the game's own texts the addon looks up (a fishing pool's name). Runtime only.
- Core resolves the language in `ADDON_LOADED`, the first point where the saved preference (`settings.language`,
  `"auto"` or a code) exists.
- **No `L[...]` lookup may run while the files load** (at file scope, in a table built at load): it would be stuck
  in English. Build such texts at runtime instead; `ns.earlyLookups` and `tests/core/locale_test.lua` catch a
  load-time lookup.

## Locales/

- `Locales/enUS.lua` is the English list. Every `L["..."]` in the code must be listed there and vice versa
  (`npm run check`).
- Use literal keys only (`L["text"]`, never `L[a .. b]`) and keep color codes outside the strings.
- Every other `Locales/<code>.lua` (listed after `enUS.lua`, before `Core/Core.lua`) registers a complete translation
  through `ns.AddTranslation`; `npm test` checks completeness and placeholder order, so a new English text needs
  its nine translations in the same change.
- Not localized on purpose: the debug report, slash commands (names, help descriptions and the `/okf` help
  output), the addon name and the language names (constitution, Principle II).

## Core/Core.lua

- `ns.RegisterEvent` (several handlers per event; `ns.RegisterUnitEvent(event, unit, fn)` for an event the game sends
  for one unit only, the player: `UNIT_AURA`, `UNIT_SPELLCAST_CHANNEL_START` / `STOP` / `UPDATE`,
  `UNIT_SPELLCAST_STOP` / `INTERRUPTED`, `UNIT_INVENTORY_CHANGED` and `PLAYER_FLAGS_CHANGED`, which fire for every unit
  around in a crowd; the two refuse to mix on one event) and the internal message bus `ns.On` / `ns.Fire` (messages in
  `CLAUDE.md`).
- The error log. `ns.Safe(context, fn, ...)` runs `fn` protected and returns `true` and its results, or `false` and
  the error. On a failure it records the error and hands it on to `geterrorhandler()`, from inside the `xpcall`
  handler and with the error stack height set as Blizzard's `CallErrorHandler` does, so BugSack and the
  `scriptErrors` popup show it with the failing code's stack. The event dispatcher
  (context: the event), `ns.Fire` (the message) and the slash dispatcher (`/okf <command>`) run every handler
  through it, so one failing handler no longer keeps the others from the same event, message or command. A caller of
  `ns.Fire` no longer sees a listener's error. Nothing else is wrapped. `ns.GetErrors()` returns the log: at most 30
  entries ordered by last occurrence, a repeat of the same context and message counted into its entry. Before
  `ADDON_LOADED` the log lives in memory; the load drops saved entries of another addon version and adds the ones in
  memory (specs/006-error-log). The log is searched for the entry before a stack is taken: a repeat keeps its entry's
  stack and costs no `debugstack` (spec 044). `ns.ErrorsVersion()` moves with every change of the log (the problem
  report is built again only then).
- Blocked actions in the same log (specs/029-blocked-actions): `ADDON_ACTION_FORBIDDEN` and `ADDON_ACTION_BLOCKED`
  naming OneKeyFishing (context the event, message the refused function) and every call of the game's
  `DisplayInterfaceActionBlockedMessage` through a `hooksecurefunc` (context `INTERFACE_ACTION_BLOCKED`, message the
  first stack line inside the addon's folder when the addon is the closest one on the stack, the stack's first 10
  lines kept; a block whose closest addon is another, or with none, is not kept). An entry starts with a state line: in a fight or not, and the addon's last
  menu with its age (`ns.NoteMenu(name)`: `ns.OpenMenu` in `UI/Widgets.lua` notes every
  menu it opens, named by its caller). The events' entries add the addon's place on the stack to the state line ("addon line", searched past the 10 lines kept) and keep the stack they came with, its first 10 lines
  after the addon's own event dispatch (the game fires them inside the refused call, so the stack holds its
  callers: seen in game 2026-11-26). A hook entry means the addon's code was the closest on the way to the block,
  not that it caused it: the game may blame another addon's taint. `ns.AddonStackLine(stack)` (spec 041) is that rule
  read only: the place of the first stack line in an addon's folder when it is this addon's, else nil; the problem
  report (`CatchDB/Report.lua`) reads the log and takes an entry with it, or a block the game named the addon for.
  `ns.RecordEntry(context, message, stack)` adds an
  entry without an error: nothing goes to the game's error handler. The report's last section is "Errors and blocked
  actions". A repeat counts into its entry and its state replaces the entry's (the latest fight and menu), also
  for a block recorded before the saved variables load: `AttachErrorLog` gives the saved entry its newer stack for
  every entry `ns.RecordEntry` recorded this session (`latestStack`, by context and message, spec 031), while a Lua
  error keeps its first stack, also one under an event's name. A refused
  protected call may give two entries (the event and the hook, when Blizzard's handler shows the message).
- Helpers: `ns.ShowPopup` (two-button popups; the default buttons are the addon's `L["Yes"]` / `L["No"]`, never
  the client's `YES` / `NO`), `ns.Print` (a chat line with the addon prefix). The frame helpers (`ns.CreateButton`,
  `ns.CreateText`, `ns.ShowItemTooltip`, `ns.OpenRadioMenu`, `ns.KeyText`) are the view's, in
  `UI/Widgets.lua` ([ui.md](ui.md)); `ns.ItemDisplay(itemID)` (an item's link, else its name, else `"item:<id>"`, and
  its icon) is in `Core/Data.lua`: the Extravaganza's notices use it too (spec 025).
- The slash command dispatcher and help (`/okf` and `/onekeyfishing`; the commands themselves are in
  Commands.lua), `ns.version` from the TOC, and binding labels.
- `ns.FormatDecimal(value, digits)`: the client's `DECIMAL_SEPERATOR`, the same as gold amounts.
- `ns.TallGlyphs()`: the addon is in Korean or Chinese on a client in another language. The minimap and Language
  tooltips then do not wrap and end with a blank line, because the game measures the lines with the client's
  shorter font; the other tooltips do not use it yet (spec 007 research R9).

## Core/MapPin.lua

The game's own map pin (user waypoint) with its tracking (the minimap's arrow), set on the player's click. Every pin of the addon
goes through it: `Fishing/Skill.lua` (the next rank) and the catch catalog (`Catalog.Spots`, `UI/CatalogTab.lua`).
In Core because both use it; it makes no frame, and its toasts are the UI's (`MAP_PIN_SET`, `UI/Toast.lua`).

- `MapPin.Target(maps, x, y)`: the first candidate map the client knows and allows pins on (V30); else, when the
  first candidate (the point's own map) is a Micro map (a cave, a building), the same place on its zone's map through
  the world position (V33); none without the waypoint API, under the game rule that turns pins off, or in instances.
- `MapPin.Set(target, placeName, auto)`: the game's pin, its tracking, `charDB.pin`, a popup before replacing a pin
  the player set (none for the addon's own pin or a pin already at the place). `auto` true (spec 025: the
  Extravaganza helper's pin on Riggle at 40; the same popup over the player's own pin) fires `MAP_PIN_SET(name, true)`
  (`MAP_PIN_SET(nil, true)` when the game refused it), for which the toast stays silent. It never opens the world map: a map
  opened from addon code is tainted for a later fight (spec 009, R14). The arrow on screen depends on the game's
  hidden navigation setting, which the addon leaves alone (V31).
- `MapPin.Link(target, text)`: a chat map link (`worldmap:`), which the game handles itself.

### Background work: ns.Work

The one place where the addon spends frame time on work nobody waits for
([specs/044-performance](../../specs/044-performance/contracts/background-work.md)). It names no module.

- `Work.Run(name, step)` makes the job `name` active; `step()` does one small chunk and returns true while more is left;
  a `Run` of an active job replaces its step. `Work.IsActive(name)`, `Work.Finish(name)` (the rest at once, for a reader
  that needs the result now), `Work.Numbers(name)` (runs, chunks, ms), `Work.Describe()` (the report's lines).
- One `C_Timer.After(0)` chain, alive only while a job is active. In a frame the active jobs take turns, chunk by chunk,
  until `Work.FRAME_MS` (3 ms by `debugprofilestop`) are spent, at least one chunk; without the clock one chunk of each.
  So jobs due together share one limit and never add up.
- A chunk runs through `ns.Safe(name, step)`: an error ends its job only.
- A job aims at about 1 ms a chunk, holds no budget and no `C_Timer.After(0)` of its own, touches no frame and nothing
  protected. "In progress" is `Work.IsActive(name)`, never a flag only the last chunk clears, so an error leaves no
  module waiting. A chunk that cannot be cut (the making of one map's list from its
  sum) shows as its job's longest.
- Not jobs: a defer to the next frame, and the two pacers of requests to the game (the catalog's item names, the
  receipt's item data), which count requests, not time.

| Job | Module | One chunk |
|---|---|---|
| `seed check` | `Exchange/ShareGame.lua`, `Share.lua` | 4 links of a stored record's chain |
| `merge` | `Exchange/ShareProtocol.lua` (through `env.work`) | a record's decode and check, 4 links, or its store |
| `import`, `export` | `Exchange/ShareTransfer.lua` (through `env.work`) | one record, 4 links, or 16 KB of the checksum |
| `others index` | `CatchDB/Index.lua` | 25 stored records |
| `pool knowledge` | `CatchDB/Pools.lua` | 10 stored records |
| `marks`, `proof gap` | `CatchDB/CatchDB.lua` | 4 links of the own chain |
| `areas` | `CatchDB/CatchDB.lua` | 2,000 area IDs |
| `catalog`, `catalog 2` | `Catalog/Catalog.lua` | one map's view; of a large map about 30 of its cells, then its view |
| `best places` | `Catalog/BestPlaces.lua` | one map of a ranking |

The dispatcher also keeps the longest dispatch of one game event to all its handlers (two clock reads an event), the
last line of `Work.Describe()`: it names what no job's chunk shows, such as a catch or a login handler.

### Saved variables

`Migrate` runs `MIGRATIONS` up to `DB_SCHEMA` (1, no migration yet), then `ApplyDefaults` fills missing keys
without overwriting. Bump `DB_SCHEMA` and add a migration whenever a saved field is renamed, moved or reshaped; a
new field only needs a default.

`OneKeyFishingDB` (account-wide):

| Field | Holds | Written by |
|---|---|---|
| `settings` | the Features checkboxes (`autoLoot`, `bobberIcon`, `exitOnCombat`, `gear`, `lure`, `openContainers`, `indicator`, `lockIndicator`, `sessionTimer`, `compactWithMode`, `pauseOnAFK`, `camera`, `minimapButton`, `tooltipChances`), `gearAltClick` (spec 039, the "Fishing gear" page's checkbox: Alt+Click on items changes the fishing gear, on by default; `UI/ItemHooks.lua`, `UI/Minimap.lua` and the page read it), the "Notifications" page (spec 034): `toasts` (the catch line), `missToasts` ("Nothing caught", off by default: the game shows "No fish are hooked." itself), `trophyToasts` (a new trophy), `skillCapWarning`, `campBonusWarning` (spec 020: the camp bonus notices of Fishing/Camp.lua), `luremasterWarning` (spec 028: the notice of Fishing/Luremaster.lua), these on by default, `auctionPrices` and `auctionatorPrices` (spec 019, the "Auction prices" page: auction prices for the catch value, and taking them from Auctionator; both on by default, switched only through `Prices.SetAuctionPrices` / `Prices.SetAuctionator`), `auctionTab` (spec 038, the same page: the Fish tab on the auction house, on by default; `UI/AuctionTab.lua`, the page's `Sync` and `Core/Debug.lua` read it; the first design's `auctionButton`, never released, is left unread), `cameraDistance`, `language` (`"auto"` or a code), `languageHintShown` (the one-time hint for clients without a translation was shown; Core.lua), `shareDB` and `shareChannel` (switched only through `Share.SetEnabled` / `Channel.SetEnabled`), the "Sound effects" page (spec 013): `fishingSounds` (only through `Sound.SetEnabled`), `soundVolume` (0-100, step 10), `backgroundSound`, `splashFocus` (Mode.lua CVar rows), `warningSound` (spec 034: the game's warning sound with a red notice, off by default, only through `Sound.SetWarningEnabled`), `hiddenKinds` (spec 014: the item kinds hidden in the catch lists, only through `Catalog.SetKindShown`), `catalogSort` (spec 017: the order of the catalog's list, `"name"`, `"price"` or `"chance"`, only through `Catalog.SetSort`), `compactWithMode` (spec 036: fishing mode opens the statistics window folded, on by default), `bestCatchesOrder` (`"quality"`, `"price"` or `"rarity"`) and `bestCatchesBucket` (`"total"` or `"session"`) (spec 036: the Best catches list's choices, only through `BestCatches.SetOrder` / `SetBucket`), the "Extravaganza" page (spec 025, all on by default): `contestHelper` (the main switch), `contestBefore`, `contestDuring`, `contestIndicator`, `contestCompact`, `contestPin`, `contestAreas`, and `contestAreasWhen` (`"day"` by default or `"always"`) | UI/Settings.lua; also Core.lua (`languageHintShown`), Fishing/Camera.lua (`cameraDistance`), Exchange/ShareGame.lua (`shareDB`), Exchange/Channel.lua (`shareChannel`), Fishing/Sound.lua (`fishingSounds`, `soundVolume`, `warningSound`), Catalog/Catalog.lua (`hiddenKinds`, the kind menu of UI/CatchHere.lua; `catalogSort`, the Sort menu of UI/CatalogTab.lua), Catalog/BestCatches.lua (`bestCatchesOrder`, `bestCatchesBucket`), UI/StatsFrame.lua (`compactWithMode`), Catch/Prices.lua (`auctionPrices`, `auctionatorPrices`), UI/ContestSettings.lua (`contest*`, spec 025), UI/Settings.lua (`poolNotices` on the "Notifications" page, `poolMap` on the main page, spec 040) |
| `shareNotice`, `shareNoticeChannel` | the one-time popup about the exchange was closed; the one that names the public channel was closed | Exchange/ShareGame.lua |
| `prices` | itemID -> `{ price, quantity, lots, time }` from auction scans | Auction.lua |
| `priceScans` | itemID -> `time()` of the last answered auction search, with a price or not on sale (spec 018: fresh prices) | Auction.lua |
| `priceRule` | the rule the saved `prices` were computed by (2 since 1.3.2: an item row's `buyoutAmount` is one piece's price); a lower or missing value drops `prices` and `priceScans` once at login | Auction.lua |
| `scanGuard` | `{ version, items }`: the items the auction house did not answer for, itemID -> `"own"`, `"bundled"` or `"shared"`; emptied when the addon runs as another version (spec 018) | Auction.lua |
| `fishedItems` | itemID -> true for everything ever looted from fishing | Fishing/Bags.lua |
| `minimapAngle`, `indicatorPos` | the positions of the minimap button and the indicator | UI/Minimap.lua, UI/Indicator.lua |
| `collect` | collection mode (spec 045, [collect.md](collect.md)); only a copy installed with it writes the field, the addon neither reads nor changes it | Collect/Mode.lua, Collect/Reminder.lua |
| `toastPos` | the toasts' place (spec 034): `{ point, relativePoint, x, y }` on `UIParent`, nil (or a value of another shape) for the default `TOP` at `TOP 0 -220`; written by a drop in the placement mode, cleared by "Reset" | UI/Toast.lua |
| `contest` | spec 025: `{ [realm] = { id, shown = { [notice] = true } } }`, the Extravaganza's notices given or dropped for the contest `id` (its scheduled start in the realm's wall time), per realm (realms in other time zones hold the same Sunday's contest at other hours, and may be on another week's); replaced when the contest changes ([contest.md](contest.md)) | Contest/Notices.lua through `Contest.private.State` |
| `pools` | spec 040 ([pools.md](pools.md)): `names[locale][folded name]` (the names this client learned or is learning: `{ name, ids, v, last, learned, other, spots }`), `points[uiMapID]` (the own pool points: `{ x, y, mask, n, known }`) | Pools/Knowledge.lua, Pools/Hover.lua |
| `errors` | the error log: `{ context, message, stack, version, first, last, count }`, at most 30, ordered by last occurrence | Core.lua |
| `statsTab` | the last open tab of the statistics window (`"stats"`, `"here"`, `"catalog"`, `"best"`) | UI/StatsFrame.lua |
| `statsFolded`, `statsPos` | the statistics window's compact view (spec 036): the player's fold (false by default; fishing mode's fold is not saved) and its place, `{ "TOPLEFT", "BOTTOMLEFT", left, top }` on `UIParent` (nil, or a value of another shape, for the default place) | UI/StatsFrame.lua |
| `shared` | the catch database ([catch-db.md](catch-db.md)): `myID` (8 random base32 characters, never in the debug report), `mine` (place key -> cell, this account's catches, never reset; a cell may carry `q`, its camp bonus parts by mask, spec 020), `records` (the own record under `myID`, frozen own records under `"<myID>@<epoch>"`, other players' records under `"<id>@<epoch>"` with `seen`), `chain` (the version chain's secret and marks, never sent), `imported` (`"<id>@<epoch>"` -> `true`: the units an import brought or confirmed, which count with sharing off; dropped with their record by `Store.CleanUp`; spec 027), `checked` (`"<id>@<epoch>"` -> `"<seq>:<proof>:<seed's seq>:<seed's proof>"`: the stored version whose chain was walked down to the seed's proof, so no later login walks it again; written only by the store of `Share.lua`, dropped with its record, never sent; spec 044, [exchange.md](exchange.md)) | CatchDB.lua, Share.lua, ShareTransfer.lua |

`OneKeyFishingCharDB` (per character):

| Field | Holds | Written by |
|---|---|---|
| `gear` | `pole` (the chosen pole, nil = the best in the bags) and `items` (extra fishing item IDs) | Gear.lua |
| `gearSwap`, the CVar and camera snapshots, `resumeMode` | what fishing mode changed, stored *before* the change so that exit, logout, `/reload` and crashes restore it ([fishing-mode.md](fishing-mode.md)) | Mode.lua, Gear.lua, Camera.lua |
| `resumeOwned` | CVar name -> true: the live rows ("Sound effects") the player changed by hand while fishing, from the logout of a `/reload` to the resume, so the resumed mode leaves them alone (spec 015); nil otherwise | Mode.lua |
| `farCamera` | spec 025, per character like the game's camera settings: `{ before, set }`, the player's `cameraDistanceMaxZoomFactor` and the addon's as the game read it back (strings), kept by the Extravaganza guide's "Farther camera"; "Default camera" puts `before` back only while the CVar still holds `set`, and clears it; nil when none is kept | UI/ContestWindow.lua |
| `savedCameraZoom` | the zoom before fishing mode; survives a `/reload`, dropped on a real login | Camera.lua |
| `stats`, `countedCast` | the statistics buckets (`session`, `total`, `zones[key]`; since spec 020 also `bonusCasts` and `bonusCatches`, since spec 028 `talentProcs` and `talentItems`, since spec 032 `cut`, since spec 035 `worth`, `worthItems` and `talentWorth`, the recorded value in copper, and `unpriced` / `unpricedTalent` while the snapshot is pending; read as 0 or empty when missing) and the cast running across a `/reload` | Stats.lua, Receipt.lua (the recorded value) |
| `receipt` | spec 035: `snapshot` (nil, `"pending"`, `"none"` or the time the catches made before the receipt were valued), `open` (the groups of catches whose value may still change once: `{ i, z, d, s, n, v, tn, tv, t, a, p, u }`), `missing` (the item IDs whose old pieces wait for their data (they read at today's prices and are valued when it comes)) | Catch/Receipt.lua; reset by `Stats.ResetAll` |
| `session` | the current fishing session (its counts and times; `skillStart`, the Fishing rank it began with, read by Fishing/Skill.lua) | Catch/Stats.lua, Fishing/Skill.lua (`skillStart`) |
| `bestPlaces` | `{ safe, continent }`: the best places' Safe for me (true by default) and continent (`"all"`, `"kalimdor"`, `"eastern"`), spec 024; written only by `BestPlaces.SetSafe` / `SetContinent` | Catalog/BestPlaces.lua |
| `contest` | spec 025: `{ id, pinned, pinOwed, reached, fished, winners, won, titleUntil }`: the pin on Riggle done (or owed from a fight), the 40 toast given, the seconds fished in this contest, the winners heard, the win, the title's end (carried to the next contest while ahead) ([contest.md](contest.md)) | Contest/Progress.lua, Contest/Notices.lua |
| `pin` | `{ mapID, x, y }` of the map pin as the addon last set it (nil by default), to tell it from a pin the player set | Core/MapPin.lua |
| `channelSession` | the hidden channel's state across a `/reload` (joined by the addon, left by hand, locks, `generalOwed`: the comparison of its number with General's is still owed, `known`: the channel names and numbers that are not new to the repair of the numbers, spec 022) | Channel.lua |

## Core/Commands.lua (loaded last)

`ns.COMMANDS`: every slash command in one place, sorted by name, with its English description and a `run`
function that calls the module at runtime (constitution, Principles II and VI). Modules register no commands; the
names, descriptions and `/okf` help are English on every client. `sound` opens the "Sound effects" page (`SettingsUI.OpenSounds`). `event` (spec 025) prints `Contest.StatusLine()` and opens the Extravaganza window (`ContestWindow.Open`), with the helper's main switch off too. `best` opens the best places (`StatsFrame.OpenBest`, spec 024). `catalog` passes the rest of the line through
`Catalog.CommandArg` (an item link becomes its ID) to `StatsFrame.OpenCatalog`. Every command is documented in the
player manual `OneKeyFishing/README.md` (`npm run check`), except a temporary one whose declaration carries a
`VERIFY` marker.

## Core/Data.lua

Shared helpers; the game data they read is in `GameData/` ([game-data.md](game-data.md)):

- Fishing: `ns.IsFishingSpell`, `ns.GetFishingSpellID` (the highest rank learned, from `GameData.FishingSpells`),
  `ns.IsPlayerDead()` (dead or a ghost, when the game refuses an equip; a hunter's Feign Death is not death; spec 033),
  `ns.CreatureID(guid)` (the NPC ID of a creature GUID, nil for another or a secret one; spec 025),
  `ns.GameObjectID(guid)` (the object ID of a game object GUID; Forever scrambles the spawn part; nil for a secret
  value) and `ns.IsBobberTargeted()` -> `targeted, known` (the soft interact target is `GameData.Bobber`; in an
  instance its GUID is a secret value, so the answer is `false, false`: unknown, spec 012).
- Secrets: `ns.IsSecret(value)` (`issecretvalue`, false when the game has none): a value the game hides from addon
  code (an instance, a fight) cannot be compared, split or printed. `ns.AurasRestricted()` (spec 025, moved from
  `Fishing/Camp.lua`): true in a fight (the lockdown or the player's combat flag) or while the game makes auras
  secret, when `C_UnitAuras.GetPlayerAuraBySpellID` answers nothing for an aura that is up; the camp bonus and the
  Extravaganza's title read auras only when it is false.
- Bags: `ns.ForEachBagItem`, the shared bag iterator, and `ns.ForEachBagItemByID(test, fn)` (spec 044): the same for
  the items whose ID passes `test(itemID)`, read by `C_Container.GetContainerItemID`; the others cost no info table.
- Names: `ns.PlayerName()` (the own name, `GetUnitName("player", true)`: "First Last" on Forever) and
  `ns.SameCharacter(a, b)` (the same character with or without the own realm suffix; another realm is somebody else);
  names are kept as the game gives them; `ns.CountKeys(tbl)`; `ns.ItemDisplay(itemID)`; `ns.MapAndParents(mapID)` (the map and its parents, the one parent walk: the best places, the
  Extravaganza's zone); `ns.Percent(value)` (a share as a percent, spec 020
  research R9: a whole number from 9.95 % up, "37%"; one decimal from 0.995 %, "3.4%"; two decimals from 0.005 %,
  "0.47%"; "<0.01%" below; "0%" only for 0; the bounds are the rounding edges, so "10.0%" and "1.00%" never appear;
  a point in every language); `ns.FormatCount(value)` (a count with one decimal, the "Per catch" column, spec 020
  decision 27: rounded to tenths, written whole when the rounded value is whole, "1" for 1 and 1.04, else with
  `ns.FormatDecimal(value, 1)`, the client's separator: "1.3", "1,5"); `ns.ColoredText(text, r, g, b)` (the text
  wrapped in the colour's code, `|cffrrggbb...|r`, spec 020 decision 34: a coloured tooltip line carries its colour
  this way too, since the game or another addon may reset the line colours; it wraps a translated text, never part
  of an `L[...]` string); `ns.ItemIDFromLink(text)` (the item ID in an item link).
- Text: `ns.FoldCase(text)` (lower case for ASCII, Latin-1 Supplement and Cyrillic by UTF-8 byte patterns, the same
  in 5.1 and 5.3), `ns.SearchKey(text)` (folds after the game's `CaseAccentInsensitiveParse` when present) and
  `ns.CompareText(a, b)` (`strcmputf8i` when present, else the search keys): the catalog's search and order, and
  the subzone match.
- The catch database: `ns.BASE32`, `ns.Base32(value, width)` and `ns.RandomBase32(length)` (IDs, tags and hashes);
  `ns.CountRecent(counts, now, weight, minutes)` (the per-minute rolling sum behind Comm's budget, Share's
  per-sender limits, the channel's population estimate and the part flood count); `ns.SHA256(message)` (FIPS 180-4
  through the game's `bit` library, each result taken modulo 2^32, so it is the same on 5.1 and in the 5.3 tests),
  `ns.HexToBase32(hex, count)` and `ns.ProofStep(link)` (the first 80 bits of the SHA-256 of a link as 16 base32
  characters): one step down a version chain ([catch-db.md](catch-db.md)). The tests swap a fast stand-in for
  `ns.ProofStep` unless `real_proof` is set.
- The problem report's text rules (spec 041, research R4): `ns.ReportText(text, maxBytes)` cleans a context or a message
  (every byte outside printable ASCII to `?`; a path in the addon's own folder to its path there, any other
  `<path>.lua`, any file of another addon's folder, a drive or network path and a path with `..` to `?`; a quoted value
  that is not an identifier masked through the last quote of the text, an unclosed quote masking the rest; spaces folded;
  cut, the cut cleaned once more), idempotent and linear in the text;
  `ns.ReportStackLine(line)` gives `<path>.lua:<n>` of a stack line of the addon's own folder whose path starts the
  line (also in the modern client's `[<path>.lua]:<n>`), else nil. Pure functions; `CatchDB/Report.lua` builds with them, `Share.CleanReport` cleans received reports
  with them, and `tools/harvest.mjs` mirrors them (V131, accepted: the paths the game writes into the error log).
- `ns.ItemKind(itemID)` (spec 028): the kind of an item, `GameData.ItemKinds`' list by ID, then the client's class
  numbers, else `"other"`; in layer 0 so the game layer's sort of a catch (`Fishing/Luremaster.lua`) uses it, and
  `Catalog.ItemKind` calls it.

## Core/Debug.lua

Builds the `/okf debug` report (English, not localized): versions and locale, the language setting, the mode state
and keys, the Fishing spell and skill, "Casts" (`Catch.Describe()`, spec 032: the last 5 judged casts, catch, miss or
cut short, the stop against the channel's end, a fish line), "Camp bonus" (`Camp.Describe()`, spec 020: each bonus's aura and state,
whether aura reads are restricted, the last cast's mask, the setting), "Luremaster" (`Luremaster.Describe()` and
`CatchDB.DescribeTalentData()`, spec 028: the rank and its source, the deprecation CVar, the pole's enchant, the last
sorted catches, the setting, the own talent part), gear, lures, pending restore, fished items,
settings, the catch database (`CatchDB.Describe()`, never the anonymous ID; its "bonus parts here" line gives the
own parts of the current place, `CatchDB.DescribeBonusParts`), the auction prices (`Prices.Describe()`, spec 019: the source in use, both switches, Auctionator's two functions present or missing, a failed call, the own catches by the source of their price, the oldest Auctionator price), "Catch value" (`Stats.DescribeReceipt()`, spec 035: the snapshot of the catches made before the receipt, the items whose old pieces wait for their data, the open catches and the unknown items among them), the auction scan (`Auction.Describe()`: the state, the last scan's
counts, the list's groups, the remembered items, the coverage of the last result; then spec 038's "auction tab: on" /
"off" / "hidden (Auctionator)", with ", made" once LibAHTab made the Fish tab this session, read from the settings,
`Prices` and the library, not from `UI/AuctionTab.lua`), the shared database (`Share.Describe()`, `Channel.Describe()`, no
names) and the catch catalog (`Catalog.Describe()`: the state of each index, its maps and items, the build times
and the name queue, never an item name), "Contest" (`Contest.Describe()`, spec 025: the clock, the contest's epochs
and their source, the phase, the calendar's last answer, the saved state, the Tastyfish in the bags,
the contest map's size; "not loaded" before a game restart after the update), "Fishing pools" (`Pools.Describe()`,
spec 040: the hover and the sticky pool, the last judgments, the names of the client's locale, the current map's spots
by state and source, the own points, how many unknown names were under the mouse this session; "not loaded" before a game
restart), "Seed items without a kind" (the bundled seed's items that
`GameData/ItemKinds.lua` does not list, by ID with name and class, an unloaded one asked for; "none" in a release, a
dev build after a harvest lists them), "Background work" (`ns.Work.Describe()`, spec 044: each job's runs, chunks and
ms, the frames one chunk alone took over the limit, the longest event), the sections other files added through `Debug.AddSection(title, fn)` (spec 027, an
extension point: `fn(add)` writes lines like the report's own sections, an error becomes a `!! failed` line), then
"Errors and blocked actions" (the error log with the blocked actions of spec 029, the newest first: count, context, times, version, message and stack). `Debug.Report()` returns the window title and the text; `/okf debug`
(`Commands.lua`) shows them in the copy window.
