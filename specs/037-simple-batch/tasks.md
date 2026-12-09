---

description: "Task list for spec 037: the simple batch for 1.8.4"
---

# Tasks: The Simple Batch for 1.8.4

**Input**: `specs/037-simple-batch/`: the spec (quizzes of 2026-12-03), the plan, research R1-R17, the data model,
`contracts/simple-batch.md`, the quickstart and verification V99-V103.

**Tests**: included (CLAUDE.md, constitution V). Logic that can run without the game gets a test, and each new
behaviour test fails on the code of 1.8.3. Tests run in fengari (Lua 5.3); the addon stays free of 5.1/5.3
differences.

**Paths**: addon files under `OneKeyFishing/`, tests under `tests/<area>/`, documents in the repository root.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: can run in parallel (different files, no dependency on an unfinished task).
- **[Story]**:
  - US1: the fishing gear page finds and adds the right items;
  - US2: the worn fishing hat puts its lure on the pole;
  - US3: "Safe for me" keeps the player out of hostile towns;
  - US4: shift-click puts an item's link into the chat or the auction search.

## Architecture rules for this change (CLAUDE.md, constitution I-VI)

- **Layers**:
  - Game data in `GameData/` (layer 0, data only, `npm run check` rejects a function, a call or `L`).
  - The gear and lure rules in `Fishing/Gear.lua`, `Fishing/Bags.lua` and `Fishing/Action.lua` (layer 1).
  - The town rule in `Catalog/BestPlaces.lua` (layer 2).
  - Every frame and the link helper in `UI/` (layer 3).
  - **No new message, command, setting or saved field. No `DB_SCHEMA` bump.**
- **Policy (I)**: the key uses a worn lure hat only on the player's press of the fishing key, through the secure button
  with `type = "item"`, `item = "1"` and `target-slot = 16`. **Never `item = "item:259846"`**: the secure template would
  equip the hat from the bags.
- **Language (II)**:
  - The bonus comes from the stat key `"ITEM_MOD_FISHING_SHORT"` (a string literal, not a global), then from the
    client's `TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE` as a whole-line pattern.
  - The Fishing spell-name needle is removed. Hats, lures and towns are matched by ID.
- **Data shapes** (data-model.md, verbatim):
  - `GameData.LureHats`: `[259846] = { bonus = 25, enchant = 263, spell = 1265220 }`.
  - `GameData.Lures[268880] = { bonus = 25, order = 8, skill = 0 }`.
  - `GameData.TownFactions`: `[areaID] = "Alliance" | "Horde"`, 38 entries, "an area not listed is no one's town; a
    listed area is never inside a zone of `GameData.ZoneFactions`".
  - `GameData.EquipSlots.head = 1`.
  - Gear candidate:
    `{ itemID, kind = "pole" | "item" | "hat", bonus, slotName, worn }`, "one entry per item ID", "leaves out the items
    of `charDB.gear.items` and the chosen pole", order "poles first, then by `slotName`, then by bonus, highest first".
- **No game menu** (spec 029), no `L[...]` while the files load, colours outside the strings, and every new text with
  nine translations in the same change (the ten files of `OneKeyFishing/Locales/`).
- **New API globals** (`.luacheckrc` `read_globals`): `IsModifiedClick`, `TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE`.
- **VERIFY markers** (verification.md):
  - `-- VERIFY(V99): ...` at the stat read and `-- VERIFY(V100): ...` at the pattern (`Fishing/Gear.lua`);
  - `-- VERIFY(V101): ...` at `PreClick`'s `"hat"` branch (`Fishing/Action.lua`);
  - `-- Assumed (V102, accepted): ...` beside it;
  - `-- VERIFY(V103): ...` at the `ChatFrameUtil.InsertLink` call (`UI/Widgets.lua`).
- **Two new files** (`GameData/LureHats.lua`, `GameData/TownFactions.lua`) need a game restart, not just `/reload`
  (say so in the checklist).

---

## Phase 1: Setup

- [X] T001 Run `npm run check` and `npm test` on `037-simple-batch` before any change and note the counts (files,
  globals, tests passed) for T055

---

## Phase 2: Foundational (stubs, globals, the hat's data)

**Purpose**: the stubs and the data every story's tests need.

**⚠️ CRITICAL**: no user story work begins before this phase is done.

- [X] T002 In `tests/wow.lua` (and its header comment), add these stubs. Each test file runs in a fresh Lua state, so
  no reset helper is needed.
  - `item_stats = {}` and `C_Item.GetItemStats(link)`: it reads the item ID from `"item:<ID>"` or a full link and
    returns `item_stats[itemID]` (nil means "not given").
  - `item_tooltip_lines = {}` and `C_TooltipInfo.GetItemByID(itemID)`: `{ lines = { { leftText = ... }, ... } }` from
    `item_tooltip_lines[itemID]`, nil when absent. Keep `GetHyperlink` as it is.
  - A global `TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE = "Equip: Increased Fishing +%1$d."`.
  - `modified_clicks = {}` and `IsModifiedClick(action)`, returning `modified_clicks[action] == true`.
  - `inserted_links = {}`, `insert_link_result = true` and `ChatFrameUtil.InsertLink(text)`: it appends `text` and
    returns `insert_link_result`, beside any `ChatFrameUtil` field already stubbed.
  - `C_Item.IsEquippedItem` is stubbed already (`worn_items[itemID] = true`): the tests that wear an item set both
    `inventory[slot]` and `worn_items[itemID]`.
  - `C_Item.GetItemCount(itemID)` counts the worn items as the game does: `bag_items[itemID]`, plus 1 when
    `worn_items[itemID]` (the plan and `Gear.Has` rely on it, R11). Update the header comment. The only test that sets
    `worn_items` today (`tests/fishing/luremaster_notice_test.lua`) keeps passing: a worn lure hat counts as a lure at
    hand either way.
