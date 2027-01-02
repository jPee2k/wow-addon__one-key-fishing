# What fished containers hold (research for spec 042)

**Status**: spec written on 2026-12-30 ([specs/042-container-contents](../../specs/042-container-contents/spec.md)),
nothing built. The in-game check of section 6 comes before the plan. The value of a container is spec 043:
[container-prices-research.md](container-prices-research.md). Both ship in one release.

Sources: **[Addon]** this repository as of 1.12.0; **[Seed]** the bundled database, epoch 26; **[Client]** the author's
interface export, paths relative to its `Interface/AddOns/` (the export may be older than the client, 1.60.1.71619 on
2026-12-30); **[Game]** seen in play, with where it is noted; **[Measured]** a script outside the game; **[Assumed]** not
checked.

## 1. The question

Nobody publishes what the containers of WoW Forever hold, and the addon records nothing of it. Players want to know what
a trunk can bring and how likely that is. Openings of the past cannot be recovered: the data starts with the release.

## 2. The containers in the data [Seed]

29,407 of 573,556 items (5.1 %) are of the 30 items that `GameData/ItemKinds.lua` lists as `containers`. The numbers are
the catches of the seed's cells, weighted by the harvest, so read them as sizes. "Places" are cells with the item.

| Item | Container | Catches | Places |
|---|---|---|---|
| 21228 | Mithril Bound Trunk | 12009 | 506 |
| 7973 | Big-mouth Clam | 6383 | 195 |
| 21150 | Iron Bound Trunk | 4783 | 277 |
| 21113 | Watertight Trunk | 1500 | 163 |
| 20708 | Tightly Sealed Trunk | 1133 | 193 |
| 21243 | Bloated Glossy Mightfish | 483 | 163 |
| 6355 | Sturdy Locked Chest | 474 | 110 |
| 6357 | Sealed Crate | 462 | 95 |
| 13881 | Bloated Redgill | 276 | 85 |
| 13891 | Bloated Whitescale Salmon | 249 | 34 |
| 13875 | Ironbound Locked Chest | 175 | 58 |
| 21164 | Bloated Rockscale Cod | 174 | 79 |
| 6645 | Bloated Mud Snapper | 134 | 78 |
| 8366 | Bloated Mithril Head Trout | 128 | 68 |
| 13874 | Heavy Crate | 125 | 54 |
| 6643 | Bloated Brilliant Smallfish | 122 | 57 |
| 21162 | Bloated Oily Blackmouth | 114 | 56 |
| 13918 | Reinforced Locked Chest | 107 | 25 |
| 6353 | Small Chest | 104 | 26 |
| 6647 | Bloated Bristle Whisker Catfish | 102 | 54 |
| 6351 | Dented Crate | 98 | 24 |
| 6352 | Waterlogged Crate | 92 | 33 |
| 6354 | Small Locked Chest | 77 | 27 |
| 21163 | Bloated Firefin Snapper | 55 | 34 |
| 6356 | Battered Chest | 48 | 14 |

None in the seed: 5523 Small Barnacled Clam, 5524 Thick-shelled Clam, 15874 Soft-shelled Clam, 6644 Bloated Mackerel,
6646 Bloated Albacore. The four "Locked" chests come to 833. The rarest kinds will stay below 50 openings for long.

## 3. How the addon works today [Addon]

- **Opening** (`Fishing/Action.lua`, `Fishing/Bags.lua`): with `settings.openContainers` the fishing key opens the first
  container in the bags. `IsFishedContainer`: the item is in `GameData.FishedContainers` (the four clams) or in
  `db.fishedItems` (everything ever looted from fishing, by link ID). `IsOpenable` also asks `hasLoot` of
  `C_Container.GetContainerItemInfo`.
- **The attempt**: `Bags.NoteOpenAttempt` keeps `lastOpen` (bag, slot, item, count, item GUID, time). At `LOOT_READY`
  `IsFromLastOpen` compares `GetLootSourceInfo` of the slots with that GUID; a secret source is no answer (spec 012).
  Without any source, loot within 3 s of the attempt counts as its loot: too weak for a record (FR-004 of the spec).
- **What it knows too little for**: an opening by hand has no `lastOpen`, so today it is invisible. `looted` is only a
  flag; the slots of a container's loot are never read.
- **A container that does not open** (3 s, the stack unchanged) is skipped for the session with one chat line; one whose
  loot did not fit waits for free bag space and is opened again.
- **Two lists of containers**: `GameData.FishedContainers` (opened without having been caught) and the kind `containers`
  in `GameData.ItemKinds` (30 items). The second is the list the exchange can check against.
