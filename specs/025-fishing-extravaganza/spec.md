# Feature Specification: The Stranglethorn Fishing Extravaganza Helper

**Feature Branch**: `025-fishing-extravaganza` (off `develop`)

**Created**: 2026-12-09

**Status**: Draft

**Input**: The ROADMAP item "A helper for the Stranglethorn Fishing Extravaganza", reserved as spec 025 since
2026-11-23. Every decision comes from the author's two quizzes: section 11 of
[extravaganza-research.md](../../docs/research/extravaganza-research.md) (2026-11-23), as changed by sections 13, 15,
16 and 17 (2026-12-09); the facts are in its sections 1 to 7, 12 and 14. The option to hide the auction house scan
button, agreed in the same quiz, is spec 038, not this one.

## What is known

- **The contest**: every Sunday 14:00-16:00 realm time (the game's holiday 301, a weekly holiday). Schools of
  Tastyfish appear along the Stranglethorn coast, never inside Booty Bay; only they give Speckled Tastyfish. The first
  250 players of each game mode who bring 40 Speckled Tastyfish to Riggle Bassbait in Booty Bay win the Arcanite
  Fishing Pole, an Extravagant Extravaganza Coin and the title "Master Angler" for 6 days 12 hours. Riggle accepts
  fish for one more hour after the end (Classic; not yet seen in Forever). Since Blizzard's hotfix of 2026-12-03 the
  schools stay until 16:00 after the winners. Speckled Tastyfish and the rare contest fish vanish from the bags 4 hours
  after the catch.
- **Rare contest fish**: Brownell's Blue Striped Racer, Keefer's Angelfish and Dezian Queenfish (each traded to
  Fishbot 5000 for a fishing reward: Nat Pagle's Extreme Anglin' Boots, the Lucky Fishing Hat, High Test Eternium
  Fishing Line), and Rockhide Strongfish (a mace, no trade). Jang sells five prizes for one coin each and coin bags for
  1, 5 and 10 Tastyfish.
- **What the addon can tell**: the realm's date and time; the contest in the game's calendar (only when the player has
  weekly holidays on there); Riggle's yells by his NPC ID (their texts are not in the client's data, so a yell's
  meaning is told by timing: during the contest a yell of Riggle is a winner); the player's own turn-in of the Master
  Angler quest and the title; the bags' Tastyfish. It cannot tell another player's win, the number of winners, nor
  where or how often a school appears.
- **What the addon already has**: the catch database with every player's catches by place (Speckled Tastyfish in 17
  cells of Stranglethorn Vale, about 1500 in the bundled data), the catalog's place lists with pins, the fishing mode
  indicator with the session timer, the compact statistics view (spec 036), three kinds of toasts with their sounds and
  the Notifications page (spec 034), the map pin with the minimap's arrow, the minimap button with its menu and tooltip.
- **The harvest's input** keeps each player's own point per place: on Stranglethorn Vale 106 player places are at least
  half Speckled Tastyfish, i.e. where a player fished the schools.

## Decisions of the author

From section 11 (2026-11-23) as changed by sections 13, 15, 16 and 17 (2026-12-09) of the research:

- **Schedule** from the realm clock, whatever the player's clock shows; the calendar only corrects the time when it
  lists the contest. Countdowns read "in 30 min"; times are shown as the player's game clock shows them (realm or
  local, 12 or 24 hours).
- **Notices before the start** at 1 day, 1 hour, 30 and 5 minutes; **during the contest** the start, the first winner
  announced, the end. Each is a toast and a chat line.
- **Loud toasts** for 40 Tastyfish, a rare contest fish and the player's own win.
- **The pin on Riggle** at 40 Tastyfish, set by itself once per contest.
- **The counter with pace** in the indicator (two lines), the compact view and the window.
- **A window of its own** with the tabs "Contest" and "Guide", opened only by hand.
- **The contest map**: soft areas along the coast in four colours on the world map, the zone map and the minimap.
- **A settings page "Extravaganza"** with a main switch.
- No summary after a contest, no history of contests, no advice to change layers.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Know when the contest is and be told in time (Priority: P1)

A player who fishes wants to know when the next contest starts without looking it up, and to be reminded before it
starts and told when it starts and ends, wherever they are.

**Why this priority**: Missing the contest is the most common failure; every other part helps only a player who
shows up. It works on its own: the schedule and the notices need nothing else of this spec.