- [X] T003 [P] Add `IsModifiedClick` and `TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE` to `read_globals` in `.luacheckrc`
- [X] T004 [P] In `OneKeyFishing/GameData/EquipSlots.lua` add `head = 1, -- INVSLOT_HEAD` before `mainHand`
- [X] T005 Create `OneKeyFishing/GameData/LureHats.lua` and list it in `OneKeyFishing/OneKeyFishing.toc` after
  `GameData\LureEnchants.lua`. Content: `GameData.LureHats = { [259846] = { bonus = 25, enchant = 263, spell = 1265220
  }, -- Wide-Brimmed Fishing Hat }`. The header comment, like the other data files, says:
  - what a lure hat is (a worn item whose use puts a lure on the pole; it replaces a lure, never adds to one);
  - that the key uses it only while worn, through its slot;
  - the source: wago.tools `ItemXItemEffect`, `ItemEffect` and `SpellEffect`, product `wowf`, build 1.60.1.71139
    (spell 1265220: effect 54, enchant 263, 5 s cast, 10 min cooldown).

  Data only: no logic and no `L`.
- [X] T006 [P] Extend `tests/gamedata/shape_test.lua`:
  - `LureHats` entries have the three numeric fields, and each item ID is in `GameData.LureEnchants[enchant]`;
  - `EquipSlots.head == 1`.

**Checkpoint**: `npm run check` and `npm test` pass (nothing reads the new data yet).

---

## Phase 3: User Story 1 - The fishing gear page finds and adds the right items (Priority: P1) 🎯 MVP

**Goal**:
- the bonus is the same in every client language (FR-001, FR-011);
- the lure hats are known by ID (FR-002);
- "Your items" with "Add" and "Add all" (FR-003 to FR-006);
- the gear list scrolls and greys blocked rows (FR-007, FR-008);
- the missing items are named (FR-009);
- Alt+Click adds only items the player has (FR-010);
- the new advice (FR-012).

**Independent Test**: `tests/fishing/gear_bonus_test.lua`, `gear_candidates_test.lua`, `tests/ui/gear_page_test.lua`
and `alt_click_test.lua`. In game, quickstart steps 1 and 2.

### Tests (write first; they fail on 1.8.3)

- [X] T007 [P] [US1] Create the fixture `tests/fishing/gear_bonus_data.lua`.
  - Per client locale of SC-001 (enUS, deDE, esES, esMX, frFR, koKR, ptBR, ruRU, zhCN, zhTW; ten, no other):
    - the client's `TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE` (wago.tools `GlobalStrings`, product `wowf`, build
      1.60.1.71139, `locale=<code>`);
    - the Fishing spell's name (`SpellName` 7620);
    - the Wide-Brimmed Fishing Hat's "Use:" text (the description of spell 1265220 as the tooltip shows it, with
      `ITEM_SPELL_TRIGGER_ONUSE` in front).
  - A header comment names the source and the date, and says the table is test data, not addon data.
  - Every one of the ten locales MUST be present: if a value cannot be fetched, the task stops and the author is
    told (SC-001 is not met by a shorter list). Never invent a translation.
- [X] T008 [P] [US1] Create `tests/fishing/gear_bonus_test.lua` (R1, SC-001). It overrides `C_Spell.GetSpellName` and
  the global per locale, from T007. For every locale:
  - (a) with `item_stats` given (`{ ITEM_MOD_FISHING_SHORT = n }`): Strong Fishing Pole 6365 is 5, Lucky Fishing Hat
    19972 is 5, Nat Pagle's Extreme Anglin' Boots 19969 is 5, and the Wide-Brimmed Fishing Hat 259846 is 0 (stats
    `{ ITEM_MOD_STAMINA_SHORT = 7, ITEM_MOD_SPIRIT_SHORT = 6 }`, tooltip with its "Use:" line);
  - (b) with `item_stats` nil and only `item_tooltip_lines` holding the localized bonus line: the same numbers;
  - (c) an item without a bonus whose tooltip holds the locale's Fishing name, or its one glyph in koKR/zh, and a
    number in a plain line and in a "Use:" line: 0;
  - (d) a pole with neither stat nor line falls back to `GameData.FishingPoles[id].bonus`;
  - (e) an item whose data is not cached (`C_Item.IsItemDataCachedByID` false) is read again once it is cached;
  - (f) `Gear.FindBestPole()` picks the pole with the higher stat in every locale (FR-011).
