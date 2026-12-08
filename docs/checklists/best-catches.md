# Checklist: Best catches and the compact statistics window

**Feature**: the statistics tab's **Top catches** list becomes **Best catches** (three orders, two buckets, no junk,
the choices kept for the account, the list filling the room above Zones), and the window folds into a compact view of
the session (the four numbers and a row of item icons), remembered with its place, left open by Escape and opened by
fishing mode ([specs/036-stats-window](../../specs/036-stats-window/spec.md)).

**Closes**: SC-001 to SC-007, V105, V106 ([verification](../../specs/036-stats-window/verification.md)).

**Needs**: a character with a long catch history (more than 11 kinds of fish), a character with the camp bonus or the
Luremaster rows shown and one without, a second character of the account, a mob near water, the interface in German,
French and Ukrainian (the addon's language setting), about 40 minutes.

## Setup

- [x] `npm run install-addon` (or `npm run link` once), then **restart the game** (two files were added to the TOC: a
  `/reload` does not load them).
- [x] Log in on the character with the long history. Keep `/okf debug` at hand for step 5.

## Steps

1. **The orders** (User Story 1, SC-001)
   - [x] `/okf stats`: the list under the table reads **Best catches (all time)**, with **Sort: Quality** and
     **All time** at its right. The best items come first (purple, blue, green, then by price); no grey junk.
   - [x] **Sort** → **Price**: the right column is the price of one piece when caught (a dash for an item that had no
     price), highest first. Hover a line: the item's tooltip with **Pieces caught**, **Value when caught** and
     **Per piece**. Shift+Click it: the link goes into the chat box.
   - [x] **Sort** → **Rarity**: the right column shows the catalog's chances, the lowest first; items with little
     data, then items without a place, at the end.
   - [x] **All time** → **Session**: the title reads **Best catches (this session)**; right after a login it says
     **Nothing caught this session yet.** until the first catch.
   - [x] `/reload` with Rarity chosen: the list says **Counting the catch...** for a few seconds, then sorts by
     itself without a click. Both choices are kept; log in on the second character: the same choices.
2. **The room** (User Story 2, SC-002)
   - [x] On a character without camp bonus casts and Luremaster procs: the list shows 9 lines down to **Zones**,
     nothing overlaps. Lines: 6 (all its kinds without junk), room for 9
   - [x] On a character with the camp bonus or the Luremaster rows: 7 lines with one pair, 5 with both; Zones in the
     same place in both cases, nothing overlaps. Lines: 5 with both
   - [x] With the interface in German (its **Scan auction prices** button may take a row of its own at the bottom):
     the list and Zones keep their place, nothing overlaps.
3. **Fold and unfold** (User Story 3, SC-003, SC-005, V106)
   - [x] The arrow next to the **×** shows on every tab, as an arrow (no green square). Hover it: **Fold to the
     session**.
   - [x] On each tab click it: the window folds in place (its top-left corner does not move) into a strip titled
     **Session**, about 420 x 110, drawn right (title bar, border, close button; nothing cut or overlapping). Click
     again: the full window comes back on the tab that was open. V106: confirmed (the arrow was too small at
     first; its textures' margins are cut now)
   - [x] Fold it and drag it somewhere else. `/reload`: `/okf stats` opens it folded where you left it. Log out and
     in, then log in on the second character: the same.
   - [x] Folded, open the minimap button's menu → **Statistics** (or the catalog's entry): the window unfolds on that
     tab. Close it, fold-state saved folded, and open it from the menu again: it opens full, never folded first.
4. **The compact row** (User Story 3, SC-004)
   - [x] Folded, the four numbers follow the session as you fish: **Fishing time** ticks, **Catches**, **Value** and
     **Gold per hour** change after a catch.
   - [ ] The icons are the session's items in the chosen order with their count, no junk; with more than 11 items
     the mouse wheel over them and the small arrows at their ends move the row by one icon, an arrow shows only while
     there is more that way. The arrows look right (V106).
   - [x] Hover an icon: the item with **Pieces caught** and **Value when caught**; Shift+Click it: the link in the chat.
5. **Escape and a fight** (V105)
   - [x] Full window: Escape closes it. Folded: Escape leaves it open and the game menu opens (close the menu).
   - [x] With the compact window open, fight a mob: set a raid marker on it from its unit menu and cast a few spells.
     No "Interface action failed because of an AddOn"; `/okf debug` lists no blocked action. V105:
     confirmed, nothing blocked
   - [x] In the fight: fold, unfold, scroll and close the window: all work, no error.
6. **Fishing mode** (User Story 4, SC-006)
   - [x] Window closed, press the fishing toggle: the window opens folded. Leave fishing mode: it closes.
   - [x] Enter, unfold the window with the arrow, leave: it stays. Open it yourself (full or folded), enter and
     leave: it stays.
   - [x] Enter, close it with **×**, leave: nothing opens. `/reload` while fishing: it opens folded again.
   - [x] Enter, get attacked so the fight ends fishing mode (with **Leave fishing mode when attacked** on): the window
     closes when the fight is over, no error.
   - [x] Settings → **Open the compact statistics with fishing mode** off: entering and leaving open and close nothing.
     Switch it back on.
7. **Languages** (SC-007)
   - [x] In German, French and Ukrainian (the language setting, a reload each): the list's title and buttons, the two
     menus, the grey lines, the tooltips and the four compact labels show translated and whole (the compact window
     grows wider for a long label). Notes: Ukrainian, German and French whole; German with Auctionator, so
     no scan button row

## Results

- Date: 2026-12-08
- Client language: enUS, the addon in ukUA, deDE, frFR
- Build: 1.60.1 (71309)
- Problems found: the fold button's arrow drew too small (fixed: the textures' margins cut). Not reached: the
  row's scroll arrows with more than 11 items (V106 accepted for them)
