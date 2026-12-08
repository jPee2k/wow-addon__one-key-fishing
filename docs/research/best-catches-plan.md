# Best catches and the compact statistics window (plan for spec 036)

**Status**: Best catches agreed with the author on 2026-12-02 (sections 1 to 7); the compact statistics window and
the room of the window's lists agreed in a quiz on 2026-12-07 (section 8), both in one spec. Spec 035
([catch-receipt-plan.md](catch-receipt-plan.md)), whose recorded sum per item the list reads, shipped in 1.8.4. Spec
036 written, clarified and planned on 2026-12-07 ([specs/036-stats-window](../../specs/036-stats-window/plan.md),
branch `036-stats-window`); tasks written (`tasks.md`); built on 2026-12-08 (spec 036, unreleased; its in-game
checklist [best-catches.md](../checklists/best-catches.md)).

Sources: **[Addon]** this repository as of 1.8.3; **[Game]** seen by the author in play.

## 1. The problem

The statistics tab lists "Top catches": the items the character caught most often. The author (2026-12-02): nobody
cares what is caught often; players want to see the best things they pulled out of the water, by quality (legendary,
epic, rare, uncommon), by price, or by how rarely the item is caught at all. A rare item in the list should say "look
what I caught".

## 2. How the addon works today [Addon]

- **The buckets** (`Catch/Stats.lua`): the session (`Stats.GetSession()`, new at each login, not at a `/reload`), the
  current zone and all time, each with its own item counts.
- **The list** (`UI/StatsFrame.lua`, `Refresh`): the items of the all-time bucket (`Stats.GetTotal().items`) sorted by
  count, highest first. A line shows the icon, the name, the count ("x12") and the value (`Prices.FormatValue`; after
  spec 035 the item's recorded sum). `Layout` gives the list 6 to 10 lines (`frame.topCount`), more when the camp
  bonus and Luremaster rows are hidden (spec 031).
- **Quality**: `C_Item.GetItemQualityByID(itemID)`, nil until the client has the item's data. The catalog keeps the
  quality with the item's name (`names[itemID]`, `IsPoor` in `Catalog/Catalog.lua`).
- **The chance of an item** (`Catalog/Catalog.lua`): each index row has `chance` and `littleData` of the item's best
  place (the first place in `PlaceBefore` order), from every player's records. `littleData` is true when that place
  has fewer than 50 catches (`CatchDB.LITTLE_DATA`); the catalog's "Chance" order puts such rows last, and
  `Catalog.ChanceText` writes "Little data" for them.
- **The index** of the default filter (`Catalog.DefaultFilter()`: every range, source, water and camp bonus) is built
  10 s after the session's first loading screen, in frame steps; `Catalog.State(filter)` answers "building" or
  "ready", and `Catalog.GetVersion()` moves when the index or a name changes.
- **A remembered order** has a pattern: `Catalog.SORTS`, `Catalog.GetSort` / `SetSort` over `settings.catalogSort`,
  which fires `SETTINGS_CHANGED("catalogSort")`; the choice is made in the addon's own radio menu (`ns.OpenRadioMenu`,
  spec 029).
- **Layers**: `Catch/Stats.lua` is layer 1 and may not name `Catalog` (layer 2); the UI (layer 3) may use both.

## 3. Decisions

- **B1. The list is "Best catches".** It replaces "Top catches" in the same place of the statistics tab; the title
  with its nine translations.
- **B2. Three orders, chosen by the player**: **Quality** (the default), **Price**, **Rarity**. The choice is made in
  the addon's own radio menu next to the list's title.
- **B3. Quality**: the higher quality first (legendary, epic, rare, uncommon, common); inside a quality the higher
  price per piece first. An item whose quality the client does not know yet goes last.
- **B4. Price**: the higher price per piece first. The price per piece is the item's recorded sum divided by its
  count (spec 035): what a piece was worth on average when it was caught. An expensive item caught once stands above
  a cheap fish caught a thousand times.
- **B5. Rarity**: the lower chance first. The chance is the catalog's: the item's best place under the default filter,
  from every player's records, so the top of the list is what is rare for everybody and this character still caught.
  An item without a reliable chance ("Little data", or not in the index) goes **last**: on top it would be common
  fish from places few players fish, not rare items. Among themselves the little-data items keep the same rule (the
  lower chance first), the items not in the index after them (clarified 2026-12-07).
