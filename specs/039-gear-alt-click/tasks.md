---

description: "Task list for spec 039: a switch for Alt+Click on fishing gear, the left button only, the key group"
---

# Tasks: A Switch for Alt+Click on Fishing Gear

**Input**:
- `specs/039-gear-alt-click/`: spec, plan, research R1-R8, data-model, `contracts/alt-click.md`, quickstart,
  verification V124-V125;
- the author's quiz of 2026-12-14, recorded in the spec.

**Tests**: included (CLAUDE.md and constitution V: a change of logic that runs without the game gets a test).
- Tests run in fengari (Lua 5.3); the addon stays free of 5.1/5.3 differences.
- While building, run only the test files a task adds or edits, or that fail (`npm test -- <filter>`).
- The full `npm test` runs once, after the final review (T027).

**Paths**: addon files under `OneKeyFishing/`, tests under `tests/<area>/`, documents in the repository root.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task)
- **[Story]**:
  - US1: turn Alt+Click off;
  - US2: texts that match the switch;
  - US3: only the left button;
  - US4: the key group.

## Architecture rules for this change (CLAUDE.md, constitution I to VI)

- **The UI layer**:
  - the click and the item tooltip in `UI/ItemHooks.lua`;
  - the gear page and the main page's keys hint in `UI/Settings.lua`;
  - the minimap tooltip in `UI/Minimap.lua`.

  `Fishing/Gear.lua` does not change (research R2). `Gear.ToggleItem`, `AddItem`, `RemoveItem`, `AddAll` and
  `ClearPole` stay as they are.
- **Saved key**, from data-model.md verbatim: `gearAltClick` in `OneKeyFishingDB.settings` (account wide),
  "boolean", default "`true`", written by "the "Fishing gear" page's checkbox (`CreateSettingCheckbox`, fires
  `SETTINGS_CHANGED("gearAltClick")`)". There is no `DB_SCHEMA` bump, no migration and no setter function.
- **The click's order of checks** (`contracts/alt-click.md`):
  1. the switch;
  2. the button: a non-empty name other than `"LeftButton"` stops the click;
  3. Alt alone;
  4. the item ID;
  5. `Gear.ToggleItem`.
- **Texts**:
  - every new key lands in `enUS.lua` and its nine translations (`deDE`, `esES`, `esMX`, `frFR`, `koKR`, `ptBR`,
    `ukUA`, `zhCN`, `zhTW`) in the same task as its first use, because `npm run check` reports a key without a use
    and a use without a key;
  - a replaced key leaves all ten files in the same task;
  - colour codes stay outside the strings;
  - no `L[...]` while the files load;
  - in each translation, "Options -> Keybindings" follows the words that file already uses for that path in the old
    key.
- **No new module, message or command.** `SETTINGS_CHANGED` gets the key `"gearAltClick"`.
- **`Bindings.xml` changed**: the author restarts the game after the update.
- **VERIFY markers** (verification.md):
  - `-- VERIFY(V124): <what>` at the button check in `UI/ItemHooks.lua`;
  - `-- VERIFY(V125): <what>` at `BINDING_HEADER_ONEKEYFISHING` in `OneKeyFishing/Core/Core.lua`. `npm run check`
    reads markers in Lua files only.

---

## Phase 1: Setup

- [X] T001 Record the baseline, without a full run (constitution V):
  - the counts of Lua files and globals from `npm run check`;
  - the test counts of `npm test -- ui/alt_click ui/tooltips ui/minimap_tooltip ui/gear_page ui/settings_main`.

**Checkpoint**: the baseline is noted in the commit's working notes.

---

## Phase 2: Foundational (the stub, the global, the setting)