- [X] T009 [P] [US1] Create `tests/fishing/gear_candidates_test.lua` (R7, R9-R11). It sets up bags (`bag_items`),
  `inventory`, `item_classes` or `C_Item.GetItemInfoInstant` overrides and `item_stats`.
  - (a) `Gear.Candidates()` holds:
    - a pole in the bags and the worn pole;
    - the Lucky Fishing Hat with bonus 5 and its slot;
    - the Wide-Brimmed Fishing Hat as kind `"hat"`, bonus 0;
    - not an item without a bonus, not a listed item, not the chosen pole.

    It holds one entry for an item both worn and in the bags, in the order of the data model.
  - (b) Acceptance scenario 1.4: three fishing items and two poles, one item listed. `Gear.AddAll()` returns 2, lists
    the other two, adds no pole and fires `GEAR_LIST_CHANGED` once. A second call returns 0 and fires nothing.
  - (c) Scenario 1.8: the list `{ 19972, 259846 }` gives `Gear.Conflicts()[259846] == 19972`. Removing 19972 clears
    it, and a missing 19972 (count 0) takes no slot.
  - (d) Three trinkets in the list: the first two take slots 13 and 14, and the third is blocked, its taker being the
    trinket planned in slot 14 (the last slot it fits).
  - (e) Scenario 1.9: `Gear.Equip()` with a listed item not held prints `L["Not in your bags: %s"]` with its link.
  - (f) Scenario 1.10: `Gear.ToggleItem` on an item not held returns `false, L["Not in your bags."]` and adds nothing.
    On a listed item that is not held it removes it, and on the chosen pole it clears it.
  - (g) `Gear.Has` is true for a worn item and for one in the bags.
- [X] T010 [P] [US1] Create `tests/ui/alt_click_test.lua` (R11): `run_item_post_calls(GameTooltip, id)`.
  - The "Alt+Click to add" line appears for a held fishing item and a held or worn lure hat.
  - It does not appear for a fishing item not held (a chat link).
  - A held listed item shows the "fishing gear (Alt+Click to remove)" line.
  - An Alt+Click through `HandleModifiedItemClick(link)` with only Alt down on an item not held prints
    `L["Not in your bags."]` and lists nothing.
- [X] T011 [P] [US1] Extend `tests/ui/gear_page_test.lua` (R8, contract "The Fishing gear page"):
  - (a) "Your items" shows a row per candidate with its name, `"+5"` or `L["Lure hat"]`, and the slot;
  - (b) "Add" on a fishing item lists it, and on a pole makes it the chosen pole;
  - (c) "Add all" lists every non-pole candidate and the status line reads `L["Added %d item(s)."]`, or with none
    `L["No new items with a fishing bonus found."]`;
  - (d) with no candidates: `L["No fishing gear in your bags."]`;
  - (e) `fire("BAG_UPDATE_DELAYED")`, `fire("PLAYER_EQUIPMENT_CHANGED")` or `fire("GET_ITEM_INFO_RECEIVED")` while
    shown redraws "Your items"; an item whose data was not loaded (`item_loaded`) joins it on the last event;
  - (f) 20 listed items: `list_rows(<the gear list>)` (the stub's scroll templates, on by default) gives 20 rows, and
    each row's "Remove" removes its item; with `no_scroll_templates = true` the fallback rows show as many as fit and
    the "and N more" line counts the rest;
  - (g) the blocked row shows `L["Slot taken by %s"]`;
  - (h) the advice shows the two new lines and no "Find fishing items" button.

  Keep what the file already proves (the pages shown from their first view).

### Implementation

- [X] T012 [US1] In `OneKeyFishing/Fishing/Gear.lua` rewrite `ns.GetFishingBonus(itemID)` (R1, contract). It reads, in
  this order:
  1. `C_Item.GetItemStats and C_Item.GetItemStats("item:" .. itemID)`, then the key `"ITEM_MOD_FISHING_SHORT"`
     (`-- VERIFY(V99): ...`);
  2. when there is no table or no key, the tooltip lines (`TooltipLines`, as today) against a pattern built once from
     `TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE`. Build it by escaping `%^$().[]*+-?`, replacing the escaped `%1$d` or
     `%d` with `(%d+)` and anchoring `^...$` (`-- VERIFY(V100): ...`). With no global there is no pattern;
  3. `GameData.FishingPoles[itemID].bonus`;
  4. 0.

  Remove `FishingNameKey` and its comment block, and rewrite the section's comment (why not the spell name: a "Use:"
  line and the one-glyph needle). Keep the cache rule (only once the item's data is cached and a stat table or tooltip
  lines were read).
