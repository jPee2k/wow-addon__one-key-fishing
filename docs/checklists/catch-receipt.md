# Checklist: the catch's value as a receipt

**Feature**: each catch keeps the value it had when it was caught, so **Value**, **Gold per hour**, **Luremaster
value** and the sums of **Top catches** no longer move with the auction house; a catch made without a fresh auction
price takes the first fresh one once, within 7 days; the catches made before the update are valued once
([specs/035-catch-receipt](../../specs/035-catch-receipt/spec.md)).

**Closes**: SC-001 to SC-003, V96, V97, V98 ([verification](../../specs/035-catch-receipt/verification.md)).

**Needs**: a character with a catch history from 1.8.3, an auction house, about 30 minutes; for step 4 Auctionator;
for step 6 a second character of the account; step 7 only when a hidden item is caught.

## Setup

- [ ] **Before the update**, on 1.8.3: open the statistics window and note the **All time** Value: not noted (the
  author had already played the branch through `npm run link`, so the snapshot ran on 2026-12-02)
- [x] `npm run install-addon` (or `npm run link` once), then **restart the game** (a file was added to the TOC: a
  `/reload` does not load it).
- [x] Log in. Keep `/okf debug` at hand: its **Catch value** section is read after each step.

## Steps

1. **The snapshot of the old catches** (SC-003, V98)
   - [x] A few seconds after the login `/okf debug` says `snapshot: done <date>` and has no `waiting for item data`
     line (if it has one, note the items and look again after a minute: the line shrinks as their data comes).
     Pasted: `snapshot: done 2026-12-02 19:10` (Drog-Earthshaker), `19:04` (Ave-Forged), no item waiting
   - [ ] The **All time** Value equals the value noted before the update (at that day's prices). Noted: not
     compared (no value noted); the saved sum 148g 42s 81c read 148g 44s 43c after the login, the difference
     being one open catch closed at the login (2 pieces at 279 then 360)
   - [x] Scan the auction house (or let Auctionator scan): the All time Value of the old catches does not move.
     Noted: a full Auctionator scan, 148g 44s 43c before and after
2. **A closed catch** (SC-001)
   - [x] Right after a scan, catch a fish that has an auction price: Value goes up by that price; the report says
     `open: none`. Noted: Raw Rockscale Cod 7c and a Luremaster Raw Spotted Yellowtail 59c: Session 66c, Luremaster
     value 59c, All time +66c, no new group
   - [x] Scan again a while later (a different price, if the market moved): Value does not move. Noted: seen with
     the scans of step 3 (closed catches unchanged)
3. **An open catch, the addon's scan** (SC-002)
   - [x] With auction prices on, catch an item whose price is older than a day, or one never scanned: the report
     shows `open: 1 groups, ...`; the tooltip of the **Value** row has the line "Waiting for a fresh auction price
     (up to 7 days): N". Noted: Ave-Forged, Auctionator off, own price of 2026-11-26: Sickly Looking Fish
     recorded at 7c, `open: 1 groups, 1 pieces`, the tooltip line with 1
   - [x] Press the addon's scan at the auction house: Value changes once to the fresh price, the report says `open:
     none`, the tooltip line is gone. Noted: 7c to 1c (the item's row 22c to 16c), `open: none`, the line gone
   - [x] A second scan changes nothing. Noted: All time 43s 75c, the row 16c, `open: none`; switching
     Auctionator's prices back on left the All time Value at 60s 43c
4. **An open catch, Auctionator** (V97)
   - [ ] With Auctionator's prices in use, for an item with an old Auctionator price:
     `/dump Auctionator.API.v1.GetAuctionAgeByItemID("OneKeyFishing", <itemID>)` gives 2 or more (days). Noted: ____
   - [ ] Catch the item: the report shows an open group. Search the item in Auctionator: the `/dump` now gives 0
     (1 when this session began before midnight), Value changes once, the group is gone. Noted: ____
   - [ ] If you play past midnight: search an item in Auctionator after midnight without a `/reload` and note what
     the `/dump` gives (expected: 1). A catch of that item right then is closed at once (`open: none`). Noted: ____
5. **Few lots**
   - [ ] Catch an item that is on sale in few lots (fewer than 5 pieces or 3 offers), then scan: the group stays
     open, Value stays at the vendor price. Noted: ____
6. **Another character**
   - [ ] With an open catch on the fisher, log in on another character and scan there. Log the fisher in: a few
     seconds later the catch is re-priced (the report: `open: none`). Noted: ____
7. **An unknown item** (V96; only when a hidden item is caught for the first time)
   - [ ] Right after the catch the report says `of them unknown items: 1`; a moment later the line is gone and Value
     holds the item's price. Noted: ____
8. **Resets**
   - [ ] **Reset session**: the Session Value is 0, the All time Value stays. Noted: ____
   - [ ] On a test character, **Reset all**: every Value is 0 and the report says `open: none`. Noted: ____
9. **Top catches and a second language**
   - [x] On a character with few caught items, the Top catches sums add up to the All time Value. Noted: Ave-Forged,
     eight rows, 60s 43c
   - [x] Switch the interface language (German or Ukrainian): the two new tooltip lines of **Value** are translated
     and fit. Noted: Ukrainian, both lines translated and inside the tooltip

## Results

- Date: 2026-12-03 Client language: enUS (interface ukUA) Build: 71139.
- Passed: steps 1 (the snapshot, seen on two characters; the value before the update not noted), 2, 3 and 9; step 4
  in part (an open catch at an Auctionator age of 2 took the scan's price once at the login; every age 0 after a
  full scan). Not run, left to the tests: the rest of step 4 (past midnight), 5 (no item on few lots came on the
  line: the one marked, Old Teamster's Skull, is junk and closed at once), 6, 7 (no hidden item) and 8.
- V98 confirmed, V97 confirmed in part (the age past midnight accepted), V96 accepted.
- Problems found: none.