- **The own catch record** (`shared.records[<id>]`): `id`, `epoch`, `seq`, `proof`, `builds` (cells per game build), `k`
  (pool knowledge, spec 040), `r` (problem report, spec 041). `CleanRecord` and `Store.ForSending`
  (`Exchange/Share.lua`) copy a fixed list of fields, so a client without this feature drops a new one on the way.
  `shared.mine` is the lifetime own catch, never reset.
- **The limits**: a record is at most 32 KB encoded (CBOR, Deflate, Base64); 500 places come to about 24 KB, then the
  record rolls. Over the limit `r` goes first, then `k`.
- **The rule of 3**: an item neither in the seed nor in the own catch shows once 3 other IDs reported it on the map
  (`NEW_ITEM_REPORTERS`, `CatchDB/Views.lua`); one contribution counts at most a fifth of the others' part from five
  contributions on. `CatchDB.LITTLE_DATA` is 50.
- **The catalog** (`UI/CatalogTab.lua`, `Catalog/Catalog.lua`): the item's page lists its places; the search matches item
  names; the index is built in frame steps. The window has four tabs already.
- **The rare notice**: `UI/Toast.lua` and `Fishing/Sound.lua` act on `FISH_CAUGHT`; an opening is no catch and must not
  fire it, so it needs a message of its own (to be listed in `CLAUDE.md`).

## 4. What the game gives

- **[Game]** The loot of an opened container has the source `Item-...`, the GUID of the opened item; a catch has the
  bobber, `GameObject-...-35591-...` ([fishing-investigation.md](../fishing-investigation.md),
  [forever-api.md](../forever-api.md), 2026-11). In `Item-6938-0-...` the number after `Item-` is not the item's ID: two
  different Bloated fish both had 6938.
- **[Game]** `LOOT_READY` fires two or three times for one loot window.
- **[Game]** Six openings of Bloated fish are noted: each held the ordinary fish of its kind, and next to it five times a
  grey junk item (Silver Hook four times, a boot once) and once an uncommon neck item (Vanadium Talisman of the Channeler,
  in a Bloated Redgill). So they can hold gear, and gear with a random suffix ("of the Channeler"): kept by item ID, all
  suffixes are one item. No opening of a trunk, crate, chest or clam is noted.
- **[Client]** `LOOT_OPENED` has two values, `autoLoot` and `isFromItem`
  (`Blizzard_APIDocumentationGenerated/LootDocumentation.lua`). This may recognise an opening by hand.
- **[Client]** `C_Item.GetItemIDByGUID(guid)` gives an item ID or nil, `C_Item.GetItemLocation(guid)` its place in the bags
  (`ItemDocumentation.lua`). Together with the loot source this names the container without an attempt noted before.
- **[Client]** `Enum.LootSlotType` has None, Item, Currency and Money; the game's own loot window asks
  `GetLootSlotType(slot)` (`Blizzard_UIPanels_Game/Mainline/LootFrame.lua`). A money slot is told by its type; its amount is
  probably only a localized text in `GetLootSlotInfo` **[Assumed]**, which the addon must not read by words (constitution
  II). A way around it: the change of `GetMoney()` when the slot is cleared.
- **[Client]** `ContainerItemInfo` has `hasLoot` and `isLocked`. `isLocked` is probably "in use right now" and not "needs a
  key" **[Assumed]**; section 6 asks.
- **[Assumed]** Clams stack and trunks do not, as in the original game.

## 5. The decisions and what was turned down (the author's quiz of 2026-12-30)

| Question | Decided | Turned down |
|---|---|---|
| What the page answers | a reference first, the price after it | the reference alone; the price first; the own statistics alone |
| Whose data | shared from the first version | own only (most pages would stay empty); own and harvest only |
| Which openings | any, by key or by hand, of containers of the catch catalog | only the addon's own openings (the choice of 2026-11-29); only containers known to be caught (one item from two sources cannot be told apart) |
| Which items are containers | everything fished up that opens in the own data, the addon's list in the exchange | the list alone (a new container would be lost until an update); everything everywhere (cannot be checked) |
| Coins | the sum, apart | items only (the later value would be too low for good) |
| Locked chests | counted once opened | not at all; with a note "locked" |
| Where | the container's page in the catalog | a fifth tab (no room in long languages); also in bag tooltips |
| From how many openings | 50 | 20; 20 for chances and 50 for the value |
| Notice | Uncommon or better, in fishing mode only | none; every opening; outside fishing mode too |
| Search | also by an item inside | later |
| Size of the work | two specs, one release | two releases (the data would have started earlier); one spec |

Taken without a question, named to the author in the summary: the rule of 3 players, no switch of its own, Source applies
and Skill and Water do not, loot in parts is one opening, nothing is counted back. Added while writing the spec: an empty
loot window is no opening, the data is kept by game version, the contents leave the record before any catch does.

## 6. The in-game check before the plan (open)

One step per message to the author. Each line is at most 255 characters (counted: 225, 218, 245, 192). A `/reload` ends
the listeners.