- [X] T013 [US1] In `OneKeyFishing/Fishing/Gear.lua` add `Gear.Has(itemID)`, `Gear.Candidates()` and `Gear.AddAll()`
  (contract, data model). Candidates:
  - walk the worn slots: the main hand for a pole, the non-weapon slots for the rest;
  - then `ns.ForEachBagItem`;
  - keep only kinds `"pole"` (`ns.IsFishingPole`), `"hat"` (`GameData.LureHats`) and `"item"` (`BY_EQUIP_LOC` and
    bonus > 0);
  - check with `GetItemInfoInstant` before any bonus read;
  - deduplicate by item ID; set `worn` from `C_Item.IsEquippedItem`.

  `AddAll` adds every non-pole candidate and fires `GEAR_LIST_CHANGED` once when the count is above 0. Keep
  `Gear.AddFishingItemsFromBags` until T018 removes its only caller (the page's button) together with it.
- [X] T014 [US1] In `OneKeyFishing/Fishing/Gear.lua`, `BuildPlan()` returns `plan, missing, blocked` (R9, R10):
  - `missing` becomes a list of item IDs;
  - `blocked[itemID]` is the item planned in the last slot the item fits, when none was free.

  `Gear.Conflicts()` returns `select(3, BuildPlan())`. `Gear.Equip()` prints `L["Not in your bags: %s"]` with each
  item's link (`C_Item.GetItemInfo`, else `"item:" .. id`) joined by `", "`.
- [X] T015 [US1] In `OneKeyFishing/Fishing/Gear.lua`, `Gear.ToggleItem(itemID)` (R11) removes the chosen pole or a
  listed item as today. Otherwise it returns `false, L["Not in your bags."]` unless `Gear.Has(itemID)`, then
  `Gear.AddItem`. Update the function's comment.
- [X] T016 [US1] In `OneKeyFishing/UI/ItemHooks.lua` show the add hint only when `ns.Gear.Has(itemID)` and the item is
  a pole, a lure hat (`ns.GameData.LureHats`) or has a bonus. Update the header comment (Alt+Click adds what the player
  has).
- [X] T017 [US1] In `OneKeyFishing/UI/Widgets.lua` extend `ns.CreateList(parent, top, initialize, opts)` (R8).
  - Optional `opts.height`: when given, the box's bottom is `top - height` instead of the window's `LIST_BOTTOM`, and
    the fallback rows are `math.floor(height / line)`.
  - `opts.line` sets the element extent (default `LIST_LINE`).
  - `opts.x` and `opts.width` set the left edge and the row width.
  - Without `opts`, the layout is exactly today's, so the three callers are unchanged.
  - Update the comment.
- [X] T018 [US1] In `OneKeyFishing/UI/Settings.lua` rebuild `CreateGearPage()` (contract "The Fishing gear page").
  - The page, top to bottom:
    1. The pole as today.
    2. `L["Extra fishing gear"]`, a `ns.CreateList` of 24-pixel rows showing the icon, the name, the slot and
       `L["Remove"]`. A row whose item is in `ns.Gear.Conflicts()` is greyed (`SetTextColor` and the icon's
       `SetDesaturated`) and its slot column reads `L["Slot taken by %s"]` with the taker's name. `L["No items yet."]`
       shows when the list is empty.
    3. `L["Your items"]` with `L["Add all"]` on its line, a second `ns.CreateList` of `ns.Gear.Candidates()` showing the
       icon, the name, `"+%d"` or `L["Lure hat"]`, the slot and `L["Add"]`. `L["No fishing gear in your bags."]` shows
       when it is empty.
    4. `L["Add an item"]`, the two advice lines (R16), the name box with "Add" and the status line.
  - Remove `MAX_GEAR_ROWS`, the fixed rows and "Find fishing items", and in the same task remove
    `Gear.AddFishingItemsFromBags` from `OneKeyFishing/Fishing/Gear.lua` (its last caller is gone).
  - Redraw while `page:IsVisible()` on `GEAR_LIST_CHANGED`, `BAG_UPDATE_DELAYED`, `PLAYER_EQUIPMENT_CHANGED` (new) and
    `GET_ITEM_INFO_RECEIVED`.
  - Each list's height is chosen so the whole page fits the Settings canvas at the default UI scale (5 visible rows
    each to start; the checklist confirms).
- [X] T019 [US1] In `OneKeyFishing/Locales/enUS.lua` and the nine other locale files:
  - add "Your items", "Add all", "Lure hat", "Slot taken by %s", "No fishing gear in your bags.", "Not in your bags:
    %s", "Not in your bags.", and the two advice lines of R16 word for word ("Add an item from Your items above, or
    Alt+Click it in your bags when this window is closed." and "Alt+Click it again to remove it. You can also type an
    item's name.");
  - remove "Find fishing items", "Easiest: close this window and Alt+Click an item in your bags or on the character
    panel.", "Here you can type an item name, or find all items with a fishing bonus automatically." and "%d fishing
    item(s) are not in your bags.", and "Alt+Click it again to remove it. A fishing pole becomes your chosen pole."
    (the second advice line replaces it).

  `npm run check` reports an unused key or a missing translation.

**Checkpoint**: T006 and T008 to T011 pass, and every older test passes. US1 works on its own.

---

## Phase 4: User Story 2 - The worn fishing hat puts its lure on the pole (Priority: P2)

**Goal**:
- a ready worn lure hat is used before the bag lures, through its slot (FR-013, FR-014);
- its cooldown and failure follow the lure rules (FR-015, FR-016);
- the lure switch governs it (FR-017);
- "Secret" Bait (FR-018);
- the report line (FR-019);
- the Luremaster notice is unchanged (FR-020).

**Independent Test**: `tests/fishing/lure_hat_test.lua`, `lures_test.lua` and `tests/ui/indicator_hat_test.lua`. In
game, quickstart step 3 (the slot path with a trinket) and step 4.

### Tests (write first; they fail on 1.8.3)

- [X] T020 [P] [US2] Create `tests/fishing/lure_hat_test.lua` (R4-R6, US2 scenarios 1-6 and 8). It sets
  `inventory[1] = 259846`, a pole in slot 16, no weapon enchant, `item_cooldowns`, `bag_items` with Nightcrawlers
  6530 (it needs Fishing 50), `fishing_rank = 100` and `ns.db.settings.lure = true`.
  - (a) Ready: `ns.Action.Resolve()` returns `"hat", 1, 259846`. The secure button's `PreClick` sets `type = "item"`,
    `item = "1"` and `target-slot = 16`, never `item:259846`.
  - (b) Cooling (300 s): it returns `"lure", 6530`, and `LURE_READY` fires after the cooldown (the timer stub).
  - (c) The hat only in the bags: it returns `"lure", 6530`, and never `"hat"` or an item attribute naming 259846.
  - (d) `settings.lure = false`: it returns `"cast"`.
  - (e) A lure on the pole (`GetWeaponEnchantInfo` true): it returns `"cast"`.
  - (f) After a `"hat"` press, no enchant and no cooldown for 8 s: the next `Resolve` prints the failed-lure line and
    returns `"lure", 6530`. `ns.Fire("MODE_CHANGED", true)` offers the hat again.
  - (g) A cooldown started after the press is not a failure.
  - (h) `fire("SKILL_LINES_CHANGED")` with the hat skipped raises no error.
  - (i) `ns.Bags.DescribeLures()` holds `"worn lure hat 259846: ready"`, `"cooldown 300 s"` or `"skipped"`.
  - (j) `ns.Luremaster`'s lure-at-hand check still counts the worn hat (FR-020).