**Independent Test**: With the clock set to Saturday 14:30 realm time, log in: one notice "Extravaganza in 23 h 30
min" comes; at Sunday 13:00, 13:30 and 13:55 the next notices come; at 14:00 the start notice; at 16:00 the end notice.

**Acceptance Scenarios**:

1. **Given** a character who knows Fishing and the helper on, **When** the realm clock reaches 1 day, 1 hour, 30
   minutes and 5 minutes before Sunday 14:00, **Then** at each a toast and a chat line say how long until the start;
   the 5 minute one plays the warning sound (by its own switch).
2. **Given** a notice already shown on one character, **When** the player reloads or logs in another character of the
   account, **Then** that notice does not come again.
3. **Given** the player logs in on Sunday at 11:00 (after the 1 day threshold, before the 1 hour one), **When** the
   world loads, **Then** one notice "in 3 h" comes, the 1 day one is not caught up, and the 1 hour one comes at 13:00.
4. **Given** the contest starts, **When** the clock reaches 14:00, **Then** a start notice comes; **When** it reaches
   16:00, **Then** an end notice says the schools are gone and Riggle takes fish for one more hour.
5. **Given** the player is in a dungeon, raid, battleground or a fight when a notice is due, **When** they come out,
   **Then** the notice comes with its time brought up to date, or not at all if it no longer applies (the contest it
   announces has started or ended).
6. **Given** a character who does not know Fishing, **When** a notice is due, **Then** nothing comes on that character.
7. **Given** the game's calendar lists the contest at another time, **When** the schedule is computed, **Then** the
   calendar's time is used; **Given** the calendar lists no contest, **Then** the realm clock's Sunday 14:00-16:00
   stands.

---

### User Story 2 - Count to 40 and know when to go to Riggle (Priority: P1)

During the contest the player sees how many Speckled Tastyfish they hold, how long until 40 at their pace and how long
the contest has left, is told loudly at 40, and finds Riggle with a pin.

**Why this priority**: Reaching 40 and turning in first is the contest's goal; the counter and the pin are what the
player looks at while fishing.

**Independent Test**: In fishing mode on the Stranglethorn coast during the contest, catch Tastyfish: the indicator
shows "Tastyfish 3/40" and, after 5 minutes, "~0:40 to 40 · 1:30"; at 40 a loud toast comes and the minimap's arrow
points to Riggle.

**Acceptance Scenarios**:

1. **Given** the contest is on and the player is in Stranglethorn Vale in fishing mode, **When** they look at the
   indicator, **Then** two lines under it read "Tastyfish N/40" and "M:SS left" (time to 16:00); with the session timer
   off the counter takes its line.
2. **Given** the player holds 3 or more Tastyfish and has fished 5 minutes in this contest, **When** the indicator
   updates (each second), **Then** the second line reads "~H:MM to 40 · H:MM", the forecast in red when it falls after
   16:00.
3. **Given** the bags reach 40 Tastyfish, **When** the count changes, **Then** a loud toast says to bring them to
   Riggle, the rare loot sound plays (in fishing mode with the fishing sounds on), the second line reads "Bring them to
   Riggle", and, the first time in this contest, a map pin is set on Riggle (also over the player's own pin, where the
   game asks to replace it).
4. **Given** the player removed the pin, **When** the count reaches 40 again, **Then** no pin is set again; the window
   still sets it on a click.
5. **Given** the player holds more than 40, **Then** the first line reads "Tastyfish 45/40".
6. **Given** the player turned in the Master Angler quest, **Then** for the rest of the contest the indicator and the
   compact view show "Master Angler" instead of the counter.
7. **Given** the player leaves Stranglethorn Vale or the contest ends, **Then** the counter leaves the indicator and the
   compact view (the window keeps it).

---

### User Story 3 - Know where to fish: the contest map (Priority: P2)

The player opens the map of Stranglethorn Vale (or looks at the minimap) and sees soft coloured patches along the
coast: green where players of the addon caught the most Speckled Tastyfish in the contest, red where they caught few.

**Why this priority**: The schools appear only along the coast and nobody publishes where; the addon's own data
answers "fish here". It needs the contest's data, not the notices.

**Independent Test**: On contest day open the world map on Stranglethorn Vale: patches show along the coast in four
colours; the minimap shows the patches near the player; the continent map shows none.

**Acceptance Scenarios**:

1. **Given** the areas on and "When" set to "On contest day", **When** the realm time is Sunday 13:00-16:00, **Then**
   the world map on Stranglethorn Vale, the zone map and the minimap (in Stranglethorn Vale) show the areas; outside
   that time they show none.