1. **An opening by hand.** Type the line, then open a container with a click and one with the fishing key. Wanted:
   `isFromItem` true, a source `Item-...`, and the container's own item ID after it, in both ways.

   ```text
   /run local f=CreateFrame("Frame")f:RegisterEvent("LOOT_READY")f:RegisterEvent("LOOT_OPENED")f:SetScript("OnEvent",function(_,e,_,i)local g=GetLootSourceInfo(1)print(e,i,g,g and C_Item.GetItemIDByGUID(g),GetNumLootItems())end)
   ```

2. **A stack.** Note the GUIDs, open two of a stack one after the other with the line of step 1 on, note them again.
   Wanted: does the source change from one opening to the next?

   ```text
   /run for b=0,4 do for s=1,C_Container.GetContainerNumSlots(b)do local i=C_Container.GetContainerItemInfo(b,s)if i and i.hasLoot then print(i.hyperlink,i.stackCount,i.isLocked,C_Item.GetItemGUID(ItemLocation:CreateFromBagAndSlot(b,s)))end end end
   ```

3. **The slots and coins.** Open trunks and chests until one holds coins, if any does. Wanted: the slot type of coins and
   what the line shows for them.

   ```text
   /run local f=CreateFrame("Frame")f:RegisterEvent("LOOT_READY")f:SetScript("OnEvent",function()for s=1,GetNumLootItems()do local _,n,q,_,r=GetLootSlotInfo(s)print(s,GetLootSlotType(s),GetLootSlotLink(s)or n,q,r)end end)
   ```

4. **A locked chest** (6354; or 6355, 13875, 13918 in its place). Wanted: `hasLoot` and `isLocked` before and after it is
   unlocked, and what the line of step 1 shows for a try while it is locked.

   ```text
   /run for b=0,4 do for s=1,C_Container.GetContainerNumSlots(b)do local i=C_Container.GetContainerItemInfo(b,s)if i and i.itemID==6354 then print(b,s,i.hyperlink,i.hasLoot,i.isLocked)end end end
   ```

What follows from the answers:

- **By hand fails**: only the addon's openings count, as chosen on 2026-11-29.
- **A stack keeps one GUID**: the GUID alone would count a stack once. Then an opening needs a second sign, for example the
  stack's count going down, or the loot window closed and a new one opened; loot left behind by full bags must still not
  count twice. The spec (FR-002) comes back before the plan if no sign holds.
- **No coins**: they leave the spec. **Coins only as text**: the money difference, or no coins.

## 7. Risks and notes for the plan

- **The size [Measured]**: 30 containers with 20 items each, made-up counts, CBOR + Deflate + Base64 in Node: 3.4 KB at 20
  openings per container, 4.4 KB at 200, 5.4 KB at 2,000. This is for **one game version**, and FR-019 keeps the data by
  version, so a record over two or three versions multiplies it. SC-005 (5 KB) is met with little to spare for one version
  and missed for several. To decide: old versions merged once a newer one has enough data, only the newest one or two sent,
  or a size of its own at which the smallest kinds stay out. Next to 24 KB of places, 2.5 KB of report and the pool
  knowledge the 32 KB can be reached, so the order of dropping matters: report, then contents or pool knowledge, never
  catches.
- **Counted twice**: the seed's `absorbed[id][epoch] = seq` covers a record as a whole; the contents must follow the same
  epochs, rolls and frozen records as the cells, or a roll counts them twice or loses them.
- **An opening alone moves no `seq`**: it waits for the next settled cast, like `k` and `r`. A record without cells is not
  sent, so a player who only opens shares nothing.
- **The checks** (`CatchDB/Checks.lua`): containers from the kind list, item counts not above the openings, a bound on
  pieces (`MAX_PIECES` is 20 for a catch), items per container and coins per opening. Broken parts are dropped, as
  `Share.CleanReport` does, never the record.
- **Layers**: reading the loot belongs to layer 1 (beside `Fishing/Bags.lua`), the data and its views to layer 2, the page
  to `UI/`; joined by a message. A new area would need its folder, document and tests; a file in `CatchDB/` does not.
- **`Bags.lua` keeps its own use of the loot** (`looted`, full bags); the recorder must not change when the key opens.
- **A new file loads only after a game restart**: readers must keep working without it.
- **Loot slots can be gone early** with fast auto loot: read them at the first `LOOT_READY` of the window; later ones may
  show fewer slots.
- **The harvest** (`tools/harvest.mjs`) needs the sums, the blocks and disputes, the outlier report, and a kind in
  `ItemKinds.lua` only for containers, not for every item inside (the kinds test asks for every seed item: keep the contents
  out of that rule, or list them).
- **The first seed has no openings.** Between the release and the next harvest the pages live on the own openings and the
  exchange.
- **Nine languages** for each new text.
