# Quickstart: The Simple Batch for 1.8.4

How to see the feature work. Contract: [contracts/simple-batch.md](contracts/simple-batch.md); data:
[data-model.md](data-model.md); open assumptions: [verification.md](verification.md).

## Tests (`npm test`)

Run `npm run check` and `npm test` (Node.js 18+).

New stubs in `tests/wow.lua`:

- `C_Item.GetItemStats` from `item_stats[itemID]` (a table of tokens, or nil for "not given");
- `C_TooltipInfo.GetItemByID` from `item_tooltip_lines[itemID]`;
- `TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE` (English; a test sets another language's);
- `IsModifiedClick(action)` from `modified_clicks[action]`;
- `ChatFrameUtil.InsertLink`, which logs into `inserted_links` and returns `insert_link_result`.

The ten client languages' fishing bonus text and the hat's "Use:" line are fixture data taken from wago.tools
`GlobalStrings` and `SpellEffect`/`Spell` descriptions per locale, in `tests/fishing/gear_bonus_data.lua`. All ten
locales of SC-001 are required (enUS, deDE, esES, esMX, frFR, koKR, ptBR, ruRU, zhCN, zhTW).

| Test file | What it proves | Fails on 1.8.3 because |
|---|---|---|
| `tests/fishing/gear_bonus_test.lua` (new) | R1, SC-001. In all ten languages: a pole, the Lucky Fishing Hat, Nat Pagle's boots and the Wide-Brimmed Fishing Hat get the same bonus (5, 5, 5 and 0), with the stat given and with only the tooltip. An item whose "Use:" line or another line holds the Fishing word or glyph and a number gets 0. An uncached item is not remembered | the bonus comes from the spell-name needle: 25 or 10 for the hat, a glyph match in koKR/zh |
| `tests/fishing/gear_candidates_test.lua` (new) | R7, R9 to R11. `Candidates`: poles, bonus items and the hat, from the bags and the worn slots; listed items and the chosen pole are left out; the order. `AddAll` adds all but the poles and returns 2 in scenario 1.4. `Conflicts`: Lucky then Wide-Brimmed Hat greys the second, and removing the first clears it; a third trinket is greyed; a missing item takes no slot. `Equip` names the missing items. `ToggleItem` refuses an item not held and removes a listed one anywhere | no such functions; the count message; Alt+Click adds anything |
| `tests/fishing/lure_hat_test.lua` (new) | R4 to R6, US2 scenarios 1 to 8. The worn hat: ready gives `"hat", 1, 259846` before bag lures; cooling gives the bag lure and `LURE_READY` later; in the bags it is never used. The lure switch off, or a lure on the pole, gives a cast. `PreClick` sets `item = "1"` and `target-slot = 16`, never `item:259846`. A use without a lure or cooldown after 8 s skips the hat with the line, and `MODE_CHANGED(true)` clears it. `SKILL_LINES_CHANGED` with a skipped hat raises no error. The report has the hat's line | no hat |
| `tests/fishing/lures_test.lua` (extended) | R3: "Secret" Bait alone is offered; with Shiny Baubles the Bauble goes first; the orders are 1 to 8 without a gap | 268880 unknown |
| `tests/gamedata/shape_test.lua` (extended) | `LureHats`, `TownFactions` (values `"Alliance"`/`"Horde"`, no key inside a `ZoneFactions` zone of the seed's data), `EquipSlots.head`, unique lure orders | no such tables |
| `tests/catalog/best_places_towns_test.lua` (new) | R13, US3 scenarios 1 to 6. Alliance and Horde characters, Safe for me on and off, in a zone with towns of both sides, a neutral town and a spot without a subzone. Hostile spots and groups are hidden or carry `town`; a group's sums and pin follow the shown spots; the note when all are hidden; an unknown faction hides and marks nothing; `Zones` is the same either way | no town rule |
| `tests/ui/best_tab_test.lua` (extended) | R14: a hostile place's name is red with its tooltip line; the note line is drawn under the zone | no colour or note |
| `tests/ui/gear_page_test.lua` (extended) | R8, US1 scenarios 1 to 8. "Your items" rows with "+N", "Lure hat" and the slot; "Add" on an item and on a pole; "Add all" with its status; redraw on bag and equipment events while shown; 20 listed items reachable and removable; the greyed row and its text; the new advice | no list, 14 rows |
| `tests/ui/item_links_test.lua` (new) | R15, US4 scenarios 1 to 6. In each of the five lists: a CHATLINK left click inserts the link and skips the row's action, also when the insert is refused; with no link, nothing; a plain click does the row's action; Alt or Ctrl does the plain action and adds no gear; a header or empty row does nothing | no shift-click |
| `tests/ui/item_hooks_test.lua` (new; no test covers the Alt+Click today) | R11: the add hint only for a held item or a lure hat; a chat link's Alt+Click prints "Not in your bags." | adds and hints for any item |
| `tests/ui/indicator_hat_test.lua` (new) | the idle state shows the hat's icon for kind `"hat"` | unknown kind |
| `tests/ui/gear_page_fallback_test.lua` (new) | R8 without the scroll templates: the gear list's rows that fit, "and N more", each Remove removes its own | 14 fixed rows |
| `tests/ui/best_tab_towns_test.lua` (new; the town cells need a seed of their own, so not in `best_tab_test.lua`) | R14: Tarren Mill's name red with its tooltip line for an Alliance character, the own side's town white; a zone of hostile towns shows the note line without pin, numbers or tooltip | no colour or note |
| `tests/fishing/new_files_missing_test.lua` (new; found in implementation) | the update before a game restart: without `LureHats.lua` and `TownFactions.lua` the key, the report, the gear page, the tooltip and the best places work (`ns.IsLureHat`, `TownFaction` guard) | no such files |

## In game

The checklist `docs/checklists/simple-batch.md` is written with the tasks. A TOC change needs a game restart, not
`/reload`. Steps already passed in earlier checklists are not repeated. SC-003 (a 30-minute session with the hat)
waits for a hat: a "later" step of the checklist, with V102.

1. **Bonus (V99, V100)**. With a pole in the main hand:

   ```text
   /dump C_Item.GetItemStats(GetInventoryItemLink("player",16))
   ```

   The table must hold `ITEM_MOD_FISHING_SHORT` with the pole's bonus. Then:

   ```text
   /dump TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE
   /run for _,l in ipairs(C_TooltipInfo.GetInventoryItem("player",16).lines) do print(l.leftText) end
   ```

   One printed line must match the format with the bonus. The commands are 60, 46 and 98 characters.
2. **"Fishing gear" page** (Options, AddOns, OneKeyFishing, "Fishing gear"):
   - "Your items" lists the poles and fishing items carried or worn, with "+N" and the slot.
   - "Add" moves a row into the gear list; "Add all" adds the rest but the poles.
   - Opening Baganator while the page is open: an Alt+Click on a bag item adds or removes it.
   - Adding two head items greys the second; removing the first clears it.
   - Selling or banking a listed item, then turning fishing mode on: the chat line names it.
   - Alt+Click on an item link in chat of an item not held: "Not in your bags.".
3. **Slot path (V101)**. Wear a trinket with a "Use:" effect in slot 13, out of combat:

   ```text
   /run local b=CreateFrame("Button","OKFT",UIParent,"SecureActionButtonTemplate") b:SetAttribute("type","item") b:SetAttribute("item","13") b:RegisterForClicks("AnyUp","AnyDown")
   /click OKFT
   ```

   The trinket's use must fire and its cooldown start. The commands are 176 and 11 characters. The hat itself (V102)
   is accepted without a check.
4. **"Secret" Bait**, if the author buys some: with no other lure, the key applies it to a bare pole.
5. **Hostile towns**: on one character of each side, Best places, Hillsbrad Foothills (or Wetlands, Dustwallow Marsh).
   With Safe for me on, the other side's town (Tarren Mill or Southshore) is not listed. With it off, the town is
   listed in red and its tooltip names the side. The zone's gold per hour is the same both ways.
6. **Shift-click (V103)**: with the chat box open, shift-click an item in "What can be caught here", the catalog, the
   statistics' top catches and both gear lists: the link goes into the chat box. At the auction house (Buy tab, chat
   closed), the name goes into the search box. With neither open, nothing happens. Then a fight: put a raid marker on
   the enemy from its unit menu and cast. No "Interface action failed", and `/okf debug` has no blocked action.