2. **Given** "When" set to "Always", **Then** the areas show at any time.
3. **Given** the data, **Then** each small square of the coast where Tastyfish were caught in the contest is a soft
   patch coloured by its Tastyfish against the best square: green 75 % or more, yellow 50-75 %, orange 25-50 %, red
   under 25 %; a square whose Tastyfish come from a single player is paler; neighbouring patches run together.
4. **Given** the player hovers or clicks an area, **Then** nothing happens (no tooltip); the setting's tooltip holds the
   legend.
5. **Given** the player opened the world map with the areas on, **When** a fight starts, **Then** the map and the game
   work as without the addon (no blocked action).
6. **Given** the minimap rotates or zooms, **Then** the areas follow it and stay inside its round edge.

---

### User Story 4 - The contest window: status, checklist, places, guide (Priority: P2)

The player opens the contest window from the minimap menu, `/okf event` or the link in a contest notice's chat line
and sees, on "Contest",
the status and countdown, their progress, a checklist with advice, and where to fish; on "Guide", how the contest works
and how to prepare.

**Why this priority**: It gathers everything in one place and teaches a new player the contest; the notices and the
counter already work without it.

**Independent Test**: Type `/okf event`: the window opens on "Contest" and a chat line gives the countdown (or the
count); switch to "Guide": the rules, the advice, the rewards and the NPCs are listed.

**Acceptance Scenarios**:

