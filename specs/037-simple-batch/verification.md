# Verification: The Simple Batch for 1.8.4

Code built on an assumption only the game can confirm carries `-- VERIFY(<id>): <what>`. A marker leaves only after
the author confirms the behaviour in game, or accepts the assumption: the row then says "Accepted" and what happens if
it is wrong.

| ID | Where | Assumption | How to check | Status |
|---|---|---|---|---|
| V99 | `Fishing/Gear.lua`, `ns.GetFishingBonus` | `C_Item.GetItemStats(link)` returns the fishing bonus under the key `ITEM_MOD_FISHING_SHORT` for a pole and a fishing item (game data: stat 117), also for an `item:<ID>` string, in every client language | quickstart step 1, the first `/dump` | Confirmed 2026-12-04 (enUS client, ukUA addon): `ITEM_MOD_FISHING_SHORT=20` for the Big Iron Fishing Pole, from its link and from `item:6367` |
| V100 | `Fishing/Gear.lua`, the tooltip pattern | The constant bonus line of an item's tooltip data is the client's `TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE` with the bonus in place of `%1$d` | quickstart step 1, the second and third commands | Confirmed 2026-12-04: the global is `"Equip: Increased Fishing +%1$d."`, and the pole's tooltip line reads `Equip: Increased Fishing +20.` |
| V101 | `Fishing/Action.lua`, `PreClick` kind `"hat"` | The secure button's `type = "item"` with `item` set to a slot number uses the item worn in that slot (`SecureCmdItemParse` to `UseInventoryItem`) | quickstart step 3, a trinket in slot 13 | Confirmed 2026-12-04: Golden Banana in slot 13 was used and went on its 5-minute cooldown. `/click` needs `LeftButton 1` with `ActionButtonUseKeyDown` on (it sends a key up otherwise) |
| V102 | `Fishing/Action.lua`, `PreClick` kind `"hat"` | The Wide-Brimmed Fishing Hat's use (spell 1265220, an item target) takes the pole from `target-slot` 16, as a bag lure's spell does, and puts enchant 263 on it | none: the author has no hat | Accepted 2026-12-03 without a check (author's quiz); SC-003's 30-minute session is checked with it once a hat is found (the checklist's "later" step). If wrong, the hat's use leaves no lure; after 8 s the hat is skipped until fishing mode is turned on again (the failed-lure line), and the key applies bag lures |
| V103 | `UI/Widgets.lua`, `ns.LinkItemClick` | `ChatFrameUtil.InsertLink` from addon code puts the link into the chat box or the auction search and leaves nothing tainted for a later fight | quickstart step 6 | Confirmed 2026-12-04: links went into the chat box from all four places and into the auction search; a raid marker from a mob's menu and spells in the fight after it, no "Interface action failed", no blocked action in `/okf debug` |
| V104 | `UI/CatalogTab.lua`, the hook on `ChatFrameUtil.InsertLink` | A `hooksecurefunc` after the game's `ChatFrameUtil.InsertLink` (FR-031) leaves the game's call and its answer untouched and nothing tainted: a bag item's Shift+Click (the game's stack split after it) and a fight afterwards stay clean | checklist step 7, the catalog's search | Confirmed 2026-12-04: a bag stack's and a chat link's Shift+Click put the name into the focused search ("Raw Sunscale Salmon"); a raid marker and spells in a fight afterwards, no "Interface action failed", no blocked action in `/okf debug` |

The hat's cooldown after it is put on (found 2026-12-04, no marker): an item with a use is on a 30-second cooldown when
it is equipped, which `GetInventoryItemCooldown` of its slot shows and `C_Container.GetItemCooldown` of its ID does not
(a trinket: `0` by ID, `start, 30, 1` by the slot); its use cooldown shows both ways (`start, 300` for the trinket). The
hat's readiness is read from its slot, and while that cooldown runs the key waits for the hat (the author's decision of
2026-12-04).
