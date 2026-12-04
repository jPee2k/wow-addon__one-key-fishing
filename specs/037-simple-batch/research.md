# Research: The Simple Batch for 1.8.4

Phase 0 of [plan.md](plan.md). The facts come from the client export (build 1.60.1.70685), wago.tools (product
`wowf`, build 1.60.1.71139), the bundled seed and the sources of the bag addons (Baganator 871 in the author's client,
Bagnon, AdiBags). The author's decisions are in [spec.md](spec.md) (quizzes of 2026-12-03). This file settles how the
addon builds them. No question of the spec is left open.

## R1. Where an item's fishing bonus comes from

- **Decision**: `ns.GetFishingBonus(itemID)` (`Fishing/Gear.lua`) works in three steps:
  1. It reads `C_Item.GetItemStats("item:" .. itemID)["ITEM_MOD_FISHING_SHORT"]` (a string key, no global).
  2. When that returns no table, or a table without the key while the tooltip data is there, it reads the tooltip
     lines (`C_TooltipInfo.GetItemByID`, as today) against a pattern built once from the client's own
     `TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE`. The pattern escapes the format's magic characters and turns `%1$d`
     or `%d` into `(%d+)`. Only a whole-line match counts.
  3. Then comes the pole's listed bonus (`GameData.FishingPoles`, as today), else 0.

  `FishingNameKey` and the search for the spell name go. The cache rule stays: a value is kept only once the item's
  data is cached. `VERIFY(V99)` marks the stat read; `VERIFY(V100)` marks the pattern.