1. **Given** no contest running, **When** the window opens, **Then** "Contest" shows the next start (day and time as
   the player's clock shows it) and the countdown; during the contest it shows "on, 1:12 left"; in the turn-in hour
   "Riggle takes fish until 17:00".
2. **Given** the "Contest" tab, **Then** its progress shows the Tastyfish with pace (as the indicator), the rare contest
   fish in the bags, the winners heard on the player's layer, and "Master Angler until <date, time>" while the title
   lasts.
3. **Given** the checklist, **Then** each line is checked against the character, and a failed line shows a short advice:
   Fishing skill against the skill the catch database shows for Tastyfish (225 advised against escapes), a fishing pole
   in the bags or worn, a lure, at least 4 free bag slots.
4. **Given** "Where to fish", **Then** the catalog's places for Speckled Tastyfish (subzones and spots) are listed by the
   colour of each place's best square on the contest map (green first), then by the Tastyfish summed over the place,
   each with that colour and a pin on a click; rows
   for Riggle Bassbait, Jang and Fishbot 5000 set a pin on a click.
5. **Given** the "Guide" tab, **Then** it explains the rules (40 Tastyfish to Riggle, the first 250 per game mode, the
   schools along the coast 14:00-16:00 realm time, the turn-in hour, the 4 hour expiry), the preparation (Fishing 225, a
   lure, the Hearthstone set to Booty Bay, free bag slots, the coast's monsters and PvP on a PvP game mode), the rare
   fish and Fishbot's rewards, the coin and Jang's prizes and coin bags (item icons with their tooltips), and where the
   NPCs stand.
6. **Given** the window, **Then** it opens only by hand: the minimap menu's "Extravaganza" entry (with the countdown:
   "Extravaganza: in 2 d 5 h", "Extravaganza: on, 1:12 left"), `/okf event`, or a click on the link at the end of a
   contest notice's chat line (the toasts take no mouse, spec 034); it never opens by itself.

---

### User Story 5 - Rare fish and the own win (Priority: P2)

A rare contest fish or the player's own win is something to notice: a loud toast says what it is and what to do.

**Why this priority**: A rare fish expires in 4 hours and must be traded to Fishbot; a win is the contest's reward.

**Independent Test**: Catch Keefer's Angelfish: a loud toast says Fishbot 5000 gives the Lucky Fishing Hat for it and
that it expires in 4 hours. Turn in the Master Angler quest: a loud toast says the player is this week's Master Angler.

**Acceptance Scenarios**:

1. **Given** the catch of Brownell's Blue Striped Racer, Keefer's Angelfish or Dezian Queenfish, **Then** a loud toast
   names the fish, Fishbot 5000 and the reward (as an item link), and "expires in 4 h", with the rare loot sound (in
   fishing mode, by the fishing sounds' switch), also with catch notifications off.
2. **Given** the catch of Rockhide Strongfish, **Then** the same toast without a reward.
3. **Given** the turn-in of the Master Angler quest, **Then** a loud toast "You are this week's Master Angler!" with the
   warning sound (by its switch), anywhere.
4. **Given** the first yell of Riggle Bassbait heard during the contest, from 5 minutes after the start, **Then** a
   toast "The first winner is announced" with the warning sound, once per contest; the window counts the yells heard.

---

### User Story 6 - Turn it off or tune it (Priority: P3)

A player who does not take part turns the whole helper off; one who does chooses what shows.

**Why this priority**: The defaults suit most players; the switches keep the helper from bothering the rest.

**Independent Test**: Untick "Extravaganza helper": the other rows grey out, no notice, toast, counter, pin, area or
tooltip line comes, the minimap menu has no "Extravaganza" entry, and `/okf event` still opens the window.

**Acceptance Scenarios**:

1. **Given** the "Extravaganza" settings page, **Then** it holds, all on by default: "Extravaganza helper" (the main
   switch), "Notices before the start", "Notices during the contest", "Show the Tastyfish counter under the indicator",
   "Show the Tastyfish counter in the compact statistics", "Pin Riggle at 40", "Show catch areas on the maps" (its
   tooltip the colours' legend), and "When" ("On contest day", the default, or "Always").
2. **Given** the main switch off, **Then** the other rows are grey and keep their values; everything of the contest stops
   (notices, the toasts of story 5 and the 40 toast, the counter, the pin, the map areas, the minimap tooltip's line, the
   menu entry); the window still opens by `/okf event`.
3. **Given** a row off, **Then** only its part stops, at once.
4. **Given** the minimap button's tooltip, **Then** it has a contest line only within a day before the start, during
   the contest and in the turn-in hour (and the main switch on).

### Edge Cases

- **Midnight and time zones**: the schedule uses the realm's date and time only; a player whose local Sunday differs
  from the realm's gets the realm's contest. The countdown and times on screen follow the player's game clock setting.
- **Calendar without the contest** (weekly holidays hidden there, or the calendar not loaded yet): the realm clock
  rules. A calendar that lists the contest at another time wins for that contest.
- **A `/reload` or relog** keeps which notices were shown, the pin's "once", the first winner's "once" and the
  contest's fishing time for the pace; the next contest starts them anew.
- **A login during the contest** gives the start notice (if not shown yet for this contest) instead of the missed
  thresholds; a login in the turn-in hour gives nothing but the window's status.
- **Several characters**: notices once per account, realm and contest; the counter, the pace and the win are the character's.
- **Riggle's yells while the player is elsewhere**: unheard, so no first winner toast; the window says the winners are
  those heard on the player's layer.
- **A yell's sender hidden** (chat lockdown in an instance): ignored; Stranglethorn's open world is not in lockdown.
- **Tastyfish caught before the contest** (none can be: they exist only from the schools) or left from an earlier
  contest (they vanish after 4 h): the counter counts what the bags hold.
- **A fight** pauses nothing of the counter (it reads the bags); the map areas stay drawn.
- **The world map open on another zone or the continent**: no areas there. The minimap outside Stranglethorn Vale: no
  areas.
- **No data** (a fresh install without the bundled data is impossible; a contest map without squares): no areas; the
  window's list says there is no data yet.
- **Catch notifications off**: the loud toasts of story 5 and the 40 toast still come (they are under the main switch
  only).
- **The pin**: the game's pin replaces any other; set over the player's own pin the game asks first. The pin is set
  only once per contest; a 40 reached in a fight waits for the fight's end before the pin is set.
- **The player's game mode** (Normal, PvP, Hardcore...) does not change the schedule.
- **More winners than 250, a contest Blizzard changes or cancels**: the addon does not know; its notices follow the
  calendar when it lists the contest.

## Requirements *(mandatory)*

### Functional Requirements

**Schedule**

- **FR-001**: The helper MUST compute the next contest as Sunday 14:00-16:00 of the realm's date and time, and the
  turn-in hour as 16:00-17:00, independent of the player's clock display.
- **FR-002**: When the game's calendar lists the contest, the helper MUST take its start and end from the calendar for
  that contest; a calendar that does not list it MUST NOT cancel the clock's contest.
- **FR-003**: Times shown to the player MUST follow the player's game clock setting (realm or local time, 12 or 24
  hours); countdowns MUST read in days, hours and minutes ("in 2 d 5 h", "in 30 min").

**Notices**

- **FR-004**: The helper MUST give a notice at 1 day, 1 hour, 30 minutes and 5 minutes before the start, as a toast and
  a chat line each; the 5 minute notice MUST play the warning sound when the warning sound is on.
- **FR-005**: Each threshold MUST be shown once per account, realm and contest, survive a `/reload` and a relog, and not be
  caught up when missed; a login after one threshold and before the next MUST give one notice with the time left.
- **FR-006**: During the contest the helper MUST give a notice at the start, one "The first winner is announced" at the
  first yell of Riggle Bassbait (told by his NPC ID, not by the text) heard from 5 minutes after the start to the end
  (his yell at the start is not a winner's), with the warning sound,
  once per contest, and one at the end saying the schools are gone and Riggle takes fish one more hour.
- **FR-007**: Notices MUST come only on a character that knows Fishing.
- **FR-008**: A notice due while the player is in a dungeon, a raid, a battleground or a fight MUST wait until the
  player is out, then come with its time brought up to date, or be dropped when it no longer applies.

**Counter, pace and the pin**

- **FR-009**: During the contest, while the player is in Stranglethorn Vale, the fishing mode indicator MUST show two
  lines under the session timer (in its place when the timer is off): "Tastyfish N/40" (white; green at 40 or more) and
  the time to 16:00, updated each second.
- **FR-010**: After 3 or more Tastyfish and 5 minutes of fishing in the contest, the second line MUST add the forecast
  of the time to 40 at the player's pace, in red when it falls after 16:00. At 40 or more it MUST read "Bring them to
  Riggle"; after the player's win both lines MUST be replaced by "Master Angler" for the rest of the contest.
- **FR-011**: The compact statistics view MUST show the same counter during the contest in Stranglethorn Vale, and a
  line "Master Angler until <date, time>" while the title lasts.
- **FR-012**: When the bags first reach 40 Tastyfish in a contest, the helper MUST show a loud toast to bring them to
  Riggle (with the rare loot sound under the fishing sounds' rules) and set a map pin on Riggle Bassbait, once per
  contest, also over the player's own pin; a pin the player removed MUST NOT be set again by itself.

**Rare fish and the win**

- **FR-013**: The catch of a rare contest fish MUST give a loud toast with the fish, Fishbot 5000 and its reward, and
  "expires in 4 h" (Rockhide Strongfish without a reward), with the rare loot sound under the fishing sounds' rules,
  also with catch notifications off.
- **FR-014**: The turn-in of the Master Angler quest MUST give a loud toast "You are this week's Master Angler!" with
  the warning sound under its switch.

**The window**

- **FR-015**: The helper MUST have a window of its own with the tabs "Contest" and "Guide", opened only by the minimap
  menu's "Extravaganza" entry, `/okf event` or a click on the link of a contest notice's chat line, never by itself.
- **FR-016**: "Contest" MUST show the status and countdown, the progress (counter with pace, the rare contest fish in
  the bags, the winners heard on the player's layer, "Master Angler until"), the checklist with an advice for each
  failed line (Fishing skill, a pole, a lure, 4 free bag slots), and "Where to fish": the catalog's places for Speckled
  Tastyfish sorted and coloured by the contest map, with a pin on a click, and rows for Riggle Bassbait, Jang and
  Fishbot 5000 with pins.
- **FR-017**: "Guide" MUST explain the rules, the preparation, the rare fish and their rewards, the coin and Jang's
  prizes and coin bags (item icons with tooltips), and where the NPCs stand.
- **FR-018**: `/okf event` MUST open the window and print a status line (the countdown, or the count during the
  contest). The minimap menu's entry MUST carry the countdown; the minimap button's tooltip MUST carry a contest line
  within a day before the start, during the contest and in the turn-in hour.

**The contest map**

- **FR-019**: The helper MUST draw soft areas on the world map showing Stranglethorn Vale, on the zone map and on the
  minimap in Stranglethorn Vale, one per square of a fine grid (about 2 % of the map) where Speckled Tastyfish were
  caught in the contest; none on the continent map.
- **FR-020**: A square's colour MUST follow its Tastyfish against the best square in four bands (green 75 % or more,
  yellow 50-75 %, orange 25-50 %, red under 25 %); a square whose Tastyfish come from a single player MUST be paler.
- **FR-021**: The squares MUST be built from players' contest points: a player's place on Stranglethorn Vale whose
  catches are at least half Speckled Tastyfish adds its Tastyfish (with the catalog's weights) to the square under the
  player's own point there. The bundled data MUST carry this grid (built by the harvest, without player IDs or names);
  the addon MUST add the contest points of the records it holds that the bundled data does not hold, and of the
  player's own record.
- **FR-022**: The areas MUST take no mouse input, and drawing them MUST NOT cause a blocked action in a fight nor
  change the map's behaviour (no map opened, no map, zoom or position set by the addon).
- **FR-023**: The areas MUST show when "Show catch areas on the maps" is on and, by "When", on contest day (Sunday
  13:00-16:00 realm time, the default) or always.

**Settings**

- **FR-024**: A settings page "Extravaganza" MUST hold the rows of story 6, all on by default and kept for the account;
  the main switch off MUST grey the other rows, keep their values, stop everything of the contest and remove the
  minimap menu entry, while `/okf event` still opens the window.
- **FR-025**: A change of a row MUST take effect at once.

**Rules of the addon**

- **FR-026**: Every text MUST go through the addon's translations, in all languages of the addon.
- **FR-027**: Game data (items, NPCs, the quest, the title, the zone) MUST be matched by ID, never by name.
- **FR-028**: The helper MUST take no game action by itself: it shows, tells and pins; fishing and turning in stay the
  player's key presses.

### Key Entities

- **Contest**: one Sunday's contest: start, end, turn-in end, whether the calendar confirmed it; identifies "this
  contest" for the once-only notices, the pin and the pace.
- **Notice state**: per account, realm and contest, which thresholds and contest notices were shown; per contest, whether the
  first winner and the pin were done; a notice waiting for the player to leave an instance or a fight.
- **Contest progress** (per character): Tastyfish held, the contest's fishing time for the pace, the winners heard, the
  win and the title's end.
- **Contest map**: squares of a fine grid on Stranglethorn Vale, each with its weighted Tastyfish and the number of
  players; from the bundled data plus held records; read by the map areas and the window's list.
- **Guide content**: the rules, the preparation advice, the rewards, the NPCs and their places (data by ID, texts
  translated).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A player who logs in at any time in the week before a contest learns its start within one notice, and gets
  each later threshold once, without a repeat after a reload or on another character.
- **SC-002**: During the contest the player sees their Tastyfish count, the time left and (after 5 minutes) the forecast
  without opening any window, updated at least once per second.
- **SC-003**: At 40 Tastyfish the player is told within one second and has the arrow to Riggle on the minimap without a
  click, unless a pin of the player's own stands (the game then asks to replace it) or a fight is on (the pin then comes
  at the fight's end).
- **SC-004**: A player new to the contest can read in the window, in under 2 minutes, what to bring, where to fish, whom
  to give the fish and what they get.
- **SC-005**: On contest day the map of Stranglethorn Vale shows the coast's catch areas in four colours, and the
  window's place list ranks the places by the same colours (a greener place never below a redder one).
- **SC-006**: With the map areas on, no "Interface action failed" or blocked action comes in a fight that follows
  opening the world map (checked in game).
- **SC-007**: With the main switch off, nothing of the contest appears during a whole contest day except through
  `/okf event`.

## Assumptions

- The contest stays on Sunday 14:00-16:00 realm time in every Forever region; a change shows in the calendar, which
  then wins.
- Riggle's yells carry his NPC ID in the sender's identity and are not hidden in open-world Stranglethorn; during the
  contest his first yell is a winner's (the start yell comes at 14:00 by the clock and is not counted as a winner).
- Riggle accepts fish until 17:00 (Classic; to check in game).
- Riggle, Jang and Fishbot 5000 stand on Booty Bay's dock: Riggle at about 27.6, 77.6 or 27.4, 76.8 (the sources
  differ), Jang at about 26.7, 76.3; Fishbot 5000 has no source of its own and stands near Riggle. The exact points are
  checked in game.
- The title "Master Angler" and the turn-in of the Master Angler quest can be read at any time; the title's end comes
  from its aura out of combat.
- The players of the addon fish where the schools are, so where they caught the most is where to fish; the game records
  no school spawns.
- The contest map's square size and area radius, and the areas' opacity, are fixed values tuned in game.
- The weekly holiday's calendar entry and the realm clock agree on the author's realm (checked in game).
- In-game checks (`VERIFY`) are handed to the author on a contest Sunday: the calendar's entry and its ID, the start at
  14:00 realm time, Riggle's yells by NPC ID, the NPCs' points, the turn-in hour, the title and the quest turn-in, the
  map areas in a fight and on the rotating minimap.
- Out of scope: a summary or history of contests, other players' wins, advice to change layers, the auction house scan
  button (spec 038), any automatic game action.
