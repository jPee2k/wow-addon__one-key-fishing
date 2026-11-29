# Checklist: the tech-debt batch of 1.8.1

**Feature**: the statistics window lays its table out from the shown rows and its bottom row from the scan button; the
"Auction prices" settings page follows the catches and names an Auctionator it cannot use
([specs/031-tech-debt-batch](../../specs/031-tech-debt-batch/spec.md)).

**Closes**: SC-001 and SC-002 in game (the layout the tests prove with stubs), FR-006 to FR-009 on the page, and V84,
V85 ([verification](../../specs/031-tech-debt-batch/verification.md)); every other rule is proven by the tests
([quickstart](../../specs/031-tech-debt-batch/quickstart.md)).

**Needs**: a character without camp bonus casts and Luremaster procs in its statistics (or `Reset all`), a character
with both, Auctionator installed, water, about 15 minutes.

## Setup

- [ ] `npm run install-addon` (or `npm run link` once), then restart the game: no file was added to the TOC, but the
  locale files changed (`/reload` is enough; a restart is safer).
- [ ] The chat commands (each at most 255 characters, counted):

```
C1  /run OKFR=Auctionator.API.v1.RegisterForDBUpdate Auctionator.API.v1.RegisterForDBUpdate=nil
C2  /run Auctionator.API.v1.RegisterForDBUpdate=OKFR
```

## The statistics window

1. [x] On the character without camp bonus casts and procs, `/okf stats`. Expected: the rows of Results and Money
   follow each other with no empty row; Top catches lists up to 8 items; Zones under them; nothing overlaps the
   buttons (FR-001, FR-002, SC-001).
2. [x] On the character with camp bonus casts and Luremaster procs, the same. Expected: the camp rows after Catches per
   hour, the Luremaster rows where they were in 1.8.0, Top catches 6 items, Zones in its place (FR-001).
3. [x] Drag the window somewhere, then turn "Take prices from Auctionator" off and on in the settings while it stays
   open (Options, AddOns, OneKeyFishing, Auction prices). Expected: the title and the table do not jump; in a
   language where "Scan auction prices" sits on a row of its own, the window only grows or shrinks at the bottom,
   and with Auctionator's prices no empty strip stays under the buttons (FR-004, SC-002). The window stays where it
   was dropped (V84). Language: ____
4. [ ] skipped: in Ukrainian "Scan auction prices" does not wrap, so there is no row to go; the tests cover the case (`tests/ui/stats_buttons_test.lua`). With Auctionator's prices in use, `/okf catalog`, then the Statistics tab. Expected: no empty strip under the
   buttons on either tab (FR-004).

## The "Auction prices" page

5. [ ] skipped: the fish caught was already among the counted items (the counts are per item, not per piece), so the line could not change; the tests cover it (`tests/ui/auction_page_test.lua`). The fishing key works with the settings panel open. Open the page and leave it open beside the water (the settings panel stays open while you fish). Catch a fish.
   Expected: within a second the counts line counts it, without leaving the page (FR-006). If the open panel keeps
   the fishing key from working, mark the step "skipped: the panel takes the key".
6. [ ] skipped for the same reason as step 5; the reopen (V85) was checked through step 8. Leave the "Auction prices" page selected and close the settings. Catch a fish, then open the settings again
   (they open on that page). Expected: the counts line counts the new fish at once (V85).
7. [x] The page reads "Use auction prices for catch value" (in the interface language) and keeps its tick from 1.8.0
   (FR-008).
8. [x] Close the settings, run C1, open the page again. Expected: the note under "Take prices from Auctionator" reads
   "This version of Auctionator is not supported." and the switch is grey; `/okf debug` shows `Auctionator:
   unsupported;` on its Auctionator line (FR-009). Run C2, `/reload`: the note is gone, `Auctionator: ready;`.
9. [ ] skipped: done the other way round (see the results), "not installed" is the 1.4.0 text and the tests cover it. Disable Auctionator for the character and log in again. Expected: "Auctionator is not installed." and
   `Auctionator: missing;` in `/okf debug`.

## Results

- Date: 2026-11-29
- Client language and interface language: enUS client, Ukrainian interface
- Build: 1.60.1 (71139), the working tree of `031-tech-debt-batch`
- Problems: none of this spec. Step 3: opening the Settings panel closes the statistics window (as before), so the
  window was reopened after the switch; the scan button fits beside the others in Ukrainian. Step 9 was done the other
  way round: auction prices off, the Auctionator switch grey without a note, the source line "Auction prices are off",
  every catch at its vendor price. Found on the way, not of this spec: one account's saved data carried
  `schema = 2` from a reverted test build of spec 015 (the "saved data comes from a newer version" line at every
  login); set back to 1 by `/run`.
