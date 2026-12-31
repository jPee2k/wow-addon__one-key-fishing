# Development

The tools, the tests, the packaging and the definition of done. `CLAUDE.md` has the short list; release steps are
in [publishing.md](publishing.md).

## Layout

The addon lives in `OneKeyFishing/`: exactly what goes into `Interface/AddOns` (the TOC, `Bindings.xml`, the player
manual `README.md`, and the Lua files in one folder per area of `docs/architecture/`: `Core/`, `Locales/`,
`GameData/` (the game data model, data only: [game-data.md](architecture/game-data.md)), `Fishing/`, `Catch/`,
`CatchDB/`, `Exchange/`, `Catalog/`, `UI/`; `Bindings.xml` stays at the root, the client loads it by name), plus
`Media/` for the sound files (`.ogg`, no code; constitution 1.5.4, spec 013) and the textures (lower-case `.tga` in
`Media/Textures/`; constitution 1.9.0, spec 025), and `Libs/` for third-party
libraries (constitution 1.8.0, spec 038; below). The TOC
lists the files with their folder (`Core\Core.lua`), grouped by area, in load order; the folders the tools name
(`Locales/enUS.lua`, `CatchDB/SeedData.lua`, `Core/Commands.lua`) are constants of `tools/addon.mjs`.

- **File size.** A file over 600 lines is split along its seams when it holds more than one role; a file that is
  one role stays whole. The files of one module share its internals through `<Module>.private` (`CatchDB/`, the
  `Comm*.lua` and `Share*.lua` files of `Exchange/`), and the TOC lists them so that a file reads at load time only
  what earlier files defined. Helpers several files of an area need go into one file of that area, not copies.
