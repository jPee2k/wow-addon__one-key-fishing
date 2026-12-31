# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository. It holds the
rules that always apply and maps to the details; read the linked document before working in its area.

## Project

OneKeyFishing is a World of Warcraft addon for **WoW Forever** (Interface `16001`, build 1.60.1,
`WOW_PROJECT_ID = 18`), published under the MIT license. The Forever client runs the modern (Mainline) API, not
the Classic one. The addon lives in `OneKeyFishing/` (exactly what goes into `Interface/AddOns`, the player manual
`README.md` included); `tools/`, `tests/`, `docs/`, `specs/` and project files stay in the repository root, and so does
`Collect/` (collection mode, spec 045), addon code that no release holds. Paths
such as `Core/Core.lua` or `Locales/enUS.lua` are inside `OneKeyFishing/`, which holds one folder per area
(layout in [docs/development.md](docs/development.md)).

## Hard rules

- **Blizzard's UI Add-On Policy.** Every game action (cast, hook, use item) happens on a real key press through
  secure buttons and override bindings. No automatic reaction to the bobber splash, no external tools. Fishing
  mode's gear swap starts and ends on a key press (or by constitution III: a fight, a death, a logout, the resume
  after a `/reload`, a login) and may finish after the game's answer (or the end of the wait for it), a cast, a fight,
  a revival or a login; nothing else starts one. In a fight the weapons come back only on the player's press of the
  toggle key, through the addon's secure button (the game's own equip command); the addon never ends a cast itself.
- **By ID, never by name.** The game client can run in any language, so game data is matched by ID. Exception
  (constitution 1.10.0): a world object the game gives no ID for (a fishing pool) may be recognised by its localized
  name, turned at once into its ID through a name table.
- **English is the development language.** Code, identifiers, comments, documentation (`README.md`, `docs/`,
  `specs/`, `CHANGELOG.md`, this file), commit messages, branch names and pull requests are in English, whatever
  language the conversation with the author is in. Exceptions: the translations (`Locales/<code>.lua`) and
  language names written in their own language. `npm run check` rejects Cyrillic in the Markdown files (except
  the language name).
- **Every visible text goes through `ns.L`** with a literal English key listed in `Locales/enUS.lua`; color codes
  stay outside the strings; a new text needs its nine translations in the same change; **no `L[...]` lookup while
  the files load** (it would be stuck in English). Not localized: the debug report, slash commands and their
  help, the addon name, language names. Details: [docs/architecture/core.md](docs/architecture/core.md),
  [docs/languages.md](docs/languages.md).
- **Claude cannot run the game.** In-game testing is always handed to the user with a checklist
  (`docs/checklists/`, template and order in its `README.md`). A chat command given to the author (`/run`,
  `/dump`) is at most 255 characters, the chat line's limit (a longer one is cut and fails): count it with a tool
  before giving it, and split a longer one into several. Code built on an assumption only the game can
  confirm carries `-- VERIFY(<id>): <what>`, explained in the feature's `verification.md` (features 001 to 006,
  008, 009, 013, 016, 018, 019, 020, 022, 024, 025, 026, 027, 028, 029, 030, 031, 032, 033, 034, 035, 036, 037, 038, 039, 040, 041 and 044 have one); a marker is removed only after the author confirms the behaviour in game, or when the
  author accepts the assumption without a check (its `verification.md` row then says "Accepted" and what happens
  if it is wrong). A marker whose code is removed is withdrawn: its `verification.md` row says "Withdrawn" and why
  (V116 and V117 of spec 038).

## Documents

| Area | Documents |
|---|---|
| Players | `OneKeyFishing/README.md` (the player manual, shipped in the package), `CHANGELOG.md` |
| Repository | `README.md` (layout, tools, docs map), [docs/README.md](docs/README.md) (the index of `docs/`) |
| Development | `README.md` (the repository: layout, tools, docs map), [docs/development.md](docs/development.md) (tools, tests, packaging, definition of done), [docs/forever-api.md](docs/forever-api.md) (API facts, how to check a call, open questions), [docs/fishing-investigation.md](docs/fishing-investigation.md) (how fishing works in Forever beyond the API: the camp features and their fishing auras, what changes a catch, items, profit, the in-game checks still open), `docs/architecture/` (modules in detail, below), [docs/languages.md](docs/languages.md), [docs/tech-debt.md](docs/tech-debt.md) (known issues grouped into fix batches; remove an item once it is fixed with a test) |
| Rules | `.specify/memory/constitution.md` (principles; this file must stay consistent with it) |
| Releases and plans | [docs/publishing.md](docs/publishing.md) (branches, release steps, policy checklist), [docs/release-plan.md](docs/release-plan.md) (the accepted assumptions and checklist steps left after 1.2.0 and 1.3.0, to check after the release), [docs/ROADMAP.md](docs/ROADMAP.md) (not built yet) |
| Features | `specs/<nnn>-<name>/` (spec, plan, research, data model, contracts, tasks, `verification.md`, `quickstart.md` for what the tests prove), `docs/checklists/` (in-game checklists: `fishing-mode.md`, `interface-language.md`, `spike.md`, one per part of the catch database; `README.md` there has the template and the order) |
| History | `docs/history/` (finished plans: `mvp-plan.md` with the API spike results, `publishing-plan.md` for 1.0.0, `shared-db-plan.md`, the design of the shared catch database; `sounds-plan.md`, how addon sound works in WoW Forever; `auction-plan.md`, the auction scan and Auctionator prices of specs 018 and 019: measurements, rules, decisions) |

## Workflow

- **Definition of done.** A change a player can see or use updates `CHANGELOG.md` under `[Unreleased]` and the
  manual `OneKeyFishing/README.md` in the same commit (`npm run check` fails when a slash command is missing from
  the manual; fixes of an unreleased feature need no changelog line). A new message, module or saved field updates
  this file and its `docs/architecture/` page; a finished feature leaves `docs/ROADMAP.md`.
