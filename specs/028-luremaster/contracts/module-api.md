# Contract: The Luremaster Talent

**Feature**: [../spec.md](../spec.md) | **Data model**: [../data-model.md](../data-model.md) |
**Research**: [../research.md](../research.md)

## `Fishing/Luremaster.lua` (layer 1, new: `ns.Luremaster`)

TOC: after `Fishing/Camp.lua`, before `Catch/Stats.lua`; its IDs in the new `GameData/Luremaster.lua` after
  `GameData/Lures.lua` (two new files: a game restart).

| Function | Contract |
|---|---|
| `Luremaster.Read()` | reads the rank out of combat (P2); returns whether a read happened. Called on its events and at a cast's start while the rank is unknown |
| `Luremaster.Rank()` | the rank (0, 1, 2) and its source (`"traits"`, `"spell"`, `"none"`); the rank is nil unless the source is `"traits"` |
| `Luremaster.LureEnchant()` | the main hand's temporary enchant ID when a fishing pole is equipped, false when the pole has none, nil when not readable (P3) |
| `Luremaster.IsLure(enchantID)` | whether the ID is in `GameData.LureEnchants` |
| `Luremaster.CastState(castID)` | `{ rank, lure }` of the cast (P4); `{ rank = nil, lure = nil }` for a cast it did not see; drops the states of casts older than eight |
| `Luremaster.CouldProc(state)` | `state.lure == true` and `state.rank` is 1 or 2 |
| `Luremaster.Sort(items, castID)` | the sorted catch of `FISH_CAUGHT`'s items (data model, P5); the same table for the same castID within one settle (both `Stats` and `CatchDB` ask). Reads `Camp.CastMask(castID)` and whether the camp state was known |
| `Luremaster.Describe()` | the debug report's lines, English (P15) |

Guarantees:

- Reads only: no cast, no item use, no frame (Principle I); every game value by ID (Principle II).
- No `C_Traits` call in combat; a missing namespace or a nil answer gives the unknown state, never an error at load.
- `LURE_WARNING(text)` fires at most once per entry into fishing mode, only with `settings.luremasterWarning` on, the
  rank 1 or 2 (or the spell known), a pole equipped, no lure enchant on it and `Bags.FindLure()` finding none.
- No `L[...]` lookup while the files load: the notice text is read when it fires.

Uses at runtime: `C_Traits.GetConfigIDByTreeID`, `C_Traits.GetNodeInfo`, `C_SpellBook.IsSpellKnown`,
`C_PaperDollInfo.GetTemporaryEnchantmentInfo`, `GetWeaponEnchantInfo` (fallback), `INVSLOT_MAINHAND`,
`InCombatLockdown`, `ns.IsFishingPoleEquipped`, `ns.Camp.CastMask`, `ns.Camp.CastKnown`, `ns.Camp.KnownBonuses`,
`ns.ItemKind`, `ns.GameData.Luremaster`, `ns.GameData.LureEnchants`, `ns.GameData.FishedQuestItems`, `ns.Bags.FindLure`, `ns.Mode.IsActive`, `ns.GetFishingCastID`,
`ns.On`, `ns.Fire`, `ns.RegisterEvent` (`PLAYER_ENTERING_WORLD`, `TRAIT_CONFIG_LIST_UPDATED`, `TRAIT_CONFIG_UPDATED`,
`TRAIT_NODE_CHANGED`, `TRAIT_TREE_CHANGED`), `ns.db`.

## `Fishing/Camp.lua` (changed)

| Function | Change |
|---|---|
| `Camp.CastKnown(castID)` | new: whether the cast's start mask was known and equal to `Mask()` at the settle (what `CastMask` reads as 0 when it was not) |
| `Camp.IsBonusCatch(mask, items, sorted)` | with `sorted` (a `Luremaster.Sort` result): true when the mask is above 0 and the catch holds a known bonus item of the mask or a slot `sorted.camp` names; without `sorted`, today's rule |

## `Catch/Catch.lua` (changed)

`FISH_CAUGHT(items, castID)`: each item gains `sourceQuantity`, the sum of the quantities `GetLootSourceInfo(slot)`
returns (its values in GUID, quantity pairs), nil when it gives none. Arguments unchanged.

## `Core/Data.lua` (changed)

| Function | Contract |
|---|---|
| `ns.ItemKind(itemID)` | new home of the kind rule (P7): `GameData.ItemKinds.byItem`, then the class rules by `C_Item.GetItemInfoInstant`, else `"other"`; `Catalog.ItemKind` calls it |

## `Catch/Stats.lua` (changed)

