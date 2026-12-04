# Contract: The Simple Batch for 1.8.4

The functions, the page and the report lines this feature adds or changes. Data: [../data-model.md](../data-model.md);
decisions: [../research.md](../research.md).

## Fishing gear (`Fishing/Gear.lua`, layer 1)

| Function | Change | Contract |
|---|---|---|
| `ns.GetFishingBonus(itemID)` | changed | Reads the item stat `ITEM_MOD_FISHING_SHORT`, then the tooltip line that matches the client's `TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE`, then `GameData.FishingPoles[itemID].bonus`, else 0. Never reads a "Use:" line or the Fishing spell's name. Keeps the value once the item's data is cached. Same number in every client language (R1) |
| `Gear.Candidates()` | new | The gear candidates of the data model, ordered as described there |
| `Gear.AddAll()` | new, replaces `AddFishingItemsFromBags` | Adds every candidate that is not a pole to `charDB.gear.items` and returns the count. Fires `GEAR_LIST_CHANGED` once when the count is above 0 |
| `Gear.AddItem(itemID)` | unchanged | A pole becomes the chosen pole; other items are added if they fit a slot |
| `Gear.Has(itemID)` | new | True when the item is in the bags or worn |
| `Gear.ToggleItem(itemID)` | changed | Removes the chosen pole or a listed item as today. Otherwise it adds only when `Gear.Has(itemID)`, else returns `false, L["Not in your bags."]` |
| `Gear.Conflicts()` | new | `itemID -> takerID` for listed items that will not be worn because earlier items take every slot they fit (the equip's own plan) |
| `Gear.Equip()` | changed message | Prints `L["Not in your bags: %s"]` with the missing items' links joined by ", ", in place of the count |
| `Gear.FindBestPole()` | unchanged code | Ranks by the new bonus (FR-011) |

## Lures (`Fishing/Bags.lua`, layer 1)

| Function | Change | Contract |
|---|---|---|
| `Bags.FindWornLureHat()` | new | `slot, itemID` of a worn lure hat that is ready and not skipped. Nil otherwise. On a cooldown it schedules `LURE_READY` |
| `Bags.NoteLureAttempt(itemID)` | unchanged | Also takes the hat's item ID. The failure rule is the same |
| `Bags.FindLure()` | unchanged | Also offers 268880 after 6529 |
| `Bags.DescribeLures()` | extended | Adds `worn lure hat <id>: ready` \| `cooldown <n> s` \| `skipped` when a lure hat is worn |

## The fishing key (`Fishing/Action.lua`, layer 1)

`Action.Resolve()` returns, by priority:

1. `"hat", slot, itemID` when `settings.lure` is on, `Bags.NeedsLure()` is true and `Bags.FindWornLureHat()` gives a hat;
2. `"lure", itemID`;
3. `"open", bag, slot`;
4. `"cast"`.

`PreClick` for `"hat"` sets these attributes on the secure button:

| Attribute | Value |
|---|---|
| `type` | `"item"` |
| `item` | `tostring(slot)` (`"1"`) |
| `target-slot` | `GameData.EquipSlots.mainHand` (16) |

It then calls `Bags.NoteLureAttempt(itemID)`. The attribute `item` is never `"item:<lure hat ID>"`.

`UI/Indicator.lua` shows the item icon for `"hat"` (`arg2`), as for `"lure"`.

## Best places (`Catalog/BestPlaces.lua`, layer 2)

| Function | Change | Contract |
|---|---|---|
| `BestPlaces.TownFaction(area)` | new | `GameData.TownFactions[area]` or nil |
| `BestPlaces.HostileTown(area)` | new | The town's faction when the character's faction is known and differs, else nil |
| `BestPlaces.Spots(mapID, filter)` | changed | Spot rows and groups carry `town`. With Safe for me on, those places are left out before grouping. Second return `"hostileTowns"` when every spot was left out |
| `BestPlaces.Zones`, `Passes`, `Compute` | unchanged | The zones' numbers and order ignore the towns (FR-025) |

## Views (`UI/`, layer 3)

| Where | Contract |
|---|---|
| `ns.CreateList(parent, top, initialize, opts)` (`UI/Widgets.lua`) | Optional `opts = { height, line, x, width }`. Without `opts`, today's layout |
| `ns.LinkItemClick(itemID, button)` (`UI/Widgets.lua`) | When `button == "LeftButton"` and `IsModifiedClick("CHATLINK")`, it hands the item's link to `ChatFrameUtil.InsertLink` (nothing when the item has no link yet) and returns true. Otherwise it returns false. Never calls `HandleModifiedItemClick` |
| Item rows: `UI/CatchHere.lua` rows, `UI/CatalogTab.lua` item rows, `UI/StatsFrame.lua` top-catch lines, the gear page's two lists | The click handler calls `ns.LinkItemClick(row.itemID, button)` first and runs its own action only when it returns false |
| `UI/PlaceList.lua` | Colours the name from `cells.<firstKey>Color`. `Show(zones, spotsOf)` draws one note line when `spotsOf` returns an empty list and a note text |
| `UI/BestPlacesTab.lua` | A place with `town`: name in red. Its tooltip adds `L["A town of the Alliance"]` or `L["A town of the Horde"]`. The note `"hostileTowns"` gives `L["Every spot here is in a town of the other faction."]` |
| `UI/ItemHooks.lua` | The Alt+Click hook calls `Gear.ToggleItem` as today. The tooltip's add hint shows only for an item the player has (`Gear.Has`): a pole, a lure hat or an item with a bonus |
| `UI/Toast.lua` | Unchanged: no mouse (FR-030) |

## The "Fishing gear" page (`UI/Settings.lua`)

From top to bottom:

1. The pole line and "Use the best pole automatically", as today.
2. "Extra fishing gear", a scroll list. Each row shows the icon, the name, the slot and "Remove". A blocked row
   (`Gear.Conflicts`) is greyed and shows `L["Slot taken by %s"]` with the taker's name. With no items it shows
   "No items yet.".
3. "Your items" with "Add all" on the same line, a scroll list of `Gear.Candidates()`. Each row shows the icon, the
   name, "+N" or `L["Lure hat"]`, the slot and "Add". With no candidates it shows
   `L["No fishing gear in your bags."]`. "Add all" reports `L["Added %d item(s)."]` or
   `L["No new items with a fishing bonus found."]` on the status line.
4. "Add an item": the advice (two lines, FR-012), the name box with "Add", and the status line.

The page redraws while shown on `GEAR_LIST_CHANGED`, `BAG_UPDATE_DELAYED`, `PLAYER_EQUIPMENT_CHANGED` and
`GET_ITEM_INFO_RECEIVED`.

## Texts (`Locales/*.lua`)

Added and removed keys are listed in research R16. Every added key comes with nine translations. The debug report's
lines stay in English.

## WoW API

New in `.luacheckrc` `read_globals`: `IsModifiedClick` and `TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE`.
`C_Item.GetItemStats` is a field of `C_Item`, which is already listed. `ChatFrameUtil` is already listed.