- **B6. While the catalog's index is building**, the Rarity order shows one grey line saying so instead of the rows;
  the list comes with the window's next tick after the index is ready (the tab already polls a version each second).
- **B7. The right column follows the order.** Icon, name and count always; then, under Quality and Price, the price
  per piece (the order's own number, so a line's place is always explained; the item's sum is in its tooltip), under
  Rarity the chance as the catalog writes it (`Catalog.ChanceText`).
- **B8. No junk.** Items of poor quality are left out of the list in every order. Quest items and containers stay.
- **B9. Two buckets, chosen by the player**: **All time** (the default, as today) and **Session** (the best of this
  session, empty again after the next login). The author's decision of 2026-12-02; the current zone is not offered
  (a third choice the list does not need: the zone's bucket changes with every step into another subzone). Under
  Session the count and the price per piece are the session's own (spec 035 keeps the recorded sums per bucket).
- **B10. Both choices are remembered for the account**: the order and the bucket, one field each in `settings`,
  written only by its setter, which fires `SETTINGS_CHANGED` with the key (the cross-module rule in `CLAUDE.md` gets
  its lines).
- **B11. The number of lines** (changed on 2026-12-07, section 8, W12): the list takes every line the free height
  between the table and Zones holds, instead of a count (6 to 10 today).

## 4. Ruled out

- **Rarity as the item's share in the character's own catch**: anything caught once would look rare.
- **Rarity as the chance at the place of the catch, recorded at the catch**: closer to "I was lucky here", but a new
  saved field, a query of the catch database at every catch, and nothing for the catches made before.
- **Items without a reliable chance on top of Rarity** (the author's first choice, changed on review): see B5.
- **The kind choice of the catch lists** (`settings.hiddenKinds`) for this list: one fixed rule (no junk) is enough.
- **The current zone as a third bucket** of the list: see B9.
- **Three columns at once** (count, money, chance): the name would be cut much sooner.
- **The sum in the money column under Price**: a line with 50 g would stand above one with 500 g with no visible
  reason.

## 5. Left to the spec's plan

- Where the ordering lives. Rarity needs `Catalog`, so it is a function of layer 2 (in `Catalog/` or next to it) or of
  the UI, never of `Catch/Stats.lua`. The data it reads: the bucket's counts and recorded sums (`ns.Stats`), the
  quality, the catalog's rows.
- The two settings' names and values, the setters' module, the place and look of the two controls next to the title
  (the order's radio menu; for the bucket a second radio menu or a two-state button), and the text of an empty
  Session list.
- Ties (the same quality and price, the same chance): by name, then by item ID, as the catalog does.
- A line's tooltip: the item's tooltip as today, plus the count, the recorded sum and the price per piece.
- Tests (fengari): the three orders in both buckets, junk left out, unknown quality last, little data last, the
  building state, the two setters and their messages.

## 6. In-game checks

To go into the feature's checklist (`docs/checklists/`):

1. The three orders on a character with a long catch history: the top lines make sense in each, under All time and
   under Session (empty right after a login, filled by the session's catches).
2. The controls open and close like the addon's other menus, also in a fight (spec 029); both choices survive a
   `/reload` and are the same on another character.
3. Rarity right after a login shows the building line, then the list.
4. A line's place follows a new catch (a first catch of a better item enters the list at once).
5. The list in every interface language: the title, the menu, the building line fit.

## 7. Documents to update with the feature

`CHANGELOG.md` and the manual `OneKeyFishing/README.md` (the list and its orders);
[ui.md](../architecture/ui.md), [catalog.md](../architecture/catalog.md) when the ordering lands there,
[core.md](../architecture/core.md) (the saved field); `CLAUDE.md` (the setter's rule); the ROADMAP item removed when
the feature is done.

## 8. The compact statistics window and the room of the lists (quiz of 2026-12-07)

The ROADMAP's "The statistics window" item, taken into this spec: both change `UI/StatsFrame.lua`, where the list of
sections 1 to 7 lives, so its height is worked out once.

### How the window works today [Addon]

- One window of 580 x 736 (`WIDTH`, `HEIGHT`), not resizable, 28 px taller while the Scan button wraps to a row of
  its own; four tabs below it (Statistics, What can be caught here, Catalog, Best places), the last open one saved in
  `db.statsTab`.
- It opens centered and is hung by its top edge after a drag (`StopMoving`); the place is not saved, so a `/reload` or
  a login centers it again. It is in `UISpecialFrames` (Escape closes it) and never opens by itself.
- The indicator already shows the session's fishing time under it (`settings.sessionTimer`); the indicator's and the
  toasts' places are saved for the account (`db.indicatorPos`, `db.toastPos`, `ns.PlaceFrame` / `ns.FramePosition`).

### Decisions

- **W1. A compact view** of the same window: a button with an arrow next to the close button, on every tab, folds the
  window to the session's essentials and unfolds it to the tab that was open.
- **W2. Horizontal, two rows** under a title bar "Session" in the full window's style, with the fold and close
  buttons (clarified 2026-12-07): the first row four labels over their numbers for the session: Fishing time, Catches,
  Value, Gold per hour (the labels of the table, each with its nine translations already); the second row the
  session's items as icons, the count written on the icon as in the bags.
- **W3. Width**: about 420 px, the four labels in one row (about 11 icons); a translation that does not fit widens the
  window, as the bottom buttons do today.
- **W4. The icons' order** is the Best catches order the player chose (B2 to B5), without junk (B8); while the
  catalog's index is building, Rarity shows them in the Quality order (the full list shows its grey line, B6).
- **W5. More items than the row holds**: the row scrolls sideways, one icon per step of the mouse wheel; a small arrow
  at each end, shown only while there is more on that side, scrolls it too.
- **W6. An icon** shows the item's tooltip with the session's count and recorded value; Shift-click puts the item's
  link into the chat line. With nothing caught yet this session the row shows one grey line instead.
- **W7. The state** (folded or not) is remembered for the account, like the open tab. Only the player's own fold or
  unfold changes it: fishing mode's fold (W10) is not saved (clarified 2026-12-07).
- **W8. One place** for both views, saved for the account: the window folds and unfolds in place (its top left corner
  stays), and a dragged place survives a `/reload` and a login.
- **W9. Escape** closes the full window only; the compact one closes with its close button or `/okf stats`, so it
  stays while fishing. A way that opens a named tab (the minimap menu, `/okf best`, `/okf catalog`, the settings'
  button) unfolds it on that tab, as the player's unfold (clarified 2026-12-07).
- **W10. With fishing mode**: entering fishing mode opens the window folded when it is closed (an open window, full or
  folded, is left as it is); leaving it closes the window only when fishing mode opened it and the player has not
  unfolded it since. A switch on the main settings page, next to the session timer, on by default. The resume of
  fishing mode after a `/reload` counts as entering it.
- **W11. Unfolded**, the window is the window of today (sizes, tabs, buttons), with the list of sections 1 to 7.
- **W12. The room of the lists**: the Best catches list takes every line the free height between the table and Zones
  holds (the table's hidden rows give theirs, B11); Zones keeps 5 lines above the bottom buttons; no empty band stays.
- **W13. Scope**: the statistics tab only. A window the player can resize and a look at the other tabs and the
  settings pages stay in the ROADMAP.

### Ruled out

- A compact view of the whole session column, or four numbers without the items: the author wants to see what was
  caught.
- A narrow window (about 7 icons) with the numbers in a 2 x 2 grid or as icons: the author chose a wider window with
  one row of numbers.
- Icons in the order of the first catch or by count, junk included: the Best catches order keeps the best items in
  view, with no new saved field.
- A second row of icons growing the window, a scroll bar under the row.
- Escape closing the compact view; a compact window that opens only by hand or after every `/reload`.
- A separate small window beside the full one; the arrow on the statistics tab only.
- Resizing the window now; the free room shared with Zones, or a window that shrinks instead.

### In-game checks (for the feature's checklist)

1. Fold and unfold on each tab: the place stays, the tab comes back; the state and the place survive a `/reload`, a
   login and another character.
2. The compact row: icons and counts, the order follows the chosen Best catches order, the wheel and the arrows with
   more than 11 items, a tooltip, Shift-click into the chat, the grey line before the first catch.
3. Fishing mode: entering opens it folded, leaving closes it; an unfolded or a hand-opened window stays; the switch
   off; a `/reload` while fishing.
4. Escape closes the full window and leaves the compact one; both in a fight.
5. The full window: Best catches fills the room with the camp bonus and Luremaster rows shown and hidden, and with the
   Scan button's second row.
6. German and another long language: the compact row's labels fit (the window widens).