- `npm run check` after every change (Node.js 18+, `npm install` once). The full `npm test` runs once, when the
  feature or change is done: after the final review round and its fixes, and it must pass before every commit. In
  between, run only the test files a change added or edited, or that failed (`npm test -- <filter>`), never the whole
  suite; one test run at a time, never beside another run or a review agent, and a review does not run the full
  suite; a commit of documentation only (`*.md` and nothing else) runs `npm run check` (the documentation's checks)
  and no test (constitution Principle V). A new WoW API global goes
  into `.luacheckrc` `read_globals`. Add or extend a test when changing logic that can run without the game; a new
  test file goes into the folder of its area under `tests/` (one per architecture document, layout and naming in
  [docs/development.md](docs/development.md)).
  Tests run in fengari (Lua 5.3), the game is 5.1: keep the addon free of 5.1/5.3 differences.
- `npm run dev` (package the working folder), `npm run build` (package the last commit; refuses uncommitted
  changes and `VERIFY` markers; `npm run build -- --force`, or a release tag whose message says `--force`, ships
  open markers with a warning, the author's choice only), `npm run link` / `unlink`, `npm run install-addon` (with `OKF_COLLECT=1` in `.env` it adds
  collection mode to the installed copy, never to `dist/`), `npm run harvest` (the
  bundled seed and its contest map), `npm run textures` (the textures of `Media/Textures/`, spec 025), `npm run sounds` (the volume steps of the sound files, needs ffmpeg). Details:
  [docs/development.md](docs/development.md).
- A new file or a TOC change needs a game restart, not just `/reload`.
- Addon Lua and XML must not contain packager keywords (`@project-version@`, `--@debug@` blocks).
- Branches: a feature is built on its own branch (`NNN-<feature>`) off `develop` and merged back when its release
  is due ([docs/release-plan.md](docs/release-plan.md)); `main` holds released code and changes only by merging
  `develop`. Never push directly to `main`. Releases: [docs/publishing.md](docs/publishing.md).
- In game: `/okf` lists commands; `/okf debug` shows the state report used in bug reports; `/okf share` shows the
  state of the catch exchange.

## Architecture

All files share the addon namespace (`local _, ns = ...`). Load order is the TOC order (the table below follows
it); a module may only call another module at runtime, not at file load time, unless it comes earlier in the TOC.

The code is **a core plus feature modules over a message bus**, in layers; the addon folder has one subfolder per
area, the same areas as `docs/architecture/` and `tests/`. The layers, the rule and how MVC maps onto them are in
[core.md](docs/architecture/core.md), "Layers":

| Layer | Folders | May use the module tables (`ns.<Name>`) of |
|---|---|---|
| below 0 | `Libs/`: third-party libraries (LibStub, LibAHTab), loaded first, outside the layer rule | their own globals only |
| 0 Core | `Core/`, `Locales/`, `GameData/` | nothing above: no module of an area |
| 1 Game | `Fishing/`, `Catch/`, `Pools/` | layers 0-1 |
| 2 Data | `CatchDB/`, `Exchange/`, `Catalog/`, `Contest/` | layers 0-2 |
| 3 View | `UI/` | everything |

`Core/Commands.lua` is the entry that may open a window; `Core/Debug.lua` reads every module but the UI.
`Collect/` (constitution 1.11.0, spec 045) is above every layer: it may use everything, make frames and add its command to
`ns.COMMANDS`, and no file of the addon names it (`npm run check`). A feature for players is never built that way.
`npm run check` enforces the rule and allows `CreateFrame` outside `UI/` only where `tools/addon.mjs` lists it.
**Every new feature is built inside this architecture**: its data and rules in a module of layer 1 or 2 (a new
folder only for a new area, with its document in `docs/architecture/` and its folder in `tests/`), its frames in
`UI/`, the two joined by messages and module functions, never by a lower layer naming a frame; its commands in
`Core/Commands.lua`.

| Module | Job | Details |
|---|---|---|
| `Libs/LibStub/LibStub.lua`, `Libs/LibAHTab/LibAHTab.lua` (first) | third-party, unchanged (`Libs/README.md`): LibAHTab adds the auction house's Fish tab without the game's tab functions (spec 038) | [core.md](docs/architecture/core.md) |
| `Core/Localization.lua` (after `Libs/`) | `ns.L`, the translation registry, language resolution | [core.md](docs/architecture/core.md) |
| `Locales/*.lua` | `enUS.lua` (the keys), then one complete translation per language, before `Core/Core.lua` | [core.md](docs/architecture/core.md) |
| `GameData/*.lua` (`FishingSpells`, `FishingRanks`, `NpcNames`, `Bobber`, `Lures`, `LureEnchants`, `LureHats`, `Luremaster`, `CampBonuses`, `FishedQuestItems`, `FishedContainers`, `AuctionUnanswered`, `ItemKinds`, `FishingPoles`, `EquipSlots`, `Icons`, `SoundKits`, `Continents`, `ZoneLevels`, `ZoneFactions`, `TownFactions`, `Extravaganza`, `Pools`, `PoolNames`, `PoolSpots`) | the game data model `ns.GameData`, one file per entity, data only, before `Core/Core.lua` | [game-data.md](docs/architecture/game-data.md) |
| `Core/Core.lua` | events, the message bus `ns.On` / `ns.Fire`, each handler run through `ns.Safe` (the error log, also the actions the game blocked: `ns.RecordEntry`, `ns.NoteMenu`), the background work under one frame limit (`ns.Work`, spec 044), chat output and popups, saved variables and migrations, the slash dispatcher | [core.md](docs/architecture/core.md) |
| `Core/Data.lua` | shared helpers (the Fishing spell and bobber checks, the aura restriction, bag iterator, names and the own name, text folding, base32, SHA-256, rolling counts) | [core.md](docs/architecture/core.md) |
| `Core/MapPin.lua` | the game's map pin with its tracking (the minimap's arrow; the map stays closed), and chat map links: every pin of the addon (the next rank, the catalog) | [core.md](docs/architecture/core.md) |
| `Fishing/Gear.lua`, `Fishing/Bags.lua`, `Fishing/Camera.lua` | the fishing gear swap (nothing asked while dead or a ghost: the restore waits for the revival, spec 033), the bonus by item stat, the gear page's "Your items" (`Gear.Candidates`, spec 037); lures, the worn lure hat (spec 037) and fished containers; the camera zoom | [fishing-mode.md](docs/architecture/fishing-mode.md) |
| `Fishing/Action.lua` | the single fishing key: secure button, override bindings, `INTERACTTARGET` while channeling; the toggle key in a fight (spec 033): while the mode is on, and after it while its weapons are owed, it clicks the weapons button, whose macro text (written out of combat from the gear record) ends a Fishing channel and equips the weapons | [fishing-mode.md](docs/architecture/fishing-mode.md) |
| `Fishing/Mode.lua` | enter and exit fishing mode, restore after `/reload`, logout, crash; a death ends it, no entry while dead (spec 033) | [fishing-mode.md](docs/architecture/fishing-mode.md) |
| `Catch/Catch.lua` | casts and loot become `FISH_CAUGHT` / `FISH_MISSED`; `ns.Catch` (spec 032): a cast without loot judged a miss or cut short (`IsCut`), the last judgments for `/okf debug` (`Describe`) | [catch-and-stats.md](docs/architecture/catch-and-stats.md) |
| `Catch/Prices.lua`, `Catch/Auction.lua` | item values, their auction price from the own scan or from Auctionator; auction scans | [catch-and-stats.md](docs/architecture/catch-and-stats.md) |
| `Fishing/Skill.lua` | the Fishing rank, rank names, the next-rank advice and its notices | [fishing-mode.md](docs/architecture/fishing-mode.md) |
| `Fishing/Camp.lua` | the camp bonuses (the fishing buffs of a Fishing Rack or a Fishing Hut): the aura state kept through a fight, the bonus mask of each cast, the notices before and at a bonus's end | [fishing-mode.md](docs/architecture/fishing-mode.md) |
| `Fishing/Luremaster.lua` | the Luremaster talent (spec 028): its rank, the lure on the pole by enchant ID, each cast's state, the sort of a catch's slots into the base, the camp's and the talent's extras, the notice without a lure | [fishing-mode.md](docs/architecture/fishing-mode.md) |
| `Catch/Stats.lua`, `Catch/Receipt.lua` | statistics (one module, `ns.Stats`): the counts and the time; the receipt (spec 035): each catch's value recorded at its moment, open catches that take the first fresh auction price once, the snapshot of the older catches | [catch-and-stats.md](docs/architecture/catch-and-stats.md) |
| `Fishing/Sound.lua` | the fishing sounds (bell, hook, rare loot) of the "Sound effects" page, their volume (files under `Media/Sounds/`), silent in fights; the warning sound of a red notice (spec 034: the game's sound kit, its own switch); the page's game audio settings are rows of `Fishing/Mode.lua` | [fishing-mode.md](docs/architecture/fishing-mode.md) |
| `Pools/Knowledge.lua`, `Pools/Hover.lua`, `Pools/Judge.lua` | the fishing pools (one module `ns.Pools`, spec 040): the kinds by mask, the name tables (bundled, learned, shared) and the learning, the spots (bundled, shared, own) and the own points, the record's knowledge `k`; the poll of the name under the mouse in fishing mode (its frame listed in `tools/addon.mjs`), the hover, the tip and the "pool nearby" notice; each cast's judgment (certain, hover, geometry, sticky, open) before `CatchDB` settles it | [pools.md](docs/architecture/pools.md) |
| `CatchDB/SeedData.lua`, `CatchDB/CatchDB.lua`, `CatchDB/Checks.lua`, `CatchDB/Index.lua`, `CatchDB/Views.lua`, `CatchDB/Events.lua`, `CatchDB/Pools.lua`, `CatchDB/Report.lua` | the catch database (one module, `ns.CatchDB`): the seed; places, the own record and its chain; checks of others' records; the indexes; sums and queries; the game's events; the other players' pool knowledge counted by 3 players and pushed to `Pools.SetShared` (spec 040); the own record's problem report `r` (spec 041) | [catch-db.md](docs/architecture/catch-db.md) |
| `Exchange/Comm.lua`, `Exchange/CommReceive.lua`, `Exchange/Channel.lua`, `Exchange/Share.lua`, `Exchange/ShareNode.lua`, `Exchange/ShareProtocol.lua`, `Exchange/ShareGame.lua`, `Exchange/ShareTransfer.lua` | the catch exchange: transport (`ns.Comm`: sending, receiving); the hidden public channel (`Channel.AVAILABLE`, the kill switch; on since spec 016); one module `ns.Share` in five files: the store and codec, the protocol node, the messages and merges, the game node and state (with the session rules), the import and export (spec 027) | [exchange.md](docs/architecture/exchange.md) |
| `Catalog/Catalog.lua` | the catch catalog: the index across every map in frame steps, item names and search, places, spots (their pin through `Core/MapPin.lua`) and their subzone groups (`GroupSpots`), tooltip lines, the item kinds and the kind choice, the list's order | [catalog.md](docs/architecture/catalog.md) |
| `Catalog/BestCatches.lua` | the Best catches list (`ns.BestCatches`, spec 036): the character's own catch of a bucket (all time or the session) without junk, in one of three orders (quality, price per piece when caught, the catalog's chance), the saved order and bucket | [catalog.md](docs/architecture/catalog.md) |
| `Catalog/BestPlaces.lua` | the best places (`ns.BestPlaces`, specs 024 and 026): gold per hour, the top 10 zones in frame steps, a zone's subzones and spots, zone levels and factions from `GameData`, continents from the map data, the character's Safe for me (level and faction; the other faction's towns, `HostileTown`, spec 037) and continent | [catalog.md](docs/architecture/catalog.md) |
| `Contest/Schedule.lua`, `Contest/Progress.lua`, `Contest/Notices.lua`, `Contest/Map.lua` | the Stranglethorn Fishing Extravaganza helper (one module `ns.Contest`, spec 025): the realm's clock, the schedule with the calendar's correction, the texts and switches, the saved state; the Tastyfish count, the pace, the title, the checklist; the notices and their once, the winners heard, the toasts of 40 (with the pin on Riggle), a rare fish and the win; the contest map from the seed and `CatchDB.EachCountedRecord`, its bands and the places | [contest.md](docs/architecture/contest.md) |
| `UI/Widgets.lua`, `UI/CopyWindow.lua`, `UI/Indicator.lua`, `UI/Toast.lua`, `UI/CatchHere.lua`, `UI/PlaceList.lua`, `UI/CatalogTab.lua`, `UI/BestPlacesTab.lua`, `UI/StatsCompact.lua`, `UI/StatsFrame.lua`, `UI/AuctionTab.lua`, `UI/ShareNotice.lua` | the frame helpers (also the radio and checkbox menus, the tabs below a window (spec 025), the skill range label, the scan button state and the price summary lines), copy window, indicator, toast (three kinds of notice, its own place and the placement mode, `ns.Toasts`, spec 034), the three-level place list with pins (both place tabs), the statistics window's tabs (what can be caught here, the catalog, the best places), its compact view of the session (spec 036: fold, saved place, opened with fishing mode) and the window, the auction house's Fish tab (spec 038: a tab made with LibAHTab, its panel with the scan, its setting `settings.auctionTab`; never selected by the addon, no game tab function on the window), the one-time notice about the exchange | [ui.md](docs/architecture/ui.md) |
| `UI/ContestMapLayer.lua`, `UI/PoolMapLayer.lua`, `UI/ContestWindow.lua` | the Extravaganza's catch areas on the world map, the battlefield map and the minimap (a data provider and a minimap overlay, the texture of `npm run textures`; the minimap's math `ns.MinimapView` / `ns.MinimapOffset` of `UI/Widgets.lua`, shared); the fishing pools' spots on the same maps (spec 040: item icons, faint ones dimmed, the world map's tooltip, `settings.poolMap`); the contest window (tabs "Contest" and "Guide", opened by the player only: the minimap menu, `/okf event`, the chat line's link) (spec 025) | [ui.md](docs/architecture/ui.md) |
| `Core/Debug.lua` | the `/okf debug` report | [core.md](docs/architecture/core.md) |
| `UI/Settings.lua`, `UI/TransferPage.lua`, `UI/ContestSettings.lua`, `UI/ItemHooks.lua`, `UI/Minimap.lua` | settings pages (`SettingsUI.AddPage` for pages of other files; "Notifications", spec 034), the "Import and export" page (spec 027), the "Extravaganza" page (spec 025, the last one), item hooks and tooltips (Alt+Click with the left button, its switch `settings.gearAltClick` on the "Fishing gear" page, spec 039), the minimap button | [ui.md](docs/architecture/ui.md) |
| `Core/Commands.lua` (last) | `ns.COMMANDS`: every slash command, sorted, English descriptions | [core.md](docs/architecture/core.md) |
| `Collect/Locales/*.lua`, `Collect/Mode.lua`, `Collect/Reminder.lua`, `Collect/Page.lua` (repository root, in no release; after `Core/Commands.lua` in a copy installed with `OKF_COLLECT=1`) | collection mode (`ns.Collect`, spec 045): the exchange gathers faster for a set time; the call before the game's logout for inactivity (it only calls, never acts) and the sound settings it holds; its page and menu entry | [collect.md](docs/architecture/collect.md) |

Cross-module rules:

- Bump `DB_SCHEMA` and add a migration in `Core/Core.lua` whenever a saved field is renamed, moved or reshaped;
  `ApplyDefaults` fills missing keys without overwriting. `OneKeyFishingDB` is account-wide, `OneKeyFishingCharDB`
  per character; the fields are listed in [core.md](docs/architecture/core.md).
- Everything fishing mode changes (CVars, gear, camera) is stored in the character DB *before* it is changed; the
  "Sound effects" rows the player changed by hand survive a `/reload` in its `resumeOwned`; what is restored when is
  in constitution Principle III and [fishing-mode.md](docs/architecture/fishing-mode.md).
- Slash commands are declared only in `Core/Commands.lua`; modules register none (the one exception: `Collect/Mode.lua`
  adds `/okf collect` to `ns.COMMANDS`).
- The layers (table above): a lower layer never names a UI module; the UI listens to messages and calls module
  functions. `npm run check` reports a break.
- Sharing is switched by `Share.SetEnabled`, never by a direct write of `settings.shareDB` (it fires
  `SHARED_DATA_CHANGED`, which drops cached views). The public channel likewise by `Channel.SetEnabled`, never by a
  write of `settings.shareChannel` (it joins or leaves at once). The hourly send budget is raised only by the session rule
  `budget` (`Share.SetSessionRules`, spec 045), never by a call of `Comm.SetBudget` outside `Exchange/`; `Comm.BUDGET`
  stays the ordinary one, because the receiving limits come from it. The fishing sounds by `Sound.SetEnabled`, never by a
  write of `settings.fishingSounds` (it stops the sounds and fires `SETTINGS_CHANGED`). The warning sound by
  `Sound.SetWarningEnabled`, never by a write of `settings.warningSound` (it fires `SETTINGS_CHANGED`, spec 034).
  The kind choice of the catch lists by `Catalog.SetKindShown`, never by a write of `settings.hiddenKinds` (it fires `SETTINGS_CHANGED`). The order
  of the catalog's list by `Catalog.SetSort`, never by a write of `settings.catalogSort` (it fires `SETTINGS_CHANGED`).
  The Best catches order and bucket by `BestCatches.SetOrder` / `SetBucket`, never by a write of
  `settings.bestCatchesOrder` / `bestCatchesBucket` (they fire `SETTINGS_CHANGED`, spec 036).
  The best places' Safe for me and continent by `BestPlaces.SetSafe` / `SetContinent`, never by a write of the
  character's `bestPlaces` (they fire `SETTINGS_CHANGED("bestPlaces")`).
  The auction prices by `Prices.SetAuctionPrices` and `Prices.SetAuctionator`, never by a write of
  `settings.auctionPrices` / `settings.auctionatorPrices` (they fire `SETTINGS_CHANGED`).
- Third-party libraries (constitution 1.8.0) live in `Libs/`, below layer 0, loaded first in the TOC and outside the
  layer rule: unchanged copies from the library's own repository under a license that allows redistribution (never
  from another addon's files, nothing taken from Auctionator's files), kept byte for byte (`.gitattributes`), with
  their license files and `Libs/README.md` (both packaged without a TOC line), exempt from the ASCII and line-length
  rule and every code rule of `npm run check` but the packager keyword rule; the addon uses a library only through
  its public functions, every call that can raise an error guarded (`UI/AuctionTab.lua`: `pcall`, `CreateTab` through
  `ns.Safe`).