- [X] T021 [P] [US2] Extend `tests/fishing/lures_test.lua` (R3, scenario 2.7):
  - only "Secret" Bait 268880 in the bags is offered;
  - with Shiny Bauble 6529 too, the Bauble is offered first;
  - the orders test reads "1 to 8 without a gap".
- [X] T022 [P] [US2] Create `tests/ui/indicator_hat_test.lua`: the worn ready hat on a bare pole gives the indicator's
  idle icon `item_icons[259846]` (as a lure's icon is shown).

### Implementation

- [X] T023 [P] [US2] In `OneKeyFishing/GameData/Lures.lua` add `[268880] = { bonus = 25, order = 8, skill = 0 }, --
  "Secret" Bait` after the Shiny Bauble. Extend the header's source with: wago.tools `ItemSparse` 268880 (50 copper,
  stack 5, no skill; its spell 8087, the Shiny Bauble's).
- [X] T024 [US2] In `OneKeyFishing/Fishing/Bags.lua` (R4, R6):
  - Add `Bags.FindWornLureHat()`. It reads `GetInventoryItemID("player", ns.GameData.EquipSlots.head)` and returns
    `slot, itemID` for an entry of `GameData.LureHats` that is not in `skippedLures` and has `LureCooldown(itemID) ==
    0`. A cooldown calls `NotifyWhenReady(cooldown)` and returns nil. It calls `CheckLastLure()` first, as `FindLure`
    does.
  - Make `SkillAllows` true for an item that is not in `GameData.Lures` (a hat has no skill rule). The
    `SKILL_LINES_CHANGED` loop then skips such an item without error.
  - `Bags.DescribeLures()` adds `("worn lure hat %d: %s"):format(id, state)`, where the state is `"ready"`,
    `("cooldown %.0f s")` or `"skipped"`.
  - Update the comments (the hat replaces a lure; worn means used).
- [X] T025 [US2] In `OneKeyFishing/Fishing/Action.lua`:
  - `Action.Resolve()`: inside `if settings.lure and ns.Bags.NeedsLure()`, first `local slot, hatID =
    ns.Bags.FindWornLureHat()`, then `return "hat", slot, hatID`, before `FindLure`.
  - `PreClick`'s `"hat"` branch sets `type = "item"`, `item = tostring(arg1)` and `target-slot =
    ns.GameData.EquipSlots.mainHand`, and calls `ns.Bags.NoteLureAttempt(arg2)`. Mark it `-- VERIFY(V101): ...` and
    `-- Assumed (V102, accepted): ...`.
  - Update the priority comment above `Resolve` to `hat | lure | open | cast`.
- [X] T026 [US2] In `OneKeyFishing/UI/Indicator.lua`, `IdleState()` treats `kind == "hat"` like `"lure"`, with the
  icon of `arg2`.

**Checkpoint**: T020 to T022 pass, and every older test passes.

---

## Phase 5: User Story 3 - "Safe for me" keeps the player out of hostile towns (Priority: P2)

**Goal**:
- the town data (FR-021);
- hidden with Safe for me on (FR-022);
- red with a tooltip line when it is off (FR-023);
- the note for an emptied zone (FR-024);
- the zones' numbers unchanged (FR-025);
- an unknown faction changes nothing (FR-026).

**Independent Test**: `tests/catalog/best_places_towns_test.lua` and `tests/ui/best_tab_test.lua`. In game, quickstart
step 5 on one character of each side.

### Tests (write first; they fail on 1.8.3)

- [X] T027 [P] [US3] Create `OneKeyFishing/GameData/TownFactions.lua` and list it in `OneKeyFishing/OneKeyFishing.toc`
  after `GameData\ZoneFactions.lua`.
  - Content: the 38 entries of research R12, Alliance then Horde, each with its name in a comment:
    - 35 towns;
    - Menethil Keep 2103, Deepwater Tavern 2104 and Foothold Citadel 514, commented as subzones of Menethil Harbor and
      Theramore.
  - The header comment says:
    - what a town side is;
    - the source: wago.tools `TaxiNodes.Flags` (0x1 Alliance, 0x2 Horde, both bits neutral) and `AreaTable`
      (`FactionGroupMask` 0 for the zone), product `wowf`, build 1.60.1.71139;
    - Alterac Valley is left out (a battleground);
    - the three subzones are named by hand (no parent in the area data);
    - Windstead 16731 is left out (no flight master, side not known);
    - the values are `UnitFactionGroup`'s tags.

  Data only. It is a data task, placed first because the tests read it.
- [X] T028 [P] [US3] Extend `tests/gamedata/shape_test.lua`: every `TownFactions` value is `"Alliance"` or `"Horde"`,
  there are 38 entries, and the keys include 272 (Horde), 271 (Alliance), 16743 (Horde) and 16724 (Alliance). The
  data model's rule "a listed area is never inside a zone of `GameData.ZoneFactions`" is checked through the bundled
  seed: every seed cell whose area is a listed town lies on a map that is not in `ZoneFactions` (the cell's own map:
  the seed's towns lie on zone maps; the stub's `map_parents` is empty, so a parent check would prove nothing)
- [X] T029 [P] [US3] Create `tests/catalog/best_places_towns_test.lua` (R13, US3 scenarios 1-6). It builds a zone's
  cells (as `tests/catalog/best_places_ranking_test.lua` does) with spots in area 272 (Tarren Mill), 271 (Southshore), 35
  (Booty Bay, not listed) and one spot without an area.
  - (a) `player_faction = "Alliance"`, Safe for me on: `ns.BestPlaces.Spots` has no element of area 272, has
    Southshore's group, Booty Bay's and the spot without an area, and returns no note.
  - (b) Safe for me off: Tarren Mill's group and spots carry `town = "Horde"`, and nothing else carries `town`.
  - (c) `"Horde"`: the other way round.
  - (d) A zone whose every spot is in area 272, Alliance, Safe for me on: `Spots` returns `{}` and `"hostileTowns"`.
  - (e) `player_faction = nil`: nothing is hidden and nothing carries `town`.
  - (f) `BestPlaces.Zones(filter)` gives the same zones, order and gold per hour with Safe for me on and off for a
    zone that holds only town spots.
  - (g) A group's catches and pin are summed from its shown spots only.
- [X] T030 [P] [US3] Extend `tests/ui/best_tab_test.lua` (R14; built as `tests/ui/best_tab_towns_test.lua`, whose seed holds the town cells):
  - with Safe for me off, an Alliance character and Hillsbrad open, the row of Tarren Mill has its name in `RED`, and
    its tooltip holds `L["A town of the Horde"]`;
  - with Safe for me on and a zone of town spots only, the opened zone shows one line
    `L["Every spot here is in a town of the other faction."]` without a pin button.

### Implementation

- [X] T031 [US3] In `OneKeyFishing/Catalog/BestPlaces.lua` (R13):
  - Add `BestPlaces.TownFaction(area)` and `BestPlaces.HostileTown(area)` (it uses `IsHostile` and `PlayerFaction`).
  - In `BestPlaces.Spots(mapID, filter)`:
    - set `row.town = BestPlaces.HostileTown(row.area)` on each row;
    - with `BestPlaces.GetSafe()`, drop those rows before `ns.Catalog.GroupSpots`;
    - set `group.town` from its `area` after grouping;
    - add the Safe for me state and the faction to `cacheKey`;
    - return `list, note`, where `note = "hostileTowns"` when the cells gave rows and every one was dropped.
  - Leave `Passes`, `Zones` and `Compute` as they are.
  - Update the comments (the town rule beside the zone rule of spec 026).
- [X] T032 [US3] In `OneKeyFishing/UI/PlaceList.lua` (R14):
  - In `InitRow`, colour the first column from `cells[columns[1].key .. "Color"]` (white when absent), like the
    others.
  - In `self.Show(zones, spotsOf, retain)`, take `local places, note = spotsOf(zone)`. When `#places == 0 and note`,
    insert `{ kind = "note", level = 2, text = note, zone = zone.name }`.
  - `InitRow` draws a note element as text only: no toggle, no pin button, no tag, no cells.
  - The catalog's caller passes no note and is unchanged.
- [X] T033 [US3] In `OneKeyFishing/UI/BestPlacesTab.lua`:
  - `Cells(element)` sets `nameColor = RED` when `element.place.town`.
  - `ShowTooltip(row)` adds `L["A town of the Alliance"]` or `L["A town of the Horde"]` for a place with `town`.
  - The `spotsOf` function passes `ns.BestPlaces.Spots`'s note as the text
    `L["Every spot here is in a town of the other faction."]` (looked up at draw time, not at load).
  - A note row shows no tooltip.
- [X] T034 [US3] Add to `OneKeyFishing/Locales/enUS.lua` and the nine other locale files: "A town of the Alliance", "A
  town of the Horde", "Every spot here is in a town of the other faction."

**Checkpoint**: T028 to T030 pass, and every older test passes (the catalog's place list tests unchanged).

---

## Phase 6: User Story 4 - Shift-click puts an item's link into the chat or the auction search (Priority: P3)

**Goal**:
- a CHATLINK left click hands the link to the game in five lists (FR-027);
- the row's action never runs then (FR-028);
- other modifiers act as a plain click (FR-029);
- the toasts stay click-through (FR-030).

**Independent Test**: `tests/ui/item_links_test.lua`. In game, quickstart step 6.

### Tests (write first; they fail on 1.8.3)

- [X] T035 [P] [US4] Create `tests/ui/item_links_test.lua` (R15, US4 scenarios 1-6). Its `item_links` and
  `item_loaded` give the known item a link. For each list:
  - "What can be caught here" (a row's `OnMouseUp`);
  - the catalog's item list (a row's `OnClick`);
  - the statistics' top-catch lines (`OnMouseUp`);
  - the gear list's row;
  - "Your items"' row.

  It checks:
  - (a) `modified_clicks.CHATLINK = true` with `"LeftButton"`: `inserted_links` gets the item's link, and the row's
    action does not run (no `CatalogTab.Show`, no `OpenCatalog`, no gear change);
  - (b) the same with `insert_link_result = false`: the link was offered, and the action still does not run;
  - (c) a plain click: no insert, and the action runs as today;
  - (d) Alt down (`IsAltKeyDown` true, CHATLINK false): no insert, the plain action, and the gear list unchanged;
  - (e) an item with no link yet, a kind header row, or an empty row with CHATLINK: nothing inserted, no action;
  - (f) `ns.Toast` frames still do not take the mouse.

### Implementation

- [X] T036 [US4] In `OneKeyFishing/UI/Widgets.lua` add `ns.LinkItemClick(itemID, button)` (R15, contract).
  - When `button == "LeftButton"` and `IsModifiedClick("CHATLINK")`:
    - when `itemID` and `ChatFrameUtil` and `ChatFrameUtil.InsertLink` exist, take the link from
      `select(2, C_Item.GetItemInfo(itemID))` and pass it to `ChatFrameUtil.InsertLink(link)` if there is one
      (`-- VERIFY(V103): no taint after an insert from addon code`);
    - return true.
  - Otherwise return false.
  - A comment explains why not `HandleModifiedItemClick`: it falls through to the dressing room and the profession
    window, and it runs the Alt+Click hook.
- [X] T037 [P] [US4] In `OneKeyFishing/UI/CatchHere.lua` the row's `OnMouseUp(self, button)` returns early when
  `ns.LinkItemClick(not self.unknown and self.itemID or nil, button)` is true. A header row has no `itemID`, so nothing
  is inserted, but the click is still taken.
- [X] T038 [P] [US4] In `OneKeyFishing/UI/CatalogTab.lua` the item row's `OnClick(self, button)` returns early when
  `ns.LinkItemClick(not self.kindHeader and self.itemID or nil, button)` is true.
- [X] T039 [P] [US4] In `OneKeyFishing/UI/StatsFrame.lua` the top-catch lines get
  `SetScript("OnMouseUp", function(self, button) ns.LinkItemClick(self.itemID, button) end)`. They have no other click
  action.
- [X] T040 [US4] In `OneKeyFishing/UI/Settings.lua` the rows of both gear lists (T018) call
  `ns.LinkItemClick(row.itemID, button)` in an `OnMouseUp`. The rows' buttons ("Remove", "Add") keep their own clicks.

**Checkpoint**: T035 passes, and every older test passes.

---

## Phase 7: Polish & Cross-Cutting Concerns

- [X] T041 [P] Update `docs/architecture/fishing-mode.md`:
  - Gear: the bonus by stat and pattern, `Candidates`, `AddAll`, `Has`, `Conflicts`, the missing names, Alt+Click
    only for held items;
  - Bags and Action: the worn lure hat, its priority, the slot path, its failure and report line, "Secret" Bait.
- [X] T042 [P] Update the other architecture pages:
  - `docs/architecture/catalog.md`: the town rule in the best places, `TownFaction`, `HostileTown` and `Spots`' note;
  - `docs/architecture/ui.md`: the gear page's two lists, `ns.CreateList`'s `opts`, `ns.LinkItemClick` and its five
    lists, `PlaceList`'s name colour and note row, the red towns;
  - `docs/architecture/game-data.md`: `LureHats`, `TownFactions`, `EquipSlots.head`, "Secret" Bait.
- [X] T043 [P] Update `docs/forever-api.md` with the facts read for this spec:
  - `C_Item.GetItemStats` and the fishing stat token (V99 open);
  - the Settings panel as a center panel keeps the bags closed (`CanOpenPanels`, `ContainerFrame_AllowedToOpenBags`);
  - `HandleModifiedItemClick`'s order and `ChatFrameUtil.InsertLink`'s targets;
  - the secure `item` attribute with a slot number;
  - the hat's spell data.
- [X] T044 [P] Update `CLAUDE.md`:
  - the `GameData` list in the module table gains `LureHats` and `TownFactions`;
  - the `Fishing/Gear.lua` job gains the "Your items" candidates and the bonus by stat;
  - the `Fishing/Bags.lua` job gains the worn lure hat;
  - the `Catalog/BestPlaces.lua` job gains the hostile towns;
  - the features with a `verification.md` gain 037.

  Keep it consistent with the constitution.
- [X] T045 [P] Update `docs/ROADMAP.md`: the "Simple to build" group leaves the roadmap (built in spec 037). Keep any
  item of it that was not built, with the reason.
- [X] T046 [P] Update the player manual `OneKeyFishing/README.md`:
  - the "Fishing gear" page ("Your items", "Add all", the scrolling list, greyed items, Alt+Click only for items you
    have);
  - the worn Wide-Brimmed Fishing Hat under "Apply lures automatically", and "Secret" Bait;
  - hostile towns under Safe for me;
  - shift-click on the addon's item lists.
- [X] T047 [P] Add these to `CHANGELOG.md` under `## [Unreleased]`, beside spec 035's lines:
  - `### Added`: "Your items", the worn hat as a lure, "Secret" Bait, hostile towns, shift-click;
  - `### Fixed`: the fishing bonus in German, Russian, Korean and Chinese clients, and the Wide-Brimmed Fishing Hat
    counted as +25; the gear list past 14 items; missing items named; Alt+Click on items you do not have.
- [X] T048 [P] Write `docs/checklists/simple-batch.md` from the template of `docs/checklists/README.md`, with its row
  in the README's order.
  - Steps from quickstart "In game" 1-6, with the commands as given there (each counted at 255 characters or less).
  - A game restart for the new files.
  - Steps already passed in earlier checklists are not repeated.
  - A step "later, with a Wide-Brimmed Fishing Hat" for SC-003 and V102: wear it, 30 minutes of fishing, one key press
    per 10 minutes on its lure, no bag lure used while it is ready. It stays open in the release (V102 accepted).
  - The V99-V101 and V103 steps.
- [X] T049 Run `npm run check`: no new problem, and the `VERIFY` markers listed are V99, V100, V101 and V103.
- [X] T050 Run `npm test`: every test passes. The new tests fail when T012, T013, T014, T015, T024, T025, T031 and T036
  are reverted (check at least one per story).
- [X] T051 Dead code and duplicate check on the changed files:
  - every new function has a caller;
  - `AddFishingItemsFromBags`, `FishingNameKey`, `MAX_GEAR_ROWS` and the removed locale keys are gone everywhere
    (code, tests, docs);
  - no second copy of the plan rule or of the lure failure rule.
- [X] T052 Run `npm run dev`: the package builds with the two new files.
- [X] T053 Before any commit, check the change for text that does not belong in a public repository (the author
  build's private features must not appear).
- [X] T054 Hand the in-game checklist `docs/checklists/simple-batch.md` to the author. Record the results in
  `verification.md` (V99-V101, V103), remove each confirmed marker, and update `docs/forever-api.md` with what the game
  showed. Done 2026-12-04: V99, V100, V101, V103 confirmed; steps 5, 8 and 9 wait for "Secret" Bait and a hat.
- [X] T055 Compare the counts with T001 (files +2 and the new tests, globals +2, tests passed + the new ones) and
  report them.


### Found in the in-game check (2026-12-04)

- [X] T056 [US1] The gear list's grey row: its tooltip names the item that takes the slot in full (the column cuts a
  long name). `UI/Settings.lua`; `tests/ui/gear_page_test.lua`.
- [X] T057 [US1] The "Not in your bags" line waits for an item the client has not loaded (it said "item:19972" on the
  first entry), at most 2 s, then names it by ID. `Fishing/Gear.lua`; `tests/fishing/gear_candidates_test.lua`.
- [X] T058 [US2] FR-015a: the worn hat's cooldown from its slot (the 30 s after it is put on shows only there), and the
  key spends no bag lure while it runs. `Fishing/Bags.lua`, `Fishing/Action.lua`, the `GetInventoryItemCooldown` stub;
  `tests/fishing/lure_hat_test.lua`.
- [X] T059 [US4] FR-032: Shift+Click on an item elsewhere puts its name into the catalog's focused search box (a hook
  after `ChatFrameUtil.InsertLink`, `VERIFY(V104)`). `UI/CatalogTab.lua`, the focus stubs;
  `tests/ui/catalog_link_search_test.lua`. Its check is in the checklist's step 7 (V104 confirmed 2026-12-04).

---

## Dependencies & Execution Order

- **Phase 1, then Phase 2, then the stories.**
  - T002 (stubs) blocks every test task.
  - T004 (`EquipSlots.head`) and T005 (`LureHats`) block T013 (candidates of kind `"hat"`) and T024.
  - T003 blocks the `npm run check` of T012 and T036.
- **US1 (Phase 3)** needs only Phase 2.
- **US2 (Phase 4)** needs Phase 2. It is independent of US1's code, apart from sharing `Fishing/Gear.lua`'s bonus
  read: T020 does not read the bonus.
- **US3 (Phase 5)** needs Phase 2: T028 extends the file of T006, and T027 edits the TOC after T005. T027 (data)
  comes before its tests.
- **US4 (Phase 6)** needs Phase 2. T040 needs T018 (the gear page's rows).
- **Within a story**: tests first (they fail), then the implementation.
- **Tasks on one file run one after the other**:
  - `Fishing/Gear.lua`: T012, then T013, T014, T015;
  - `UI/Settings.lua`: T018, then T040;
  - `UI/Widgets.lua`: T017, then T036;
  - `OneKeyFishing.toc`: T005, then T027;
  - `tests/gamedata/shape_test.lua`: T006, then T028;
  - the locale files: T019, then T034.
- **Polish** comes after the stories it documents. T049 to T051 come after all code, and T054 is last before the
  release.

## Parallel Examples

- After T002, the test tasks are different files: T007, T008, T009, T010, T011 (US1), T020, T021, T022 (US2), T029,
  T030 (US3) and T035 (US4).
- T023 (`GameData/Lures.lua`) and T027 (`GameData/TownFactions.lua`) can run beside any story's `UI/` work.
- US3's implementation (T031 to T033: `Catalog/`, `UI/PlaceList.lua`, `UI/BestPlacesTab.lua`) touches no file of US1
  or US2.
- US4's list files T037 (`UI/CatchHere.lua`), T038 (`UI/CatalogTab.lua`) and T039 (`UI/StatsFrame.lua`) are
  independent of each other.
- Polish tasks T041 to T048 touch different files.

## Implementation Strategy

- **MVP**: Phase 1, Phase 2 and US1. The bonus is right in every language, and the page adds gear without closing it.
- **Then US2** (the worn hat, "Secret" Bait), **US3** (hostile towns) and **US4** (shift-click), in any order. Each is
  a separate increment with its own tests.
- **Then Polish**, the in-game checklist (T054), and the release of 1.8.4 with spec 035 by `docs/publishing.md`
  after the merge into `develop`.
- Code only after the author's "go". Commit only when the author asks (one commit after the review cycle).
