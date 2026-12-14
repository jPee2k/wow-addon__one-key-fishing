# Implementation Plan: A Switch for Alt+Click on Fishing Gear

**Branch**: `039-gear-alt-click` | **Date**: 2026-12-14 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/039-gear-alt-click/spec.md`

## Summary

The change has three parts:

- **The switch.** One account setting, `settings.gearAltClick` (default on), with a checkbox on the "Fishing gear"
  settings page. When it is off, the addon's hook on the game's item click handler does nothing.
- **Left button only.** The same hook also stops at any button but the left one, read with `GetMouseButtonClicked()`.
- **Texts and keys.** With the switch off, the item tooltip, the minimap tooltip and the page's hint and message drop
  every mention of Alt+Click. The two key bindings move from "AddOns" to their own group "OneKeyFishing" in Options ->
  Keybindings, through their `category` in `Bindings.xml`, and the two texts that name the old place change with them.

No module, message or saved shape is new beyond one setting. Two assumptions only the game can confirm carry markers:
the button's name inside the handler (V124) and the key group (V125).

## Technical Context

**Language/Version**: Lua 5.1 (WoW Forever client, Interface 16001); tests run in fengari (Lua 5.3)

**Primary Dependencies**: the WoW Forever API: `HandleModifiedItemClick` via `hooksecurefunc`,
`GetMouseButtonClicked`, `TooltipDataProcessor`, and the `Bindings.xml` categories

**Storage**: `OneKeyFishingDB.settings.gearAltClick` (account wide, boolean, default `true`)

**Testing**: `npm test -- <filter>` (fengari with `tests/wow.lua` stubs) and `npm run check`; the full `npm test` once
at the end

**Target Platform**: WoW Forever 1.60.1, any client language

**Project Type**: game addon (UI layer change, a key file change)

**Performance Goals**: none beyond today (one table read per modified click or item tooltip)

**Constraints**: no game menus (spec 029); every text through `ns.L` with nine translations; ASCII Lua and XML, lines
of 120 characters at most; a `Bindings.xml` change needs a game restart

**Scale/Scope**:
- Code: `UI/ItemHooks.lua`, `UI/Settings.lua`, `UI/Minimap.lua`, `Core/Core.lua` (the default, the V125 comment),
  `Fishing/Action.lua` (one text key), `Bindings.xml`, `Locales/` (6 keys × 10 files), `.luacheckrc`,
  `tests/wow.lua`.
- Tests: 5 test files.
- Docs: the manual, the changelog, 4 docs and 1 new checklist.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I. Blizzard policy | No game action is added. The hook only edits the saved gear list on the player's own click, as today. The key group changes no binding's body. | Pass |
| II. Language-independent | Items stay matched by ID (`ns.ItemIDFromLink`). Every new text goes through `ns.L` with a literal English key and nine translations. The replaced keys are removed everywhere. The group's title "OneKeyFishing" is the addon name, not translated. | Pass |
| III. Safe, restorable state | One new settings key, filled by `ApplyDefaults`. Nothing renamed, moved or reshaped, so no `DB_SCHEMA` bump. Fishing mode's swap and restore are untouched. | Pass |
| IV. Verified Forever API | `GetMouseButtonClicked` exists in the client export. It is guarded (`GetMouseButtonClicked and ...`) and goes into `.luacheckrc`. Its value inside the handler is V124, and the key group is V125: both are checklist steps. A wrong guess degrades to today's behaviour: any button works, or the keys stay findable. | Pass |
| V. Checked and tested | Tests are extended for the hook, the tooltips, the minimap tooltip and the gear page; `npm run check` covers the texts. The full suite runs once at the end. | Pass |
| VI. Simple boundaries | Everything is in `UI/` (layer 3), plus one default in Core and one text key in `Fishing/Action.lua`. No new module, message or command. The smallest change: one checkbox, with no key choice (research R1). | Pass |

**Post-design re-check (after Phase 1)**: unchanged, all pass; nothing to track under Complexity Tracking.

## Project Structure

### Documentation (this feature)

```text
specs/039-gear-alt-click/
├── spec.md
├── plan.md              # this file
├── research.md          # R1-R8: facts from the client export, decisions
├── data-model.md        # the one setting
├── contracts/
│   └── alt-click.md     # the click's order of checks, the texts by the switch, the key group
├── quickstart.md        # tests and the in-game steps
├── verification.md      # V124, V125
├── checklists/
│   └── requirements.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
OneKeyFishing/
├── Bindings.xml               # category="BINDING_HEADER_ONEKEYFISHING", no header attribute (R7)
├── Core/Core.lua              # settings default gearAltClick = true; VERIFY(V125) at BINDING_HEADER_ONEKEYFISHING
├── Fishing/Action.lua         # the "No key is bound" text names Options -> Keybindings -> OneKeyFishing
├── UI/ItemHooks.lua           # the switch, then the left button (VERIFY(V124)), then the tooltip lines by the switch
├── UI/Settings.lua            # gear page: the checkbox, the hint and the message by the switch, the redraw on
│                              #   SETTINGS_CHANGED; main page: the keys hint
├── UI/Minimap.lua             # the Alt+Click line only with the switch on
├── Locales/enUS.lua + 9       # 4 new keys, 2 replaced keys (R5)
└── README.md                  # the manual: Alt+Click and its switch, the left button, the key group (two places)

tests/
├── wow.lua                    # stub GetMouseButtonClicked (settable)
└── ui/
    ├── alt_click_test.lua     # switch, button, routes
    ├── tooltips_test.lua      # the tooltip lines with the switch off
    ├── minimap_tooltip_test.lua
    ├── gear_page_test.lua     # checkbox, hint, message, page ways with the switch off
    └── settings_main_test.lua # the keys hint

.luacheckrc                    # GetMouseButtonClicked in read_globals
CHANGELOG.md                   # [Unreleased]
docs/architecture/ui.md, docs/architecture/fishing-mode.md, docs/architecture/core.md (the field),
docs/notifications.md (the error's text), docs/checklists/gear-alt-click.md (+ its README.md list),
docs/forever-api.md (the facts of R1, R3, R7)
```

**Structure Decision**: The existing layout; the change lives in the UI layer, plus the settings default, one text
key in `Fishing/Action.lua` and the key file. No new folder, module, message or command.

## Implementation notes

- **Order of the checks in the hook** (contract): the switch, the button, Alt alone, the item ID, then
  `Gear.ToggleItem`. The switch comes first, so a player who turned it off sees nothing at all.
- **The tooltip**:
  - a listed item uses `L["OneKeyFishing: fishing gear"]` with the switch off and the current key with it on;
  - the add hint is shown only with the switch on.
- **The gear page**:
  - the checkbox comes from the page's `CreateSettingCheckbox(page, "gearAltClick", L[...])`, placed under the
    "Add an item" header;
  - the hint, the name box and the status line move down 28 px;
  - `Refresh` sets the hint text, and the name box's error picks its key when shown;
  - `ns.On("SETTINGS_CHANGED", ...)` with the key `"gearAltClick"` redraws the page;
  - the checkbox's own state is redrawn on `OnShow`, like the other checkboxes.
- **`Bindings.xml`**: keep the binding bodies and names. Only `category` changes and `header` is dropped. The comment
  above `BINDING_HEADER_ONEKEYFISHING` in `Core/Core.lua` names the new place and carries V125.
- **The two replaced keys**: delete them from `enUS.lua` and all nine translations in the same change. The new keys
  get their translations in the same change too (`docs/languages.md` for the terms: "Keybindings" as the game's own
  menu name in each language).

## Complexity Tracking

None: no deviation from the constitution.