- Auctionator is optional and used only through its public `Auctionator.API.v1`, every call in `pcall`, its presence
  read at runtime (`Prices.HasAuctionator`); nothing of its data is kept, none of its code is copied. The one
  exception (spec 035): an open catch of the receipt keeps Auctionator's age and price of its item as they were at
  the catch (`Prices.Age`), until that catch is closed, to tell a newer price from the old one. Who needs to
  know whether its prices are in use asks `Prices.UsesAuctionator()`; the addon then sends no auction request.
- Fishing mode's CVars restore only while they still hold the addon's value; a row marked `live` follows its setting
  at once while fishing, one marked `combat = "lift"` is restored for a fight ([fishing-mode.md](docs/architecture/fishing-mode.md)).
- Game data is read by ID; tooltip parsing derives its needle from the client's own localized data. Game data lives
  in `ns.GameData` (`GameData/`, layer 0, one file per entity, data only: `npm run check` rejects a function, a call,
  `L` or another module there; [game-data.md](docs/architecture/game-data.md)); addon tuning stays in its module.
- A module split over several files shares its internals through `<Module>.private` (`CatchDB`, `Comm`, `Share`,
  `Stats`);
  what only the tests need lives there too. No file of another folder reads it (`npm run check`).
- The value of the character's own catch (spec 035) is asked from `Stats.GetValue`, `GetTalentValue` and
  `GetItemValue`, never computed as a count times `Prices.Get`: a catch keeps the value recorded when it was made.
  The recorded sums of the buckets and the open groups (`charDB.receipt`) are written only by the statistics module:
  `Catch/Receipt.lua` records and re-prices, and `Stats.ResetAll` empties them; no auction request is sent for them.
  Whether a price is fresh or newer than a catch is asked from `Prices.IsFresh` / `IsNewer`. `Catch/Stats.lua` must
  keep working without `Receipt.lua` (a file an update adds is loaded only after a game restart): it guards
  `Stats.private.Record` and holds the functions the UI reads. The catalog, the best places and "What can be caught here" stay on `Prices.Get`.
