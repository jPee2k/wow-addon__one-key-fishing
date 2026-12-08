# Research: Best Catches and the Compact Statistics Window

**Feature**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md) | **Decisions of the author**: B1 to B11, W1 to W13 in
[best-catches-plan.md](../../docs/research/best-catches-plan.md), and the clarifications of 2026-12-07 in the spec

Each entry: the decision, why, what else was weighed. [Addon] marks a fact read from the code of 1.8.4.

## R1. Where the ordering lives: a new module `ns.BestCatches` in `Catalog/BestCatches.lua` (layer 2)

- **Decision**: one new file of layer 2, `Catalog/BestCatches.lua`, after `Catalog/BestPlaces.lua` in the TOC. It
  holds the two choices (their getters and setters), their texts, and `BestCatches.List(bucket, order)`, which reads
  the bucket's counts and recorded values (`ns.Stats`, layer 1), the item quality (the client) and, under Rarity, the
  catalog's chance (`ns.Catalog`, layer 2). The full list and the icon row both draw `List`'s rows, so the two orders
  cannot drift apart (W4).
- **Why**: Rarity needs `Catalog` (plan section 5), so the rule cannot sit in `Catch/Stats.lua` (layer 1 may not use
  layer 2); a rule in `UI/` could not be tested apart from frames and would be drawn twice (the list, the row). The
  best places (`Catalog/BestPlaces.lua`, `ns.BestPlaces`) set the pattern: a ranking over the catalog's data, in the
  Catalog folder, with its own setters that fire `SETTINGS_CHANGED`.
- **Alternatives**: in `Catalog/Catalog.lua` (already 960 lines and about every player's data, not the character's
  own); a new area folder (one file does not make an area); in `UI/StatsFrame.lua` (see above).

## R2. The two choices: `settings.bestCatchesOrder` and `settings.bestCatchesBucket`, account-wide, by their setters

- **Decision**: `settings.bestCatchesOrder` = `"quality"` (default) | `"price"` | `"rarity"`;
  `settings.bestCatchesBucket` = `"total"` (default) | `"session"`. Written only by `BestCatches.SetOrder` /
  `SetBucket`, which fire `SETTINGS_CHANGED("bestCatchesOrder")` / `("bestCatchesBucket")` when the value changed; a
  saved value that is no choice reads as the default (as `Catalog.GetSort` does [Addon]). New keys of `settings`, so
  `ApplyDefaults` fills them; no `DB_SCHEMA` bump. `CLAUDE.md` gets the rule beside the catalog's sort.
- **Why**: B10 (the account, one field each, written only by its setter); `settings` is account-wide like
  `catalogSort`; the window already redraws on `SETTINGS_CHANGED` (it marks itself dirty [Addon]).
- **Alternatives**: one field for both (a reshaped value for no gain); the character's DB (B10 says account).

## R3. The orders' keys

- **Decision** (precomputed per row once per `List`, never in the comparator):
  - **Quality**: `C_Item.GetItemQualityByID(itemID)`, higher first; inside it the price per piece, higher first; an
    item whose quality reads nil goes after every known one (FR-003), among themselves by price per piece.
  - **Price**: the price per piece, higher first (FR-004).
  - **Rarity**: three groups: the reliable chances, lower first; the little-data items, lower (unreliable) chance first;
    the items without a place in the catalog's default index (clarification 4, FR-005).
  - Ties in every order: the item's name (`C_Item.GetItemNameByID`, compared with `ns.CompareText` as the catalog does),
    then the item ID; an item without a name yet sorts after the named ones of its tie (FR-007).
- **Junk** (FR-008): an item whose quality reads 0 (Poor) is left out of every order and both views. An item of unknown
  quality is listed (last under Quality) until its data comes and says otherwise; the window already redraws on
  `GET_ITEM_INFO_RECEIVED` for a caught item [Addon].
- **The price per piece**: `Stats.GetItemValue(bucket, itemID) / bucket.items[itemID]` (B4; spec 035's recorded sums,
  `CLAUDE.md`'s rule on the own catch's value). `bucket.items` counts every piece, the Luremaster extras included
  (`talentItems` is a part of it [Addon]), so an item caught only as an extra is an ordinary row (spec edge case).
- **Why**: the quality comes from the client (the bucket keeps none [Addon]); `GetItemQualityByID` is in use already
  (`Catch/Catch.lua`, `Catalog/Catalog.lua`) and stubbed in the tests (`item_qualities`).
