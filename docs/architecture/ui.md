# Architecture: UI

The frames in `UI/`. Every notice the addon shows (toasts, chat lines, popups, sounds, the indicator, tooltips), with
its channel, text, source and setting: [notifications.md](../notifications.md).


## Indicator

Next action, cast bar, session timer. "No bobber" when the soft interact GUID is not game object 35591; while the
bobber is still flying, up to 3 s after the channel start, no warning. In an instance the GUID is a secret value and
the bobber cannot be told apart (`IsBobberTargeted` answers unknown): no warning, "Hook!" (spec 012). In a fight (`Action.IsPaused()`, spec 009)
it shows "Paused in combat" instead of the next action, with no pulse, bar or key; the fight's end redraws it.
The events that change it (the bags, the loot, the gear, the bindings, the soft target, the skill) ask for one update in
the next frame (`UpdateSoon`), however many come in a frame, and none outside fishing mode; `Indicator.Update` itself
draws at once. The cast bar reads the channel when it shows, when a cast starts and when the game changes the channel,
and writes its text once a second (spec 044).

## Settings

- Canvas pages built from plain widgets, not the Settings setting-type API.
- A page is built at its first show (spec 044, `VERIFY(V133)`): `SettingsUI.CreatePage(build)` gives an empty hidden frame
  for the game's registration; its first `OnShow` runs `build(page)`, which makes the widgets, registers what they follow
  and returns the function every `OnShow` runs, the first one included. So a message reaches only a built page, and a
  widget made there gets no `OnShow` of its own that time: `CreateCheckbox` sets its value where it makes the box. The
  pages of `UI/TransferPage.lua` and `UI/ContestSettings.lua` are made the same way and handed to `SettingsUI.AddPage`,
  which takes any frame (a page of other code keeps its own scripts).
- The "Shared database" subcategory holds the exchange setting, its text and a status line updated every second;
  `SettingsUI.OpenShare()` opens it. While the public channel is on (`Channel.AVAILABLE`, as it ships since spec
  016; off only with the kill switch), a second
  checkbox "Use the public channel" sits under the first (greyed out while sharing is off, re-read on
  `SETTINGS_CHANGED`), with the channel's state line (`Share.ChannelLine()`) under it, and the text gains two
  sentences about the channel.
- The "Notifications" subcategory (spec 034, `SettingsUI.OpenNotifications()`), between "Shared database" and
  "Sound effects", top to bottom: "Position" with "Move notifications" (`ns.Toasts.StartPlacement(true)`); "Catches"
  with "Show catch notifications" (`toasts`), "Show a notice when nothing is caught" (`missToasts`), "Show a notice for
  a new trophy" (`trophyToasts`); "Warnings" with "Remind me about the next Fishing rank" (`skillCapWarning`), "Warn
  when a camp bonus is ending" (`campBonusWarning`, the notices of `Fishing/Camp.lua`,
  [fishing-mode.md](fishing-mode.md)) and "Warn when Luremaster has no lure" (`luremasterWarning`); "Fishing pools"
  with "Fishing pool notices" (`poolNotices`, spec 040: the tip and the notice of `Pools/Hover.lua`); "Sound effects"
  with the line "Fishing sounds: %s. Warning sound: %s." (redrawn on show and on `SETTINGS_CHANGED` of
  `fishingSounds` and `warningSound`) and a button that opens that page. The four warning and catch switches moved
  here from the main page's Features with their keys; the main page keeps the indicator's rows and "Reset indicator
  position".
- Bags cannot be opened while the Settings panel is open (a center panel: `CanOpenPanels`,
  `ContainerFrame_AllowedToOpenBags`), so the "Fishing gear" page (spec 037 research R8) lists what the player has:
  top to bottom the pole, "Extra fishing gear" (a scroll list of `ns.CreateList` with `opts`, 24-pixel rows of icon,
  name, bonus, slot and "Remove"; a row of `Gear.Conflicts()` greyed, its slot column "Slot taken by %s"), "Your
  items" with "Add all" (a second list of `Gear.Candidates()`: "+N" or "Lure hat", the slot and "Add"; "Add" on a pole
  chooses it), then "Add an item" with the checkbox "Alt+Click items to add or remove fishing gear"
  (`settings.gearAltClick`, spec 039, on by default), the advice, the name box and the status line. The advice and
  the message for an unknown name mention Alt+Click only while the checkbox is on (set in `Refresh`). It redraws while
  visible on `GEAR_LIST_CHANGED`, `BAG_UPDATE_DELAYED`, `PLAYER_EQUIPMENT_CHANGED`, `GET_ITEM_INFO_RECEIVED` and
  `SETTINGS_CHANGED("gearAltClick")`. A row's chat link click gives the item's link (`ns.LinkItemClick`); its button
  keeps its own click. Alt+Click in the bags (ItemHooks) still works with the panel closed, or with a bag addon open
  over it.
- The "Sound effects" subcategory (spec 013, `SettingsUI.OpenSounds()`, `/okf sound`), top to bottom: "Play fishing
  sounds" (`Sound.IsEnabled` / `Sound.SetEnabled`), the volume (Blizzard's `MinimalSliderWithSteppersTemplate`,
  0-100 in steps of 10, greyed while the sounds are off; a value the player picks is stored and plays
  `Sound.Preview()`; a client without the template keeps the page without the slider), "Fishing sound in the
  background" and "Splash focus while fishing" (they write `settings.backgroundSound` / `splashFocus` and fire
  `SETTINGS_CHANGED`, which Mode.lua applies at once while fishing; never greyed), then "Play a sound with warnings"
  (spec 034: `Sound.IsWarningEnabled` / `Sound.SetWarningEnabled`, never greyed: it does not depend on the fishing
  sounds). Each has its explanation under it; `SETTINGS_CHANGED` of `fishingSounds` (the minimap menu) and
  `warningSound` updates the shown page.
