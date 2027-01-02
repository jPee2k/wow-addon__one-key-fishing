# OneKeyFishing Constitution

## Core Principles

### I. Blizzard Policy Compliance (NON-NEGOTIABLE)

The addon MUST stay within Blizzard's UI Add-On Development Policy at all times.

- Every game action (cast, hook, apply lure, use or open an item) MUST happen on a real key
  press, through secure action buttons and override bindings.
- Equipping and unequipping the player's own gear belongs to fishing mode, which MUST start and
  end only on a real key press or by Principle III (the exit at a fight's start, a fight's end,
  a death, a logout, the resume after a `/reload`, the login after a crash). The swap MAY finish
  later, once the game answered an earlier swap or the wait for that answer ran out, a cast
  ended, a fight ended, the character was alive again after a death, or the player logged in;
  nothing else MAY start a swap, and no gear change reacts to the bobber, a catch or any other
  game event by itself.
- In a fight the weapons MAY return only on the player's own press of the key that toggles
  fishing mode, through the addon's secure button running the game's own equip command (main and
  off hand only); the addon MUST NOT end a cast by itself.
- The addon MUST NOT react by itself to game events that would replace a player decision: no
  automatic hook on the bobber splash, no sound monitoring, no timed or chained actions (the
  finishing of a fishing mode swap above is not one).
- No external tools, no traffic outside the game, no collection of personal data, no
  advertising, no paid or locked features, no obfuscated code.
- Server-facing work MUST stay light. Auction searches run one request at a time, respect the
  throttle and time out. The catch exchange's addon messages go through one paced queue with an
  hourly byte budget; every send result is read, and a throttle or lockdown backs off.

Rationale: a policy breach can get the addon removed or players banned; no feature is worth it.

### II. Language-Independent Game Data

The game client can run in any language, so the addon MUST NOT depend on localized names.

- Spells, items, skill lines, game objects and zones MUST be matched by ID, never by name.
- A world object the game gives an addon no ID for (a fishing pool) MAY be recognised by its
  localized name, turned at once into the object's ID through a table of names (bundled, learned
  by the client, or shared); the cells, the points, the judgments, the exchange's counts and the
  views hold the ID only. A name table keeps the name with the ID it stands for.
- Where only localized text exists (tooltips), parsing MUST derive the needle from the client's
  own localized data and MUST tolerate case changes in non-ASCII text.
- Every visible string MUST go through `ns.L` with a literal English key; color codes stay
  outside the strings; enUS keys and code usage MUST stay in sync. The only deliberate
  exceptions are shown as they are, without `ns.L`: the debug report, language names written in
  their own language (the language setting), the addon name "OneKeyFishing" with its version
  string, and slash commands: the `/okf` command names, their help descriptions and the `/okf`
  help output are always English, on every client and interface language, because players type
  them in English.
- English is the development language: code, comments, docs, specs, commit messages, branch
  names and pull requests are written in English, whatever language the conversation is in.
  The only exceptions are the translations and language names written in their own language
  (`docs/languages.md`).

Rationale: a fishing addon that works only on English clients fails most of its audience silently.

### III. Safe, Restorable State

Fishing mode changes the player's settings, gear and camera. The player MUST always get the
settings and the gear back, and the camera whenever the mode ends in the same session.

- Every changed CVar and equipped slot MUST be recorded in saved variables *before* it is
  applied, so exit, logout, `/reload` and disconnects restore it, and the next login puts back
  what the saved file still holds after a crash.
- The camera zoom is restored on exit and kept across a `/reload`; a real login forgets it,
  because a zoom from an earlier session means nothing.
- Fishing mode resumes by itself only after a `/reload` (a flag set at logout while the mode is
  on). After a real login it stays off, and the CVars and the gear come back.
- Only what the addon changed is restored, and only while it still holds what the addon put
  there.
- Combat rules MUST be honoured: protected changes wait until combat ends. Equipping is protected
  in combat, weapons too: the weapons return when the fight starts, before the combat lockdown
  (`PLAYER_REGEN_DISABLED`), or in the fight on the player's press of the toggle key through the
  addon's secure button (Principle I); everything else returns after the fight ends.
- A death ends fishing mode: the CVars and the camera come back at once, the gear once the
  character is alive again. No equip is asked of the game while the character is dead or a
  ghost (the game refuses it); the restore waits, also through a `/reload` or a login.
- A renamed, moved or reshaped saved field MUST bump `DB_SCHEMA` with a migration; defaults fill
  missing keys without overwriting player data.

Rationale: leaving a player with a fishing pole in hand or a changed CVar after a crash is a
worse bug than any missing feature.

### IV. Verified Forever API