- **Third-party libraries (`Libs/`).** One folder per library, `Libs/<Library>/`, holding unchanged copies of its Lua
  files from the library's own repository (never from another addon's files) and its license file (a library whose
  license is stated in its Lua file's header, as LibStub's public domain notice, has none); `Libs/README.md` names
  each library, its source, commit and license. The files are kept byte for byte (`.gitattributes` turns off the
  line-ending conversion under `Libs/*/`); an update copies the new files whole and changes the commit in the
  README. The TOC lists their Lua files first, before every area folder; the license files and the README are packaged
  without a TOC line (`tools/addon.mjs` `libsExtras`). The addon uses a library only through its public functions,
  every call that can raise an error guarded. Today: LibStub and LibAHTab-1-0 (the auction house's Fish tab).
- **Private tables.** What only the tests need (a value or function no addon file calls) lives in the module's
  private table, not in its public table, so the public functions are the ones the addon uses.
  `npm run check` reports a file of another folder that reads `<Module>.private`.

`tools/`, `tests/`, `docs/`, `specs/` and project files stay in the repository root; the root `README.md` is the
developer page.
The tools need Node.js 18+ (`npm install` once).

## `npm run check`

Run it after every change. It checks:

- the addon folder holds only packaged files (TOC-listed + `Bindings.xml` + the manual `README.md` + `.ogg` files
  under `Media/` + `.tga` files under `Media/Textures/` + the libraries' license files and `Libs/README.md`);
- `Libs/` (`libsProblems`): its TOC lines name a Lua file of one library's folder and come before every area
  folder's; nothing else is there but the TOC's Lua files, the license files and the README, which must exist. Of the
  code rules below, the libraries' files keep only the packager keyword rule: the syntax, globals, line length,
  ASCII, font, layer, `CreateFrame`, private table and locale checks skip them (`.luacheckrc` excludes them too), as
  unchanged copies;
- Lua 5.1 syntax;
- undeclared **and unused** globals against `.luacheckrc` (a new WoW API global goes into `read_globals`);
- lines up to 120 characters;
- ASCII-only Lua/TOC/XML files, except the translation files `Locales/<code>.lua` other than `enUS.lua`, the TOC
  lines `## Notes-<code>` / `## Category-<code>` (which every translation with a client locale must have, so all
  but `ukUA`), and non-ASCII inside the string literals of `GameData/` files, for official game names per client
  language, while their code and comments stay ASCII;
- no `SetFont` call in the addon (the game's font objects pick a Korean, Chinese or Cyrillic font when needed);
- Lua files only in `OneKeyFishing/`, `Collect/` and `tests/` (test files get the syntax and line-length checks);
- `Collect/` (collection mode, spec 045, [collect.md](architecture/collect.md)): the code rules of the addon, its texts in
  all ten languages, the full set of files, and nothing that would bring it into a package;
- every repository root entry is either packaged or listed in the `.pkgmeta` `ignore` list (the git-ignored
  `static/`, the author's temporary files, is skipped by every check);
- every Lua file is listed in the TOC, and every TOC file is in one of the area folders;
- the layers: a file names only the module tables of its own layer or below, and `CreateFrame` outside `UI/` only
  where `tools/addon.mjs` allows it ([core.md](architecture/core.md), Layers);
- `GameData/` holds data only: its code (strings and comments left out) has no `function`, no call, no `L[...]` / `ns.L`
  and no module but `ns.GameData` ([game-data.md](architecture/game-data.md));
- a module's private table (`<Module>.private`) is read only by the files of its own folder (and the tests): the
  file is parsed, so a read through a local alias (`local C = ns.CatchDB` ... `C.private`), a bracketed name
  (`ns["CatchDB"].private`) or after a string with `--` is found as well;
- a test file names its subject, not a module of its area (below);
- locale keys in sync;
- the bundled seed `CatchDB/SeedData.lua` exists, is at most 1 MB, the `ns.SeedData` fields, place keys, its shared
  entries `P` (sorted, no two equal, every one used, every item entry a `P[n]`);
- no packager keywords in addon Lua and XML (see Packaging);
- the TOC has `Interface`, `Title`, `Notes`, `Category`, `Author` and `Version: @project-version@`, and
  `## Notes-<code>` / `## Category-<code>` for every translation with a client locale;
- `package.json` version == newest `CHANGELOG.md` entry;
- every slash command (`ns.COMMANDS`, except a declaration marked `VERIFY`) is in the player manual
  `OneKeyFishing/README.md`;
- no Cyrillic in Markdown files, except the language name in the language setting.

It also lists the open `VERIFY` markers.

## `npm test`

When to run it (constitution Principle V): the full suite once, when a feature or change is done, after the final
review round and its fixes, and it must pass before every commit. In between, only the test files a change added or
edited, or that failed: `npm test -- <filter>` (below). One test run at a time: never a full run beside another run
or a review agent, and a review does not run the full suite. A commit that changes only documentation (Markdown
files, `*.md`, and nothing else) runs `npm run check`, which holds the documentation's checks (no Cyrillic, every
slash command in the manual, the version in `CHANGELOG.md`), and no test: no test reads a Markdown file.

Runs the Lua tests (every `*_test.lua` under `tests/`, any depth) and the Node tests (every `*_test.mjs`; they
export `tests`, a list of `{ name, fn }`; used for `tools/harvest.mjs`). `npm test -- lures` runs only the files
whose path relative to `tests/` contains the text, so `npm test -- exchange/channel` runs one folder and
`npm test -- share/load` one file. `OKF_SIM_NODES=1000 npm test -- sim_test` runs the public channel simulation at
that size (the global `SIM_NODES`); the default size (60 clients, about 15 s) keeps `npm test` fast, the full sizes
run by hand before a release. The run time grows with the square of the size (every client hears every
announcement), so 120 clients take about 45 s and 500 about 25 minutes.

Each Lua test file runs under two limits (`setLimits` in `tests/lua.mjs`): 600 s for the file (none with
`OKF_SIM_NODES`) and 4096 MB of the test process's resident memory (on 2026-12-09 two full runs peaked at 1470 and
2762 MB, as the garbage collector gave memory back sooner or later, and the slowest file,
`exchange/share/transfer_test.lua`, took 185 s). An endless loop in the tests once took all the
machine's memory: fengari keeps Lua strings outside V8's heap, so Node's own heap limit never stopped it. A file
past its time fails, and the limit's error comes again at every later check (each 100 000 Lua instructions), so a
long test of it still running fails fast; once a pcall caught it and the code went on (a loop around `ns.Safe` or
`test()`), it comes at every instruction; past the memory, the other Lua test files are skipped (the Node tests
still run).
`OKF_TEST_SECONDS` and `OKF_TEST_MB` set other limits, and the last line of the run gives the peak memory and the
slowest file to set them by. Run one `npm test` at a time.

The tests are grouped like `docs/architecture/`, one folder per area; the harness (`run.mjs`, `lua.mjs`, `wow.lua`)
stays at the root of `tests/`:

| Folder | Area | Examples |
|---|---|---|
| `core/` | [core.md](architecture/core.md): loading, migrations, locales, commands, text folding, SHA-256 | `load_test.lua`, `migrations_test.lua`, `locale_test.lua`, `proof_test.lua` |
| `gamedata/` | [game-data.md](architecture/game-data.md): the shape of every entity, the load order | `shape_test.lua`, `load_order_test.lua`, `camp_bonus_list_test.lua` |
| `fishing/` | [fishing-mode.md](architecture/fishing-mode.md) | `lures_test.lua`, `lure_skill_test.lua`, `cap_warning_test.lua`, `camp_state_test.lua` |
| `catch/` | [catch-and-stats.md](architecture/catch-and-stats.md) | `auction_price_test.lua`, `caught_test.lua` |
| `catchdb/` | [catch-db.md](architecture/catch-db.md), including the own record's version chain | `recording_test.lua`, `map_views_test.lua`, `seed_test.lua`, `proof_chain_test.lua`, `bonus_views_test.lua` |
| `catalog/` | [catalog.md](architecture/catalog.md) | `index_test.lua`, `spot_pin_test.lua`, `load_test.lua` |
| `exchange/comm/`, `exchange/channel/`, `exchange/share/` | [exchange.md](architecture/exchange.md), one folder per module | `comm/transport_test.lua`, `channel/joining_test.lua`, `channel/sim_test.lua`, `share/protocol_test.lua` |
| `ui/` | [ui.md](architecture/ui.md): the statistics window and its tabs, settings, the exchange's notice, tooltips | `stats_window_test.lua`, `windows_test.lua`, `here_page_test.lua`, `catalog_list_test.lua`, `shared_page_test.lua`, `notice_test.lua` |
| `tools/` | the Node tests of `tools/` and of the test runner's limits | `harvest_test.mjs`, `gamedata_check_test.mjs`, `test_names_test.mjs`, `test_limits_test.mjs` |
| `collect/` | [collect.md](architecture/collect.md): the addon loaded with `Collect/` (`load_addon_with_collect`) | `mode_state_test.lua`, `away_call_test.lua`, `sound_settings_test.lua`, `rate_test.lua` |

A new test goes into the folder of its area. The folder names the module, so the file names only what it tests
(`exchange/channel/lock_test.lua`, not `channel_lock_test.lua`); the same short name in two folders is fine, the
filter takes the path. A file about the module as a whole is named after its subject (`catchdb/recording_test.lua`,
`exchange/comm/transport_test.lua`), not `<module>_test.lua`: `npm run check` reports a test file whose name is the
base name of a `.lua` file in its area's addon folder, letter case and `_` aside (`fishing/bags_test.lua` for
`Fishing/Bags.lua`, `catalog/best_places_test.lua` for `Catalog/BestPlaces.lua`).

- `tests/run.mjs` runs every `*_test.lua` in a fresh fengari state (`tests/lua.mjs` is the fengari wrapper) after
  `tests/wow.lua`, and then every `*_test.mjs`; the chunk name of a test is its path (`tests/core/load_test.lua`).
  It gives each Lua state a global `read_addon_file(path)` (the text of an addon file, or nil, for a test that
  checks a file's source; `setGlobalStringFunction` in `tests/lua.mjs`).
- `tests/wow.lua` holds the WoW API stubs: frames, events, a controllable clock and timers, configurable bag item
  counts, cooldowns, prices, loot, maps and positions, chat and addon messages, the player's auras (spec 020:
  `auras[spellID]` read by `C_UnitAuras.GetPlayerAuraBySpellID`, `auras_restricted` for `C_Secrets.ShouldAurasBeSecret`;
  a test sets them before the event it fires), item icons (`item_icons`) and `GameTooltip`'s `HookScript`,
  `GetScript`, `IsShown` and `OnHide` (`run_item_post_calls` runs the item post calls on a tooltip as it stands).
  Unknown globals are permissive stubs (another addon's global, such as `Auctionator`, is nil until a test sets
  it). The game data a test can set and the helpers (`test`, `eq`, `fire`, `advance`, `tick`, `click`,
  `load_addon`, `fish_cast`, `receive_addon`, ...) are listed in the file's header comment; `with(changes, fn)`
  sets game data for one body and puts it back after it, also when an assertion in it fails (spec 031).
- The addon's dispatchers catch handler errors (`ns.Safe`) and hand them to `geterrorhandler()`; the stub collects
  them in `lua_errors`. A test that leaves one there fails, and one outside a test stops the file
  (`check_no_errors`, also run by `tests/run.mjs` after each file). A test that expects an error takes it with
  `take_errors()`.
- Run it after every change. Add or extend a test when changing logic that can run without the game: every
  module but the pure frame code has tests (Core, the game data, Bags, Gear, Skill, Catch, Stats, Prices, CatchDB,
  Comm, Channel, Share, Catalog, the map pin, the statistics window and its tabs, settings, tooltips, locales).
- fengari is Lua 5.3, the game is 5.1: keep the addon free of 5.1/5.3 differences, and fix a test that fails only
  because of 5.3 in the test or the stub.

## Verification debt (`VERIFY` markers)

Code built on an assumption that only the game can confirm (while the game cannot be played) carries
`-- VERIFY(<id>): <what>`. The assumption, its fallback and the way to check it are in the feature's
`verification.md`. `npm run check` lists the open markers and `npm run build` refuses them; a marker is removed
only after the author confirms the behaviour in game, or when the author accepts the assumption without a check
(its row then says "Accepted", with what happens if it is wrong). A marker whose code is removed is withdrawn: its
`verification.md` row says "Withdrawn" and why (V116 and V117 of spec 038, the first design's drag).

`npm run build -- --force` is the author's way to release with markers still open: the markers ship, listed as a
warning, and every other refusal of the build stays (uncommitted changes, the checks, the tests). The release
workflow does the same for a tag whose message says `--force` (`git tag -a 1.3.0 -m "Release 1.3.0 --force"`). The
open rows stay open in their `verification.md` and in [release-plan.md](release-plan.md).

## Building and installing

- `npm run dev`: packages the working folder into `dist/OneKeyFishing/` and `dist/OneKeyFishing-<version>.zip`
  (version `x.y.z-dev+<commit>`; the zip name has `-` in place of the `+`).
- `npm run build`: refuses uncommitted changes, runs check and test, then packages the last commit; it also
  refuses while any `VERIFY` marker is left. `npm run build -- --force` packages with open markers, listed as a
  warning ("Verification debt" above).
- `npm run link` / `npm run unlink`: link `Interface/AddOns/OneKeyFishing` to `OneKeyFishing/` (a junction on
  Windows) for development without building; the unbuilt version shows as `dev`. Before the link, npm runs
  `prelink` (`tools/link.mjs --remove-copy`): an installed copy there (a real folder with `OneKeyFishing.toc`, as
  `install-addon` leaves it) is deleted; a folder without the TOC is refused, a link is left alone.
- `npm run install-addon`: `dev`, then copy into the game's AddOns folder. With `OKF_COLLECT=1` in `.env` or the
  environment the copy also gets collection mode ([collect.md](architecture/collect.md)), which `dist/` and every package
  never hold; its last line says which.
- `link`, `unlink`, `install-addon` and `harvest` read `WOW_ADDONS_DIR` from the environment or a git-ignored
  `.env` (see `.env.example`; `harvest` given only saved files may go without it) and refuse anything that is
  not `.../Interface/AddOns`; `link`, `unlink` and `install-addon` also refuse a target that is or contains the
  repository.
- A new file or a TOC change needs a game restart, not just `/reload`.

## `npm run sounds`

Renders the volume steps of the addon's sounds (spec 013): for every master `OneKeyFishing/Media/Sounds/<name>.ogg`
a copy at 10, 20 ... 90 % in `Media/Sounds/Volume<step>/<name>.ogg` (ffmpeg, amplitude `step / 100`, Ogg Vorbis
quality 4). `PlaySoundFile` has no volume argument, so the addon plays the file of the chosen volume. Run it after
adding, changing, renaming or removing a master (steps without a master are deleted) and commit the result;
`npm run check` reports a master without its steps, a step without its master and any file under `Media/` that is
neither an `.ogg` sound nor a texture of `Media/Textures/`. It needs ffmpeg on `PATH` or its path in the
`FFMPEG` environment variable (on Windows `winget install --id Gyan.FFmpeg -e`). A new sound file needs a game
restart.

## `npm run textures`

Writes the addon's textures (spec 025, constitution 1.9.0): `OneKeyFishing/Media/Textures/contest_area.tga`, the soft
spot the Extravaganza's contest map tints by band (64 x 64, uncompressed TGA of 32 bits, white with a radial alpha
falloff). The same bytes on every run; commit the result. `npm run check` accepts only lower-case `.tga` files in
`Media/Textures/`, and the package takes them without a TOC line. A new texture file needs a game restart.

## `npm run pool-spots`

Writes `OneKeyFishing/GameData/PoolSpots.lua`, the bundled fishing pool spots (spec 040, research R14, constitution
1.10.0), from two MIT-licensed data files the author downloads at a pinned commit into the git-ignored `static/`:
`npm run pool-spots -- <pfQuest db/objects.lua> <pfQuest commit> <Forever Nodes Data.lua> <Forever Nodes commit>`.
Both are parsed as data (luaparse), never executed. It keeps the pool objects of `GameData.Pools.ORDER` (Forever
Nodes' kind names become object IDs by the enUS names of `GameData.PoolNames`), turns the points into tenths of a
percent of the uiMap (pfQuest's zones through its table of AreaTable ID to uiMapID), and merges the points within 8
yards of one map into one spot (pfQuest's position wins, the kinds join a mask). A point of a kind on a map its
`zones` do not list is dropped and printed, so the author can add the map to `GameData/Pools.lua`. The file's header
carries both MIT notices (and GatherLite's, the source of Forever Nodes' coordinates) and the commits. A rerun after a
source's update gives a reviewable diff; commit the result. `npm run harvest -- --pool-check <file.csv>` compares the
spots with an export of a database (`objectID,uiMapID,x,y` in percent) and writes nothing.

## `npm run harvest`

Before a release, turns the catch data of every account under `WOW_ADDONS_DIR` (plus saved files given as
arguments; they are parsed, never executed) into `OneKeyFishing/CatchDB/SeedData.lua`, the seed bundled with the
release.

- Accepted contributions are kept in `seed/contributions.json` (repository only) by `<id>@<epoch>`, so the same
  input never counts twice, and a run without new sums leaves the seed and its epoch alone.
- The seed's layout (spec 044, [seed-layout.md](../specs/044-performance/contracts/seed-layout.md)): every different
  `{ catches, pieces }` entry is written once, in a local `P` at the top, and the cells name `P[n]` (16,011 entries of
  epoch 26 are 1,793 tables). The tool reads both this layout and the older one with the entries written out; the addon
  never writes into a table of the seed (`tests/catchdb/seed_shared_test.lua`).
- `-- --reset <mapID>` counts a map only from the newest game version on (after a patch that changed its catch).
- The seed's `pools` (spec 040): the fishing pool names and spots three or more contributions report, minus
  `seed/pool-blocklist.json` (`{ "names": { "<locale>": [{ "name": "...", "why": "..." }] }, "spots": { "<uiMapID>":
  [{ "x": 512, "y": 340, "why": "..." }] } }`, x and y in tenths of a percent, edited by hand; a spot within 8 yards
  is left out), which the seed also carries as `blocked` so every client refuses them.
- `-- --block <id> "why"` leaves a contribution ID out of the seed and tells every client to drop it (the seed's
  `blocked`); `-- --unblock <id>` takes it back. The outlier report of a run says which IDs to look at: fast casting,
  odd item shares, items nobody else reports and odd pieces per catch, in the catch part and in the Luremaster part
  `l` (its items, pieces per extra fish, and extra pieces per catch of a rank; spec 031).
- "Problem reports" (spec 041): the problem reports `r` of the records of this run's input, the newest unit of each
  contribution ID, without blocked IDs and disputed units; read from the input only and never kept
  (`seed/contributions.json` holds no `r`). The auction items the house did not answer in the two newest addon
  versions with the contributions behind each (`candidate for GameData/AuctionUnanswered.lua` at 3; the file is never
  written), the errors of each of those versions grouped by context, message and first stack line, and one line for
  the older versions (`dev` among them). Nothing is printed when no report came.
- "Patch report" (spec 041): while the included contributions hold more than one game version, the maps whose catch the
  newest version changed, with the `-- --reset <mapID>` to run: the catch-weighted share change of places with 100
  catches before and 50 after, at least 0.4 with 200 catches after from 3 contributions, or a new item of 10 catches
  from 3 contributions on a map of 2,000 catches before. A map reset to the newest version is left out. The
  thresholds are the `PATCH_*` constants at the top of the patch report's part of `tools/harvest.mjs`, set against the
  noise of random splits of the players (spec 041 research R9).
- `-- --synthetic 3000` writes a random seed for a load test (never commit it).
- A seed with an item that `OneKeyFishing/GameData/ItemKinds.lua` does not list fails `tests/catalog/kinds_test.lua`:
  give the new item its kind there (fish, containers, trophies, potions, reagents, quest, other) in the same change (specs 014 and 023).
- Format and rules: `specs/002-local-catch-db/contracts/`.

## Packaging

- The package contains only the TOC, the files it lists (the libraries' Lua files of `Libs/` among them),
  `Bindings.xml`, the player manual `README.md`, the sound files (`.ogg`) and textures (`.tga` in `Media/Textures/`)
  under `Media/` and the libraries' license
  files with `Libs/README.md` from `OneKeyFishing/`, plus `LICENSE` and `CHANGELOG.md` from the root (`tools/addon.mjs`); the root `README.md`
  stays out (`.pkgmeta` `ignore`).
- `## Version: @project-version@` is filled in at build time; `package.json` holds the version. An unbuilt addon
  is recognised by the version starting with `@` and shows `dev`.
- The release packager replaces such keywords (and strips `--@debug@`-style blocks) in **every** packaged file,
  so addon Lua and XML must not contain them (`npm run check`).
- The release workflow uses BigWigsMods/packager with `.pkgmeta`, whose `move-folders` makes `OneKeyFishing/`
  the package; the root files land in the same folder, so `ignore` leaves out everything but `LICENSE` and
  `CHANGELOG.md`. The release stops while `CHANGELOG.md` has a `## [Unreleased]` heading.

## Definition of done

A change is done when:

- `npm run check` passes, the full `npm test` passes after the final review and its fixes (not for a change of
  documentation only), and logic that runs without the game has a test;
- a change a player can see or use is in `CHANGELOG.md` under `[Unreleased]` and in the player manual
  `OneKeyFishing/README.md`, in the same commit (fixes of an unreleased feature need no changelog line);
- a new message, module, saved field or cross-module rule is in `CLAUDE.md` and in the area document of
  `docs/architecture/`;
- an assumption only the game can confirm carries a `VERIFY` marker, a row in the feature's `verification.md` and
  a step in its checklist (`docs/checklists/`);
- a finished feature leaves `docs/ROADMAP.md`; a fixed item leaves `docs/tech-debt.md`.

## In game

- `/okf` lists commands; `/okf debug` shows the state report used in bug reports; `/okf share` shows the state of
  the catch exchange.
- Claude cannot run the game, so in-game testing is always handed to the user with a checklist
  (`docs/checklists/`, template and order in its `README.md`).
