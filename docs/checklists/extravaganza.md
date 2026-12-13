# Checklist: The Stranglethorn Fishing Extravaganza helper

**Feature**: the helper for the Sunday fishing contest in Stranglethorn Vale: the notices before and during the
contest (each once, with a chat link to the window), the Speckled Tastyfish counter with the pace under the indicator
and in the compact statistics, the loud toasts at 40 (with a map pin on Riggle Bassbait), for a rare contest fish and
for the win, the catch areas on the world map, the zone map and the minimap, the contest window ("Contest" and
"Guide"), the minimap menu's entry and tooltip line, `/okf event`, the "Extravaganza" settings page
([specs/025-fishing-extravaganza](../../specs/025-fishing-extravaganza/spec.md)).

**Closes**: SC-001 to SC-007, V107 to V115 ([verification](../../specs/025-fishing-extravaganza/verification.md)).

**Needs**: a contest Sunday (with the Saturday or Sunday morning before it for step 1); a character with Fishing
(225 or more advised) on the coast of Stranglethorn Vale, lures, four free bag slots; the calendar's weekly holidays
on, then off (step 2); a mob for a fight after the map (step 3); enough time to catch 40 Speckled Tastyfish (steps 7
and 9). A step that cannot be run (no rare fish, no win) is marked "skipped: why" and stays open.

## Setup

- [ ] `npm run install-addon` (or `npm run link` once), then **restart the game**: the update adds files to the TOC
  (`Contest/`, `GameData/Extravaganza.lua`, `UI/ContestMapLayer.lua`, `UI/ContestWindow.lua`,
  `UI/ContestSettings.lua`), which a `/reload` does not load.
- [ ] Log in on the fishing character. **Options → AddOns → OneKeyFishing → Extravaganza**: every row is ticked,
  "When" reads **On contest day**; the page is the last one, after **Import and export**.

## Steps

1. **Before the contest** (FR-001, FR-003 to FR-005, FR-018, SC-001; V108)
   - [ ] Saturday or Sunday morning: one notice "Stranglethorn Fishing Extravaganza in ..." with the true time left
     and an **[Extravaganza]** link in its chat line. ____
   - [ ] `/reload`: no second notice for the same threshold.
   - [ ] `/okf event` prints the status and opens the window on **Contest** with the countdown and the checklist.
   - [ ] The minimap menu has **Extravaganza: in ...** after **Best places**; the tooltip shows the line within a day
     of the start only.

2. **The calendar** (FR-002; V107)
   - [ ] With the calendar's weekly holidays shown: `/okf debug`, section "Contest": `calendar: listed`, and the
     contest line says `from calendar`. ____
   - [ ] With them hidden (and a game restart): `calendar: not listed`, `from clock`, the same start time.

3. **The world map** (FR-019 to FR-023, SC-005, SC-006; V113, V115)
   - [ ] From 13:00: the world map of Stranglethorn Vale shows soft coloured areas along the coast (green where the
     most Tastyfish were caught, then yellow, orange, red; paler ones from one player). Their look, size and opacity
     read well. ____
   - [ ] The zone map (the battlefield map, Shift+M) shows them too.
   - [ ] Open the world map, close it, start a fight with a mob: no "Interface action failed"; `/okf debug` lists no
     blocked action.

4. **The minimap** (FR-019, FR-022; V114, V115)
   - [ ] On the coast: the areas show on the minimap, inside its round edge, in the right places against the world
     map's.
   - [ ] The fishing pool icons and your arrow stay visible through the areas (they are fainter on the minimap).
   - [ ] Zoom the minimap in and out: the areas grow and shrink with it. With **Rotate minimap** on, turn around: they
     turn with the map.

5. **The start and the counter** (FR-006, FR-009 to FR-011, FR-025, SC-002; V108)
   - [ ] At 14:00: the start notice once.
   - [ ] In fishing mode on the coast: "Tastyfish 0/40" and the time left under the indicator and in the compact
     statistics. After 5 minutes of fishing and 3 Tastyfish: "~... to 40" with the time left; red when the pace will
     not make it.
   - [ ] Untick **Show the Tastyfish counter under the indicator**: the indicator's lines go at once, the compact
     view's stay. Tick it again.

6. **The first winner** (FR-006; V109)
   - [ ] When Riggle Bassbait yells the first winner: one red notice "The first winner is announced", with the
     warning sound when it is on. ____
   - [ ] `/okf debug` "Contest": `winners 1` or more on the character line; no count for his yell at the start.

7. **At 40** (FR-012, SC-003; V110)
   - [ ] The 40th Tastyfish: a green toast "40 Speckled Tastyfish: bring them to Riggle Bassbait", the rare sound (in
     fishing mode with the fishing sounds on), a map pin on Riggle with the minimap's arrow (the game asks first when
     a pin of your own is set). The counter turns green: "Bring them to Riggle".
   - [ ] Riggle Bassbait, Jang and Fishbot 5000 stand where the window's pins put them (the window's NPC rows).
     ____

8. **The chat link** (FR-015, FR-016, SC-004; V112)
   - [ ] Click **[Extravaganza]** in a notice's chat line: the window opens on **Contest**.
   - [ ] Close it and start a fight: no "Interface action failed"; `/okf debug` lists no blocked action.

9. **The win** (FR-013, FR-014; V111)
   - [ ] Turn in the 40 Tastyfish: a green toast "You are this week's Master Angler!" with the warning sound; the
     counter reads "Master Angler". ____
   - [ ] After the fight-free moment that follows: "Master Angler until <day, time>" in the compact statistics and
     in the window's progress; `/okf debug` shows `title until` set.
   - [ ] Optional: a rare contest fish caught gives a green toast with Fishbot 5000's reward and "Expires in 4 h".

10. **The end and the main switch** (FR-006, FR-024, SC-007; V108)
    - [ ] At 16:00: one notice "The schools are gone; Riggle Bassbait takes fish until 17:00".
    - [ ] Riggle takes the Tastyfish until 17:00; after 17:00 the window shows the next contest.
    - [ ] Untick **Extravaganza helper**: the counter, the areas, the minimap entry and the tooltip line go; the
      other rows grey out; `/okf event` still opens the window. Tick it again.

## Results

- Date: ____
- Client language: ____
- Build: ____
- Problems found: ____
