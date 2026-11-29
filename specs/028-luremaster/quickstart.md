# Quickstart: The Luremaster Talent

**Feature**: [spec.md](spec.md) | **Contract**: [contracts/module-api.md](contracts/module-api.md) |
**Data model**: [data-model.md](data-model.md)

## Automated

```
npm run check
npm test
```

What the tests prove (each fails without its change):

| Test | Proves |
|---|---|
| `tests/fishing/luremaster_rank_test.lua` | the rank from the talent tree stub (0, 1, 2); the spell known with no config gives "spell" and no rank; nothing readable gives "none"; no read in combat, the last answer stands; a read at the trait events and at a cast's start while unknown (FR-001, FR-002) |
| `tests/fishing/luremaster_lure_test.lua` | each lure enchant is a lure, an oil's enchant is not, no enchant is false, no pole is false, a missing call is unknown; the cast state: the same lure at start and settle is true, one put on or run out mid-cast is nil (FR-003, FR-004) |
| `tests/fishing/luremaster_sort_test.lua` | base at the source quantity, a merge to the talent, a stack by nature kept whole; later slots: no lure the camp's, a lure and no camp the talent's, both by kind (a fish, a trophy, a container, a potion the talent's; a Bloated fish, a reagent, an "other" item the camp's), the talent one extra at most; rank 0 read: nothing the talent's; unknown lure or camp sorted as both; quest items outside the sort (FR-005 to FR-008) |
| `tests/fishing/luremaster_spike_test.lua` | the spike's 667 catches (a fixture of item IDs, quantities, source quantities, lure and camp, no names or GUIDs) through the sort and `Settle`: base pieces per catch 1.000 in Moonglade B, base plus `l` within 0.01 of the real amounts in every session, camp bonus catches 17 / 25 / 0, no later slot on the wrong side (SC-001 to SC-005) |
| `tests/fishing/luremaster_notice_test.lua` | one `LURE_WARNING` at a mode start with the talent and no lure on the pole or in the bags; none with a lure in the bags, without the talent, with the setting off, or a second time in the same mode (FR-020) |
| `tests/fishing/camp_cast_test.lua` (extended) | `IsBonusCatch` with a sort: a talent slot or a merge is no bonus catch, a camp slot is; without a sort, today's rule (FR-009) |
| `tests/catch/caught_test.lua` (extended) | `FISH_CAUGHT` items carry `sourceQuantity` from the loot source stub (pairs summed), nil without one (P6) |
| `tests/catch/stats_talent_test.lua` | `talentProcs` and `talentItems` in the three buckets, the items still the real amounts, a saved bucket without the fields reads 0, the value of the extras (FR-019) |
| `tests/core/item_kind_test.lua` | `ns.ItemKind` gives the catalog's kinds (the list, the class rules, "other") and `Catalog.ItemKind` agrees (P7) |
| `tests/catchdb/talent_recording_test.lua` | a cast that could have had a proc writes `l[rank]` (c + 1, a talent slot's catch and pieces, a merge's pieces) in both cells, the base and camp slots in `i` and `q`; no lure, rank 0 or an unknown state writes no `l`; a miss writes none; the cap of 20 pieces (FR-010 to FR-012) |
| `tests/catchdb/talent_check_test.lua` | a valid `l` passes; a rank key other than "1" / "2", `c` above the cell's, an item's extra catches above `c`, pieces above 20 x `c` or below the catches refuse the record; the own record under the talent passes (P9) |
| `tests/catchdb/talent_views_test.lua` | `item.talent[r]` from the scope's `l`; the switch adds the extras to the chance and pieces under "all", "none", a bonus and "Bonus catches only"; an item only in `l` is left out off and joins with its extra chance on; `ScanItems` lists it; best places' gold per hour follows; `HasTalentData`; `FilterKey` with the fifth field (FR-015 to FR-017) |
| `tests/catchdb/own_item_test.lua` (extended) | a trophy caught only as a talent extra counts as the account's and fires `ITEM_FIRST_CAUGHT` (P10) |
| `tests/exchange/share/talent_clean_test.lua` | `CleanCell` keeps `l` in fresh tables and drops other keys; a cell cleaned by the 1.7.2 field list loses `l`, keeps the base and passes the check (FR-013, R10; the encoded size was measured offline, research P17) |
| `tests/exchange/share/transfer_test.lua` (extended) | an exported and imported record keeps `l` (FR-013) |
| `tests/tools/harvest_test.mjs` (extended) | the harvest keeps, checks, sums per rank, scales and writes `l`; a bad `l` skips the cell (FR-013) |
| `tests/catalog/talent_test.lua` | the labels, `TalentLine` for the player's rank or rank 1, `TooltipLines` with it; the catalog index under the switch (FR-018) |
| `tests/ui/here_talent_test.lua`, `tests/ui/catalog_talent_test.lua`, `tests/ui/best_tab_test.lua` (extended), `tests/ui/stats_window_test.lua` (extended) | the button beside Camp bonus, its menu (Off, the ranks with data, "(yours)"), hidden without data; the second tag icon; the tooltip line; the statistics rows shown once a proc was counted (FR-016, FR-018, FR-019) |
| `tests/core/report_sections_test.lua` (extended) | the Luremaster debug lines (FR-021) |
| `tests/gamedata/shape_test.lua` (extended) | `GameData.LureEnchants` holds the five enchants, `GameData.Luremaster` (its own file) the talent's IDs |
| `tests/core/locale_test.lua` (existing) | every new text in the nine translations (FR-022) |

## In game

`docs/checklists/luremaster-feature.md` (new): the switch and its menu in the three tabs, the talent icon and its
tooltip line, the statistics rows after a proc, the notice at a mode start without a lure, `/okf debug`'s section, and
a fishing session with a lure and the Hut whose bonus count matches the camp items seen. No `VERIFY` marker; the three
accepted assumptions are in [verification.md](verification.md).