- The "Auction prices" subcategory (spec 019), top to bottom: "Use auction prices for catch value" (spec 031; moved
  here from the main page's features), nested under it "Take prices from Auctionator" (inactive and grey while the
  first is off or `Prices.AuctionatorStatus()` is not `"ready"`; a grey note then says by that status "Auctionator
  is not installed.", "This version of Auctionator is not supported." (spec 031) or, after a failing call,
  "Auctionator failed this session: the addon's own scan is in use."), a line with the source
  in use (`Prices.GetSource()`: Auctionator; the own scan with the time of its last scan or "no scan yet"; auction
  prices off) and a line with the counts of `Prices.CountSources()` (both lines are `ns.PriceSourceText()` and
  `ns.CatchCountsText()` of `UI/Widgets.lua`, shared with the auction house's Fish tab, spec 038); then (spec 038)
  "Show the Fish tab on the auction house" (`settings.auctionTab` through `CreateSettingCheckbox`; the tab follows it
  at the next opening of the auction house), under it a grey line shown while it is off saying where the scan stays
  (the statistics window, the minimap menu, also opened by the Addon Compartment without the minimap button, and
  `/okf scan`); the checkbox inactive and grey, keeping its value, while `Prices.UsesAuctionator()`, and the line
  hidden then. The first two checkboxes write through
  `Prices.SetAuctionPrices` / `Prices.SetAuctionator`. The page redraws on `OnShow`, on `SETTINGS_CHANGED` of the
  three keys and on `PRICES_CHANGED`, while shown; also (spec 031) once a second when `Stats.GetVersion()` changed
  since it drew (its `OnUpdate`, which runs only while shown) and on `GET_ITEM_INFO_RECEIVED` of a caught item. The
  scan time uses `ns.FormatDateTime`, as the statistics window does. No scan button (opening the settings closes
  the auction house).

## StatsFrame

- Four tabs below the window (statistics, "What can be caught here", the catch catalog, the best places): the game's
  `PanelTabButtonTemplate` or plain buttons, the last one saved in `OneKeyFishingDB.statsTab`.
  `StatsFrame.OpenCatalog(arg)` shows the window on the catalog, `OpenStats` on the statistics (the minimap
  menu, the settings' "Open statistics"; `Toggle` keeps the last tab), `OpenBest` on the best places; a closed
  window opens straight on that tab. A named tab is the player's unfold (spec 036 FR-020a): a folded window, or a
  closed one saved folded, opens full on that tab and saves `statsFolded = false`, never the compact view first.
- A tab's page is built when it is first selected (spec 044): `pages` lists `{ key, label, field, build, refresh, tick }`,
  `SelectTab` runs `build(frame)` once and keeps the page as `frame[field]`; `ShowView` and `Tick` skip a page not built,
  and the compact view builds none. The statistics page's frame and the four bottom buttons are made with the window,
  since its size comes from them on every tab. While the window is hidden, item data, prices and settings do nothing
  there: it draws from scratch when it opens.
- The window is made by `ns.CreateWindow` and set up by `ns.SetupWindow` (Widgets, below; the fallback close button is
  stored as `frame.CloseButton` like the template's) and raised whenever it is shown or opened on the catalog. It hangs
  by its top-left corner (spec 036): the default place is that of 1.8.4 (centered, its top 368 px above the screen's
  centre), a drag's place is saved in `OneKeyFishingDB.statsPos` (`StopMoving`, `SavePlace`), read by
  `ns.PlaceFrame`, so a change of its height or a fold moves only its bottom and right edges. `ShowView` keeps the
  window on the screen at the size it shows, the full window's tab row below it included, and so does the compact
  view's redraw after a number widened it (`StatsFrame.OnScreen`: the least move that puts the rectangle on it, the
  top-left corner first when it is larger; the new place is saved).
- The compact view (spec 036, `UI/StatsCompact.lua`): the fold button (`f.fold`, the game's scroll arrow textures,
  left of the close button, on the window and so on every tab) calls `StatsFrame.Fold(compact)`, which saves
  `statsFolded` for the account; `Toggle` opens in the saved state. `ShowView(compact)` hides the tabs, the pages and
  the bottom row and shows `f.compact` with the title "Session", or the reverse on the tab that was open; the
  window's global name leaves `UISpecialFrames` while folded (`SetEscape`, once in the list when full), so Escape
  closes only the full window. `StatsFrame.IsFolded()`. `StatsCompact.Create(window)` builds the content:
  four labels and numbers (the session's Fishing time, Catches, Value, Gold per hour, `Stats.PerHour` shared with the
  table) in columns as wide as the widest label (`StatsCompact.Width()`, at least 420 px; 110 px high), and a row of
  30 px icons (`IconsShown(width)`, 10 at 420 px) in the Best catches order of the session (`BestCatches.List`, the
  window's order), each with its count (`L["%dk"]` above 9999); the mouse wheel over the row or an icon and the two
  arrows move it by one icon (`Scroll`), an arrow shows only while there is more that way, `ResetScroll` when the view
  shows again; an icon's tooltip is the item's with "Pieces caught" and "Value when caught", its click
  `ns.LinkItemClick`; "Nothing caught this session yet." while the session has no row. `StatsCompact.Refresh(rows)`
  redraws all (the rate too, as the table's Gold per hour row, and widens the window when a number outgrows its
  column, narrowing it back once the numbers fit again), `Tick()` only the fishing time; `StatsFrame.Tick` calls one of them while folded. After an update and a
  `/reload` without a game restart the two new files of spec 036 are missing: `BUILT` in `UI/StatsFrame.lua` then
  leaves out the fold button and the list's buttons, fishing mode opens nothing, and the list is the all-time catch
  by count.
- Fishing mode (spec 036 research R14): with `settings.compactWithMode` (on by default; the main page's
  "Open the compact statistics with fishing mode") `MODE_CHANGED(true)` opens a closed window folded without writing
  `statsFolded` and marks it the mode's (`openedByMode`, cleared by the window's hide and the player's unfold);
  `MODE_CHANGED(false)` hides only such a window. The resume after a `/reload` fires `MODE_CHANGED(true)` too; the
  exit after a fight comes when the fight is over, and a plain frame may show and hide in a fight anyway.
- The statistics page has rows in `ROWS`, cells keyed by row key. "Nothing caught" shows the buckets' `misses` (since
  spec 032 the casts the game ended without loot) and the always-shown "Cut short" row after it their `cut` (0 in a
  bucket of 1.8.0), each with its tooltip. The last two rows of the "Results" block (spec
  020) are "Casts with a camp bonus" and "Bonus catches" (`bonusCasts`, `bonusCatches` of the buckets, 0 when
  missing; [catch-and-stats.md](catch-and-stats.md)); they are marked `bonusOnly` and, through `f.rowParts` (each
  row's label, hover frame and cells), hidden as a whole while the total has no bonus cast. Since spec 031 a hidden
  row keeps no place: `Layout` places the table from the shown rows only (`f.tableEntries`, made once by
  `CreateTable`), then the Best catches list (spec 036) with `f.listCount = StatsFrame.ListLines(listTop, ZONES_Y)`
  lines, every line between its header and Zones, at least 5 (9 line frames: 5 with every row shown, one more per
  hidden row), and "Zones" at a fixed `ZONES_Y` (-570, their place with every row shown, so neither a hidden row nor
  the Scan button's wrap moves them); it runs at creation and when the set of shown rows changes (`f.layoutKey`, in
  `ShowBonusRows`). With every row shown the places are those of 1.8.4. `HEIGHT` is 736, the room of every row with
  5 lines.
- The Best catches list (spec 036): its title names the bucket (`BestCatches.Title`), two buttons at the header's
  right open the addon's radio menus (`ns.OpenRadioMenu`, so also in a fight): the order ("Sort: Quality / Price /
  Rarity") and the bucket (All time / Session), saved through `BestCatches.SetOrder` / `SetBucket`, whose
  `SETTINGS_CHANGED` marks the window dirty. `FillList` draws `BestCatches.List(bucket, order)`: an item, "x" and its
  count, and on the right the price per piece when caught (`"-"` for a catch that had no price) or, under Rarity, the
  catalog's chance text (`Catalog.ChanceText`); one grey line instead of the rows for an empty bucket ("Nothing caught
  this session yet." / "You have not caught anything yet.") or while the catalog's index builds under Rarity
  ("Counting the catch..."). Under Rarity the tick also redraws when `Catalog.GetVersion()` moved
  (`shownCatalogVersion`), so the order comes by itself once the index is ready. A line's tooltip is the item's with
  "Pieces caught", "Value when caught" (`Stats.GetItemValue`) and "Per piece"; its click `ns.LinkItemClick`.
  A row without a `tip` shows only its label on hover.
- The bottom row (spec 031): `LayoutButtons` gives a wrapping scan button (`StatsFrame.ButtonRows`, decided once at
  creation) a row of its own, and the window 28 px more, only while the button is shown; the local
  `UpdateScanButton` calls it after `ns.UpdateScanButton`, so hiding the button for Auctionator's prices leaves no
  empty strip.
- A 1 s tick does a full refresh when `Stats.GetVersion()` changed or the window is marked dirty by
  `PRICES_CHANGED`, `SETTINGS_CHANGED`, a skill change, a level-up, item info of a caught item or game names
  arriving for the "Next rank" line, and otherwise only redraws the time rows, so nothing moves outside fishing
  mode.
- The money (spec 035): the rows Value, Gold per hour and Luremaster value read `Stats.GetValue` /
  `GetTalentValue`, the value recorded when the catches were made; a Best catches line shows the price per piece of
  that recorded value (its tooltip the sum, `Stats.GetItemValue`), without the "few lots" mark. A row's `tip` may be a function that returns the
  tooltip's lines: the Value row's gives the price rule, "Each catch keeps the price of the moment it was caught."
  and, while `Stats.OpenPieces()` is above 0, "Waiting for a fresh auction price (up to 7 days): N" (one tooltip for
  the row's three columns, so the line counts every open piece of the character).
- The line about the values: with `Prices.UsesAuctionator()` it reads "Values: higher of vendor and Auctionator
  price." and, when some of the own catches have no Auctionator price (`missing` of `Prices.CountSources()`: without
  grey junk), their number with the advice to run its scan (the next-rank line then keeps two lines); otherwise the scan's line as before. The
  scan button is hidden while Auctionator is in use.

## CatchHere

The "What can be caught here" page ([catch-db.md](catch-db.md)):

- `CatchDB.Query` for the current place, a skill filter that follows the own range (`CatchDB.SkillFilter`: 300+ is
  "all") until one is picked by hand and a source filter, both in memory only;
- the Skill button (spec 021) in both tabs: `ns.SkillFilterLabel` ("Skill: Up to 224", "Skill: All"), the menu of
  `CatchHere.OpenSkillMenu` ("Up to 74" ... "All (300+)", `ns.SkillMenuText`, the own range marked "(yours)" from
  the rank, so also without a map), and `ns.ShowSkillTooltip` on hover (what the list sums, the one range its misses
  come from);
- redrawn on the 1 s tick when the data, the place or a filter changed;
- the map and the skill range are read again on zone, loading-screen and skill events, the cell every second;
- the layout, top to bottom (spec 020 decisions 22, 28 and 29; the y offsets are constants at the top of the file):
  the place (one line, 540 wide), the scope line, the hints (`page.hint`, up to three lines, their room always
  kept, so nothing below moves), the exchange line (`Share.StatusLine()`, updated on the tick), the counts, row A
  (Skill, Source), row B (Water with pool data, then Kinds), row C (Luremaster with talent data, then Camp bonus with
  bonus data; spec 040, the author's check of 2026-12-18: Water hid behind the Camp bonus in one slot, and four
  buttons did not fit in one row), the column headers and the list;
- the list is `ns.CreateList` (`UI/Widgets.lua`, the catalog's too): a scroll list whose initializer draws an item
  row or a kind header; only its fallback without the scroll templates has "and N more";
- "N catches from K players" under "All" from 2 players on;
- without a bundled seed, "All" adds a hint: "only your own catches are shown", or just "No bundled data in this
  version." when another player's catch is in the numbers (`view.others`, spec 012);
- an item the client does not know yet (`GetItemInfoInstant` nil when the row is drawn) gets the "Unknown item" text,
  a question mark icon (134400), no price, and one `C_Item.RequestLoadItemDataByID`; its tooltip says how many
  players reported it on the map, whether the bundled data has it, and its item ID. `GET_ITEM_INFO_RECEIVED` and
  `ITEM_DATA_LOAD_RESULT` redraw the row with the name once the game knows the item (FR-017a of
  `specs/004-public-channel-sync`);
- the miss line uses the view's `missRate` (weighted, the chosen range's alone), "Nothing caught: little data" when
  `missLittleData`, and is left out under a water filter;
- the Water button shows only while `CatchDB.HasPoolData()`, in memory only like the other filters;
- the Camp bonus button (spec 020, research R8) shows while `CatchDB.HasBonusData()`, after the Luremaster button in
  row C (at the row's start without it); the Water button shows while `CatchDB.HasPoolData()` at the start of row B,
  Kinds after it (spec 040: before, the two shared one slot and Water hid behind any bonus data). The two filters do
  not combine: a choice other than "all" in one sets the other to "all", and should both hold a value the water reads
  as "all". Both tabs make the slot's buttons with `CatchHere.CreateWaterButton(parent, x, y, current, choose)` and
  `CatchHere.CreateBonusButton(parent, x, y, current, choose)`, and `CatchHere.UpdateFilterSlot(waterButton,
  bonusButton, water, bonus, nextButton, talentButton)` (after `UpdateTalentButton`) shows each with its data, sets
  both texts, places `nextButton` (Kinds) right of Water or at its place, the Camp bonus button right of the shown
  Luremaster button or at its place, and returns the water and the bonus the tab keeps. The value
  (`"all"`, `"none"`, `"bonusOnly"` or a bonus key) is in memory only; the button reads "Camp bonus: " with the value
  in short, a whole text per value (`Catalog.BonusButtonText`: "Camp bonus: All", "No bonus", "Bonus only",
  "Rack", "Hut"). `CatchHere.OpenBonusMenu(owner, current, choose)` (also the catalog's) is a radio menu of the full
  labels (`Catalog.BonusLabel`): "All catches", "No camp bonus", "Bonus catches only" and each bonus with data
  (`CatchDB.BonusKeys`, `HasBonusData(key)`). `CatchHere.OfferedBonus` falls back to "all" without bonus data or for
  a bonus no longer offered (FR-027). Its tooltip (`ShowBonusButtonTooltip`): the title "Camp bonus", what the
  filter shows, and that "No camp bonus" also holds older catches for which the bonus is not known;
- "Bonus catches only" (`"bonusOnly"`, research R20) is a filter of the list: the query gets `bonus = "all"`
  (`CatchHere.QueryBonus`) and `CatchHere.BonusItems` keeps the items whose `item.bonus` is not `plain` before
  `Catalog.Group`, so the counts line and every chance are those of "All catches"; with items in the view and none
  tagged the message is "No bonus catch has been recorded here yet."; under "No camp bonus" (`"none"`) the same
  function keeps the items without any tag, plain ones left out too (decision 35, `Catalog.BonusShown`);
- the tag (research R19): a row whose item carries `item.bonus` shows the camp feature's icon (`Catalog.BonusIcon`,
  `TAG_SIZE` 14 px) at the right end of the name column, the name keeping the rest (`ns.CreateTagIcon` and
  `ns.ShowTag` of `UI/Widgets.lua`, for both tabs); its chance cell shows the chance under the bonus (`item.bonus.chance`, "Little data" when
  `item.bonus.littleData`), without the words, unless the tag is `plain`; the row hands its bonus to
  `ns.ShowItemTooltip`, and the "Unknown item" tooltip calls `ns.AddBonusLines`;
- the "Per catch" cell is `ns.FormatCount(item.pieces)` ([core.md](core.md)): "1", "1.3";
- a click on a known item row opens the catalog on it (`StatsFrame.OpenCatalog(itemID)`);
- the items are grouped under kind headers (`Catalog.Group`, spec 014): a header is a row in header mode (the kind's
  text only, no item, so its hover and click do nothing), elements of the scroll list like the items; the Kinds
  button follows Water in row B (spec 020 decision 22; before it stood at the top right, beside the place's name);
- the Kinds button reads "Kinds: All" or "Kinds: N of 7" and opens `CatchHere.OpenKindMenu`: `ns.OpenCheckboxMenu`
  (`UI/Widgets.lua`, which shares its body with `ns.OpenRadioMenu`) with one checkbox per kind; a click goes
  through `Catalog.SetKindShown`, and each tab redraws itself at once on `SETTINGS_CHANGED("hiddenKinds")` (a hidden
  one when shown again); the menu stays open (the game's checkbox answers `MenuResponse.Refresh`); the choice is saved
  (`settings.hiddenKinds`) and shared with the catalog; with items in the view and every kind hidden the message
  is "The kind filter hides every item."

The filter rows of the three tabs follow one rule (spec 040, the author's check of 2026-12-18; at most three rows):
row A whose data and how much skill (Skill, Source; Safe for me in the best places), row B the water, the items and
their order or region (Water, Kinds; Sort in the catalog, Continent in the best places), row C the bonuses
(Luremaster, Camp bonus). A button without data hides and the next one of its row takes its place. The minimum widths
stay (150, Kinds 120), so a long translation grows its button; `tests/ui/filter_rows_fit_test.lua` sets the longest
text of every button in each of the ten languages (the continent's name in its clients' languages) and checks that
every row ends inside the 580-wide window, on an estimate of the font a little wider than the game's. A translation
that does not fit is shortened (French "Only mine": "Les miennes").

The Luremaster switch (spec 028): `CatchHere.CreateTalentButton` makes a filter button worded like the others
("Luremaster: Off / Rank N", `Catalog.TalentLabel`), at the start of row C on the three tabs, the Camp bonus button
after it (spec 040; before, after Source in row A of What can be caught here and the catalog), shown once
`CatchDB.HasTalentData` holds a rank; its tooltip names the state and what it does; `CatchHere.OpenTalentMenu` (`ns.OpenRadioMenu`) offers Off and each
rank with data, the own rank as "Rank N (yours)"; the choice is in memory, per tab. A row of an item that came as a
talent slot shows the talent's icon left of the camp tag, or in its place when there is none (`ns.ShowTalentTag`,
the name gives up its width),
and the row's tooltip the line of `Catalog.TalentLine` (from the chance the row shows, a camp bonus tag's when it
has one; `ns.ShowItemTooltip`'s fifth argument; the game's item hook
then adds none of its own, `ns.TooltipHasTalent`; with the switch on, a row without a line passes false, so the hook
adds none either). The statistics window has two rows, "Luremaster extra fish"
after the camp rows and "Luremaster value" after "Gold per hour", shown once the total has a proc (`talentOnly`;
a third row with the procs was dropped after the in-game check: it read the same as the extra fish); hidden, they
leave no gap since spec 031, and the Best catches list (spec 036) has 9 lines, 5 with the camp and the Luremaster
rows shown. The
toast shows `LURE_WARNING` like `CAMP_BONUS_WARNING` (red, with the warning sound); the "Notifications" page has the
`luremasterWarning` checkbox after the camp one (spec 034).

## CatalogTab

The "Catch catalog" page (`specs/005-catch-catalog`, contracts/ui.md), drawn from the reads of
[catalog.md](catalog.md):

- the list, top to bottom (spec 017; spec 020 decisions 22 and 30): a `SearchBoxTemplate` box (its `OnTextChanged`
  hooked, not set); the status line (two lines: the index being counted and the empty states); row A, the Skill and
  Source buttons (CatchHere's labels and menus); row B, Water (CatchHere's `CreateWaterButton`,
  `UpdateFilterSlot`), the Kinds button and the Sort button (a radio menu
  of `Catalog.SORTS`, the choice through `Catalog.SetSort`), each right of the one before, so a longer translation
  pushes the next along; then the list of `Catalog.Items` through `ns.CreateList`. On an item's page the same status
  line sits where the zones begin;
- the search box takes an item's name from a Shift+Click elsewhere (spec 037, FR-032): a `hooksecurefunc` after the
  game's `ChatFrameUtil.InsertLink` (a bag item's or a chat link's Shift+Click calls it) fills the search with the
  item's name (`C_Item.GetItemNameByID`, else the link's text) when the box has the focus and the page is visible; the
  game's call and its answer stay as they were (`VERIFY(V104)`);
- an item row's right column shows what the list is ordered by: `Zones: N` by name, the price per piece
  (`ns.FormatMoney(Prices.Get)`, or "No price" in grey) by price, the best place's chance (`Catalog.ChanceText`) by
  chance; its color is set on every draw, as rows are reused. `SETTINGS_CHANGED("catalogSort")` redraws the list
  from its top; by price, `GET_ITEM_INFO_RECEIVED` of an item the list shows marks the page dirty (a vendor price
  that arrives late; other items are ignored, as on the other tabs);
- the item page: `Catalog.Places` as zone rows, each expanding into `Catalog.Spots` rows (indented), with the skill
  span, the chance or "Little data", the catches, and the players on hover;
- the Camp bonus (spec 020): the same button as CatchHere's for the tab's own filter (`CatalogTab.SetBonus`, in
  memory), in the Water button's slot once `CatchDB.HasBonusData()`; under "Bonus catches only" `Catalog.Items` keeps
  the tagged rows ([catalog.md](catalog.md)), an item's page shows all its zones, and an empty list without search
  text says "No bonus catch has been recorded yet."; the tag's icon (`ns.ShowTag` and `ns.CreateTagIcon` of
  `UI/Widgets.lua`, 14 px at the right end of the name column) in the list rows, the zone rows and the spot rows; a
  list row hands its bonus to `ns.ShowItemTooltip`, a place's tooltip adds `ns.AddBonusLines` after its catches
  line, and the right column writes "Little data" for a tagged item without a chance;
- without the scroll templates (`pcall`), the fixed pool of rows of `ns.CreateList` with "and N more" (V37; kind
  headers not counted);
- the list is grouped like CatchHere's (spec 014): `{ header = kind }` elements before each kind's items, drawn as a
  gold label without icon, zones, hover or click; the same Kinds button (CatchHere's menu) in row B, before Sort;
  the fallback rows never end with a header (it needs room for one of its items, as in CatchHere); the status says
  "The kind filter hides every item." or, with a search, "The kind filter hides the matches." when rows exist but none is
  shown; `Show(itemID)` opens an item whatever its kind, while a name with one match chooses it only when its kind
  is shown;
- state in memory only; `Tick` reads the catalog every second and redraws, keeping the scroll, when
  `Catalog.GetVersion()` moved; a `Show(arg)` while the index of the filter is still building keeps `arg` pending
  (a text already fills the search) and `Tick` passes it on once the index is ready; the player's typing, the search's
  clear button and hiding the page (a closed window, another tab) drop it;
- the pin (research R6): a spot row with `spot.pin` gets a button (the atlas `Waypoint-MapPin-Untracked`, or a text
  button); its click calls `ns.MapPin.Set` (`Core/MapPin.lua`, the same pin as the next rank's): the question before
  replacing a pin the player set, the waypoint and its tracking, the saved pin; the map stays closed. The answer
  comes through `MAP_PIN_SET` as a toast that names the place and says to open the world map (`UI/Toast.lua`, also with catch notifications off: an answer to a
  click). The navigation CVar is never touched.

- The "Import and export" subcategory (spec 027, `UI/TransferPage.lua`), registered through
  `SettingsUI.AddPage(frame, title)` (pages of other files: subcategories after the addon's own; one added before the
  `PLAYER_LOGIN` registration waits for it, one added later, as this page from its own `PLAYER_LOGIN` handler, is
  registered at once; it returns the page's opener). A choice button (`ns.OpenRadioMenu`: Import,
  the default, or Export), a scroll frame with one multi-line edit box (`SetMaxLetters(0)`), the hint under it and,
  on Import, an Import button (disabled while a transfer runs). Export calls `Share.Export()` and shows the string
  selected and focused, read-only (typing restores it); Import empties the box and focuses it, the button calls
  `Share.Import`. An `OnUpdate` while shown polls `Share.TransferState()` for the hint (instructions, progress, the
  counts or the error). `SettingsUI.OpenTransfer(choice)` opens the page on a choice (`/okf share import|export`).

## Extravaganza (spec 025)

The frames of the Stranglethorn Fishing Extravaganza helper; the data and rules are `ns.Contest`
([contest.md](contest.md)). Each one checks `ns.Contest` first: a file an update adds loads only after a game restart.

- `UI/ContestWindow.lua` (`ns.ContestWindow`, `OneKeyFishingContestFrame`): opened only by the player (the minimap
  menu's entry, `/okf event`, the link `addon:OneKeyFishing:event` in a notice's chat line, which the client hands to
  `EventRegistry`'s `"SetItemRef"`, `VERIFY(V112)`). Two tabs (`ns.CreateTabs`), the last one kept for the session:
  the minimap menu opens on it, `/okf event` and the chat link on "Contest" (`ContestWindow.Open(tab?)`).
  "Contest": `Contest.Status().text`, the progress (the counter during the contest, the rare fish in the bags, the
  winners heard, "Master Angler until"), the checklist's four rows with their advice, and "Where to fish": a
  `ns.PlaceList` with the one zone 1434 open, the three NPC rows with their pins first, then `Contest.Places()` in the
  bands' colours (or "No contest data yet"). "Guide": the rules, the preparation, the rare fish and the rewards in
  paragraphs (the preparation names the farther camera's console command and the water walking items,
  `GameData.Extravaganza.WATER_WALKING`, as links with their tooltip and chat link; an item the game cannot name yet
  is left out until `GET_ITEM_INFO_RECEIVED`), item icons (tooltips, chat links), where the NPCs stand, and two buttons:
  "Farther camera" sets `cameraDistanceMaxZoomFactor` to 4 (a limit of 4 or more is left alone), "Default camera" puts the player's value from before back (`charDB.farCamera`, only while the limit still holds the addon's value; the
  game's own slider sets 1.0 to 2.0), else turns a limit of 4 or more to `C_CVar.GetCVarDefault`'s and leaves a lower one alone
  (neither in a fight; the player's click, a setting of the game they could type). A 1 s tick redraws the status and the progress, and
  every 10 s, on `CONTEST_CHANGED` and on opening the whole Contest tab (the checklist walks the bags, the list sorts
  the spots; `ContestWindow.Refresh(retain, light)`), the list's scroll kept. Every text is built when drawn, never at load time.
- `UI/ContestMapLayer.lua` (`ns.ContestLayer`): a data provider of the world map and the battlefield map
  (`AddProvider`, `VERIFY(V113)`; out of combat, owed until the fight ends) that draws one pin with a soft round
  texture per square of `Contest.Squares()` on map 1434, tinted by `Contest.Band`, paler for one player
  (`VERIFY(V115)`: size and opacity); and a minimap overlay (a child of `Minimap` with its mask, `VERIFY(V114)`) placed
  in yards from `GetMapWorldSize`, the view radius and the facing when the minimap rotates. Shown while
  `Contest.AreasShown()`; follows `CONTEST_CHANGED`, `SETTINGS_CHANGED`, the zoom and the zone. The texture is
  `Media/Textures/contest_area.tga`, written by `npm run textures` ([development.md](../development.md)).
  `ContestLayer.COLORS` (band -> `{ r, g, b }`) are the bands' colours, read by the window's list and the settings
  page's legend too. The minimap's math is shared with the pools layer: `ns.MinimapView(mapID)` (`UI/Widgets.lua`:
  the player's map position, `GetMapWorldSize`, `C_Minimap.GetViewRadius`, the minimap's size, the `rotateMinimap`
  CVar and the facing, or nil) once per placement, then `ns.MinimapOffset(view, x, y, margin)` per area or spot (yards
  from the player turned with the minimap and pixels per yard, nil beyond the radius plus `margin`).
- A still player costs nothing (spec 044): each placement first asks `ns.MinimapUnchanged(overlay)` (the place by
  `UnitPosition`, the facing of a rotating minimap, the view radius, the minimap's width: as at the last placement) and
  then returns; `ns.PlaceOnMinimap(texture, dx, dy, scale)` touches only a texture whose place changed. Whoever makes the
  list again or hides the textures calls `ns.ForgetMinimapPlaces(overlay, textures)`. `ns.MinimapView` fills one table.
- The data providers of both layers draw only on a visible map: a change with the map closed waits for the map's own
  refresh when it is shown.
- `UI/PoolMapLayer.lua` (`ns.PoolLayer`, spec 040, [pools.md](pools.md)): on the contest layer's pattern, a data
  provider of the world map and the battlefield map (one permanent pin of template `OneKeyFishingPoolPinTemplate`
  taking no mouse, textures pooled on it) and a masked, clipping minimap overlay (`PoolLayer.overlay`), placed every
  0.05 s while the current map has spots. Each spot of `Pools.Spots(mapID)` is the icon of its first kind's `sign`
  item, 14 px on the world map and 10 px on the minimap, alpha 1 when confirmed and 0.45 desaturated when faint
  (`VERIFY(V129)`). The world map's tooltip comes from the canvas's normalized cursor position every 0.1 s
  (`PoolLayer.ShowTooltip`: the kinds' items and "Confirmed by players" or "Possible spot", for the nearest spot within
  8 px; closing the map hides it with the pin, since it is anchored to the cursor); the pin keeps taking no mouse
  (`VERIFY(V130)`). `settings.poolMap` ("Show fishing pools on the maps", the main
  page's Features) removes both layers. Follows `POOLS_CHANGED`, `SETTINGS_CHANGED("poolMap")`, the zone (also
  `ZONE_CHANGED` and `ZONE_CHANGED_INDOORS` when the player's map changed: a cave reports the continent), the zoom and
  the `rotateMinimap` CVar; the providers are added out of combat, owed to `PLAYER_REGEN_ENABLED`.
- The pools in the lists (spec 040, research R21): "What can be caught here" shows at the right end of the place line,
  on a map with spots, the kinds' signature icons, "Fishing pools: %d spots" and a pin to the spot nearest the player
  ("Nearest fishing pool", `ns.MapPin`); the best places tag a spot or subzone with pool catches (`place.pools`,
  `CatchDB.PoolPlaces`) with the icon of `GameData.Pools.TAG_ITEM` (`ns.ShowPoolTag`, beside the camp tag) and the
  tooltip line "This spot / subzone has fishing pools."; a zone with spots or pool catches gets only the line "This
  zone has fishing pools." (`UI/PlaceList.lua` shows no tag on a zone row: the author's check of 2026-12-18, nearly
  every fishing zone has spots, so the tag told nothing); the shown best places page redraws on
  `POOLS_CHANGED` (the tag is not in the ranking's version). `POOL_NOTICE` is a `"default"` toast, the tip's (its second value true) as long as a warning's
  (`ns.Toast(text, kind, long)`).
- `UI/ContestSettings.lua`: the "Extravaganza" page through `SettingsUI.AddPage`, the last page (after "Import and
  export", TOC order): the main switch, then `contestBefore`, `contestDuring`, `contestIndicator`, `contestCompact`,
  `contestPin`, `contestAreas` and "When" as two radio rows (`contestAreasWhen`); each row writes its key and fires
  `SETTINGS_CHANGED(key)`; the main switch greys the others (their values kept), the areas' switch greys "When"; the
  areas' tooltip holds the bands' legend.
- `UI/Indicator.lua`: two lines under the session time (in its place with the timer off), `Contest.CounterLines()`
  while `Contest.ShowsCounter("indicator")`, green at 40, the forecast red when late; filled every second and at once
  on `SETTINGS_CHANGED` and `CONTEST_CHANGED`.
- `UI/StatsCompact.lua`: up to two lines under the numbers (the counter while `ShowsCounter("compact")`, "Master
  Angler until <day, time>" while `Contest.TitleUntil()`); the window grows by a line each (`StatsCompact.Height()`:
  `HEIGHT` and 14 px a line; `StatsCompact.Tick()` says when the height changed, and the window is kept on the
  screen).
- `UI/Minimap.lua`: the menu's entry after "Best places" (`Contest.Status().line`, with the main switch on) opens the
  window; the tooltip's line `Contest.TooltipLine()`.
- `UI/Toast.lua` hears `CONTEST_NOTICE` (the kind's colour, the warning sound for the warning kind or
  `sound == "warning"`, shown with catch notifications off) and shows no "pin set" toast for `MAP_PIN_SET(name, true)`.

## Other frames

- The minimap button's menu takes entries added at runtime: `ns.MinimapMenu.AddEntries(fn)`, each `fn(root)` run
  through `ns.Safe` after "Debug report" (spec 027, an extension point for code loaded after the addon).

- The minimap button's menu has a button "Turn fishing sounds on" / "Turn fishing sounds off" (its text follows
  `Sound.IsEnabled()`, a click calls `Sound.SetEnabled`), like the fishing mode entry; spec 013.

- Widgets: the frame helpers of every window and page: `ns.CreateWindow(width, height)` (spec 031: a frame of
  `BasicFrameTemplateWithInset`, or on a client without it a `BackdropTemplate` frame with the dialog background and
  border; no point, no behaviour), `ns.FormatDateTime(seconds)` (an auction scan's time, `%Y-%m-%d %H:%M`),
  `ns.SetupWindow(frame, globalName)` (what the statistics
  window and the copy window share: the global name, Escape through `UISpecialFrames`, the `HIGH` strata (below the game's popups, which are `DIALOG` and top-level: a click on a window would otherwise cover the question it opened),
  dragging, top-level so that a click raises the window with its children, and the close button, the template's
  or a new one, whose click hides the frame directly: the game's own script goes through `HideUIPanel`, which
  refuses addon code in combat), `ns.CreateButton` (the panel button, which grows to its
  text on every `SetText`), `ns.CreateText`, `ns.ItemDisplay` (an item's link and icon; in `Core/Data.lua`), `ns.ShowItemTooltip(owner,
  itemID, withPrice, bonus)` (item tooltip with the addon's auction price, `Prices.AddTooltipLine`, and with a bonus
  table `ns.AddBonusLines` after the item's own lines), `ns.AddColoredLine(tooltip, text, r, g, b, wrap)` (spec 020
  decision 34: `AddLine` with the text in `ns.ColoredText` and the colour arguments, so a reset of the line colours
  leaves it coloured), `ns.AddBonusLines(tooltip, bonus)` (spec 020: the tag's name through `ns.AddColoredLine`, its
  explanation, `Catalog.BonusTip(bonus.key, bonus.several)`, and, unless `plain`, the chance with the bonus and its
  players, whatever `settings.tooltipChances`), `ns.TooltipHasBonus(tooltip, itemID)` (`ShowItemTooltip` keeps
  `{ owner, itemID }` after `SetOwner` and before `SetItemByID`, which runs the game's item hook, on every call: nil
  without a bonus; a `GameTooltip:HookScript("OnHide")` clears it; true when something is kept, the tooltip is
  `GameTooltip` and its owner and item match, so ItemHooks adds no doubled explanation line), `ns.CreateList(parent, top, initialize, opts)`
  (spec 020, moved from `UI/CatalogTab.lua`: the list of both catch pages, a `WowScrollBoxList` with a
  `MinimalScrollBar` from `top` to the window's bottom, or without the templates a fixed pool of rows with "and N
  more"; `list.Show(elements, retain)`; `opts` `{ height, line, x, width }` for a list of its own height, rows and
  place, the gear page's two lists, spec 037), `ns.LinkItemClick(itemID, button)` (spec 037 research R15: a left click
  with the game's CHATLINK modifier hands the item's link to `ChatFrameUtil.InsertLink`, which puts it into the chat
  box or the auction search, `VERIFY(V103)`; true for such a click, link or not, so the row skips its own action; not
  `HandleModifiedItemClick`, which falls through to the dressing room and runs the Alt+Click hook; used by "What can
  be caught here", the catalog's list, the statistics' Best catches and both gear lists; the toasts stay
  click-through), `ns.OpenMenu(owner, generator, name)` (spec 029: the addon's own menu frame
  `OneKeyFishingMenu`, never the game's: `generator(owner, root)` with `root:CreateButton`, `CreateRadio`,
  `CreateCheckbox` as the game's root, each function getting the entry's data, and an element's `SetEnabled` with a
  boolean (a disabled entry's highlight dimmed, as the game's); a checkbox keeps it open and redraws, anything else
  closes it; a press elsewhere closes it, a second click on its owner too; Escape through `UISpecialFrames` (it
  closes the window behind it too: never the game's `RegisterGameMenuEscHandler`, which addon code would taint);
  `ns.MenuEntries()` the last menu's entries, for the tests), `ns.OpenRadioMenu` / `ns.OpenCheckboxMenu`
  (menus of choices on it), `ns.CreateTabs(frame, labels, onSelect)` and `ns.SetTab(frame, index)` (spec 025, moved
  from `UI/StatsFrame.lua`: the game's panel tabs below a window, or plain buttons for all of them without the template;
  the statistics window and the contest window), `ns.CreateCheckRow(parent, template, label, width)` (a settings row: a
  check or radio button with its wrapping label; the settings pages and the "Extravaganza" page), `ns.KeyText`
  (`binding, short, unbound, separator`: every key bound to an action, in the game's order, joined with " / ", or
  a red "not bound"; the minimap tooltip, the settings key line and the indicator use it), `ns.RangeLabel(min, max)`
  (a real skill range's label: "0-74", "75-224", "300+"; the catalog's Skill column, the Skill tooltip's miss range),
  `ns.SkillFilterLabel`, `ns.SkillMenuText`, `ns.ShowSkillTooltip` (the Skill button of both catch pages, spec 021),
  `ns.PlaceFrame(frame, saved, default)` and `ns.FramePosition(frame)` (a saved place `{ point, relativePoint, x, y }`
  on `UIParent`, checked: only the nine anchor points and two numbers, else the default; the place a drag left; the
  indicator and the toasts, spec 034), `ns.UpdateScanButton(button)`
  (the auction scan button of the statistics window and of the auction house's Fish tab; the settings page has none,
  since opening the settings closes the auction house window: shown by `Auction.IsOffered()`, enabled by
  `Auction.CanScan()`, the reason `Auction.WhyNot()` on hover, also while disabled),
  `ns.ShowReasonOnHover(button)` (a button's `reason` in the tooltip, also while disabled;
  `ns.SetReason(button, reason)` sets the reason and updates a tooltip the button shows, or shows one when the button
  showed nothing and is the mouse motion focus, `IsMouseMotionFocus`, spec 038), and the two price summary lines
  `ns.PriceSourceText()` (the source in use, with the last scan's time) and `ns.CatchCountsText()` (the own catch by
  price source), shared by the "Auction prices" page and the Fish tab (spec 038), with `ns.FollowCatchCounts(frame,
  redraw)` (the frame's `OnUpdate`: a redraw within a second of a catch, a reset or the item data of a caught item
  arriving, one for a burst; returns the function a redraw calls when it drew the counts). The skill, source and water menus of the two
  catch pages are `CatchHere.OpenSkillMenu`, `OpenSourceMenu` and `OpenWaterMenu`; the catalog tab uses them too.
- PlaceList (`UI/PlaceList.lua`, spec 024): the three-level list of the catalog's item page and of the best places:
  zone rows open into subzone groups and spots, groups into spots (`Catalog.GroupSpots`), an indent per level, a
  "+"/"-" mark on zones and groups, the pin button (the atlas or a text button) on groups and spots; the caller gives
  the columns with their headers (`PlaceList.Headers`), each row's cells (the name's colour too, the first column's
  key .. `"Color"`, spec 037) and the tooltip. `spotsOf(zone)` may return a note's text as a second value: a zone
  with no element shows it as one line (kind `"note"`: no toggle, pin, tag or numbers). Expanded zones and groups
  live in memory (`Toggle(key)`, `Fold()`).
- Best places tab (`UI/BestPlacesTab.lua`, the window's fourth page `best`, spec 024): row A Skill, Source, Safe for
  me; row B Water, Kinds, Continent; row C Luremaster, Camp bonus; the columns Place, Skill, Level (red above the character's level),
  Gold per hour ("*" when much of the catch has no price, "Little data"), Catches; the tooltip of a row lists the
  items that bring the gold, the players and the unpriced share. A place in a town of the other faction (`town`, spec
  037) has its name in red and the tooltip line "A town of the Alliance" or "A town of the Horde"; a zone whose every
  spot Safe for me hid shows "Every spot here is in a town of the other faction." (the note of `BestPlaces.Spots`,
  its text read at draw time). Skill, Source, Water and Camp bonus live in memory;
  it redraws on `SETTINGS_CHANGED` of `hiddenKinds` and `bestPlaces` and polls `BestPlaces.GetVersion()`. The minimap
  menu opens it ("Best places") and the catalog ("Catalog") next to "Statistics" (`StatsFrame.OpenBest`,
  `OpenCatalog`); its "Statistics" opens the statistics tab (`OpenStats`).
- Toast: short messages that rise and fade at a place of their own (`ns.Toast(text, kind)`, spec 034), in one of
  three kinds: `default` yellow `1, 0.82, 0`, `gain` green `0.1, 1, 0.1`, `warning` red `1, 0.125, 0.125`. A line stays 3 s, a warning 10 s; every line rises at
  one speed over 3 s, and an older line moves up only as far as it must to clear the newer one below it. Catches
  (`FISH_CAUGHT`, the catch line with `settings.toasts`) and misses (`FISH_MISSED` with `settings.missToasts`; no
  "Nothing caught" for a cast cut short, `ns.Catch.IsCut`, spec 032), the next-rank notices (`SKILL_WARNING`: the cap
  a warning, "can learn" a gain), the map pin answers (`MAP_PIN_SET`: set default, refused warning without a sound),
  the camp bonus notices (`CAMP_BONUS_WARNING`, spec 020) and the Luremaster notice (`LURE_WARNING`, spec 028), both
  warnings; a warning about an event also calls `ns.Sound.PlayWarning()`. A trophy new to the account (spec 023):
  `ITEM_FIRST_CAUGHT` of a trophy (`Catalog.ItemKind`) is remembered for its cast, and with `settings.trophyToasts`
  on the cast's `FISH_CAUGHT` leaves it out of the catch line and shows "New trophy: <link> (n/36)" as a gain, n being
  the count after that trophy (`Catalog.TrophyCount` already holds the cast's new ones); with it off the trophy is in
  the catch line. The handlers check the catch, miss and trophy switches; the source modules check the warnings'.
- The toasts' place (`ns.Toasts`, spec 034): the container (strata DIALOG, over the addon's windows and the Settings
  panel, both HIGH) hangs from `UIParent` by `db.toastPos` (`{ point,
  relativePoint, x, y }`, anything else counts as none) or the default `TOP` at `TOP 0 -220`, applied at
  `PLAYER_LOGIN` (`ApplyPosition`), clamped to the screen with the lines' rising room; it never takes the mouse and
  never follows the indicator. `Toasts.StartPlacement(fromPage)` (the page's button, `/okf toasts`; refused in a fight
  with a chat line) shows the sample `OneKeyFishingToastSample` (in `UISpecialFrames`, strata DIALOG, over an open
  panel); only the page's button closes a shown Settings panel, with `SettingsPanel:Close(true)` (no game menu,
  spike S1), and not while it has game settings not applied (`HasUnappliedSettings`: Close would show the game's
  discard popup from addon code). The sample is a backdrop over the lines' area, a hint, a line in each
  kind's colour, "Done" and "Reset"; dragging the sample moves the container and a drop saves `db.toastPos`.
  "Reset" clears it (`ResetPosition`); "Done" ends the mode and opens the "Notifications" page again when the mode
  started from it; Escape (the sample's `OnHide`) and `PLAYER_REGEN_DISABLED` end it opening nothing, a drag in
  progress saved first.
- The catalog tab's trophies (spec 023): the Trophies header reads "Trophies (n/36)" (`Catalog.TrophyCount`), and an
  item row of a trophy the account caught (`CatchDB.IsOwnItem`) shows the atlas `common-icon-checkmark` (12 px; the
  texture `ReadyCheck-Ready` on a client without it) on its icon's bottom right corner; header rows and other items hide it.
- AuctionTab (`UI/AuctionTab.lua`, spec 038; it replaced the first design's movable button above the window, which
  never shipped): the tab "Fish" (`L["Fish"]`) at the end of the auction house's tab row, after Auctionator's tabs,
  made with LibAHTab (`Libs/`, through `LibStub("LibAHTab-1-0", true)`; one instance shared with Auctionator, so the
  two addons' tabs form one row). No public function. On `PLAYER_INTERACTION_MANAGER_FRAME_SHOW` with
  `Enum.PlayerInteractionType.Auctioneer`, while the tab is wanted (`settings.auctionTab` on and not
  `Prices.UsesAuctionator()`) and not made, it is made one frame later (`C_Timer.After(0)`), once a session, through
  `ns.Safe` ("AuctionTab"): `CreateTab("OneKeyFishing", panel, L["Fish"], "OneKeyFishing")`; a library error goes
  to the error log of `/okf debug`, leaves no tab and is not retried. Never made while not wanted, so no hidden tab
  sits in the row before another addon's. The made tab is shown or hidden by the same rule at every opening and on
  `SETTINGS_CHANGED` / `PRICES_CHANGED` (taken by `GetButton` only after `DoesIDExist`: `GetButton` raises an error
  while the library has made no tab at all); a tab that must hide while its panel shows stays until the panel
  hides (the player picks another tab or closes the window; the panel's `OnHide` applies the rule again a frame later, since
  the library's own click on the tab hides every panel before it shows this one). The addon
  never selects the tab (the game's `OnShow` opens on Buy), never changes the window's view (`SetDisplayMode` runs
  `PanelTemplates_SetTab`), calls no `PanelTemplates_SetNumTabs` / `SetTab` on the window and writes nothing into
  `AuctionHouseFrame.Tabs` (they taint the bags, [forever-api.md](../forever-api.md)). The panel (the tab's frame, a child of the window on the Auctions view's
  area: `TOPLEFT` 5, -42, `BOTTOMRIGHT` 0, 27; made hidden, so a `CreateTab` that fails leaves nothing over the Buy
  view, and shown by the library only while the tab is selected, the window's title
  "OneKeyFishing" then, the addon's name), from the top left with the settings pages' padding: "Scan fish prices"
  (`ns.UpdateScanButton`, a click runs `Auction.Scan`), the status line ("Scanning n/m" while a scan runs, "Auction
  house not answering" while stalled, else `Auction.WhyNot()` or nothing; nothing with Auctionator's prices, which the
  source line names), the source line and the counts line
  (`ns.PriceSourceText()`, `ns.CatchCountsText()`). It redraws on `OnShow` and, while visible, on `AUCTION_STATE`,
  `PRICES_CHANGED` and `SETTINGS_CHANGED`, and its counts follow the catches and the item data as the page's do
  (`ns.FollowCatchCounts`). The minimap menu's scan entry reads "Auction house not answering" while
  stalled too; with Auctionator's prices it has no scan entry.
- ShareNotice: the one-time popup about the catch exchange, shown when `Share.NoticeOwed()` says one is owed
  (after entering the world, after combat, retried when the game had no free dialog frame); closing it calls
  `Share.NoticeRead()`, the Settings button opens the "Shared database" page.
- Minimap: the button and the Addon Compartment entry from the TOC; the right-click menu leaves its title out in
  combat (the game refuses its secure value to addon code then, docs/forever-api.md); in fishing mode with
  `settings.tooltipChances` their tooltip adds "Likely catch here:" from `Catalog.MinimapLines()`. The tooltip is
  cleared after `SetOwner`, and every coloured line carries its colour as a code in its text as well as in the
  arguments (`ns.ColoredText`, `ns.AddColoredLine`): the game once reset the line colours (every line white) while
  text codes survived (spec 012).
- ItemHooks: Alt+Click on items through `HandleModifiedItemClick` (`Gear.ToggleItem`: an item the player does not
  have is not added, spec 037), plus a tooltip line (the add hint only for a held pole, lure hat or item with a bonus).
  The hook checks, in order (spec 039): `settings.gearAltClick` (off: nothing at all), the left mouse button on a slot
  (a call with an item location: `GetMouseButtonClicked()`, another non-empty name stops it, an empty one passes,
  V124; a chat link is not asked), Alt alone, the item ID. With the switch off the gear line reads "OneKeyFishing:
  fishing gear" and no item gets the add hint; the minimap tooltip drops its Alt+Click line too. The item post call
  adds "Caught in:" and `Catalog.TooltipLines(itemID)` for `GameTooltip` and `ItemRefTooltip` before the gear line, with
  `settings.tooltipChances` (V38). A tagged place's chance is in the bonus form, and for a tagged item (the second
  value of `TooltipLines`) one more line, the tag's explanation (`Catalog.BonusTip(bonus.key, bonus.several)`),
  unless `ns.TooltipHasBonus(tooltip, itemID)` says the addon's row tooltip already holds it. "Caught in:" and the
  two fishing gear lines go through `ns.AddColoredLine` in `ns.TOOLTIP_COLOR` (spec 020 decision 34: another addon
  or the game reset the line colours of the catalog's item tooltips on 2026-11-20).
- CopyWindow: a window with read-only, selectable text (`ns.ShowCopyWindow`), used by the `/okf debug`
  report; `ns.ShowDebugReport` shows the debug report (the command, the minimap menu and the
  settings page). Set up by `ns.SetupWindow`; every `ns.ShowCopyWindow` raises it.