- **Alternatives**: quality from `C_Item.GetItemInfo`'s third value (the same answer, nine more values); keeping the
  quality in the bucket (a new saved field for what the client knows).

## R4. The catalog's chance for one item: `Catalog.BestChance(itemID)`

- **Decision**: a new read of `Catalog/Catalog.lua`: the default filter's index, the item's first place in
  `PlaceBefore` order (the place the catalog's list and tooltips call its best [Addon]), returned as `chance,
  littleData, players`, or nil when the index has no place for the item; it does not start or step a build. The state
  comes from the existing `Catalog.State(Catalog.DefaultFilter())`, which brings the index up to date as the catalog
  tab does [Addon]. `List` asks for both only under Rarity, so the other orders never touch the catalog (and never
  start its index early). A place's numbers are the ones `Catalog.ItemNumbers` gave it: for an item with a camp bonus
  tag that is not plain (spec 020), the chance among the catches made with the bonus, the number the catalog's line
  shows ("with the bonus"); Rarity takes it as it is.
- **Why**: `Catalog.Items` builds and sorts the whole list in the player's catalog order (`catalogSort`) and drops
  items whose name the client has not loaded [Addon]; one lookup per caught item needs neither. Reading the index's
  places directly also keeps an item whose name is not loaded yet in its place.
- **Alternatives**: `Catalog.Items(DefaultFilter())` turned into a map (a sort and a name filter per redraw, and items
  missing until their name loads); `Catalog.Places(itemID, filter)` (builds a list of every zone for one number).

## R5. Rarity while the index is building

- **Decision**: `List` returns its rows and a state. Under Rarity with the default index not ready, the state is
  `"building"` and the rows come in the Quality order. The full list shows the catalog's own grey line, "Counting the
  catch..." (an existing text [Addon]), instead of the rows (FR-006); the icon row draws the rows (spec edge case, W4).
  The statistics tab and the compact view poll `Catalog.GetVersion()` on the window's tick only while the order is
  Rarity, and redraw when it moved, so the list comes by itself (B6).
- **Why**: one function for both views; the catalog sends no message about its data (`CLAUDE.md`), its tab polls the
  same way [Addon].
- **Alternatives**: an empty row of icons while building (the player sees nothing for some seconds after a login).

## R6. The list's height: a fixed place for Zones, the list takes what is above it

- **Decision**: Zones get a fixed place from the window's top (today's place with every optional row shown: the
  header 570 px down, its five lines under it), so a wrap of the Scan button, which grows the window at the bottom
  [Addon], never moves them. The list's lines are `max(5, floor((listTop - zonesTop - 12) / LINE_HEIGHT) - 1)`,
  computed by `Layout` from where the table ended; at most 9 with today's rows (every optional row hidden), so 9 lines
  are created (`MAX_LIST_LINES`, checked by a test against the rows' count). `MAX_TOP_ITEMS` and `TOP_ITEMS` go.
- **Why**: W12 and FR-011: the hidden rows give their room (4 rows, 72 px, 4 lines) and no empty band stays (today's
  cap of 8 left one line empty with all four hidden [Addon]); with every row shown the list keeps its 5 lines and the
  places of 1.8.4.
- **Alternatives**: zones under the list as today (the band moves under the zones); a scrolling list (the spec asks
  for every line the room holds, not more).

## R7. The controls next to the title

- **Decision**: the title "Best catches (all time)" or "Best catches (this session)" (FR-001: it names the bucket);
  at the title's right two buttons of the addon's kind (`ns.CreateButton`), each opening the addon's radio menu
  (`ns.OpenRadioMenu`, spec 029): the order's, labelled with the existing "Sort: %s" and the order's name, and the
  bucket's, labelled with the bucket's existing name ("All time", "Session"). A choice calls the setter; the redraw
  comes with `SETTINGS_CHANGED`.
- **Why**: the catalog's sort button is the pattern ("Sort: %s", a radio menu [Addon]); two existing texts are reused.
- **Alternatives**: a two-state toggle for the bucket (a different control for one of two choices); the choices in the
  title's tooltip (hidden).

## R8. A line of the list and its tooltip; a value of 0

- **Decision**: a line keeps today's shape (icon, name, `x<count>`, a right column of 140 px [Addon]); the right
  column shows the price per piece (Quality, Price) or `Catalog.ChanceText(chance, littleData, players)` (Rarity, the
  catalog's own text, "Little data" included; an item not in the index shows "Little data" too). A recorded value of 0
  (an item without a vendor or auction price at its catch) shows "-", as the table's per-hour rows do. The tooltip is
  `ns.ShowItemTooltip(line, itemID, true)` plus three lines: "Pieces caught: %d", "Value when caught: %s", "Per piece:
  %s" (FR-009). Shift-click keeps `ns.LinkItemClick` (spec 037).
- **Why**: B7; `GetMoneyString(0)` would show an empty or a zero coin where "no price" is meant.

## R9. The compact view is the same window, drawn by a new file `UI/StatsCompact.lua`

- **Decision**: folding keeps the window frame (`OneKeyFishingStatsFrame`) and swaps what it shows: the pages and the
  tabs hide, the title text becomes "Session" (an existing text), the size becomes the compact one, and a content
  frame built by `ns.StatsCompact.Create(f)` shows. `UI/StatsCompact.lua` draws the four numbers and the icon row and
  answers `Refresh(rows)` and `Tick()`; `UI/StatsFrame.lua` keeps the fold state, the place, Escape and fishing mode.
  The TOC lists the new file before `UI/StatsFrame.lua` (a new file needs a game restart).
- **Why**: W1 and the ruled-out "separate small window": one frame gives one place, one close button, one Escape entry
  and one tick. `UI/StatsFrame.lua` is 800 lines already; the compact content is its own job.
- **Alternatives**: a second frame placed over the first (two places to keep in step, two strata entries); everything
  in `UI/StatsFrame.lua`.

## R10. The compact view's size and layout

- **Decision**: the window template's title bar with "Session", the fold and close buttons in it (clarification 3);
  under it four columns of equal width, each a label (`GameFontNormalSmall`) over its number (`GameFontHighlight`):
  "Time fishing", "Catches", "Value", "Gold per hour" (the table's labels and translations [Addon]); under them the
  icon row: icons of 30 px, 4 px apart, a 14 px arrow at each end. Width `COMPACT_WIDTH` = 420; a label wider than its
  column (measured with `GetUnboundedStringWidth`, as the bottom buttons are [Addon]) widens the window to four times
  the widest label plus its padding (FR-015). Height about 120 px, under a quarter of 736 (SC-003). The icons that fit
  are `floor((width - margins - arrows) / 34)`, 10 or 11 at 420 px.
- **The numbers**: the session bucket's, as the table's session column computes them: `modeTime` plus the live
  segment (`Stats.FormatTime`), `catches`, `Stats.GetValue(session)`, the per-hour value or "-" under a minute.
- **The count on an icon**: `NumberFontNormal` at the icon's bottom right, as in the bags; up to 9999 as is, above
  that in thousands ("12k"); the tooltip has the exact count.

## R11. The icon row: scrolling, tooltip, link, empty

- **Decision**: the row keeps an offset (the first icon shown). A mouse wheel step over the row (`EnableMouseWheel`,
  `OnMouseWheel`) moves it by one icon; an arrow at each end moves it by one and shows only while there is more on its
  side (FR-016). The offset is kept while items come and clamped to the row's range; it is 0 whenever the compact view
  is shown (spec assumption). An icon shows `ns.ShowItemTooltip(icon, itemID, true)` plus "Pieces caught: %d" and
  "Value when caught: %s" for the session (FR-017); Shift-click is `ns.LinkItemClick` (spec 037, V103). With no row,
  one grey line: "Nothing caught this session yet." (FR-012, FR-017). Icons and arrows pass a drag on to the window,
  as the table's labels do [Addon].

## R12. The fold state and the place: `db.statsFolded`, `db.statsPos`; fishing mode's fold is not saved

- **Decision**: two account fields beside `db.statsTab`: `statsFolded` (false by default) and `statsPos` (nil: the
  default place; else `{ "TOPLEFT", "BOTTOMLEFT", left, top }`). The window keeps a view state of its own, `folded`,
  which `db.statsFolded` seeds when the player opens it; only the player's own fold or unfold (the button, a named
  tab) writes `db.statsFolded` (clarification 2). The place is written at the end of a drag (`StopMoving`, which
  already re-anchors by the top left corner [Addon]) and read with `ns.PlaceFrame` when the window is created. A fold
  or unfold keeps the top left corner: the default place (`TOP` on the screen's centre) is turned into a top left one
  first.
- **On the screen** (FR-018, edge case): after an unfold and at creation the window is moved up or left by what sticks
  out of the screen (`StatsFrame.OnScreen(left, top, width, height, screenWidth, screenHeight)`, a pure function with a
  test; the screen is `UIParent`'s size, in the window's own coordinates), and the place is saved again if it moved. `SetClampedToScreen` only guards a drag, so it is not relied on for
  a resize.
- **Why**: W7, W8, FR-019; `ns.PlaceFrame` checks a saved place's shape [Addon].

## R13. Escape: the global name leaves `UISpecialFrames` while folded

- **Decision**: `ns.SetupWindow` puts `OneKeyFishingStatsFrame` into `UISpecialFrames` [Addon]; a fold takes it out, an
  unfold (and a full open) puts it back once. The game's Escape (`CloseSpecialWindows`) then passes over the compact
  view, and Escape opens the game menu as it would with no window open. Escape closes the full window as today
  (FR-020). VERIFY(V105): the compact view stays on Escape, and nothing is tainted for a later fight.
- **Why**: the list is the game's one way to close a window by Escape; editing a plain Lua table is not a protected
  action and is allowed in a fight.
- **Alternatives**: an `OnHide` that shows the window again (a flicker, and the game menu would not open).

## R14. With fishing mode: `MODE_CHANGED` and a session flag

- **Decision**: `UI/StatsFrame.lua` listens to `MODE_CHANGED` (`Fishing/Mode.lua` fires it on every entry, the resume
  after a `/reload` included, and on every exit, which after a fight comes when the fight is over [Addon]).
  - `MODE_CHANGED(true)`: with `settings.compactWithMode` on and the window not shown, open it folded without writing
    `db.statsFolded`, and set `openedByMode`.
  - `MODE_CHANGED(false)`: with `openedByMode` set and the window shown, hide it.
  - `openedByMode` clears when the window hides (any way) and when the player unfolds it (the button or a named tab,
    FR-020a). A second `MODE_CHANGED(true)` with the window shown changes nothing.
  - The switch "Open the compact statistics with fishing mode" (`settings.compactWithMode`, true by default) is a row
    of the main settings page's toggle list right after "Show session fishing time under the indicator" (its second
    column), written by the page's generic checkbox, which fires `SETTINGS_CHANGED` [Addon]. Off, both handlers do
    nothing (FR-024).
- **Why**: W10, FR-022 to FR-024; opening a frame is not a game action (constitution I), and a hide of a plain frame is
  allowed in a fight.
- **Alternatives**: a message of its own from `Fishing/Mode.lua` (a layer 1 module would be serving a frame).

## R15. A named tab unfolds; `/okf stats` and the minimap click keep the state

- **Decision**: `Open(key)` (behind `OpenStats`, `OpenCatalog`, `OpenBest`: the minimap menu, `/okf best`, `/okf
  catalog`, the settings' button, "What can be caught here" [Addon]) unfolds a folded window on that tab as the
  player's unfold (clarification 1, FR-020a). `Toggle` (`/okf stats`, the minimap button's click [Addon]) shows the
  window in `db.statsFolded`'s state, or hides it.

## R16. Redraws

- **Decision**: the window's one tick (1 s) serves both views: folded, it runs the compact view's tick (the time each
  second; a full redraw when the statistics' version, the dirty mark or, under Rarity, the catalog's version moved);
  unfolded, the open page's tick as today. `List` runs once per redraw, not per tick: a caught item's redraw sorts at
  most a few hundred rows with precomputed keys. SC-004 (within a second) follows from the tick.
- **Why**: the statistics tab already redraws this way [Addon]; no new event.

## R17. In-game assumptions

- **V105** (R13): the compact view stays on Escape, the full window closes, nothing tainted for a later fight.
- **V106** (R10): the window template (`BasicFrameTemplateWithInset`) draws right at the compact size (the title bar,
  the inset, the close button), and the arrow textures of the fold button and the icon row show
  (`Interface\Buttons\UI-ScrollBar-ScrollUpButton-*`, `...ScrollDownButton-*`, turned for left and right).
- Everything else uses calls the addon already makes in game (radio menus, item tooltips, chat links, `MODE_CHANGED`,
  the window's drag and place).