The target is WoW Forever (Interface `16001`), which runs the Mainline API.

- Only API calls known to exist on Forever may be relied on; facts verified in game are recorded
  in `docs/forever-api.md` (the traps that matter most also in `CLAUDE.md`) and MUST be updated
  when a new one is learned.
- Calls with uncertain behaviour MUST be guarded and degrade gracefully, never error at load.
- Every new WoW API global MUST be added to `.luacheckrc` `read_globals`.
- Behaviour that only the game can show MUST be handed to the user with an in-game test
  checklist; it is not called verified until the user confirms it.

Rationale: Forever mixes classic content with the modern client; guessing the API leads to
silent failures that tests cannot catch.

### V. Checked and Tested Changes

- `npm run check` MUST pass after every change.
- The full `npm test` runs once, when a feature or change is done: after the final review round
  and its fixes. It MUST pass before every commit. In between, only the test files a change added
  or edited, or that failed, are run (`npm test -- <filter>`), never the whole suite.
- A commit that changes only documentation (Markdown files, `*.md`, and nothing else) runs
  `npm run check`, which holds the documentation's checks, and not `npm test`: no test reads a
  Markdown file.
- One test run at a time: a full run never runs beside another test run or a review agent, and a
  review does not run the full suite.
- Logic that can run without the game (Core, the game data, Bags, Skill, Catch, Stats, Prices,
  CatchDB, Comm, Channel, Share, Catalog, statistics window logic) MUST get a new or extended
  test in `tests/` when it changes; stubs live in `tests/wow.lua`.
- Addon code MUST stay Lua 5.1 compatible and free of 5.1/5.3 differences; a failure caused only
  by fengari's Lua 5.3 is fixed in the test or the stub, not by bending the addon.

Rationale: the game cannot be run in CI, so the automated checks are the only gate before a
player sees the code. A full run takes minutes and over 1 GB of memory; two runs side by side and
an endless loop in a test once froze the author's machine (2026-12-09), so the suite runs once, at
the end, alone.

### VI. Simple Module Boundaries

- All files share the addon namespace (`local _, ns = ...`); the TOC order is the load order,
  and a module MAY call a later module only at runtime.
- Modules communicate through `ns.On` / `ns.Fire` messages and documented functions; a new
  message MUST be listed in `CLAUDE.md`.
- All slash commands MUST be declared in one place, `OneKeyFishing/Core/Commands.lua`, which lists
  every command with its English description and the module function it calls at runtime;
  modules MUST NOT register commands themselves.
- The code is layered (Core, Game, Data, View; `CLAUDE.md` Architecture, `docs/architecture/core.md`
  "Layers"): a file MAY use the module tables of its own layer and the ones below, every frame
  lives in `UI/`, and a lower layer MUST NOT name a frame module; `npm run check` enforces it.
- Game data (items, spells, objects, NPCs, places, slots by ID) lives in the layer 0 data model
  `ns.GameData` under `GameData/`, one file per entity, data only: no logic, no `ns.L`, no other
  module (`npm run check` enforces it); addon tuning stays in its module.
- A module split over several files shares its internals through `<Module>.private`; no file
  of another folder reads that table (`npm run check` enforces it).
- Every new feature MUST be built inside this architecture: its data and rules in a module of its
  area, its frames in `UI/`, the two joined by messages and documented functions; a new area adds
  its folder, its `docs/architecture/` document and its `tests/` folder.
- Third-party libraries live in `OneKeyFishing/Libs/`, below layer 0: loaded first in the TOC and
  outside the layer rule. They hold only unchanged third-party code under a license that allows
  redistribution (MIT, public domain or similar), taken from the library's own repository, never
  from another addon's files. The addon uses a library only through its public functions, and every
  call that can raise an error is guarded. A library is added only for a concrete need that the
  feature's plan justifies.
