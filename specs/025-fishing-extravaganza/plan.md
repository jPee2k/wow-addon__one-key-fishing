# Implementation Plan: The Stranglethorn Fishing Extravaganza Helper

**Branch**: `025-fishing-extravaganza` | **Date**: 2026-12-09 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/025-fishing-extravaganza/spec.md`; the facts and the author's decisions in
sections 1 to 17 of [extravaganza-research.md](../../docs/research/extravaganza-research.md)

## Summary

A new area `Contest/` (layer 2, one module `ns.Contest` in four files, [research.md](research.md) R1) knows the next
contest from the realm clock (R2), corrected by the game's calendar when it lists holiday 301 (R3), and shows times as
the player's game clock does (R4). It gives the notices before the start once per account and contest (R5), the start,
the first winner (Riggle's yell by NPC ID, R6) and the end, only on a character with Fishing (R7), held in instances and
fights (R9 keeps the state). It counts the Tastyfish with a pace from the contest's fishing time (R10), pins Riggle at 40
once (R11), and tells 40, a rare contest fish and the own win by a new message `CONTEST_NOTICE` that the toast and the
sound modules follow (R12); each notice's chat line carries a link that opens the window (R13, in place of a clickable
toast). It builds the contest map, a 50 x 50 grid of the players' contest points, from a new seed table written by
`npm run harvest` plus the held records (R17). Three new UI files: the window with the tabs "Contest" and "Guide"
(R14, R16), the map layer for the world map, the zone map and the minimap (R20 to R22), the settings page (R18); the
indicator and the compact view get the counter (R15); the minimap menu and tooltip a contest line, `/okf event` and a
debug section (R23). The game data by ID in `GameData/Extravaganza.lua` (R24).

## Technical Context

**Language/Version**: Lua 5.1 (WoW Forever client 1.60.1, Interface 16001); tests in fengari (Lua 5.3); the harvest in
Node.js 18+

**Primary Dependencies**: the WoW API: `C_DateAndTime.GetCurrentCalendarTime`, `GetServerTime`, `C_Calendar`
(`OpenCalendar`, `GetMonthInfo`, `GetNumDayEvents`, `GetDayEvent`), `C_ChatInfo.InChatMessagingLockdown`,
`CHAT_MSG_MONSTER_YELL`, `QUEST_TURNED_IN`, `IsTitleKnown`, `C_UnitAuras.GetPlayerAuraBySpellID`, `C_Item.GetItemCount`,
`C_Map` (`GetBestMapForUnit`, `GetPlayerMapPosition`, `GetMapWorldSize`), `C_Minimap.GetViewRadius`, `GetPlayerFacing`,
`WorldMapFrame:AddDataProvider`, `MapCanvasDataProviderMixin` / `MapCanvasPinMixin`, `EventRegistry` ("SetItemRef"),
`IsInInstance`; the addon's toasts, map pin, place list, windows, settings pages, minimap menu. No library.

**Storage**: `OneKeyFishingDB.contest` (the notices shown per contest), eight keys in `OneKeyFishingDB.settings`,
`OneKeyFishingCharDB.contest` (pin, fishing time, winners heard, win, title end); new keys with defaults, no
`DB_SCHEMA` bump ([data-model.md](data-model.md)). The seed gains a `contest` table.

**Testing**: while building, only the new or edited test files (`npm test -- contest`); the full `npm test` once, after
the final review round and its fixes, alone (constitution V, 1.8.0). `npm test` (fengari; `tests/wow.lua` stubs to add: the calendar time and the server time, `C_Calendar`, the
monster yell, `QUEST_TURNED_IN`, `IsTitleKnown`, `GetItemCount` per item, `C_Map` points, `C_Minimap.GetViewRadius`, a
map canvas with `AddDataProvider`, `EventRegistry`), `tests/tools/harvest_test.mjs` (the contest table), `npm run check`
(luacheck, layers with the new `Contest` folder, locales, docs, the command in the manual)

**Target Platform**: WoW Forever (Mainline API), Windows and macOS clients

**Project Type**: game add-on (single folder `OneKeyFishing/`) and its Node tools

**Performance Goals**: nothing per frame outside Stranglethorn Vale; the week's checks are one at login and a ticker of
15 min (15 s within the last hour); the contest map built once in frame steps and again only when the map's stamp
changes; the minimap layer moves one container at most every 0.05 s on map 1434, rebuilt only on zoom, zone or data;
the world map layer redraws only on its provider's callbacks

**Constraints**: no game action by the addon (constitution I); the world map: one provider, one permanent pin, no hook,
no map set, opened or panned (R20); the toast never takes the mouse (R13); calendar and yell values checked for secrets;
the author's in-game checks only on a Sunday; every text through `ns.L` with nine translations, none at load; game data
by ID; new files need a game restart

**Scale/Scope**: new files: `GameData/Extravaganza.lua`, `Contest/Schedule.lua`, `Contest/Progress.lua`,
`Contest/Notices.lua`, `Contest/Map.lua`, `UI/ContestWindow.lua`, `UI/ContestMapLayer.lua`, `UI/ContestSettings.lua`,
`Media/Textures/contest_area.tga`; changed: `UI/Indicator.lua`, `UI/StatsCompact.lua`, `UI/Toast.lua`, `UI/Minimap.lua`,
`Fishing/Sound.lua`, `Core/Core.lua` (defaults), `Core/Commands.lua`, `Core/Debug.lua`, the TOC, ten locale files
(about 90 texts), `tools/harvest.mjs`, `tools/addon.mjs` (the layer, the media rule and the packaging for `Media/Textures/*.tga`), a new
`tools/textures.mjs` (`npm run textures`, writes the soft spot), the constitution 1.9.0 (the texture in `Media/`), `CatchDB/Views.lua` (`CatchDB.EachCountedRecord`, research R17),
`Core/MapPin.lua` (the `auto` argument, R11), the seed; one checklist

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Policy | The helper shows, tells and pins; it never casts, hooks, equips, uses an item or turns in. No reaction to the bobber. The pin at 40 follows the count in the bags (a toast and a waypoint, as the next-rank pin of spec 024), not a game action; its popup over the player's own pin is the addon's. Server-facing work stays light: one `C_Calendar.OpenCalendar` per login (as Blizzard's calendar button), no other request | Pass |
| II. Language-independent data | Items, quest, title, aura, map and NPCs by ID; Riggle's yell by the GUID's NPC ID, never by its text; weekday and time formats from the client's own strings; about 90 new texts through `ns.L` with nine translations, none looked up at load | Pass |
| III. Safe, restorable state | No CVar, gear or camera change; the two clock CVars are read only. New saved keys with defaults, nothing renamed or reshaped; a contest's state is replaced when its ID changes | Pass |
| IV. Verified Forever API | Every call new to the addon is in the client's API documentation (build 70685 = 71346); the behaviours only the game shows carry V107 to V115 ([verification.md](verification.md)) with a checklist for a Sunday; calendar, yell and aura reads are guarded (`ns.IsSecret`, lockdown, `pcall` where the API may be missing) and degrade to the clock | Pass |
| V. Checked and tested | While building only the new or edited test files run; the full suite once, after the final review (tasks T070). Tests for the schedule across midnight and realm zones, the calendar's correction, the thresholds and their once, the held notices, the yells, the pace, the pin's once, the toasts' message, the contest map from the seed and from held records, the bands, the list's order, the settings and the main switch, the views' texts, the map layer's choice of squares, the harvest's table ([quickstart.md](quickstart.md)); each fails before the change | Pass |
| VI. Simple boundaries | A new area folder with its document and tests (CLAUDE.md); the rules in layer 2, the frames in `UI/`, joined by `CONTEST_NOTICE` and `CONTEST_CHANGED` (listed in CLAUDE.md) and `Contest` functions; the command in `Core/Commands.lua`; `Fishing/Sound.lua` (layer 1) hears the message, names no layer 2 module | Pass |

| Technical Constraints | `Media/` holds only `.ogg` sounds today; the contest map's soft spot is the addon's own `Media/Textures/contest_area.tga` (no Blizzard texture fits, research §14). The constitution is amended to 1.9.0 in the same change as the check and the packaging (tasks T039) | Pass after the amendment |

**Post-design re-check (after Phase 1)**: unchanged, all pass. No complexity to justify. One change to the spec's wording
comes from the design (R13: the chat line's link opens the window instead of a click on the toast, which takes no
mouse); the author confirmed it on 2026-12-09.

## Project Structure

### Documentation (this feature)

```text
specs/025-fishing-extravaganza/
├── spec.md                    # the spec
├── plan.md                    # this file
├── research.md                # Phase 0: decisions R1-R25
├── data-model.md              # Phase 1: the saved keys, the contest's phases, the contest map, the seed table
├── contracts/contest.md       # Phase 1: ns.Contest, the messages, the seed table, the UI entry points, the texts
├── quickstart.md              # Phase 1: what the tests prove, the in-game steps on a Sunday
├── verification.md            # V107-V115 (open)
├── checklists/requirements.md
└── tasks.md                   # /speckit-tasks
```

### Source Code (repository root)

```text
OneKeyFishing/
├── OneKeyFishing.toc         # GameData\Extravaganza.lua after GameData\TownFactions.lua; Contest\Schedule.lua,
│                             # Progress.lua, Notices.lua, Map.lua after Catalog\BestCatches.lua; UI\ContestMapLayer.lua,
│                             # UI\ContestWindow.lua before UI\ShareNotice.lua; UI\ContestSettings.lua after
│                             # UI\TransferPage.lua
├── GameData/Extravaganza.lua # new: IDs, NPC points, rewards, schedule numbers (R24)
├── Contest/Schedule.lua      # new: realm clock, next contest, phase, calendar, time texts (R2-R4; VERIFY V107, V108)
├── Contest/Progress.lua      # new: count, pace, win, title, winners heard, checklist (R10, R6; VERIFY V109, V111)
├── Contest/Notices.lua       # new: thresholds, contest notices, held notices, toasts' message, pin at 40 (R5-R8, R11,
│                             # R12)
├── Contest/Map.lua           # new: the contest grid from the seed and held records, bands, place sums (R16, R17, R19)
├── UI/ContestWindow.lua      # new: the window, its two tabs, the chat link (R13, R14, R16; VERIFY V110, V112)
├── UI/ContestMapLayer.lua    # new: world map and zone map provider, minimap overlay (R20-R22; VERIFY V113-V115)
├── UI/ContestSettings.lua    # new: the "Extravaganza" page (R18)
├── UI/Indicator.lua          # the two counter lines (R15)
├── UI/StatsCompact.lua       # the counter line and "Master Angler until" (R15)
├── UI/Toast.lua              # CONTEST_NOTICE (R12)
├── UI/Minimap.lua            # the menu entry and the tooltip line (R23)
├── Fishing/Sound.lua         # the rare sound of CONTEST_NOTICE (R12)
├── Core/Core.lua             # defaults of the settings and both contest tables
├── Core/Commands.lua         # /okf event
├── Core/Debug.lua            # the "Contest" section
├── CatchDB/SeedData.lua      # the contest table (written by npm run harvest)
├── Media/Textures/contest_area.tga # new: the soft spot, white radial gradient (npm run textures)
└── Locales/*.lua             # the new texts, ten files
tools/
├── harvest.mjs               # the contest table: build, write, check (R17)
├── addon.mjs                 # Contest in the layers (2), the folder list and the test-folder map;
│                             # Media/Textures/*.tga in mediaProblems and in the packaged files
├── build.mjs                 # the header comment: the textures are packaged
└── textures.mjs              # new: npm run textures writes Media/Textures/contest_area.tga
tests/
├── contest/ (new): next_contest_test.lua, schedule_calendar_test.lua, schedule_text_test.lua, thresholds_test.lua,
│   notices_held_test.lua, notices_contest_test.lua, counter_test.lua, checklist_test.lua, progress_win_test.lua,
│   pin_test.lua, squares_test.lua, map_held_test.lua, places_test.lua, settings_test.lua, describe_test.lua (a test
│   names its subject, never a module file of its area: `npm run check`, testNameProblem)
├── ui/ contest_tabs_test.lua, contest_layer_test.lua, extravaganza_page_test.lua, indicator_contest_test.lua,
│   stats_compact_contest_test.lua, minimap_contest_test.lua, toast_contest_test.lua   # new
├── tools/media_check_test.mjs  # the texture rule and its packaging
├── catchdb/each_counted_record_test.lua, core/command_event_test.lua   # new
├── tools/harvest_test.mjs    # the contest table
└── wow.lua                   # the stubs listed above
docs/
├── architecture/contest.md (new), core.md (saved keys, messages), ui.md (the window, the layer, the page), catch-db.md
│   (the seed table), game-data.md (Extravaganza), README.md (index)
├── checklists/extravaganza.md (new), checklists/README.md (its row)
├── forever-api.md (the facts confirmed on a Sunday), research/extravaganza-research.md (status), ROADMAP.md (the item
│   leaves when the feature is done), development.md (the textures in Media/, their check and packaging, npm run
│   textures)
.specify/memory/constitution.md   # 1.9.0: textures (.tga) under Media/Textures/ (T039, /speckit-constitution)
README.md                     # the Media/ line: sounds and textures
CLAUDE.md                     # the module table (GameData, Contest, the UI files), the layer table, the two messages,
                              # 025 in the list of features with a verification.md
CHANGELOG.md, OneKeyFishing/README.md   # under [Unreleased]: the helper, its page, /okf event
```

**Structure Decision**: a new area folder `Contest/` in layer 2 (its document `docs/architecture/contest.md`, its tests
`tests/contest/`), its data in `GameData/`, its frames in `UI/`. Two new messages, one new command, one new media file.

## Complexity Tracking

| Deviation | Why it is needed | Simpler alternative rejected because |
|---|---|---|
| A texture file in `Media/` (constitution 1.8.0 allows only `.ogg` sounds there); amended to 1.9.0 by T039 | The contest areas are soft patches coloured by band (`SetVertexColor`); they need a white radial gradient with alpha | No Blizzard texture is a soft white spot (quest and dig site blobs are drawn by the engine, research §14); a hard circle or a square reads as a grid, and a client texture by path or ID would need its own VERIFY, while a shipped file is known to exist |