- [X] T002 [P] Stub `GetMouseButtonClicked` in `tests/wow.lua`:
  - it returns the settable global `mouse_button`, default `"LeftButton"`;
  - list it in the header's "Game data a test can set" as `mouse_button = "RightButton"   GetMouseButtonClicked
    (spec 039)`;
  - add `GetMouseButtonClicked` to `read_globals` in `.luacheckrc` (constitution IV).
- [X] T003 [P] In the settings defaults of `OneKeyFishing/Core/Core.lua`, add `gearAltClick = true` ("boolean",
  default "`true`"). Its comment says: Alt+Click on items adds or removes fishing gear (`UI/ItemHooks.lua`, spec 039),
  written by the "Fishing gear" page's checkbox. There is no `DB_SCHEMA` bump.

**Checkpoint**: `npm run check` passes; `npm test -- ui/alt_click` passes unchanged.

---

## Phase 3: User Story 1 - Turn Alt+Click off (Priority: P1) 🎯 MVP

**Goal**: one checkbox on the "Fishing gear" page stops the addon's Alt+Click in every place; the page's own ways keep
working.

**Independent Test**:
1. Untick the box.
2. Alt+click a pole, a listed item and a chat link: no change, no chat line.
3. Use "Add" on the page: the item is listed.

### Tests for User Story 1 (write first; they fail before T006-T007)

- [X] T004 [US1] In `tests/ui/alt_click_test.lua`, with `ns.db.settings.gearAltClick = false`, an Alt+click changes
  nothing and prints nothing (FR-002) for each of these, through `HandleModifiedItemClick(Link(id))`, the route the
  bags and the chat links share:
  - an item the player has;
  - a listed item;
  - the chosen pole.

  Also test:
  - the default is `true`, and the existing cases still pass with it;
  - set back to `true`, the next click adds the item at once (FR-004).
- [X] T005 [P] [US1] In `tests/ui/gear_page_test.lua`, test that:
  - the page has a checkbox labelled `L["Alt+Click items to add or remove fishing gear"]` under "Add an item", checked
    by default;
  - a click on it writes `settings.gearAltClick` and fires `SETTINGS_CHANGED` with `"gearAltClick"`;
  - with the setting off, "Add" on a "Your items" row, "Add all", "Remove" on a listed row and a typed name each still
    change the gear (FR-001, FR-007).

### Implementation for User Story 1

- [X] T006 [US1] In `OnModifiedItemClick` of `OneKeyFishing/UI/ItemHooks.lua`, return first when
  `ns.db.settings.gearAltClick` is not `true`. Update the file's header comment to name the switch.
- [X] T007 [US1] In `CreateGearPage` of `OneKeyFishing/UI/Settings.lua`:
  - add `CreateSettingCheckbox(page, "gearAltClick", L["Alt+Click items to add or remove fishing gear"])` under the
    "Add an item" header, at -458, with its label width at most 560;
  - move the hint to -486, the name box to -526 and the status line to -554 (research R6, after the review);
  - the checkbox's state needs no code of its own: `CreateCheckbox` already sets it in its own `OnShow`.

  Add the key `"Alt+Click items to add or remove fishing gear"` to `OneKeyFishing/Locales/enUS.lua` and its nine
  translations. Each translation writes "Alt+Click" the way that file already does, for example the German
  "Alt+Klick" and the French "Alt+Clic".

**Checkpoint**: `npm run check` passes; `npm test -- ui/alt_click ui/gear_page` pass.

---

## Phase 4: User Story 2 - Texts that match the switch (Priority: P2)

**Goal**: with the switch off, no tooltip, hint or message of the addon mentions Alt+Click. With it on, every text is
as today.

**Independent Test**:
1. Turn the box off.
2. Hover a listed item, a held fishing item and the minimap button.
3. Read the page's hint and type an unknown name: no Alt+Click anywhere.
4. Turn the box on: today's texts are back.

### Tests for User Story 2 (write first; they fail before T011-T014)

- [X] T008 [P] [US2] The new cases go into `tests/ui/tooltips_test.lua`. In `tests/ui/alt_click_test.lua`, only the
  existing tooltip checks are updated, so that they set the switch on. With the setting off:
  - a listed item's tooltip holds `L["OneKeyFishing: fishing gear"]` and not the "(Alt+Click to remove)" key;
  - a held fishing item shows no `L["OneKeyFishing: Alt+Click to add to fishing gear"]`;
  - with the setting on, both are as before (FR-005, SC-003).
- [X] T009 [P] [US2] In `tests/ui/minimap_tooltip_test.lua`, `L["Alt+Click items in your bags to add fishing gear."]`
  is in the minimap tooltip only while the setting is on (FR-005).
- [X] T010 [US2] In `tests/ui/gear_page_test.lua`, the hint under "Add an item":
  - with the setting on, it is the two current keys;
  - with it off, it is `L["Add an item from Your items above, or type its name. Remove it with Remove in the list."]`;
  - a change of the setting while the page is shown (`ns.Fire("SETTINGS_CHANGED", "gearAltClick")`) redraws it at
    once.

  An unknown typed name gives the current "Item not found..." key with the setting on and
  `L["Item not found. Check the name."]` with it off (FR-006).

### Implementation for User Story 2

- [X] T011 [US2] In `OnItemTooltip` of `OneKeyFishing/UI/ItemHooks.lua`:
  - a listed item adds `L["OneKeyFishing: fishing gear"]` while `gearAltClick` is off, and the current key while it
    is on;
  - the "add" branch runs only while it is on.

  Add the key `"OneKeyFishing: fishing gear"` to `enUS.lua` and its nine translations, each the existing "(Alt+Click
  to remove)" line of that file without its bracket.
- [X] T012 [P] [US2] In the tooltip of `OneKeyFishing/UI/Minimap.lua`, show the line `L["Alt+Click items in your bags
  to add fishing gear."]` only while `ns.db.settings.gearAltClick` is true. Leave the blank line and the click lines
  around it as they are.
- [X] T013 [US2] In `CreateGearPage` of `OneKeyFishing/UI/Settings.lua`:
  - the hint's text is set in `Refresh` by the switch: the two current keys on, the new hint key off;
  - `AddItem`'s error picks `L["Item not found. Check the name, or Alt+Click the item in your bags."]` or
    `L["Item not found. Check the name."]` by the switch;
  - `ns.On("SETTINGS_CHANGED", function(key) if key == "gearAltClick" then Refresh() end end)`.

  `Refresh` already returns while the page is hidden; the `OnShow` refresh catches up.
- [X] T014 [US2] Add the keys `"Add an item from Your items above, or type its name. Remove it with Remove in the
  list."` and `"Item not found. Check the name."` to `OneKeyFishing/Locales/enUS.lua` and the nine translations, in
  the same change as T013:
  - "Your items" and "Remove" are written as each file already names them (`L["Your items"]`, `L["Remove"]`);
  - the message is the existing "Item not found..." line of each file without its Alt+Click part.

**Checkpoint**: `npm run check` passes; `npm test -- ui/tooltips ui/alt_click ui/minimap_tooltip ui/gear_page` pass.

---

## Phase 5: User Story 3 - Only the left button (Priority: P3)

**Goal**: an Alt+click with any button but the left one never changes the fishing gear.

**Independent Test**:
1. With the box on, Alt+right-click a listed item: it stays.
2. Alt+left-click it: it is removed.

### Tests for User Story 3 (write first; they fail before T016)

- [X] T015 [US3] In `tests/ui/alt_click_test.lua`, with the setting on:
  - `mouse_button = "RightButton"` (and `"MiddleButton"`): an Alt+click on a listed item and on a held item changes
    nothing and prints nothing;
  - `"LeftButton"`: as before;
  - `""` (a click path that sets no button): the click goes through (V124's fallback);
  - Alt with Shift or Ctrl held still does nothing (FR-003).

  Reset `mouse_button` after each case.

### Implementation for User Story 3

- [X] T016 [US3] In `OnModifiedItemClick` of `OneKeyFishing/UI/ItemHooks.lua`, after the switch:
  `local button = GetMouseButtonClicked and GetMouseButtonClicked()`. Return when `button` is a non-empty string other
  than `"LeftButton"`. The marker: `-- VERIFY(V124): GetMouseButtonClicked() inside HandleModifiedItemClick names the
  click's button for a bag slot, a character panel slot, a bag addon's slot and a chat link; an empty value passes`.
  After the code review of 2026-12-14 the button is asked only for a call with an item location (a slot); a chat link
  is not asked (research R3), and the marker names the slots only.

**Checkpoint**: `npm test -- ui/alt_click` passes; `npm run check` lists V124.

---

## Phase 6: User Story 4 - The addon's own group in the key bindings (Priority: P3)

**Goal**: the two keys sit in a group "OneKeyFishing" in Options -> Keybindings, keep their bindings, and the texts name
the new place.

**Independent Test**:
1. Restart the game.
2. Options -> Keybindings shows "OneKeyFishing" with both keys bound as before.
3. The main page's hint names the place.

### Tests for User Story 4 (write first; it fails before T019)

- [X] T017 [US4] In `tests/ui/settings_main_test.lua`, the main page holds
  `L["Change them in Options -> Keybindings -> OneKeyFishing."]` (FR-008).

### Implementation for User Story 4

- [X] T018 [P] [US4] In `OneKeyFishing/Bindings.xml`:
  - both bindings get `category="BINDING_HEADER_ONEKEYFISHING"`;
  - remove `header="ONEKEYFISHING"` from the first;
  - the names (`ONEKEYFISHING_ACTION`, `ONEKEYFISHING_TOGGLE`), the bodies and the XML comment stay.

  In `OneKeyFishing/Core/Core.lua`, the comment above `BINDING_HEADER_ONEKEYFISHING` names Options -> Keybindings ->
  OneKeyFishing and why the global is set at load (the group's title), and carries
  `-- VERIFY(V125): the Keybindings window shows the category BINDING_HEADER_ONEKEYFISHING as a group "OneKeyFishing"
  with both keys, the keys bound before kept`.
- [X] T019 [US4] Replace the keys `"Change them in Options -> Keybindings -> AddOns -> OneKeyFishing."` (in
  `OneKeyFishing/UI/Settings.lua`) and `"No key is bound to 'Fishing action'. Bind one in Options -> Keybindings ->
  AddOns -> OneKeyFishing."` (in `OneKeyFishing/Fishing/Action.lua`) with:
  - `"Change them in Options -> Keybindings -> OneKeyFishing."`;
  - `"No key is bound to 'Fishing action'. Bind one in Options -> Keybindings -> OneKeyFishing."`.

  In `enUS.lua` and the nine translations, the old keys go and the new keys come, each translation its old text
  without its "AddOns" step. Then grep the addon for "AddOns -> OneKeyFishing": no match left.

**Checkpoint**: `npm run check` passes; `npm test -- ui/settings_main ui/keys` pass; `npm run check` lists V125.

---

## Phase 7: Documents and polish

- [X] T020 [P] In the player manual `OneKeyFishing/README.md`:
  - update the Alt+Click paragraph (around line 97): the left button; the checkbox on the "Fishing gear" page, on by
    default, which turns it off for players whose other addons use Alt; the page's own ways;
  - in the setup step (line 17) and the troubleshooting line (line 684), write "Options → Keybindings → OneKeyFishing".
- [X] T021 [P] In `CHANGELOG.md` under `## [Unreleased]`, add:
  - the checkbox "Alt+Click items to add or remove fishing gear" (for players whose other addons use Alt, such as
    ItemRack);
  - Alt+Click now works with the left mouse button only;
  - the keys are in their own group "OneKeyFishing" in Options → Keybindings.
- [X] T022 [P] Update the architecture docs:
  - `docs/architecture/ui.md`: ItemHooks (the switch, the button check, the tooltip lines by the switch) and the gear
    page (the checkbox, the hint by the switch);
  - `docs/architecture/fishing-mode.md` (around line 149): Alt+Click is the UI's, gated by `settings.gearAltClick` and
    the left button;
  - `docs/architecture/core.md`: `settings.gearAltClick` in the list of saved fields.
- [X] T023 [P] Update the API and notification docs:
  - `docs/notifications.md`, line 77: the error's new text;
  - `docs/forever-api.md`, the facts read from the client export (research R1, R3, R7):
    - an item button calls `HandleModifiedItemClick` only on `IsModifiedClick()`, and a plain key held during a click
      does not count;
    - the Keybindings window ignores a modifier alone;
    - `GetMouseButtonClicked` exists, though its value inside the handler is open, V124;
    - a binding's `category` names its group (`_G[category]`), V125 open.
- [X] T024 Write the in-game checklist `docs/checklists/gear-alt-click.md` from the template in
  `docs/checklists/README.md`. Its steps are those of quickstart.md, "In game", with V124 and V125 named. List it in
  the order of `docs/checklists/README.md`.
- [X] T025 Bring the project docs in step:
  - in `CLAUDE.md`, add 039 to the list of features with a `verification.md` ("features 001 to 006, ... 038");
  - in the module table's row of `UI/Settings.lua` ... `UI/ItemHooks.lua`, change "item hooks and tooltips" to "item
    hooks and tooltips (Alt+Click with the left button, its switch `settings.gearAltClick` on the "Fishing gear" page,
    spec 039)" (CLAUDE.md: a new saved field updates this file, as `settings.auctionTab` did for spec 038);
  - `docs/ROADMAP.md`: remove an entry for this item if one exists;
  - grep the documentation (`docs/`, `README.md`, `OneKeyFishing/README.md`, `CLAUDE.md`) for "AddOns ->
    OneKeyFishing" and "AddOns → OneKeyFishing" and fix what is left.
- [X] T026 Run the review-fix loop:
  - fix real holes, from blockers down to real lows;
  - check at the end for dead code and duplicates (for example, the two hint texts chosen in one place);
  - a fixed bug gets a test that fails without the fix.

  Run only the test files touched (`npm test -- <filter>`), never the full suite beside a review agent.
- [X] T027 Run the full `npm test` once, alone, and `npm run check`. Both must pass before the commit, which is made
  only when the author asks.
- [X] T028 Hand the author `docs/checklists/gear-alt-click.md`, one check per message (V124, V125 and the US1-US4
  steps). Record the results in `verification.md` and in the checklist. Remove a marker only on the author's
  confirmation or acceptance.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)** comes first.
- **Foundational (Phase 2)** comes after Setup:
  - T002 (the stub) blocks US3's test;
  - T003 (the default) blocks US1, US2 and US3.
- **US1 (Phase 3)** comes after Phase 2. It is the MVP: it answers the report alone.
- **US2 (Phase 4)** comes after US1, because it edits the same functions (`OnItemTooltip` beside `OnModifiedItemClick`
  in `UI/ItemHooks.lua`, and the gear page's layout from T007).
- **US3 (Phase 5)** comes after US1: T016 places its check after the switch of T006 in the same function.
- **US4 (Phase 6)** depends only on Phase 1. It touches other files, except `UI/Settings.lua` (the main page, a
  different function from the gear page) and the locale files, so run it after US2 to keep the locale edits in
  sequence.
- **Polish (Phase 7)** comes after every story: T020-T025 describe the built behaviour, T026 reviews it, T027 runs the
  suite, T028 is the in-game run.

### Within Each User Story

- Write the tests first and see them fail; then implement; then run the filtered tests.
- A text key lands in the same task as its first use (`npm run check`).

### Parallel Opportunities

- T002 and T003 (different files).
- T005 next to T004 (different test files).
- T008 and T009 (different test files); T012 next to T011 and T013 (`UI/Minimap.lua`).
- T018 (`Bindings.xml`, `Core/Core.lua`) next to T017.
- T020-T023 (different documents).

### Parallel Example: User Story 2

```text
T008 tests/ui/tooltips_test.lua        |  T009 tests/ui/minimap_tooltip_test.lua
T011 UI/ItemHooks.lua (+ locale key)   |  T012 UI/Minimap.lua
T013 + T014 UI/Settings.lua and the locale files (one change)
```

---

## Implementation Strategy

### MVP First

Phases 1-3 (T001-T007) give the reporting player the switch: Alt+Click off, the page's own ways on. Stop and check
US1 alone if needed.

### Incremental Delivery

1. **US1**: the switch.
2. **US2**: the texts follow it, so no hint points to a dead click.
3. **US3**: left button only.
4. **US4**: the key group.
5. **Documents, review, the full suite, then the in-game checklist** (constitution IV: not verified until the author
   confirms).

One commit for the feature after the final review round and the full test run, only when the author asks (no push
without the author's word).

## Notes

- The release is patch 1.10.1. The version bump and the `[Unreleased]` heading's release belong to the release steps
  (`docs/publishing.md`), not to these tasks.
- If V124 fails in game (the button name empty or wrong in some place), the fallback keeps today's behaviour there.
  The plan then decides with the author between accepting it and a per-route check.
