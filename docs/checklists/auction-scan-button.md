# Checklist: The scan button on the auction house

**Feature**: the **Scan fish prices** button above the auction house window can be hidden from the **Auction prices**
settings page (the other scan routes stay) and moved by Shift + drag; its place is kept for the account, relative to
the auction house window, and **Reset position** puts it back; with Auctionator's prices both controls rest
([specs/038-auction-scan-button](../../specs/038-auction-scan-button/spec.md)).

**Closes**: SC-001 to SC-005, V116, V117 ([verification](../../specs/038-auction-scan-button/verification.md)).

**Needs**: one character at an auction house, a second character of the account, Auctionator (enabled for the
character, for step 7), about 15 minutes.

## Setup

- [ ] `npm run install-addon` (or `npm run link` once), then `/reload` (no file was added to the TOC).
- [ ] Log in on the first character and go to an auction house.

## Steps

1. **The default** (FR-001, FR-008)
   - [ ] Open the auction house: **Scan fish prices** sits above the window's top right corner, as in 1.9.0.
   - [ ] Hover it: the tooltip has a grey line **Shift + drag to move** (and, while a scan cannot start, the reason
     above it).

2. **Hide and show** (User Story 1, FR-002, FR-003, FR-004)
   - [ ] With the auction house open, `/okf` → settings → **Auction prices**: **Show the scan button on the auction
     house** is ticked. (Opening the settings closes the auction house: reopen it after each change below.)
   - [ ] Untick it: the grey line **The scan stays in the statistics window, the minimap menu and /okf scan.** appears.
     Reopen the auction house: no button. The statistics window's **Scan auction prices** and the minimap menu's
     entry still scan.
   - [ ] Tick it again: the line goes; the button is back at the next opening.

3. **The Shift drag** (User Story 2, FR-005, SC-003; V116)
   - [ ] Drag the button without Shift: it does not move.
   - [ ] Hold Shift, press on the button and drag it to the window's left side; release: it stays there, and **no scan
     starts**. The button is not left looking pressed. ____ (did a scan start? did it stay pressed? did its tooltip
     stay up and move with it during the drag? only noted)
   - [ ] Click it once without Shift: the scan starts at the first click. Click again while moving the mouse a little
     during the press: it still scans (wait for the scan to end first).
   - [ ] Shift-drag it onto the item list and release: it stays in front of the list and can be clicked and dragged
     back.
   - [ ] Shift + click without moving: nothing happens.
   - [ ] Hold Shift, press on the button, let Shift go, then move the mouse: it still moves; release: no scan.
   - [ ] Shift-drag it; while the left button is held, let Shift go and click the right button; release the left
     button: no scan starts.
   - [ ] During a scan (the button disabled, "Scanning n/m"): hover it, the tooltip has no Shift line; try a Shift
     drag. ____ (did it move? only noted: the addon does not promise it)

4. **The place is kept** (FR-006, SC-002)
   - [ ] Close and reopen the auction house: the button is where you left it.
   - [ ] `/reload`, reopen: the same place.
   - [ ] Log in the second character, open an auction house: the same place.

5. **Reset position** (FR-007)
   - [ ] **Auction prices** → **Reset position**; reopen the auction house: the button is back above the top right
     corner.

6. **On the screen** (FR-006; V117)
   - [ ] Shift-drag the button to a screen edge (as far as it goes), then make the UI smaller or the window narrower
     (`Esc` → Options → Graphics → resolution or UI scale). Reopen the auction house: the button is fully on the screen.
     ____ (where was it?)
   - [ ] Put the scale back and press **Reset position**.

7. **Auctionator** (User Story 3, FR-009, SC-005)
   - [ ] With **Take prices from Auctionator** on: the button is not on the auction house; on the **Auction prices**
     page **Show the scan button on the auction house** and **Reset position** are grey and the checkbox keeps its
     tick.
   - [ ] Turn **Take prices from Auctionator** off: both become active at once; the button shows at the next opening.

## Results

- Date: ____
- Client language: ____
- Build: ____
- Problems: ____
