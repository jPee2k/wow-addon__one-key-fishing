# Research: The Scan Button on the Auction House

**Feature**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md) | **Decisions of the author**: section 13 ("038: the
scan button on the auction house") of `docs/research/extravaganza-research.md` on the branch `025-fishing-extravaganza`,
repeated in the spec

Each entry: the decision, why, what else was weighed. [Addon] marks a fact read from the code of 1.9.0.

## R1. Where the change lives: `UI/AuctionButton.lua`, the "Auction prices" page, one helper of `UI/Widgets.lua`

- **Decision**: the button's visibility, drag and place stay in `UI/AuctionButton.lua`, which gains a small module
  table `ns.AuctionButton` (`ResetPosition`, the page's one call); the page's new rows go into `CreateAuctionPage` of
  `UI/Settings.lua`; the tooltip's hint line goes into `ns.ShowReasonOnHover` (`UI/Widgets.lua`, R6). No module below
  the UI changes: `Auction.IsOffered`, `Auction.CanScan`, `ns.UpdateScanButton` stay as they are, so the statistics
  window's scan button, the minimap menu and `/okf scan` are untouched (FR-004).
- **Why**: §12 of the research: `ns.UpdateScanButton` and `Auction.IsOffered` also drive the statistics window's button
  [Addon]; the new rule belongs to the one button only. Everything is a frame of the addon: layer 3.
- **Alternatives**: a new `Auction.IsButtonShown` in layer 1 (a UI choice in the game layer); a check inside
  `ns.UpdateScanButton` (it would hide the statistics window's button too).

## R2. The visibility setting: `settings.auctionButton`

- **Decision**: `OneKeyFishingDB.settings.auctionButton`, boolean, default `true`, written by the page's checkbox
  through `CreateSettingCheckbox` (writes the key, fires `SETTINGS_CHANGED("auctionButton")` [Addon]).
  `AuctionButton.lua` already redraws on `SETTINGS_CHANGED` [Addon]; its `Update` calls `ns.UpdateScanButton(button)`
  and then hides the button when the setting is off. A new key with a default: `ApplyDefaults` fills it, no
  `DB_SCHEMA` bump.
- **Why**: FR-001, FR-002; the pattern of the main page's toggles; one key, account-wide like the other price settings.
- **Alternatives**: a setter of its own (no other module must react beyond the redraw `SETTINGS_CHANGED` gives).

## R3. The place: `db.auctionButtonPos`, an offset from the auction house window's top right corner

- **Decision**: `OneKeyFishingDB.auctionButtonPos = { x, y }`: the offset of the button's `BOTTOMRIGHT` from
  `AuctionHouseFrame`'s `TOPRIGHT`, in the button's coordinates; nil means the default `(-24, 2)` [Addon]. Placed by
  `button:SetPoint("BOTTOMRIGHT", AuctionHouseFrame, "TOPRIGHT", x, y)` whenever the button is made and after a reset.
  A saved value that is not a table of two finite numbers reads as nil (the spec's "damaged" edge case; review: no
  bound on the size, since a wide UI has offsets in the thousands and the clamp keeps the button on the screen). Account-wide, at the top level beside `toastPos` and `statsPos` [Addon].
- **Why**: FR-006: relative to the window, so a window another addon moves takes the button along; the default anchor
  of 1.9.0 is the same kind, so nil is exactly the old place.
- **Alternatives**: a place on `UIParent` (`ns.FramePosition`, as the indicator and the toasts [Addon]): the button
  would stay behind when the window moves or another addon rescales it.

## R4. The Shift drag

- **Decision**: `button:SetMovable(true)`, `SetClampedToScreen(true)`, `RegisterForDrag("LeftButton")`. Shift is read
  once, at the press: the `OnMouseDown` hook keeps `shiftPress = IsShiftKeyDown()` and registers the drag only then.
  `OnDragStart` starts `StartMoving()` only for a `shiftPress` (and while the button is enabled), and marks `dragging`;
  a Shift let go after the press and before the mouse moves still drags. `OnDragStop` (and `OnHide`, so a hide or
  a closed auction house mid-drag ends it) runs `StopMovingOrSizing()`, reads the button's `GetRight()` / `GetBottom()`
  against `AuctionHouseFrame:GetRight()` / `GetTop()` (both in the same coordinates: the button is the window's child
  with no scale of its own), saves `{ x, y }` rounded to whole pixels, and re-anchors the button to the window by R3, so
  the game's own anchor to `UIParent` after a move is replaced. Released Shift during the drag changes nothing (the drag
  goes on to the mouse's release). Both ends act only while `dragging`, and the first of them clears it: a drag without
  Shift (nothing moved) writes no place, and an `OnDragStop` that follows an `OnHide` does nothing. When any of the four
  edges reads nil (the window hiding as the auction house closes may have no valid rectangle), the drag still ends
  but nothing is written and the button goes back to the last saved place.
- **The click**: the button's `OnClick` scans only when the press that ends in it started no drag and was not a Shift
  press (`shiftPress`, read at the press, so a Shift let go before the release still scans nothing, and a Shift
  pressed only after a plain press does not stop its scan). A drag starts only from a Shift press, so `shiftPress` alone ignores the click of the same press as the drag: when
  the game sends a click after the drag it starts no scan, and when it sends none the next press reads Shift again,
  so the player's next plain click is never lost (SC-003). Only the left button's `OnMouseDown` counts: another
  button pressed while the left one is held does not reset the press (final review; a separate `swallowClick` flag
  was dropped as it never changed the outcome). A Shift click
  that never started a drag does nothing (no accidental scan from a too short Shift drag; spec FR-005). V116 checks
  whether the game sends the click after a drag at all; the guard is right either way.
- **Hooks, not scripts**: the button is a `UIPanelButtonTemplate`, whose `OnMouseDown` / `OnMouseUp` draw the pressed
  look and whose `OnShow`, `OnDisable`, `OnEnable`, `OnEnter`, `OnLeave` are the template's too (client export,
  `Blizzard_SharedXML/SecureUIPanelTemplates.xml` and `Mainline/SharedUIPanelTemplates.xml`). `OnMouseDown`, `OnHide`,
  `OnDragStart` and `OnDragStop` are added with `HookScript`, as `ns.ShowReasonOnHover` already adds `OnEnter`; only
  `OnClick` (the addon's own, set by `ns.CreateButton`) is replaced with `SetScript`. V116 also checks that the button
  does not stay drawn pressed after a drag (that the game sends `OnMouseUp` after `StartMoving`).
- **The frame level**: the button sits 100 levels above `AuctionHouseFrame`, in front of the window's own panels (the
  item list, the categories) when dropped over them. It does not cover the auction house's dialogs: in the client
  export (`Blizzard_AuctionHouseUI/Shared/`) the buy dialogs are at `frameLevel` 1000 and more
  (`Blizzard_AuctionHouseBuyDialog.xml`), `DialogOverlay`, which covers the window while one is up, at 1000
  (`Blizzard_AuctionHouseFrame.xml`), and the sell controls at 350 (`Blizzard_AuctionHouseSellFrame.xml`,
  `Blizzard_AuctionHouseItemSellFrame.xml`). A review claim that +100 puts the button over those dialogs was rejected
  on these facts.
- **The tooltip of a resting pointer**: `ns.SetReason` shows the tooltip of a button that showed nothing only while
  the button is the mouse motion focus (`IsMouseMotionFocus`, client export
  `SimpleScriptRegionAPIDocumentation.lua`), not merely under the pointer's rectangle (`IsMouseOver`): another
  addon's frame over the button keeps its own tooltip.
- **Why**: FR-005, SC-003 (a plain click stays a scan); the drag code of the indicator and the toasts set the pattern
  [Addon].
- **Alternatives**: a drag without Shift (every click near a drag would risk a move; the author chose Shift); a lock
  checkbox (one more control for the same job).

## R5. "Reset position"

- **Decision**: a button "Reset position" on the page calls `AuctionButton.ResetPosition()`: `db.auctionButtonPos = nil`
  and, when the button exists, its anchor back to the default at once (FR-007). It works with the auction house closed
  (the next opening uses the default).
- **Why**: FR-007; the toasts' page has the same kind of reset (`Toasts.ResetPosition` [Addon]).

## R6. The tooltip's Shift hint

- **Decision**: `ns.ShowReasonOnHover` shows `button.hint` (a grey line) after `button.reason` when either is set, so
  the auction house button has a tooltip with "Shift + drag to move" while it is usable and, when a scan cannot start,
  the reason as today (review: whether the game lets a disabled button be dragged is not known, so the hint is set
  only while `Auction.CanScan()`). `ns.SetReason` keeps re-showing it while hovered. The statistics window's button sets no hint: unchanged.
- **Why**: FR-008; one tooltip function for both lines, no second `OnEnter` that could fight the first.
- **Alternatives**: a hook of its own in `AuctionButton.lua` (two owners of one tooltip, `SetReason` would drop the
  hint).

## R7. The page: the checkbox, the line, the reset, and Auctionator

- **Decision**: under the counts of the "Auction prices" page: the checkbox "Show the scan button on the auction house";
  under it a grey line "The scan stays in the statistics window, the minimap menu and /okf scan." shown while the
  checkbox is off and the prices do not come from Auctionator (there is no scan at all then); then "Reset position".
  The page's `Sync` [Addon] sets both controls' state: disabled while `ns.Prices.UsesAuctionator()` (the checkbox keeps
  its saved value shown, its label grey); `Sync` runs on `SETTINGS_CHANGED` of `auctionPrices`, `auctionatorPrices`,
  `auctionButton` and on `PRICES_CHANGED` (Auctionator's failure turns it off for the session [Addon]), FR-009.
- **Why**: §13; the page already greys the Auctionator switch the same way [Addon].

## R8. Texts

`"Show the scan button on the auction house"`, `"The scan stays in the statistics window, the minimap menu and /okf
scan."`, `"Reset position"` (a new key: the existing ones are "Reset indicator position" on the main page and "Reset" on the
"Notifications" page's sample; a bare "Reset" under the checkbox would not say what it resets), `"Shift + drag to move"`, each with its nine
translations; `/okf scan` stays a literal command in the text (commands are not localized).

## R9. What is not built

Moving the statistics window's scan button, a button inside the auction house's search row, any change of the scan.