- A cast's camp bonus mask is asked from `ns.Camp.CastMask(castID)` (both `Catch/Stats.lua` and `CatchDB/Events.lua`
  ask for the cast they settle), never sent in a message: `FISH_CAUGHT` and `FISH_MISSED` keep their arguments. A
  cell's bonus parts `q` are inclusive (already in its `c`, `m`, `i`), disjoint (a cast is in one part) and keyed by
  the mask as a string (`q["1"]`, never `q[1]`); no total changes because of them. A view never fetches another view:
  an item's camp bonus tag and its numbers are summed in the pass over the view's own scope (spec 020).
- Whether a cast without loot was cut short (spec 032) is asked from `ns.Catch.IsCut(castID)` (`Catch/Stats.lua`,
  `CatchDB/Events.lua`, `UI/Toast.lua` ask for the cast `FISH_MISSED` names), never sent in a message. A cell's cut
  count `u` is inclusive in `m` (and in each `q` part, keyed like `q`), written only once above 0; the honest misses
  are `m - u`, and nothing else that reads `m` changes (the seq and record checks, weights, pace).
- Whether a cast went into a fishing pool (spec 040) is asked from `ns.Pools.IsPoolCast(castID)` / `CastJudgment`
  (`CatchDB/CatchDB.lua` asks for the cast it settles; `Pools/Judge.lua` loads before `CatchDB/` and judges it in its
  own `FISH_CAUGHT` / `FISH_MISSED`), never sent in a message. A cell's pool part `p = { c, m, u, i }` is inclusive
  (already in `c`, `m`, `u`, `i`), beside a camp part `q` (a cast may be in both; no view combines them). A pool's
  localized name lives only in the name tables (`GameData.PoolNames`, `db.pools.names`, the shared names) and becomes
  object IDs at once (constitution 1.10.0); everything after the lookup is by ID. The other players' pool knowledge
  reaches `ns.Pools` only through `Pools.SetShared`, called by `CatchDB/Pools.lua` (3 players, the seed's blocklist).
- The own record's problem report `r` (spec 041) is written only by `CatchDB`'s `Settle` (`WriteReport`, from
  `CatchDB/Report.lua`, which may be missing until a game restart); the exchange copies it only through
  `Share.CleanReport`, and no check refuses a record for it; with sharing off it leaves the client by no path, the
  export string included (`OwnSendable`'s `withReport`); its texts pass `ns.ReportText` (`Core/Data.lua`), on the build,
  on every receive and in the harvest, which never keeps it.
- A catch's loot is sorted by `ns.Luremaster.Sort(items, castID)` (spec 028; `Catch/Stats.lua` and
  `CatchDB/Events.lua` ask for the cast they settle and get one answer), never sent in a message. A cell's talent part
  `l` is exclusive (the talent's extras are only there, outside `c`, `i` and `q`), keyed by the rank as a string
  (`l["1"]`, never `l[1]`), and read cell-wide by the views for any camp or water choice.
- Import marks (`shared.imported`, spec 027) are set only by `Share.Import` and go with their record (the store's
  `Changed`); the views read other players' cells only through `CountedOthers()` (`CatchDB/Index.lua`: every record
  with sharing on, the imported ones with it off). The one walk over the stored records themselves,
  `EachHeldCells` (`CatchDB/Views.lua`), applies the same rule through `Share.IsImported`. A layer outside `CatchDB/`
  reads per-player cells only through `CatchDB.EachCountedRecord(mapID, fn)` (spec 025: the views' sources of `"all"`,
  `fn(cells, id, inSeed, own)` per player) and weights them through `CatchDB.CappedSum` (the own never capped).
- Background work that is spread over frames runs as a job of `ns.Work` (`Core/Core.lua`, spec 044; the exchange's node
  and the transfer through their `env.work`), a small chunk at a time; no module keeps a `C_Timer.After(0)` chain or a
  frame budget of its own, and "in progress" is `ns.Work.IsActive(name)`, so an error leaves nothing waiting.
- No code writes into a table of `ns.SeedData`: equal entries of the seed are one table (spec 044).
- `shared.checked` (spec 044: the stored records whose chain was walked to the seed's proof) is written only by the store
  of `Exchange/Share.lua`, goes with its record and never leaves the client.
- An event of the player's unit only is registered with `ns.RegisterUnitEvent(event, "player", fn)`, never with
  `ns.RegisterEvent`, which refuses it then (spec 044).
- A settings page is made with `SettingsUI.CreatePage(build)` and a statistics tab by its `build` in `pages`
  (`UI/StatsFrame.lua`): both are built at their first show (spec 044), so no other code may count on their widgets.
- Extension points for code loaded after the addon (spec 027, `contracts/extension-points.md`): `Share.SetSessionRules`
  / `ResetSessionRules` / `SessionRules`, `Share.AddStatusLine`, `Debug.AddSection`, `ns.MinimapMenu.AddEntries`,
  `SettingsUI.AddPage`. The addon itself sets no session rule; with none used, nothing changes. `Collect/` uses them all.
- The auction scan's items beyond the own catches come from `CatchDB.ScanItems` through `Auction.SetItemSource`
  (set by `CatchDB/Views.lua`); `Catch/Auction.lua` names no module of layer 2.
- The catalog follows the data through `CatchDB.MapStamp` (and `GetStampVersion`), not through a message; it sends
  none about its data, and the tab polls `Catalog.GetVersion()` on the window's tick. Its two messages are settings':
  `SETTINGS_CHANGED("hiddenKinds")` from `Catalog.SetKindShown` and `SETTINGS_CHANGED("catalogSort")` from
  `Catalog.SetSort`. Data written past `CatchDB`'s `Settle` needs a `SHARED_DATA_CHANGED` before the views see it.

Messages (`ns.Fire` -> `ns.On`; a new one must be listed here):

- `MODE_CHANGED` (on/off), `ACTION_STATE` (the key's binding changed, or `"paused"`: a fight dropped it, `Action.IsPaused()`)
- `FISHING_CAST_START` / `FISHING_CAST_STOP` (spellID)
- `FISH_CAUGHT` (items: `{ link, itemID, quantity, quality, sourceQuantity }`, castID; quality from the loot slot, else the item, may be nil; sourceQuantity what the slot's loot source gives, nil when it gives none, spec 028) / `FISH_MISSED` (castID: every cast without loot,
  a miss or one cut short, `ns.Catch.IsCut(castID)`, spec 032; each settles that cast and every earlier one)
- `FISH_ESCAPED` (castID: the game's "fish got away" / "no fish hooked" line while the line is out or just after it,
  once per cast; the answer of a hook press without a catch, for the hook sound; the cast still settles by
  `FISH_MISSED`)
- `ITEM_FIRST_CAUGHT` (itemID, castID: an item new to the account's own catch, `CatchDB.IsOwnItem`; fired by CatchDB's
  Settle inside that cast's `FISH_CAUGHT`, after the write (TOC order: `UI/Toast.lua` hears it before its own
  `FISH_CAUGHT` of the cast, `Fishing/Sound.lua` after its own); spec 023)
- `LURE_READY`, `SETTINGS_CHANGED` (the key that changed), `GEAR_LIST_CHANGED`
- `CAMP_BONUS_WARNING` (text: a camp bonus ends in 5 minutes or has ended, `Fishing/Camp.lua`; the toast shows it even
  with catch notifications off), `LURE_WARNING` (text: the first cast of fishing mode with the Luremaster talent and
  no lure on the pole or in the bags, `Fishing/Luremaster.lua`, spec 028; shown the same way)
- `SKILL_WARNING` (text, loud: a next-rank notice of `Fishing/Skill.lua`, loud at the cap; the toast shows it even
  with catch notifications off), `MAP_PIN_SET` (placeName, or nil when the game refused the pin: `Core/MapPin.lua`
  answered a click; the toast shows it; a second value true for the Extravaganza helper's automatic pin at 40, spec
  025, also when it was refused, for which the toast stays silent)
- `CONTEST_NOTICE` (text, kind, sound, castID: a notice of the Extravaganza helper, `Contest/`, spec 025, which
  checks its switches first; castID the cast of a rare fish's notice, nil for the others; kind `"default"`, `"gain"` or `"warning"`; sound `"rare"`, `"warning"` or nil; `UI/Toast.lua` shows
  it, the warning sound for the warning kind or sound `"warning"`; `Fishing/Sound.lua` plays the rare sound for
  `"rare"` under its own rule, once a cast), `CONTEST_CHANGED` (what: `"phase"`, `"progress"` or `"map"`: the contest's phase, the
  count or the winners heard, the contest map changed; the window, the map layer, the indicator; the compact view
  follows on its tick)
- `AUCTION_STATE` (the scan's state or progress changed: `Auction.GetState()`, `GetProgress()`), `PRICES_CHANGED` (a
  scan finished or stopped, also when the auction house stopped answering; Auctionator's prices changed, at most
  once per 0.5 s, or its first failing call turned it off for the session)
- `SHARED_DATA_CHANGED` (keys, and the store when Share changed one: records under `<id>@<epoch>` came or went:
  other players', or the own one a roll kept; or sharing was switched), `SHARE_PAUSE` (Comm's pause reason or nil)
- `CHANNEL_STATE` (state, index, joins: the hidden public channel's state changed, Channel.lua; joins counts the
  joins started this session, so a new one tells a join from the end of a pause)
- `POOL_NOTICE` (text, tip: the fishing pools' tip, once per session, `tip` true, or "Fishing pool nearby",
  `Pools/Hover.lua`, spec 040, which checks `settings.poolNotices` first; `UI/Toast.lua` shows a default toast, the
  tip's as long as a warning's), `POOLS_CHANGED` (the pool knowledge changed: a learned name, an own point, the shared
  tables; the map layer, the pools line and the best places redraw; a catch that only confirms an own point already
  caught at twice sends none, spec 044)

## Forever API

The traps that matter most; every verified fact, the facts read from the client export, how to check a call, and
the open questions for the spike are in [docs/forever-api.md](docs/forever-api.md). New facts confirmed in game
go there.

- Missing: `GetSpellInfo`, `GetItemInfo`, `EquipItemByName` and the classic auction API; use the `C_*` namespaces.
  Deprecated globals (`Blizzard_Deprecated*`) are not loaded; use the namespaced functions.
- `C_Item.EquipItemByName` fails silently while casting or channeling.
- The bobber is unit `softinteract` (name and GUID) with no nameplate; `UnitExists` is false for it. In an instance
  its GUID is a secret value: check `ns.IsSecret` before reading it (`IsBobberTargeted` then answers unknown).
- A fishing pool has no ID for an addon: its world cursor tooltip is the localized name only (no `id`, no `guid`,
  also during the channel), `softinteract` is never a pool, there is no Find Fish. `UnitPosition("player")` gives
  the server's X and Y, which with `GetPlayerFacing()` meet the emulators' spawn points (2026-12-17, spec 040).
- The Fishing skill comes from `GetProfessions()` and `GetProfessionInfo` (skillLine 356).
- Key bindings on punctuation keys break when the Windows keyboard language is switched.
- `RaidNotice_AddMessage` exists only as a deprecation fallback (`Blizzard_DeprecatedRaidWarning`, loaded with the
  CVar `loadDeprecationFallbacks`, on in the author's client): the addon shows no raid warning (spec 034).
  `PlaySound(8959)` (the raid warning sound) plays on the game's sound effects channel; `SettingsPanel:Close(true)` from addon code closes the Settings
  panel without the game menu (spike of 2026-12-01).
- `YES`, `NO` and `CANCEL` are in the client's language, not the addon's: popups use `L["Yes"]` / `L["No"]`.
- Lua 5.1 in the game raises an error for `tostring()` with no value (a function that returns nothing); the
  tests do not catch it, so wrap such calls as `tostring((f()))`.
- `C_Map.OpenWorldMap` is restricted, and the global `OpenWorldMap(mapID)` from addon code taints the map for a
  later fight; a map pin follows Blizzard's `/mappin`, and the addon never opens the world map.
- A state driver's value reaches `_onstate-*` as a number (`[combat] 1; 0` gives `1`): compare with
  `tonumber(newstate) == 1`, never `== "1"`.
- Chat channel numbers: a join gets the lowest free number, and General's is free while the player is not in General
  (the addon's channel once took number 1, General came back last). The hidden channel waits for General before a
  join (120 s at most) and trades places with a channel of the game that ends up behind it
  (`Exchange/Channel.lua`, spec 022); it never moves another channel, and every join goes through that wait.
- Chat: 20 channels per player, a locked channel opens the game's password popup, a channel is hidden with the chat
  window's `RemoveChannel`; chat filters and handlers must skip secret values (`issecretvalue`).
- Addon messages in a custom chat channel were refused on 2026-11-06 (`NOT_ALLOWED_IN_CHANNEL`, though the send
  returns 0) and pass again since 2026-11-16 (between players, from level 4 up, also in `OneKeyFishingShare`);
  `PARTY`, `WHISPER` and Battle.net game data (`SendGameData`) arrive. The addon's channel uses them (spec 016);
  two `NOT_ALLOWED_IN_CHANNEL` on one join stop it for the session. A custom channel and addon whispers stay inside
  a faction (a whisper across answers "No player named ...", like an offline player); Battle.net game data crosses
  the factions (seen 2026-11-24).
- Character names are "First Last" with a space. `UnitName` / `UnitFullName` return the first and the last name as
  two values (not a realm); the full name is `GetUnitName(unit, true)`. A whisper goes to "First Last" (no realm);
  `CHAT_MSG_ADDON` names the sender that way; `GetNormalizedRealmName()` is an internal name. The addon keeps names
  as the game gives them; its own name is `ns.PlayerName()`.
- Places: a cave reports the continent map (`C_Map.GetMapInfoAtPosition` on it gives the zone under the point), an
  instance no map; the subzone's area ID is found by `GetSubZoneText()` among `C_Map.GetAreaInfo` names (IDs up
  to 17853); pool loot comes from the bobber (35591), like open
  water; `GetExploredAreaIDsAtPosition` gives map regions, often not the subzone.
- `C_Item.EquipItemByName` is protected in combat, weapons too (only `PLAYER_REGEN_DISABLED` runs before the
  lockdown). The game's own `/equipslot [combat] 16 item:<ID>` in a secure button's macro text, clicked by an override
  set before the fight, equips in the lockdown, and `/stopcasting [channeling:<name>]` before it ends a Fishing channel
  in the same press; `SpellStopCasting` from addon code is blocked ("ForceTaint_Strong", 2026-11-30, spec 033).
- A death: `PLAYER_DEAD` comes still in the lockdown, then `PLAYER_REGEN_ENABLED` in the same frame. An equip while
  dead or a ghost is refused (`UI_ERROR_MESSAGE` 174 "You can't do that when you're dead.", no
  `PLAYER_EQUIPMENT_CHANGED`). The release fires `PLAYER_ALIVE` with the character a ghost, the revival at the corpse
  `PLAYER_UNGHOST` (2026-11-30, spec 033).
- An item with a use is on a 30 s cooldown after it is equipped, which only `GetInventoryItemCooldown` of its slot
  shows (`C_Container.GetItemCooldown` of its ID gives 0); the use's own cooldown shows both ways (2026-12-04).
  `/click` sends a key up: with `ActionButtonUseKeyDown` on, test a secure button with `/click <name> LeftButton 1`.
- An equip swap is answered 150 to 250 ms after the call (`PLAYER_EQUIPMENT_CHANGED` per slot, the second value true
  when the slot became empty); until then the slot still shows the old item and `IsInventoryItemLocked` is false. A
  refused swap sends no `PLAYER_EQUIPMENT_CHANGED` (spec 030: a restore judged in that window lost the weapons).
- `PlaySoundFile` has no volume argument (only Blizzard sound kits take `volumeOverride`), so the addon ships each
  sound at every 10 % step; "Sound in Background" (`Sound_EnableSoundWhenGameIsInBG`) is one switch for all game
  sound. The sound CVars can be set in a fight's start (`PLAYER_REGEN_DISABLED`) and take effect at once (V48).
- An auction request the server never answers jams the client's auction house until the character logs out and in
  (not `/reload`): `C_AuctionHouse.SearchForItemKeys` always; `SendSearchQuery` was unanswered twice on 2026-11-17
  for reasons not known (one of the two items was answered the next day). Never call the first; never search an
  item of `GameData.AuctionUnanswered` (empty today); search only items of the catalog, with the guard that
  remembers an unanswered one; test the auction API one request at a time
  ([docs/history/auction-plan.md](docs/history/auction-plan.md)).
- "Interface action failed because of an AddOn" in combat may come with no `ADDON_ACTION_BLOCKED` and nothing in the
  taint log: Blizzard's Lua refuses addon code itself (`HideUIPanel`, so the addon's windows hide their close
  button's frame with `frame:Hide()`, `ns.SetupWindow`; a `MenuUtil` title, divider or spacer, so the addon's menus
  build none at all, spec 029). The addon records its own blocks (`ADDON_ACTION_FORBIDDEN` / `BLOCKED` of the addon
  and a `hooksecurefunc` on `DisplayInterfaceActionBlockedMessage` when its code is on the stack, in the error log of
  `/okf debug`); the hook and taint log steps of [docs/forever-api.md](docs/forever-api.md), "Finding what the game blocked", remain for the rest.
- The addon never opens a game menu (`MenuUtil`, `DropdownButton` / `WowStyle1DropdownTemplate`): rows the game's
  shared menu pool creates while addon code opens a menu stay tainted, and a game menu reusing one is refused its
  protected call (a unit menu's raid marker in a fight, `ADDON_ACTION_FORBIDDEN`; reproduced 2026-11-26). Menus are
  the addon's own (`ns.OpenMenu`, `ns.OpenRadioMenu`, `ns.OpenCheckboxMenu` in `UI/Widgets.lua`; spec 029).
- Player auras read by ID (`C_UnitAuras.GetPlayerAuraBySpellID`) out of combat only: in a fight the call returns
  nothing for an aura that is up, and the `UNIT_AURA` payload is secret tables (`ipairs` over one raises an error;
  check `issecretvalue`). Keep the state read before the fight (seen 2026-11-19;
  [docs/fishing-investigation.md](docs/fishing-investigation.md)).
- The fish lines ("No fish are hooked.", `ERR_FISH_NOT_HOOKED`) come as `UI_INFO_MESSAGE` (type 417), not
  `UI_ERROR_MESSAGE`; a too-early hook press ends the fishing channel (seen 2026-11-16). A late press answers the same
  line; "Your fish got away!" never came, and a channel that runs out shows no line (2026-11-30).
- A Fishing channel's `UNIT_SPELLCAST_CHANNEL_STOP` has `interruptedBy` nil and `castGUID` nil whatever ended it (a
  catch, a press, the 30 s, a step, a recast); `UNIT_SPELLCAST_INTERRUPTED` / `STOP` never come. The game's end of a
  cast is told by loot, a fish line before the stop, or a stop at `endTimeMs` or later (about +1.7 s); any other early
  stop is the player's (2026-11-30, [docs/forever-api.md](docs/forever-api.md)).
