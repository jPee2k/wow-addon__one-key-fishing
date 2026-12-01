# In-game checklist: the Luremaster talent

**Feature**: the Luremaster talent's extra fish kept out of the shared numbers, the "With Luremaster" button with its
menu, the talent tag and its tooltip line, the statistics rows, the notice without a lure and its setting, the
`/okf debug` section, the camp bonus count under the Hut with a lure (`specs/028-luremaster`).
**Closes**: no `VERIFY` marker (every call was measured in the spike, [luremaster.md](luremaster.md); the sort, the
recording, the checks, the views and the statistics are covered by the tests, the spike's 667 catches replayed). The
three accepted assumptions (A1 the Rack, A2 rank 2, A3 pools) stay accepted; a step below notes them when seen. This
checklist is the look and the behaviour in game.
**Needs**: a character with Luremaster rank 1 and Fishing 300; Bright Baubles; a Fishing Hut and a campfire; the
water at Lake Elune'ara (Moonglade) or any old zone with fish of your skill; about 45 minutes.

## Setup

1. Install the build (`npm run install-addon`), or link the working folder once (`npm run link`). **Three new files in
   the TOC**: restart the game, a `/reload` is not enough.
2. Log in on the character with the talent. The OKFSpike addon is no longer needed: delete
   `Interface\AddOns\OKFSpike\` if it is still there.

## Steps

### The rank and the debug section

1. [ ] `/okf debug`: the "Luremaster" section reads `rank: 1 (source traits)`, `pole enchant: none` (or a lure),
   `setting luremasterWarning: true`, and `talent part (own): none` before any catch with a lure (FR-001, FR-021).

### The notice

2. [ ] Put every lure in the bank (or sell the stack you can spare), enter fishing mode and cast once: one gold notice
   "Luremaster works only with a lure on the pole, and there is none in your bags." Cast again: no second notice.
   Leave and enter again, cast: the notice once more (FR-020).
3. [ ] With Bright Baubles in the bags: no notice (the key applies one). With "Warn when Luremaster has no lure" off on
   the Features page: no notice. Turn it back on.

### Fishing with a lure

4. [ ] Fish 20 catches with Bright Baubles at the water. Whenever a catch brings two fish of the water or "Raw Redgill
   x2", open `/okf debug`: the last catches show `talent` on that slot (or `base 1, talent 1` for the x2), the first
   slot `base` (FR-005 to FR-007).
5. [ ] The statistics window: "Luremaster extra fish" and "Luremaster value" appear after the first proc (a procs row
   was dropped after the check of 2026-11-29), with the session, zone and total columns filled; hover each label for
   its explanation; the Catches and the items keep every fish. Top catches lists 6 items while both the camp bonus
   and the Luremaster rows show, 8 otherwise (since spec 031): the window must not run off the screen (FR-019).

### The button, the tag and the tooltip

6. [ ] "What can be caught here": a button "Luremaster: Off" after "Source", like the other filters. Its tooltip
   says what it does. Click it: "Off" and "Rank 1 (yours)" (no Rank 2 without rank 2 data)
   (FR-016).
7. [ ] Choose "Rank 1 (yours)": the button reads "Luremaster: Rank 1", the chances of the water's fish rise a little (Raw Mithril
   Head Trout and the like), Raw Redgill's "Per catch" rises above 1. Choose "Off": the numbers come back (FR-017).
8. [ ] A row of a fish that came as a second slot carries the talent's icon left of the name's end (a camp tag, when
   there is one, stays at the very end; the name is cut a little earlier, not overlapped); its tooltip has the line
   "Without Luremaster: X%, with rank 1: Y%" once. A row of Raw Redgill (merges only) has no talent icon (FR-018).
9. [ ] The catalog: the same button after "Source", the same tag on the list's rows and the same line in their
   tooltips; hovering the item in your bags shows the line under "Caught in:" too.
10. [ ] The best places: the button in a row of its own under the Camp bonus button, the column headers and the list
   below it without overlap; with Rank 1 chosen, the water's zone shows a higher gold per hour.

### The Hut with a lure

11. [ ] Place the Fishing Hut by a campfire and fish 30 catches with Bright Baubles. The statistics' "Bonus catches"
   rises only for catches that brought a Bloated fish, ore, a herb, cloth, a recipe and the like, not for a second
   fish of the lake. Note the counts: bonus catches ____, Luremaster extra fish ____ (SC-003).
12. [ ] Optional (A1): the same with a Fishing Rack instead of the Hut; note any second slot of the Rack that is a fish
   of the lake or a potion (it would count as the talent's): ____

### The languages

13. [ ] Switch the addon to German (Settings, Language), `/reload`: the button reads "Meister der Köder: Aus" and the
   first row still fits the window (Skill, Source and it); the statistics rows and the notice are German and fit
   their space. Spanish has the longest text ("Maestro de los cebos: rango 1"): the same check. Back to your
   language.

## Results

- Date: 2026-11-29 (every step; step 12, the Fishing Rack, at Stranglethorn's coast after the others)
- Client language: enUS, the addon in Ukrainian, German and Spanish
- Build: `028-luremaster` (after the code review, commit e29af89, and the fixes below), game 1.60.1.71139, Luremaster
  rank 2 (bought during the session)
- Results: the notice and its setting as written (steps 2, 3); the sort right in every case seen: a merge as
  `base 1, talent 1`, a second fish as `talent`, a container as the base (step 4); rank 2 offered once its data
  existed, 34 extra pieces in 60 catches, about one catch in two (A2 confirmed); under the Hut with a lure 91 casts
  gave 1 bonus catch and 33 Luremaster procs (step 11); the best places' Azshara rose from 18g 99s to 22g 12s with
  Rank 2, Moonglade (rank 1 data only) stayed (step 10); under the Rack with a lure (about 190 catches, open water
  and pools) the Rack's extras were Bloated fish, sorted to the camp, and the pools' trunks and Rumsey Rum came as the
  talent's second roll of the pool's loot (step 12, A1 holds).
- Problems found and fixed in the session: the statistics' Luremaster labels were cut in Ukrainian (the labels'
  column widened by 30 px; the German "extra fish" label shortened); the talent's extras were added
  to a whole zone as measured at one rich spot (Darkclaw Lobster in Azshara 8 % to 23 %): they now follow the item's
  base before the filters (8.2 % to 11 % in game after the fix). After the session: the statistics' procs row was
  dropped (it read the same as the extra fish; Top catches lists 6), the Ukrainian "extra fish" label was reworded
  ("additional" for "spare"); a lure whose use was cut short (leaving the mode, a fight, a death) was judged later and
  skipped for the session ("Cannot apply ..." as the mode started), fixed. Found, not of this feature: the weapons
  are not restored after a death in fishing mode (`docs/fishing-mode-combat-research.md`, spec 033).
