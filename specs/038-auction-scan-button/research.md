# Research: The "Fish" Tab on the Auction House

**Feature**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md) | **Decisions of the author**: the quiz of 2026-12-09,
in the spec

Each entry: the decision, why, what else was weighed. [Addon] marks a fact read from the addon's code; [Client] from the
client export (`D:\Games\World of Warcraft\_forever_\BlizzardInterfaceCode\Interface\AddOns\`); [Lib] from LibAHTab's
source and documentation.

## R1. The first design is superseded

- **Decision**: the movable button above the window (a switch, the Shift drag, `db.auctionButtonPos`, "Reset position",
  the "Shift + drag to move" hint; commit `f833266`) is removed, not kept beside the tab.
- **Why**: the in-game check of 2026-12-09: after a plain press released outside the button, Shift drags stopped working
  until the auction house closed (the drag was registered in each press's own `OnMouseDown`, and the clearing call
  `RegisterForDrag()` with no button is not in the client's documentation: its `buttons` argument is not nilable, and
  no Blizzard code calls it without one [Client, `Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation.lua`]).
  A tab in the auction house's own row cannot cover another addon's controls at all, which is what the player asked.
- **Alternatives**: fixing the drag (the overlap would stay possible); keeping the button beside the tab (two places for
  one action).

## R2. How the auction house's tabs work

- **Facts** [Client, `Blizzard_AuctionHouseUI/Shared/Blizzard_AuctionHouseFrame.xml` 44-67, `.lua` 374-651;
  `Blizzard_AuctionHouseUI/Mainline/Blizzard_AuctionHouseTab.xml`; `Blizzard_SharedXML/Mainline/SharedUIPanelTemplates`]:
  the Buy, Sell and Auctions tabs are `AuctionHouseFrameDisplayModeTabTemplate` buttons (from `PanelTabButtonTemplate`,
  whose `parentArray="Tabs"` fills `AuctionHouseFrame.Tabs`), anchored under the window's bottom left (Buy at
  `BOTTOMLEFT` 20, -28; the others to the previous one, x = -15). A click calls `AuctionHouseFrame:SetDisplayMode(mode)`,
  where a mode is a list of the window's subframes to show (`AuctionHouseFrameDisplayMode.Buy` = CategoriesList,
  SearchBar, BrowseResultsFrame; ...); it hides every other mode's subframes, selects the tab mapped to the mode, sets
  the title, and returns early when the mode is the current one (by table identity). `OnShow` always sets the Buy mode.
  None of these functions is protected; the protected auction calls (`PlaceBid`, `PostItem`, `PostCommodity`,
  `CancelAuction`, `StartCommoditiesPurchase`) run from Blizzard's own buttons and dialogs. There is no API or event
  for addon tabs.
- **Use**: the panel's area is the window's inside below the title, as the Auctions view uses it (`LEFT` 5, `RIGHT` 0,
  `TOP` -42, the bottom just above the money frame at 27); `OnShow` choosing Buy is why the auction house keeps opening
  on Buy without the addon doing anything (FR-004).

## R3. LibAHTab, not the game's tab functions

- **Decision**: the tab is made with LibAHTab-1-0 (MIT, its own repository `github.com/Auctionator/LibAHTab`), embedded
  with LibStub (public domain) in `OneKeyFishing/Libs/`, each with its license file. The addon writes nothing into
  `AuctionHouseFrame.Tabs` and calls no `PanelTemplates_SetNumTabs` / `SetTab` on the window.
- **Why** [Lib]: adding a tab through the standard `PanelTemplates_` functions taints the player's bags on the next
  opening of the auction house if the tab was selected, and the taint lasts into a fight after leaving the auction house
  (the library's README and its wiki page "The Issue", with a reproduction around `PanelTemplates_SetNumTabs`). The
  library keeps its tabs out of `AuctionHouseFrame.Tabs`: its own root frame, anchored once to the last game tab's
  `TOPRIGHT`, holds tabs of the game's template chained left to right (+3), and selecting one calls
  `AuctionHouseFrame:SetDisplayMode({})` (hides every game view), sets `AuctionHouseFrame.displayMode = nil` (so the
  next game tab's mode applies in full), deselects the game's tabs, selects its own, sets the title and shows the tab's
  frame; a `hooksecurefunc` on `SetDisplayMode` hides the library's frames and deselects its tabs when a game mode is
  chosen. API: `CreateTab(id, frame, text, header)`, `GetButton(id)`, `DoesIDExist(id)`, `SetSelected(id)`.
- **Why embedded and shared**: LibStub gives one instance per library name to every addon that loads it; with
  Auctionator loaded, the addon's tab joins the same row after Auctionator's tabs instead of a second root frame on the
  same spot. Auctionator's own copy is under its "All Rights Reserved" license, so the copy comes from the library's
  repository (FR-010).
- **Forever** [Lib, Client]: the library's minor 5 (commit `2ddbec5`, 2026-10-02) uses the Mainline tab offset (+3)
  for `WOW_PROJECT_MAINLINE` and `WOW_PROJECT_CAMELOT`; the client export defines `WOW_PROJECT_CAMELOT = 18`
  (`Blizzard_ProjectConstants/Camelot/ProjectConstants.lua`), Forever's project ID, and has the tab template in
  `Blizzard_AuctionHouseUI/Mainline/`. With Auctionator loaded first and holding the same minor, LibStub keeps its
  instance and the addon's copy returns at once: the two share one row either way; a newer minor in either replaces the
  older one in place.
- **Alternatives**: own code of the same technique (more code; landing after Auctionator's tabs would mean finding its
  private frames); the game's `PanelTemplates` path (bag taint).

## R4. When the tab is made, and that it lands last

- **Decision**: the TOC gets `## OptionalDeps: Auctionator` (the addon loads after it when both are on); `UI/AuctionTab.lua`
  listens to `PLAYER_INTERACTION_MANAGER_FRAME_SHOW` with `Enum.PlayerInteractionType.Auctioneer` and makes the tab one
  frame later (`C_Timer.After(0)`), once, the first time the tab is to be shown (setting on, prices not from
  Auctionator). Never made while not wanted, so no hidden tab sits in the chain before another addon's.
- **Why** [Lib; Auctionator's installed copy read for facts only, nothing taken]: Auctionator's handler of the same
  event (`Source_Mainline/Initialize/Main.lua`, `AuctionHouseShown`) creates its frame `AuctionatorAHFrame` on the
  auction house window the first time; that frame's `OnShow` (`Source_ModernAH/Core/Mixin.lua`) makes its tabs through
  LibAHTab (`Source_ModernAH/Tabs/Mixins/TabContainer.lua`, sorted by its own tab order). LibAHTab chains each new tab
  to the last one that exists, so a tab made after that lands after Auctionator's. Event order between addons is not
  guaranteed by the game: the load order and the one-frame wait make it certain in practice. Auctionator's `OnShow`
  waits, retrying every frame, while `AuctionHouseFrame:GetScale()` is under 0.5 (its comment: a workaround for another
  auction addon that hides the window by scaling it down); then "Fish" comes before Auctionator's tabs, an edge the
  spec accepts. Auctionator's copy of LibAHTab is the same minor 5 (`Libs_ModernAH/LibAHTab/LibAHTab.lua`). VERIFY
  V118.
- **Alternatives**: `AUCTION_HOUSE_SHOW` (the event the button used; fires for the same opening, but the library's own
  example and Auctionator use the interaction event, whose handler order the load order follows); making it at login
  (the auction house UI is load-on-demand: `AuctionHouseFrame` does not exist before the first opening).

## R5. The panel

- **Decision**: one frame, the tab's attached frame, child of `AuctionHouseFrame`, placed by R2's area, hidden by the
  library until the tab is selected. From the top left, with the settings pages' padding: the button "Scan fish prices"
  (`ns.CreateButton`, a click runs `Auction.Scan`, its state by `ns.UpdateScanButton`: enabled by `Auction.CanScan`, the
  reason on hover); a status line: "Scanning n/m" while a scan runs, "Auction house not answering" while stalled, else
  `Auction.WhyNot()` or nothing; then the price source line with the last scan time and the catch's counts (R6). It
  redraws on `AUCTION_STATE`, `PRICES_CHANGED` and `SETTINGS_CHANGED` while shown, and on `OnShow`. The window's title
  while the tab is selected is "OneKeyFishing" (the library's `header` argument).
- **Why**: FR-003; the quiz (laid out from the left like the settings pages); one redraw path for the events the button
  already followed.

## R6. The summary texts are shared, not copied

- **Decision**: `PriceSourceText()` and `CatchCountsText(counts)` move from `UI/Settings.lua` to `UI/Widgets.lua` as
  `ns.PriceSourceText()` and `ns.CatchCountsText()` (the counts from `Prices.CountSources` inside it); the "Auction
  prices" page and the panel both call them.
- **Why**: FR-003 asks for the summary "as the Auction prices page shows them"; one place keeps the two in step.
  `UI/Widgets.lua` loads before both files [Addon, TOC].

## R7. Shown or not, and back to Buy

- **Decision**: the tab shows while `settings.auctionTab` is on and `Prices.UsesAuctionator()` is false, checked on each
  opening and on `SETTINGS_CHANGED` / `PRICES_CHANGED` (Auctionator's failure turns it off mid-session [Addon]). Hidden
  by `LibAHTab:GetButton(id):Hide()`. When it must hide while selected, it stays until its panel hides (the player
  picks another tab or closes the window; the panel's `OnHide` applies the rule again). First planned: the addon calls
  `AuctionHouseFrame:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)` (VERIFY V120); rejected in the review of
  2026-12-09: that function runs `PanelTemplates_SetTab(self, tab)` for a mode with a tab (the client export,
  `Shared/Blizzard_AuctionHouseFrame.lua`), the R3 trap from addon code. LibAHTab itself calls it only with `{}`, a mode
  with no tab. V120 is withdrawn.
- **Why**: FR-001, FR-009, the spec's edge case; opening the settings closes the auction house, so a switch of the
  checkbox takes effect at the next opening (FR-006).

## R8. The page: the checkbox and the line

- **Decision**: on the "Auction prices" page, under the counts: the checkbox "Show the Fish tab on the auction house"
  (`settings.auctionTab`, `CreateSettingCheckbox`, `SETTINGS_CHANGED("auctionTab")`), disabled while
  `Prices.UsesAuctionator()` (keeps its value); under it the grey line "The scan stays in the statistics window, the
  minimap menu and /okf scan." while the checkbox is off and the prices are not from Auctionator. "Reset position"
  goes. `Sync` runs on `SETTINGS_CHANGED` of `auctionPrices`, `auctionatorPrices`, `auctionTab` and on
  `PRICES_CHANGED`, as in the first design.
- **Why**: FR-006, FR-007, FR-009.

## R9. Removed with the first design

- **Decision**: `UI/AuctionButton.lua` and `ns.AuctionButton`; `db.auctionButtonPos`, `settings.auctionButton`; the
  `hint` line and the title line of `ns.ShowReasonOnHover` (no other button sets a hint); the `hidden` argument of
  `ns.UpdateScanButton` (the panel's button is hidden with its panel); the drag stubs of `tests/wow.lua` that nothing
  else uses; the two `auction_scan_button*_test.lua` files. Kept: `ns.SetReason`'s branch that shows the tooltip of a
  resting pointer's button when a reason appears (`IsMouseMotionFocus`; it serves every scan button) and its test,
  moved to `ui/scan_buttons_test.lua`; `Frame:GetBottom` and the other stubs that other tests use.
- **Why**: no dead code (the definition of done); the saved keys were never released, so no migration.

## R10. Texts

- Out: "Show the scan button on the auction house", "Reset position", "Shift + drag to move".
- In: "Show the Fish tab on the auction house" (nine translations).
- Kept: "The scan stays in the statistics window, the minimap menu and /okf scan.", "Scan fish prices", "Scanning
  %d/%d", "Auction house not answering", the `Auction.WhyNot` texts, the page's source and count texts.
- The tab's name is the existing key `L["Fish"]` (the item kind, already in all languages); the title "OneKeyFishing"
  is the addon's name, not translated.
