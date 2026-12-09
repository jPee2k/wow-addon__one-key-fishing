# Checklist: The Fish tab on the auction house

**Feature**: the auction scan moves into a **Fish** tab at the end of the auction house's tab row, made with
LibAHTab: its panel holds **Scan fish prices**, the scan's status, the price source with the last scan's time and the
counts of the own catches; the auction house still opens on **Buy**; **Show the Fish tab on the auction house** on the
**Auction prices** settings page removes it (the other scan routes stay); with Auctionator's prices there is no tab
([specs/038-auction-scan-button](../../specs/038-auction-scan-button/spec.md)). It replaces the first design's movable
button, whose checks (V116, V117) are withdrawn.

**Closes**: SC-001 to SC-005, V118, V119 (V120 is withdrawn: the call it checked is gone) ([verification](../../specs/038-auction-scan-button/verification.md)).

**Needs**: one character at an auction house, items to sell, Auctionator (enabled for the character, for steps 1 and
6), a mob nearby for a fight, about 20 minutes.

## Setup

- [ ] `npm run install-addon` (or `npm run link` once), then **restart the game**: the update adds files to the TOC
  (`Libs/`, `UI/AuctionTab.lua`), which a `/reload` does not load.
- [ ] Log in and go to an auction house. **Take prices from Auctionator** is off on the **Auction prices** page (so
  the tab is wanted), Auctionator itself enabled.

## Steps

1. **The tab's place** (FR-001, FR-004, SC-001; V118)
   - [ ] Open the auction house: it shows **Buy**; nothing sits above the window's top right corner any more.
   - [ ] The tab row reads Buy, Sell, Auctions, then Auctionator's tabs, then **Fish** last, in the same look and on
     the same line. ____ (the row as you see it)
   - [ ] `/run print(#AuctionHouseFrame.Tabs)` prints `3`: the addon added nothing to the game's own tabs.
   - [ ] Optional, without Auctionator (disable it, restart): **Fish** comes right after **Auctions**.

2. **The panel** (FR-002, FR-003; V119)
   - [ ] Click **Fish**: the game's list and search are gone, the window's title reads **OneKeyFishing**, and the panel
     shows from the top left: **Scan fish prices**, a status line (empty, or why a scan cannot start), the price
     source with the last scan's time, the counts of your catches by price source.
   - [ ] Click **Buy**: the game's view is back and the panel gone. Click **Fish**, then **Sell**, then **Auctions**:
     each shows its own view, never the panel beside it.

3. **A scan from the panel** (FR-003)
   - [ ] On **Fish**, press **Scan fish prices**: the status reads **Scanning n/m** and counts up; the button is grey
     while it runs.
   - [ ] Switch to **Buy** during the scan and back to **Fish**: the scan went on, the panel shows its progress.
   - [ ] At the end: the status line empties (or gives the reason), the source line shows the new scan time.

4. **No taint** (SC-005; V119)
   - [ ] With **Fish** selected, close the auction house and open it again: it shows **Buy**, not the panel.
   - [ ] Open the bags, put an item up for sale on **Sell** and post it; cancel it on **Auctions** if you like.
   - [ ] Leave the auction house, open the bags and fight the mob: no "Interface action failed because of an AddOn",
     and `/okf debug` shows nothing new under "Errors and blocked actions". ____ (anything blocked?)
   - [ ] `/okf debug`, section "Auction scan": the line `auction tab: on, made`.

5. **The checkbox** (User Story 2, FR-005 to FR-008, SC-003)
   - [ ] `/okf` → settings → **Auction prices**: **Show the Fish tab on the auction house** is ticked. (Opening the
     settings closes the auction house: reopen it after each change below.)
   - [ ] Untick it: the grey line **The scan stays in the statistics window, the minimap menu and /okf scan.**
     appears. Reopen the auction house: no **Fish** tab, the other tabs where they were. The statistics window's
     **Scan auction prices** and the minimap menu's entry still scan.
   - [ ] Tick it again: the line goes; the tab is back at the next opening, again last.

6. **Auctionator** (User Story 3, FR-009, SC-004)
   - [ ] Turn **Take prices from Auctionator** on: the **Show the Fish tab on the auction house** checkbox turns grey
     and keeps its tick. Open the auction house: no **Fish** tab.
   - [ ] Turn **Take prices from Auctionator** off: the checkbox is active at once; at the next opening the tab is
     back.
   - [ ] Optional: with **Fish** selected, `/run OneKeyFishingDB.settings.auctionTab=false`: the tab and its panel
     stay. Click **Buy**: the **Fish** tab is gone, the view is Buy's, nothing blocked.
     `/run OneKeyFishingDB.settings.auctionTab=true`, close and reopen the auction house: the tab is back.

## Results

- Date: ____
- Client language: ____
- Build: ____
- Problems: ____