On `FISH_CAUGHT`: `Luremaster.Sort` once; `talentProcs` + `sorted.procs` and `talentItems[itemID]` + the talent's
pieces in the three buckets; `AddBonus` passes `sorted` to `IsBonusCatch`. The buckets' `items` stay the real
amounts. New: `Stats.GetTalentValue(bucket)` (the value of `talentItems`, as `GetValue`).

## `CatchDB/*.lua` (layer 2, `ns.CatchDB`)

| Function or place | Change |
|---|---|
| `Events.lua` `FISH_CAUGHT` | asks `Luremaster.Sort(items, castID)` and `CastState`; passes `Settle` the base and camp pieces (`CatchItems` over those slots) and the talent's |
| `Settle(cast, caught, castID, talent)` | `talent` (new, optional): `{ rank, items = { [itemID] = { extraCatch, pieces } } }` when the cast could have had a proc; writes `l[rank]` in both target cells (P8); first catches include the talent's items (P10) |
| `CheckCell` | checks `l` (P9) |
| `AddItemsOf` (`Index.lua`) | reads the items of `l` too (P10) |
| `AddCell`, `BuildView`, `Tag` (`Views.lua`) | carry `sum.l`, give items `talent[r]`, apply `filter.talent` (P13) |
| `CatchDB.FilterKey(filter)` | `"<range>\|<source>\|<water>\|<bonus>\|<talent or ->"` (P18) |
| `CatchDB.HasTalentData(rank)` | new: whether any counted cell holds `l[rank]` with catches; cached until the data changes |
| `CatchDB.ScanItems()` | also lists the items of the counted cells' `l` (P13) |
| `CatchDB.DescribeTalentData()` | new: debug lines (the cells and catches per rank in the own data) |

## `Exchange/Share.lua` (changed)

`CleanCell` copies `l` (P17). Records sent and received keep their shape otherwise.

## `Catalog/Catalog.lua`, `Catalog/BestPlaces.lua` (changed)

| Function | Change |
|---|---|
| `IndexFilter`, `ViewFilter`, `BestPlaces` `Ranking` | copy `filter.talent` |
| `Catalog.TalentLabel(rank)` | new: "Luremaster: Off", "Luremaster: Rank 1", "Luremaster: Rank 2" |
| `Catalog.TalentLine(item, rank)` | new: "Without Luremaster: <chance>, with rank r: <chance>" for an item with `item.talent` data (the player's rank, or rank 1), or nil; the row tooltip uses the same text |
| `Catalog.TalentRank()`, `Catalog.TalentIcon()` | new: the shown rank (the player's, else 1); the talent spell's icon, Bright Baubles' without one |
| `Catalog.TooltipLines(itemID)` | returns the best place's `TalentLine` third |

## `UI/*` (changed)

| File | Change |
|---|---|
| `CatchHere.lua` | `CatchHere.CreateTalentButton(parent, current, choose)` (a filter button), `UpdateTalentButton(button, rank)` (its text from `Catalog.TalentLabel`), `OpenTalentMenu(owner, current, choose)` (shared with the other tabs), the button after Source (the best places: its own row C), `talent` in the query filter and the retain key |
| `CatalogTab.lua`, `BestPlacesTab.lua` | the button, `talent` in their filters |
| `Widgets.lua` | `ns.ShowTalentTag(tag, campTag, name, item, rank)` (left of the camp tag, or in its place; returns the line, else false with the switch on, nil with it off); `ns.ShowItemTooltip(owner, itemID, withPrice, bonus, talentLine)`, `ns.TooltipHasTalent(tooltip, itemID)` |
| `CatalogTab.lua` rows | the second tag icon (the places of `PlaceList.lua` carry none) |
| `StatsFrame.lua` | two rows (extra fish, value), shown once the total has a proc (`talentProcs`); Top catches lists 6 (a procs row was dropped after the in-game check) |
| `Toast.lua` | `LURE_WARNING(text)`, shown like `CAMP_BONUS_WARNING` |
| `Settings.lua` | the `luremasterWarning` checkbox beside `campBonusWarning` |

## `Core/*` (changed)

`Core/Core.lua`: the default `luremasterWarning = true`. `Core/Debug.lua`: the Luremaster section after the camp
section (`Luremaster.Describe()`, `CatchDB.DescribeTalentData()`).

## `tools/harvest.mjs` (changed)

`cleanCell`, `checkCell`, `sumContributions`, `scaleCell`, `cellLines` carry `l` (P17).

## Messages

New: `LURE_WARNING(text)`: fishing mode started with the talent and no lure at hand (`Fishing/Luremaster.lua`); the
toast shows it even with catch notifications off. Changed item shape: `FISH_CAUGHT` items' `sourceQuantity`.
Both go into the messages list of `CLAUDE.md`.
