# Data Model: The Simple Batch for 1.8.4

Phase 1 of [plan.md](plan.md). Nothing saved changes: no new field, no `DB_SCHEMA` bump. The new data is game data
(layer 0) and values computed on demand.

## Game data (layer 0, `GameData/`)

### `GameData.LureHats` (new file `GameData/LureHats.lua`)

The lure hats: a worn item whose use puts a lure on the pole (R2).

| Key | Field | Type | Meaning |
|---|---|---|---|
| item ID | `bonus` | number | the Fishing bonus of the lure it gives (25) |
| | `enchant` | number | the pole's temporary enchant it puts on (263, as `GameData.LureEnchants`) |
| | `spell` | number | its use spell (1265220), for the report and the docs |

Content: `[259846] = { bonus = 25, enchant = 263, spell = 1265220 }`, the Wide-Brimmed Fishing Hat. Rules:

- A lure hat counts as fishing gear without a constant bonus (`Gear.Candidates` kind `"hat"`).
- The key uses one only while it is worn in the head slot (R4).
- `GameData.LureEnchants[263]` already lists the item (spec 028).

### `GameData.Lures` (extended)

| Item | bonus | order | skill |
|---|---|---|---|
| 268880 "Secret" Bait (new) | 25 | 8 | 0 |

Every other entry is unchanged. Orders stay unique: `tests/gamedata/shape_test.lua` checks that.

### `GameData.TownFactions` (new file `GameData/TownFactions.lua`)

The towns of one faction inside contested zones (R12).

| Key | Value | Meaning |
|---|---|---|
| area ID (a subzone) | `"Alliance"` \| `"Horde"` | the faction whose town this is: `UnitFactionGroup`'s untranslated tag, as `GameData.ZoneFactions` |

There are 38 entries: 35 towns with a flight master of one side, plus Menethil Keep, Deepwater Tavern and Foothold
Citadel. The list is in research R12. Rules:

- An area that is not listed is no one's town.
- A listed area is never inside a zone of `GameData.ZoneFactions`.

### `GameData.EquipSlots` (extended)

`head = 1` (`INVSLOT_HEAD`), the slot the key reads for a worn lure hat.

## Computed values (never saved)

### Gear candidate (`Gear.Candidates()`, layer 1)

| Field | Type | Meaning |
|---|---|---|
| `itemID` | number | the item |
| `kind` | `"pole"` \| `"item"` \| `"hat"` | a fishing pole; an item with a fishing bonus; a lure hat |
| `bonus` | number | `ns.GetFishingBonus(itemID)` (0 for a hat) |
| `slotName` | string | the slot's name in the client's language (`Gear.GetSlotName`) |
| `worn` | boolean | worn now (`C_Item.IsEquippedItem`) |

Rules:

- One entry per item ID, from the worn slots and the bags.
- Leaves out the items of `charDB.gear.items` and the chosen pole.
- A candidate whose item data is not cached yet comes in on the next redraw (`GET_ITEM_INFO_RECEIVED`).
- An item that is not a pole, not a lure hat and has bonus 0 is never a candidate.
- Order: poles first, then by `slotName`, then by bonus, highest first.

### Gear plan (`BuildPlan()`, internal, extended)

Returns `plan, missing, blocked`:

- `plan`: `slot -> itemID`, as today.
- `missing`: a list of item IDs, where today it is a count (R10).
- `blocked`: `itemID -> takerID` for the list's items that found no free slot (R9).

`Gear.Conflicts()` exposes `blocked` to the page.

### Worn lure state (`Bags`, internal)

| State | When | Key's answer |
|---|---|---|
| none | no lure hat in the head slot | bag lures as today |
| ready | lure hat worn, not skipped, cooldown 0 | `"hat", 1, itemID` (with `settings.lure` on and no lure on the pole) |
| cooling | cooldown > 0 | bag lures; `LURE_READY` when it ends |
| pending | used, judged within `LURE_FAIL_DELAY` (`lastLure`) | the key may press again: same answer |
| skipped | a use left no lure and no cooldown | bag lures until fishing mode is turned on again |

The transitions are the bag lures' own: `MODE_CHANGED(true)` clears skipped, while `PLAYER_REGEN_DISABLED` and
`PLAYER_DEAD` drop a pending attempt. A skipped hat is not cleared by `SKILL_LINES_CHANGED`.

### Best places' spot rows and groups (extended)

| Field | On | Meaning |
|---|---|---|
| `town` | spot row, subzone group | `"Alliance"` \| `"Horde"` when the place is a town of the other faction for this character, else nil |

`BestPlaces.Spots(mapID, filter)` returns `list, note`:

- `list`: as today, minus the hostile places when Safe for me is on.
- `note`: `"hostileTowns"` when the zone had spots and every one was hidden, else nil.

The cache key gains Safe for me and the faction.

### Place list note element (`UI/PlaceList.lua`)

`{ kind = "note", level = 2, text }`: one line under an open zone. It has no toggle, no pin and no numbers.