- A part that only the maintainer needs MAY live in its own folder in the repository root
  (`Collect/`, spec 045). It is never released: only `npm run install-addon` adds it, and only when
  the git-ignored `.env` or the environment asks for it; `npm run check` keeps it out of the TOC and
  the package. It loads after every file of the addon, no file of the addon names it, and it MAY
  hold its own frames, its own translation files (`Locales/<code>.lua`, UTF-8 like the addon's) and
  add its own commands to `ns.COMMANDS`. Every other rule of this constitution holds for it. A
  feature for players MUST NOT be built this way.
- Prefer the smallest change that solves the problem; new settings, frames or abstractions need
  a concrete player need, not a hypothetical one.

Rationale: a small addon stays maintainable only while each module has one clear job. A library
is used only where the addon would otherwise have to copy its technique, for example a tab in the
auction house's row that the game's own tab functions cannot add without tainting the bags, shared
with Auctionator through LibStub (spec 038).

## Technical Constraints

- Shipped files live in `OneKeyFishing/` (an optional part of Principle VI is not shipped) and are
  exactly the TOC, the files it lists,
  `Bindings.xml`, the player manual `README.md`, the sound files (`.ogg`) under
  `OneKeyFishing/Media/` and the textures (lower-case `.tga` files) under
  `OneKeyFishing/Media/Textures/`, and the third-party libraries under
  `OneKeyFishing/Libs/<Library>/` (the Lua files the TOC lists and each library's license file)
  with one `Libs/README.md` naming each library, its source repository, commit and license; the
  package adds only `LICENSE` and `CHANGELOG.md` from the repository root. The game plays an
  addon's sound and draws an addon's texture only from the addon folder, and a TOC cannot list
  either; the textures are written by `npm run textures` (`tools/textures.mjs`) and committed.
  `Media/` holds no code and no other file type.
- Lua, TOC and XML files are ASCII-only and lines are at most 120 characters, with four
  exceptions:
  - translation files (`Locales/<code>.lua` other than `enUS.lua`): UTF-8 text in their own
    language;
  - the translated TOC lines `## Notes-<code>` and `## Category-<code>`, which the game's addon
    list shows in the client's language (one pair for every translation with a client locale);
  - string literals in the data-only files under `OneKeyFishing/GameData/` that hold official
    game names per client language (for example NPC names, which no API provides): they MAY be
    UTF-8. Code, identifiers, table keys and comments in those files stay ASCII;
  - files under `OneKeyFishing/Libs/`: unchanged copies of their source, kept as they are.
- Game data from another project's files (a fishing pool's spawn points) MAY be bundled in
  `OneKeyFishing/GameData/` when its license allows redistribution: converted by a tool of the
  repository into the addon's own format (never a copied file), its license notices kept in the
  file's header and in the credits; data under a license that does not allow it (GPL) is only
  read by checks.
- Addon Lua and XML MUST NOT contain packager keywords (`@project-version@`, `--@debug@` blocks);
  this holds for the files under `Libs/` too.
- Every repository root entry is either packaged or listed in the `.pkgmeta` `ignore` list.
- Tooling requires Node.js 18+; `npm run check` enforces the rules above.

Rationale for the textures (1.9.0): the Stranglethorn Fishing Extravaganza's contest map (spec
025) draws soft round areas tinted by band, and no texture of the game fits (a hard rim, a glow
with a hole, or a size the map scales badly; `docs/research/extravaganza-research.md`, section
14). A texture is data like a sound, so it follows the same rule: no code, no TOC line, refused
by `npm run check` in any other place or format.

Rationale for the names and the third-party data (1.10.0): a fishing pool is a server object the
client gives an addon no ID for: its world cursor tooltip is the localized name only, and no
other signal names it (spec 040, the spikes of 2026-12-17). The name is the only input, so it is
allowed at the input and nowhere else. The pools' spawn points exist only in other projects'
data; MIT data is converted into the addon's own format with its notices, GPL data only checked.

## Development Workflow

- Work happens on `develop`; `main` changes only by merging `develop` through a pull request
  with a green `check` job. Nothing is pushed directly to `main`.
- `package.json` version MUST equal the newest `CHANGELOG.md` entry; unreleased changes are
  collected under `## [Unreleased]`, which MUST be removed before a release.
- A release is a bare version tag (`1.0.0`) on a `main` commit; the release workflow builds and
  publishes it. Steps and the policy checklist live in `docs/publishing.md`.
- A change a player can see or use updates `CHANGELOG.md` (`[Unreleased]`) and the manual
  `OneKeyFishing/README.md` in the same commit (fixes of an unreleased feature need no changelog
  line); architecture changes update `CLAUDE.md` (the module map, the messages, the cross-module
  rules) and the area document in `docs/architecture/`; a finished feature leaves
  `docs/ROADMAP.md`; finished plans go into `docs/history/`.

## Governance

This constitution supersedes other practices where they conflict; `CLAUDE.md` holds the runtime
development guidance and MUST stay consistent with it.

- Amendments are made through `/speckit-constitution`, reviewed by the project author and
  committed together with any guidance files they affect.
- Versioning follows semantic versioning: MAJOR for removing or redefining a principle, MINOR
  for a new principle or section or materially expanded guidance, PATCH for clarifications.
- Every spec, plan and review MUST check compliance with the principles above; a deviation
  MUST be justified in the plan's complexity tracking, and Principle I allows no deviation.

**Version**: 1.11.0 | **Ratified**: 2026-10-24 | **Last Amended**: 2026-12-31