- **Rationale**: the game data stores every fishing bonus as stat 117: every pole, the Lucky Fishing Hat 19972, the
  Worn Fishing Hat 7996, Nat Pagle's boots 19969. The client names that stat with a fixed token in every language
  (`ITEM_MOD_FISHING_SHORT`), so the bonus no longer depends on the language (FR-001, SC-001). The fallback uses the
  client's own text for the constant bonus line ("Equip: Increased Fishing +%1$d." in English), whose number is the
  bonus. This meets Principle II: a needle taken from the client's localized data. A "Use:" line can never match it.
  Principle II also asks parsing to tolerate case changes in non-ASCII text. That rule exists because a word taken
  from one place (the spell's name, capitalised) may appear in another in lower case (inside a sentence). Here the
  pattern is the whole line as the client itself formats it, from the same string, so its letters and their case are
  the client's own and no case change can occur.
  - Today's needle (the spell name without its first letter) also matches the Wide-Brimmed Fishing Hat's "Use:"
    line. That gives a wrong 25 in five languages and 10 in Korean.
  - In Korean and Chinese the needle is one glyph, so any line holding that glyph and a number matches.
- **Alternatives**:
  - Keep the needle and skip lines that start with the client's `ITEM_SPELL_TRIGGER_ONUSE`. That still leaves the
    one-glyph needle.
  - Read only the stat. The fallback costs a few lines and covers a client that leaves the token out.
  - A table of bonuses by item ID. It would go stale with every new item.

## R2. Lure hats are game data

- **Decision**: a new `GameData/LureHats.lua` holds
  `GameData.LureHats = { [259846] = { bonus = 25, enchant = 263, spell = 1265220 } }`, the Wide-Brimmed Fishing Hat.
  Its source is wago `ItemXItemEffect`, `ItemEffect` and `SpellEffect` (build 71139). It is listed in the TOC after
  `GameData/Lures.lua`.
- **Rationale**: the hat has no fishing stat (only Stamina 7 and Spirit 6). Its lure is a use spell that puts enchant
  263 on the pole, the same as a Shiny Bauble (+25, 10 minutes). The addon must know it by ID in every language
  (FR-002). It is a different entity from a bag lure: the key uses it through a slot, it has no skill requirement and
  no item order. So it gets one file per entity (Principle VI). `GameData.LureEnchants[263]` lists 259846 already
  (spec 028): the Luremaster check needs no change (FR-020).
- **Alternatives**:
  - An entry in `GameData.Lures` with a flag. Every reader of that table (the order, `SkillAllows`, the report) would
    have to skip it.
  - Find the hat by its use spell at runtime (`C_Item.GetItemSpell`). That needs the spell's name or ID per item and
    loaded item data.

## R3. "Secret" Bait

- **Decision**: `GameData.Lures[268880] = { bonus = 25, order = 8, skill = 0 }`, after the Shiny Bauble (order 7), with
  its source (wago `ItemSparse` 268880: 50 copper, stack 5, no skill; its spell is 8087, the Shiny Bauble's).
- **Rationale**: FR-018. Same bonus as the Shiny Bauble but scarcer (a vendor stack of 5), so it goes after it. The
  key, the cooldown and the failure rule already handle any lure of the table.
- **Alternatives**: before the Shiny Bauble (it would use up the scarce bait first).

## R4. Which worn hat the key uses, and when

- **Decision**: `Bags.FindWornLureHat()` (`Fishing/Bags.lua`) returns `slot, itemID` for the head item when:
  - it is a lure hat (`GameData.LureHats`);
  - it is not skipped this session;
  - its cooldown (`C_Container.GetItemCooldown(itemID)`, read as `LureCooldown` does) is 0.

  On a cooldown it calls `NotifyWhenReady(seconds)` (FR-015) and returns nil. The head slot comes from a new
  `GameData.EquipSlots.head = 1`. `Action.Resolve()` asks it first: when `settings.lure` is on and
  `Bags.NeedsLure()`, a worn hat gives `"hat", slot, itemID`; then `FindLure()` as today (FR-013, FR-017). The name
  says "lure hat", the term of the spec and the data (`GameData.LureHats`): only a head item qualifies. With a
  lure on the pole, `NeedsLure()` is false and nothing changes (acceptance scenario 2.5).
- **Rationale**: the author chose "the hat always first" and "worn = used", with no setting of its own. Only the head
  slot is read: a hat in the bags is never a candidate (FR-014, scenario 2.3), and a second lure hat in the gear list
  is greyed (R9).
- **Alternatives**:
  - Order the hat by its bonus among the bag lures. The author declined: a free lure that renews itself should save
    the paid ones.
  - Read every slot for a lure item. Only head items exist.

## R5. How the key uses a worn item

- **Decision**: in `PreClick`, kind `"hat"` sets `type = "item"`, `item = tostring(slot)` ("1") and
  `target-slot = 16`, and calls `Bags.NoteLureAttempt(itemID)`. Never `item:259846`: for an equippable item that is
  not worn, the secure template equips it. The marks are `VERIFY(V101)` for the slot path (checked with a trinket) and
  `VERIFY(V102)` for the hat itself (Accepted).
- **Rationale**: `SECURE_ACTIONS.item` (`SecureTemplates.lua:418`) passes "1" to `SecureCmdItemParse`, which turns a
  bare number into an inventory slot (`GetInventoryItemLink` and `UseInventoryItem(1)`). After the use, a spell that
  waits for an item target (`SpellCanTargetItem`) gets `target-slot` through `UseInventoryItem(16)` (line 771). That
  is the same step the bag lures take today.

  The author has no hat. The checklist proves the slot path with a trinket that has a "Use:" effect, from a `/run`
  secure button with `item="13"` and `/click`. The hat's own targeting is accepted: its spell 1265220 has Targets 16
  (an item) and a pole-only equip mask, like 8087. If it is wrong, the hat's use puts no lure on the pole. The
  failure rule (R6) then skips the hat and the key goes on with the bag lures.
- **Alternatives**: `type = "macro"` with `/use 1` (a macro can target the pole only through `/use 16` on a second
  press).

## R6. A failed hat use, and the hat in the report

- **Decision**: the hat goes through the failure rule of the bag lures: `lastLure = { itemID = 259846, time }`, judged
  by `CheckLastLure`. A lure on the pole or a cooldown on the hat means success. After `LURE_FAIL_DELAY` (8 s, longer
  than its 5 s cast) with neither, the hat is skipped until fishing mode is turned on again, with today's line
  (FR-016). `SkillAllows` reads `GameData.Lures[itemID]`. The `SKILL_LINES_CHANGED` handler and the lure loop call
  it, so a skipped hat is kept out of that clearing (a hat has no skill rule). Without that guard, indexing `nil`
  would raise an error.

  `Bags.DescribeLures()` adds one line for a worn lure hat (FR-019):
  `worn lure hat 259846: ready | cooldown 312 s | skipped`. The line is English, as the report is.
- **Rationale**: one rule for every lure, and a cooldown proves that the use landed. The hat's cooldown (10 minutes)
  equals the lure's duration, so after a success the hat is not offered again before the lure runs out.
- **Alternatives**: a separate hat state in `Bags` (a second failure rule to keep in step).

## R7. The "Your items" list (gear candidates)

- **Decision**: `Gear.Candidates()` (`Fishing/Gear.lua`) walks the worn slots and the bags (`ns.ForEachBagItem`). It
  returns one entry per item ID, ordered pole first, then by slot, then by bonus:
  `{ itemID, kind = "pole" | "item" | "hat", bonus, slotName, worn }`. It includes:
  - a pole (`ns.IsFishingPole`), worn in the main hand or in the bags;
  - a lure hat (R2);
  - an item that fits a slot of `BY_EQUIP_LOC` and has `GetFishingBonus > 0`.

  It leaves out the items already in the gear list and the chosen pole (FR-003).

  `Gear.AddAll()` adds every candidate that is not a pole and returns the count (FR-005). It replaces
  `Gear.AddFishingItemsFromBags`, which is removed. "Add" on a row calls `Gear.AddItem` (a pole becomes the chosen
  pole, FR-004). The page redraws on `BAG_UPDATE_DELAYED` (already registered), `PLAYER_EQUIPMENT_CHANGED` (new for
  the page) and `GET_ITEM_INFO_RECEIVED`, only while it is shown (FR-006).
- **Rationale**: the Settings window is a center UI panel registered without `allowOtherPanels`
  (`Blizzard_Settings_Shared/Blizzard_Registration.lua`). While it is open `CanOpenPanels()` is false and
  `ContainerFrame_AllowedToOpenBags()` is false, so the game's bags stay closed and the page's advice ("close this
  window and Alt+Click") was the only way. Opening a bag addon's frame from the page would work only for that addon
  and adds a dependency per addon (the author declined it). The list gives two clicks from the page to the gear
  (SC-002).

  Poles have their own "Add" (it makes the pole the chosen one). "Add all" leaves them out, because only one pole can
  be chosen.
- **Alternatives**:
  - Keep "Find fishing items". The player could not see what it would add, and it read the wrong bonus (R1).
  - Open the bags from the page (refused by the panel's rule).

## R8. Two scroll lists on one settings page

- **Decision**: `ns.CreateList(parent, top, initialize, opts)` (`UI/Widgets.lua`) takes optional
  `opts = { height, line, x, width }`. With `height` the scroll box gets that height instead of its bottom anchor, and
  the fallback rows are `floor(height / line)`. `line` sets the element extent (default 18). The statistics window's
  calls pass nothing and keep their layout. The gear page builds two lists of 24-pixel rows (an icon, the name, the
  slot or bonus, a button): "Extra fishing gear" with 5 visible rows and "Your items" with 5. Their exact heights are
  set in the implementation and checked in game at the default UI scale. The fixed pool of 14 rows goes (FR-007).

  Page order:
  1. the pole;
  2. the gear list;
  3. "Your items" with "Add all" on its header line;
  4. the name box with its "Add" and the advice (FR-012).
- **Rationale**: the shared helper already handles the missing-template fallback and the data provider. A second
  scroll implementation on the page would duplicate it.
- **Alternatives**:
  - `UIPanelScrollFrameTemplate` with manual rows, like `CopyWindow`. That is a second scroll code path.
  - Page buttons. They are not used elsewhere in the addon.

## R9. An item whose slot an earlier item takes

- **Decision**: `BuildPlan()` gains a third return, `blocked`: an `itemID -> takerID` map for the items of the list
  that found no free slot, where the taker is the item planned in the last slot the item fits. `Gear.Conflicts()`
  returns that map for the page, which draws the row greyed with `L["Slot taken by %s"]` (FR-008). A missing item
  (not in the bags, not worn) takes no slot, as in the plan, so the page and the real equip agree.
- **Rationale**: one rule for the page and the equip. `BuildPlan` already skips such an item silently.
- **Alternatives**: a separate check by equip location on the page. It would ignore the ring and trinket rule (keep a
  worn ring in its slot) and the missing items.

## R10. Naming the missing items

- **Decision**: `BuildPlan()` returns the missing item IDs instead of their count. `Gear.Equip()` prints
  `L["Not in your bags: %s"]` with the items' links joined by ", ". The link comes from `C_Item.GetItemInfo`, else
  `item:<ID>` as text. The key `"%d fishing item(s) are not in your bags."` goes from `Locales/*.lua` (FR-009).
- **Rationale**: a count leaves the player guessing which item is gone (a hat sold, a ring banked).
- **Alternatives**: one line per item (chat spam with a long list).

## R11. Alt+Click adds only an item the player has

- **Decision**: `Gear.ToggleItem(itemID)` removes an item of the gear list, or the chosen pole, wherever it is
  clicked, as today. It adds an item only when `Gear.Has(itemID)` is true: `C_Item.GetItemCount(itemID) > 0`, which
  counts the bags and the worn items (the same rule `BuildPlan` and `GetPole` use), or `C_Item.IsEquippedItem`.
  Otherwise it returns `false, L["Not in your bags."]` (FR-010). The item tooltip's "Alt+Click to add" line
  (`UI/ItemHooks.lua`) is shown only for an item the player has (a pole, a lure hat or an item with a bonus), so the
  hint never promises
  what the click refuses (FR-010). The typed name (the page's box) still adds any item, for an item not at hand yet.
- **Rationale**: the game routes an Alt+Click on a chat link, and on another character's cached item in Bagnon or
  Baganator, to `HandleModifiedItemClick` like a bag item (read in their sources). The hook cannot tell them apart,
  but it can ask whether the player has the item.
- **Alternatives**: check the click's frame (an owner per bag addon; fragile).

## R12. Hostile towns: the data

- **Decision**: a new `GameData/TownFactions.lua` holds
  `GameData.TownFactions = { [areaID] = "Alliance" | "Horde" }`, 38 entries, listed in the TOC after
  `GameData/ZoneFactions.lua`.
  - 35 towns: every flight master of one faction (wago `TaxiNodes.Flags` 0x1 Alliance, 0x2 Horde; both bits means
    neutral) whose town's area lies in a contested zone (`AreaTable.FactionGroupMask` 0). Alterac Valley's nodes are
    left out because it is a battleground.
    - Alliance: Refuge Pointe 320, Astranaar 415, Talrendis Point 3137, Nethergarde Keep 1438, Morgan's Vigil 2418,
      Nijel's Point 608, Darkshire 42, Theramore Isle 513, Talonbranch Glade 1998, Thalanaar 489, Feathermoon
      Stronghold 1116, Southshore 271, Lakeshire 69, Farholde Keep 16724, Stonetalon Peak 467, Aerie Peak 348,
      Chillwind Camp 3197, Menethil Harbor 150.
    - Horde: Hammerfall 321, Zoram'gar Outpost 2897, Splintertree Post 431, Valormok 1237, Kargath 340, Flame Crest
      251, Shadowprey Village 2408, Brackenwall Village 496, Bloodvenom Post 1997, Camp Mojache 1099, Tarren Mill 272,
      Rog'mar 16743, Sun Rock Retreat 460, Grom'gol Base Camp 117, Stonard 75, Revantusk Village 3317, Freewind Post
      484.
  - 3 subzones of the same side inside a town that hold catches in the seed (the area data gives them no town parent,
    so they are named by hand): Menethil Keep 2103 and Deepwater Tavern 2104 (Menethil Harbor), Foothold Citadel 514
    (Theramore).

  The file names its source and build. Windstead 16731 stays out: it has no flight master and its side is not known.
- **Rationale**: the area data marks no town's side. Town flags are the same as neutral towns' (`0x40000040`), and
  only Dalaran 279 has a `FactionGroupMask`. The flight master's faction is the game's own statement of whose town it
  is, and it covers Forever's new zones (Rog'mar Horde, Farholde Keep Alliance). The seed's spots use these same area
  IDs: Shadowprey 2408 holds 6736 catches, Menethil 150 holds 5870, Southshore 271 holds 2452, and so on.
- **Alternatives**:
  - `C_TaxiMap.GetTaxiNodesForMap(mapID)` at runtime. It gives node positions, not area IDs, so a spot would need a
    distance rule per town.
  - Town names (Principle II).

## R13. Hostile towns: the rule

- **Decision**: `Catalog/BestPlaces.lua`:
  - `BestPlaces.TownFaction(area)` reads `GameData.TownFactions[area]`.
  - `BestPlaces.HostileTown(area)` returns that side when it is hostile to the character (`IsHostile(town,
    PlayerFaction())`), else nil. With an unknown character faction it returns nil (FR-026).
  - `BestPlaces.Spots(mapID, filter)` marks each spot row with `town = HostileTown(row.area)` before
    `Catalog.GroupSpots`. The group of a hostile area carries the same `town`.
  - With Safe for me on, the hostile rows are dropped before grouping, so a group, its numbers and its map pin follow
    the shown spots only (FR-022).
  - When rows existed but every one was dropped, `Spots` returns an empty list and a second value, `"hostileTowns"`
    (FR-024).

  The cache key gains the Safe for me state and the faction. The zone numbers (`Compute`, `Passes`, `Zones`) are not
  touched (FR-025).
- **Rationale**: the rule is a "Safe for me" rule like the zone rule of spec 026, so it lives where that rule lives
  (layer 2). Grouping after the filter keeps the group's sums and pin true.
- **Alternatives**: filter in the UI. The data layer owns the rule, and the tests reach it without frames.

## R14. Hostile towns: the view

- **Decision**: `UI/PlaceList.lua` colours the first column from `cells[columns[1].key .. "Color"]`, as it already
  does for the other columns. Its `Show` accepts a second value from `spotsOf(zone)`, a note key: when the list is
  empty and a note is given, it inserts one `{ kind = "note", level = 2, text }` element. That element is drawn
  without a toggle, a pin or numbers. `UI/BestPlacesTab.lua`:
  - `Cells` sets `nameColor = RED` for a place with `town`;
  - the tooltip adds `L["A town of the Alliance"]` or `L["A town of the Horde"]`;
  - the note text is `L["Every spot here is in a town of the other faction."]` (FR-023, FR-024).

  The catalog's item page uses `PlaceList` without a note or a town and is unchanged.
- **Rationale**: the smallest change to the shared list. The red colour is the one the Level column already uses for
  an unsafe zone.
- **Alternatives**: a separate tag icon (one more texture and its tooltip for the same meaning).

## R15. Shift-click: how the link is handed over

- **Decision**: a helper `ns.LinkItemClick(itemID, button)` in `UI/Widgets.lua`. When `button == "LeftButton"` and
  `IsModifiedClick("CHATLINK")`, it calls `ChatFrameUtil.InsertLink(link)` with the item's link
  (`C_Item.GetItemInfo`). Nothing happens when there is no link or when InsertLink returns false, and it returns
  true. Otherwise it returns false. Each list's click handler calls it first and runs its own action only on false
  (FR-027, FR-028).

  The rows:
  - "What can be caught here" rows (`OnMouseUp`);
  - the catalog's item rows (`OnClick`);
  - the statistics' top-catch lines (they gain `OnMouseUp`; the mouse is already enabled for their tooltip);
  - the gear list and "Your items" rows.

  Header and empty rows pass no item, so a shift-click on them does nothing (scenario 4.5). Other modifiers reach
  the row's normal action (FR-029). `VERIFY(V103)`: no taint after a link is inserted.
- **Rationale**: `HandleModifiedItemClick` (`ItemButtonTemplate.lua:372`) is what a bag item calls. Its CHATLINK branch
  is `ChatFrameUtil.InsertLink`, which places the link, in order, into:
  1. the macro being edited;
  2. the professions search;
  3. the communities box;
  4. the active chat box;
  5. the auction house's search (Buy modes).

  After a failed insert, `HandleModifiedItemClick` falls through to DRESSUP and EXPANDITEM when their modifiers match.
  It also runs every hook on it, the addon's own Alt+Click hook included. Calling `InsertLink` directly gives exactly
  the chat-link behaviour, with no dressing room, no profession window and no gear toggle (FR-029).
  `ChatFrameUtil` is in `.luacheckrc`; `IsModifiedClick` is added.
- **Alternatives**: `HandleModifiedItemClick(link)`. It would fall through to other actions and to the addon's own
  hook. With CHATLINK bound to Alt, that hook would toggle the item into the gear.

## R16. Texts

- **Decision**: new keys, each with nine translations (FR-031):
  - `"Your items"`, `"Add all"`, `"Lure hat"`, `"Slot taken by %s"`;
  - `"No fishing gear in your bags."` (the empty "Your items");
  - `"Not in your bags: %s"`, `"Not in your bags."`;
  - `"A town of the Alliance"`, `"A town of the Horde"`, `"Every spot here is in a town of the other faction."`;
  - the page's new advice in two lines: `"Add an item from Your items above, or Alt+Click it in your bags when this
    window is closed."` and `"Alt+Click it again to remove it. You can also type an item's name."`.

  Removed keys:
  - `"Find fishing items"`;
  - `"Easiest: close this window and Alt+Click an item in your bags or on the character panel."`;
  - `"Here you can type an item name, or find all items with a fishing bonus automatically."`;
  - `"%d fishing item(s) are not in your bags."`;
  - `"Alt+Click it again to remove it. A fishing pole becomes your chosen pole."` (the second advice line replaces
    it; a pole's "Add" says what a pole becomes).

  `"Added %d item(s)."` and `"No new items with a fishing bonus found."` stay, for "Add all". `npm run check` reports a
  key without its translations or without a use.
- **Rationale**: the advice must point to the new list first (FR-012).
- **Alternatives**: none.

## R17. What is not changed

- Nothing in saved variables: the gear list keeps its form (`charDB.gear.pole`, `.items`), so there is no `DB_SCHEMA`
  bump.
- No new message: the page listens to game events and `GEAR_LIST_CHANGED`. The town rule is read on redraw.
- The catalog, the zone ranking, the notifications (still click-through, FR-030) and the Luremaster notice (FR-020).
- The indicator shows the hat's icon for kind `"hat"`, as for a lure (`UI/Indicator.lua`, one branch).
