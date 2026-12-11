# Research: the Stranglethorn Fishing Extravaganza and the item kinds

Pre-spec research (2026-11-23) for two roadmap items taken together: the helper for the Stranglethorn Fishing
Extravaganza (the Booty Bay fishing contest) and new item kinds in the catch lists (a group for quest fish, a kind for
the weighed "N Pound" fish). Status: both are built, the kinds in spec 023 (released in 1.5.2), the helper in
spec 025 (built 2026-12-11, awaiting the in-game checklist [extravaganza.md](../checklists/extravaganza.md)). The design quiz with the author's decisions is
[section 11](#11-decisions-agreed-with-the-author-2026-11-23); the specs (023 kinds, released in 1.5.2; 025 the helper, after 024 the best places) are listed in
[ROADMAP.md](../ROADMAP.md). The update of 2026-12-09 adds new research (section 12), the second quiz (section 13, also
spec 038, the auction house scan button), the contest areas on the maps (sections 14 and 15), a review of all the
decisions (section 16) and the contest map built from players' own points (section 17).

Sources and tags used below:

- **[DB2]** the WoW Forever client tables on wago.tools, product `wowf`, build 1.60.1.71037
  (`https://wago.tools/db2/<Table>/csv?build=1.60.1.71037`).
- **[export]** the author's client export of build 1.60.1.70685 (`Blizzard_APIDocumentationGenerated`, FrameXML).
- **[web-F]** a WoW Forever guide or news page; **[WH-F]** Wowhead's `/forever/` database.
- **[CE]** Classic Era or the original 1.x game, not confirmed for Forever.
- **[addons]** other Forever fishing addons kept in `static/examples/` (FishingForever, ForeverFishing, Hooked,
  OneCast). Facts only; their code is not copied (licenses: FishingForever is "All Rights Reserved" over a CC BY-NC-SA
  core, ForeverFishing is "All Rights Reserved", OneCast and Hooked state no license).
- **[memory]** general WoW knowledge not confirmed anywhere above.

## 1. Schedule

- **Holiday 301** in `Holidays.db2` [DB2]: name "Stranglethorn Fishing Extravaganza" (HolidayNames 6), description
  (HolidayDescriptions 4) "A fishing tournament, held along the coasts of Stranglethorn Vale. Catch as many tastyfish as
  you can! Will you be the master fisherman who catches forty fish first and wins the grand prize?".
  - `Date_0` = 536855424 decodes to minute 0, hour 14, weekday 0 (Sunday), day, month and year "any"; `Duration_0` = 2
    hours; `Looping` 0, `Flags` 1, `CalendarFilterType` 0, `TextureFileDataID` 235458. So: **every Sunday 14:00-16:00
    realm time**. The decoder was checked on other rows (Winter Veil 15 Dec, 18 days; Call to Arms 1840 on
    2026-04-21).
  - `CalendarFilterType` 0 is most likely the "weekly holidays" filter (`calendarShowWeeklyHolidays`): inferred from
    the other rows, not confirmed.
  - No second row: no announcement or pre-event holiday.
- [CE] The schools spawn 14:00-16:00; Riggle stays one more hour, until 17:00, for turn-ins (his end yell says so).
- [web-F] Forever contests were reported on 2026-11-08, 2026-11-15 and 2026-11-22 at Sunday 14:00 realm time.
- **The realm's time zone is not known** for any Forever region; every source says "realm time". The addon must work in
  realm time (`C_DateAndTime.GetCurrentCalendarTime`) or from the calendar, never in a fixed zone.
- [CE] Pre-event flyer: item 19978 "Fishing Tournament!" from the Fishing Promoters Barrus (NPC 15119, Ironforge, quest
  8228) and Grinkle (NPC 15116, Orgrimmar, quest 8229). Whether Forever has them is not known.

## 2. People and places

| NPC | ID | Role |
|---|---|---|
| Riggle Bassbait `<Fishmaster>` | 15077 | Master Angler (40 Speckled Tastyfish) |
| Jang | 15078 | [WH-F] `<Fishing Extravaganza Prizes>` in Forever: the coin's prizes, coin bags for Tastyfish ([CE] `<Fishmaster Apprentice>`, quest Apprentice Angler) |
| Fishbot 5000 | 15079 | the three rare fish quests |

- The IDs come from Wowhead and classicdb; the `Creature` table is not readable on wago for `wowf`, so they are not
  confirmed in Forever's own data (OneCast uses 15078 for Jang).
- Place: all three on one dock of Booty Bay next to the fishing trainer. Coordinates on the Stranglethorn Vale map
  (UiMap 1434): 27.4, 76.8 (LFCarry; OneCast's NPC list), 27.6, 77.6 (OneCast's waypoint to Riggle). Not checked in game. The NPCs are
  spawned by the event, so the databases show no map.
- Map and areas [DB2]: UiMap 1434 "Stranglethorn Vale" (Forever has no split Northern STV / Cape maps); AreaTable 33
  Stranglethorn Vale, 35 Booty Bay, 301 The Savage Coast. The bundled seed already holds Speckled Tastyfish on map 1434
  (87 catches in `docs/fishing-investigation.md`).

## 3. Quests

| Quest | ID | NPC | Asks | Reward |
|---|---|---|---|---|
| Master Angler | 8193 | Riggle 15077 | 40 Speckled Tastyfish | see below; repeatable, quest level 60, required level 1 |
| Apprentice Angler | 8194 | Jang 15078 | 5 Speckled Tastyfish | [CE] money; in Forever Jang sells coin bags for Tastyfish instead (below) |
| Rare Fish - Keefer's Angelfish | 8221 | Fishbot 15079 | 19805 | Lucky Fishing Hat 19972 (+5 Fishing) |
| Rare Fish - Dezian Queenfish | 8224 | Fishbot 15079 | 19806 | High Test Eternium Fishing Line 19971 (+5 to the pole) |
| Rare Fish - Brownell's Blue Striped Racer | 8225 | Fishbot 15079 | 19803 | Nat Pagle's Extreme Anglin' Boots 19969 (+5 Fishing) |

- None asks for a Fishing skill; the rare fish quests are repeatable, both factions [CE].
- `QuestV2` of `wowf` has a row for 8193, none for the others (that table lists only some quests: proves nothing).
- **Winners in Forever** [web-F, addons]: 50 per ruleset at launch; a hotfix of 2026-11-13 "greatly increased" the
  number; Riggle's quest text says "the FIRST 250 PEOPLE" (seen 2026-11-15 and, by OneCast, 2026-11-22). "Ruleset" is
  most likely the game mode (Normal, PvP, RP, Hardcore). [CE] one winner per realm.
- **Master Angler's reward in Forever** [web-F, WH-F, addons]: Arcanite Fishing Pole 19970 (+35 Fishing, needs 300),
  one Extravagant Extravaganza Coin 274026, and the title "Master Angler" for a week: spell **1299323** "Master
  Angler!" [DB2], "Achieved victory in this week's Stranglethorn Fishing Extravaganza! Permitted to wear the title
  "Master Angler" for the duration of this effect." Wowhead shows a choice of pole or Hook; most guides and OneCast say
  pole + coin, the Hook bought from Jang with the coin.
- [DB2] spell 1299291 "Snacking on Tastyfish" ("Enjoying the results of everyone else's labor."), new in Forever,
  purpose unknown.

## 4. Items

| ID | Name | Class/sub | Notes [DB2] |
|---|---|---|---|
| 19807 | Speckled Tastyfish | 15/4 | white, **stack 40**, **expires 4 h** after the catch, bind on pickup, no use, sells for 0 |
| 19803 | Brownell's Blue Striped Racer | 15/0 | green, stack 20, 4 h, bind on pickup, "Someone in Booty Bay might be interested." |
| 19805 | Keefer's Angelfish | 15/0 | same |
| 19806 | Dezian Queenfish | 15/0 | same |
| 19804 | Pale Ghoulfish | 15/0 | unused item of the series, not in the contest |
| 19808 | Rockhide Strongfish | 2/4 | a one-handed mace fished from the schools; no `ItemSparse` row: hidden until found |
| 19970 | Arcanite Fishing Pole | 2/20 | +35 Fishing; already in `GameData/FishingPoles.lua` |
| 19979 | Hook of the Master Angler | 4/0 trinket | frenzy fish form, water breathing (spell 24347) |
| 19969, 19971, 19972 | the rare fish rewards | | see section 3 |
| **274026** | Extravagant Extravaganza Coin | 15/4 | Forever only: "Awarded to the winners ... Exchange for a prize of your choosing from Jang." |
| 276272 | Master Angler's Fishing Hat | 4/5 | Jang, 1 coin (cosmetic) |
| 276273 | Empty Fish Bucket | 4/0 off-hand | Jang, 1 coin (cosmetic) |
| 276274 | Surfer Shoes | 4/1 | Jang, 1 coin (water walking) |
| 276275 | Bitter Baitling | 15/2 pet | Jang, 1 coin |
| 276278, 276279, 276280 | Handful of Coins, Small Bag of Coins, Hefty Sack of Coins | | Jang, for 1, 5 and 10 Tastyfish |
| 274974 | Message in a Bottle | | 20 Tastyfish; reported as not sold live |

- `ItemExtendedCost` 11642 = 1 coin; 11643-11646 = 1, 5, 10, 20 Tastyfish [DB2]. Which vendor sells what is server
  data; the list comes from guides and OneCast, not checked in game ([fishing-investigation.md](../fishing-investigation.md)
  lists the coin as open).
- The 4 h expiry matters: Tastyfish caught on one Sunday do not last to the next.

## 5. Where and how to fish

- Only the **School of Tastyfish**, GameObject **180248**, gives the contest's fish; it spawns only during the contest,
  along the Stranglethorn coast, never inside Booty Bay. The bobber must land in the school.
- [CE] A school is gone after 2-5 casts and comes back after about 6 minutes.
- Loot (OneCast's table of Classic data): Speckled Tastyfish about 85 %, Oily Blackmouth 6358, Firefin Snapper 6359,
  Stonescale Eel 13422 about 5 % each, the rare fish 19803, 19805, 19806, 19808 about 0.1 % each. No source ties a
  rare fish to a spot.
- Spots named by guides (vague): Yojamba Isle down to the Cape, the Savage Coast islands, south of Grom'gol. No spawn
  coordinates published. Our seed has Tastyfish catches on map 1434 with positions: the addon can show its own spots.
- Skill: quoted as 130, 150, 225 or 255. Our seed's Skill filter knows the real ranges per place.
- **Forever so far** [web-F]: on 2026-11-08 and 2026-11-15 the schools stopped after about 20-30 minutes, once the
  winners came in (2026-11-08 had one winner instead of 50). Blizzard: "performance issues", fixes promised. Whether
  the schools are meant to stop after the winners is not said.
- Layers: unknown whether a layer has its own schools; the winner count is per ruleset, not per layer.

## 6. Yells (start, winners, end)

All `CHAT_MSG_MONSTER_YELL` by Riggle Bassbait [WH-F, 115 quotes]:

- start: "Let the Fishing Tournament BEGIN!" (also "Let the Fishing Tournament... BEGIN!");
- a winner (Forever): "We have a winner! <name> is one of our Master Anglers this week!" ([CE] "... is the Master
  Angler!"); the name seems to be the first name only;
- end: "And the Tastyfish have gone for the week! I will remain for another hour to allow you to turn in your fish!"
  and "... Thank you to all who chose to participate!".
- Jang: "Don't forget to bring any extra fish back to Booty Bay for a consolation prize! We'll be here for a little
  while longer."
- [CE] Zone-wide yells; not confirmed for Forever (one guide says the start yell is zone-wide).

By ID [export]: the yell's 12th argument is the speaker's GUID (`Creature-0-...-<npcID>-<spawn>`), so Riggle is known
by NPC ID 15077, not by name. The text cannot be matched by ID: `BroadcastText` is empty on wago for `wowf`, so the
client's localized yell texts are not available as needles. With 250 winners a yell during the contest is mostly
"a winner"; the start and the end yells come at known times (14:00, 16:00). Under chat lockdown the text, name and GUID
are secret values (encounters, PvP matches, instances); open-world Stranglethorn should be free, but `ns.IsSecret`
guards it.

## 7. API

- **Calendar** [export]: Forever loads `Blizzard_Calendar` (load on demand, the minimap's calendar button).
  `C_Calendar.OpenCalendar`, `SetAbsMonth`, `GetMonthInfo`, `GetNumDayEvents(offsetMonths, monthDay)`,
  `GetDayEvent(...)` (`eventID`, `title`, `startTime`, `endTime`, `calendarType == "HOLIDAY"`, `iconTexture`),
  `GetHolidayInfo`, `GetEventIndexInfo(eventID)`, event `CALENDAR_UPDATE_EVENT_LIST`. No separate holiday ID field:
  that `eventID` is 301 for this holiday is retail behaviour, **not confirmed in Forever**. Trap: month offsets are
  relative to the calendar's current month, which `SetAbsMonth` changes (also for Blizzard's open calendar). Whether the
  weekly-holiday filter CVar hides the event from the API is not known.
- **Time** [export]: `C_DateAndTime.GetCurrentCalendarTime()` (realm date and time, `weekday` 1 = Sunday),
  `GetServerTime()` (epoch), `GetGameTime()` (realm hour, minute), `C_DateAndTime.AdjustTimeByDays`,
  `GetCalendarTimeFromEpoch`. The schedule can be computed from realm time alone; the calendar can confirm it.
- **Own result**: `QUEST_TURNED_IN` (questID 8193), `C_QuestLog.IsQuestFlaggedCompleted(8193)`; the aura 1299323
  (read by ID out of combat only, see CLAUDE.md); the coin 274026 or the pole 19970 appearing in the bags.
- **Others' result**: no event tells that another player turned in. Only Riggle's yells (by GUID), the schools
  stopping, or other addon users.
- **Bag count**: the bag iterator of `Core/Data.lua` (or `C_Item.GetItemCount(19807)`), `BAG_UPDATE_DELAYED`.

## 8. What other Forever addons do [addons]

| Addon | Schedule | Notices | Counter | Winners and end |
|---|---|---|---|---|
| OneCast (`Extravaganza.lua`) | fixed Sunday 14:00, 2 h, from `GetCurrentCalendarTime` | chat: 60 min before (a checklist of what is missing: skill, pole, lures, food, bag room), 15 min, at the start, 10 min before the end if 40 are held; a summary at the end | bag count of 19807; at 40: raid warning, sound, waypoint to Riggle; pace and forecast | own win by `QUEST_TURNED_IN` 8193 or a new coin or pole in the bags; counts Riggle's yells by English name and "winner" text; end by the clock |
| Hooked | fixed Sunday 14-16 | one notice once a day while it runs ("First 50 ..." outdated) | none | own win by 8193, a crown for 7 days, win count |
| ForeverFishing | the next 4 Sundays listed (realm and local time, `AdjustTimeByDays`) | none | none | none; a guide page (what, where, rewards) |
| FishingForever | fixed Sunday 14-16 (weekday from the local clock: wrong near midnight) | a HUD line "STV DERBY LIVE" | none | none (the old Fishing Buddy winner pattern is dead code) |

- None of them uses the calendar or the holiday ID, and none tells the winner yell by NPC ID. OneCast is the fullest:
  readiness checklist, counter, pace, records (best haul, fastest 40, wins), a page with spots, rare fish and Jang's
  prizes.
- OneCast uses the pool's object 180248 and the Riggle spot 27.6, 77.6 "Classic's spot".

## 9. Item kinds

Today `Catalog.KINDS = { "fish", "containers", "potions", "reagents", "other" }` (`Catalog/Catalog.lua`), assigned by
item ID in `GameData/ItemKinds.lua`, then by class. The quest fish (19805-19807, the Nat Pagle fish 16967-16970,
Spotted Sunfish 1467) are filed as "fish". `GameData/FishedQuestItems.lua` lists the quest items fished beside a catch
(6718, 16967-16970, 19806, 19807, and the quest class 12); Gaffer Jack 6717, a quest item of Darkshore, was under "other".

**Weighed "N Pound" fish** [DB2]: all class 15/0 (junk), white, stack 1, not bound, sold for 100 copper per pound, used
by no quest; caught in place of the ordinary fish of the same kind.

| Series | IDs | Held in the off hand (InventoryType 23) |
|---|---|---|
| Mud Snapper 10, 12, 15 | 6292, 6294, 6295 | yes |
| Catfish 17, 19, 22, 26, 32 | 6309, 6310, 6311, 6363, 6364 | yes |
| Redgill 34, 37, 42, 45, 49, 52 | 13885, 13886, 13882, 13883, 13884, 13887 | yes |
| Salmon 15, 18, 22, 25, 29, 32 | 13901, 13902, 13903, 13904, 13905, 13906 | yes |
| Mightfish 70, 85, 92, 103 | 13914, 13915, 13916, 13917 | yes |
| Lobster 7, 9, 12, 15, 19, 21, 22 | 13907-13913 | **no** (InventoryType 0) |
| Yellowtail 40, 47, 53, 59, 68 | 13876-13880 | **no** (some guides call them "Grouper"; Forever's data says Yellowtail) |

- 36 items in all (every "Pound" item of `ItemSparse` but 887 Pound of Flesh and 21028 500 Pound Chicken).
- Not yet in `ItemKinds.lua` (they fall to "other"): 6364, 13880, 13884, 13887, 13902-13906, 13911-13913, 13916,
  13917, and the contest fish 19803, 19804.
- The class tells nothing (15/0 is also a chest); the kind must be listed by ID, as the other kinds are.

## 10. Open, to check in game

1. The calendar: does `C_Calendar.GetDayEvent` list the contest on Sundays, is its `eventID` 301, does the weekly
   filter CVar hide it.
2. The realm's clock: the contest really starts at 14:00 of `GetCurrentCalendarTime` on the author's realm; Riggle's
   last hour for turn-ins (until 17:00?).
3. Riggle's GUID in his yells carries 15077 and is not secret in Stranglethorn; which yells come (start, each winner,
   end) and whether they reach the whole zone; Jang's 15078 and Fishbot's 15079.
4. The winner count (250?) and what ends the contest in Forever: the clock or the winners (the schools stopped early
   twice).
5. Jang's prizes and coin bags with their prices; the aura 1299323 on a winner.
6. The School of Tastyfish object 180248 and how the catch database records its catches (pool or open water).

## 11. Decisions agreed with the author (2026-11-23)

The design quiz after this research, one question at a time; the author's answer to each. These decisions feed the
two specs; anything not listed here is decided in the spec.

### Scope

- Two specs: **023**, the new item kinds (small, released first), and the Extravaganza helper (now **025**; it uses the
  kinds of 023).

### 023: item kinds

- **"Trophies"**: a new kind for all 36 weighed "N Pound" fish (those held in the off hand and the Lobster and
  Yellowtail series alike).
- **"Quest"**: a new kind for every quest item: the Nat Pagle fish (16967-16970), the contest's fish (19803-19807),
  Spotted Sunfish 1467, Electropeller 6718, Gaffer Jack 6717, and any item of the quest class (12).
- The order of the kinds in the filter: Fish, Containers, Trophies, Potions, Reagents, Quest, Other. Every kind is shown
  by default.
- **Trophy collection** in the catalog: a count "12/36" with the Trophies kind and a mark beside the trophies caught.
  "Caught" means by any character of the account (the own catch record, which the catalog already reads).
- **Trophy notice**: the first catch of a trophy gives a loud toast "New trophy (13/36)" with the rare loot sound, also
  with catch notifications off; a trophy caught again gives the ordinary catch toast, by the settings.

### 025: the Extravaganza helper

Renumbered on 2026-11-23: the best places to farm became spec 024 and go first
([best-places-research.md](best-places-research.md)); they bring the window's fourth tab, the minimap menu's
"Catalog" entry and the three-level place list, so this helper adds only its own tab, its own menu entry and its
command.

- **Schedule**: Sunday 14:00-16:00 from the realm's time through the API (`GetServerTime`,
  `C_DateAndTime.GetCurrentCalendarTime`), independent of the clock's "Use Local Time" display setting, so a notice is
  right whatever the player's clock shows. The game's calendar confirms it: when the calendar gives another time or no
  contest, the calendar wins; without the calendar the clock alone works.
- **Time shown**: notices say how long until ("in 30 min"); the tab shows a countdown and the start time in the same
  time as the player's clock (realm or local, as the player set it).
- **Notices before the start** (1 day, 1 hour, 30 min, 5 min; one switch): a toast and a chat line each, the 5 min one
  with a sound. Each threshold once per account and contest, not repeated after a `/reload`. A login after a threshold
  gives one notice ("in 3 h"); missed thresholds are not caught up.
- **Notices during the contest**: the start (by the clock); the first winner (Riggle's first yell during the contest,
  told by his NPC ID, not by the text: "someone turned in 40, the schools may vanish"; only when the player hears the
  yell, in Stranglethorn); the end at 16:00 ("the schools are gone, one hour left to turn in"). The count of winners
  heard is shown in the tab, without notices.
- **Tastyfish counter** (x/40): in the fishing mode indicator during the contest ("Tastyfish 23/40, 1:12 left") and in
  the tab. At 40: a loud toast "bring them to Riggle" and a map pin on Riggle (the minimap's arrow, as the rank pin).
- **Rare contest fish**: a loud toast with the reward ("Rare fish! Fishbot 5000 gives [Lucky Fishing Hat]. Expires in
  4 h") and the rare loot sound, also with catch notifications off; Rockhide Strongfish the same, without a reward.
- **Settings page "Extravaganza"**, every switch on by default: notices before the start; notices during the contest;
  the counter in the indicator; the pin on Riggle at 40. The toasts for 40 and for a rare fish are always on.
- **Tab next to the catalog**: status and countdown at the top, then: this contest's progress (Tastyfish x/40, rare
  fish in the bags, winners heard, whether the player is a Master Angler this week); preparation (a checklist: Fishing
  skill against Stranglethorn's need, pole, lures in the bags, bag room); where to fish (places with Tastyfish from the
  catch database, a pin on a click as in the catalog, where Riggle, Jang and Fishbot stand); rewards and exchange (40 to
  pole, coin and title; rare fish to Fishbot; the coin to Jang's prizes; 1, 5 and 10 Tastyfish to coin bags; item icons
  with tooltips). No history or records of past contests.
- **Minimap menu**: two new entries, "Catalog" and "Extravaganza", each opening its tab of the window; the contest
  entry always, with its countdown ("Extravaganza: in 2 d 5 h" / "Extravaganza: on, 1:12 left"). The minimap button's
  tooltip has a contest line only within a day before the start and during the contest.
- **Commands**: a new `/okf event` opens the tab and prints a status line (the countdown or x/40); `/okf catalog`
  exists already.
- **In-game checks** (`VERIFY` markers; the first chance is the contest of 2026-11-29): the calendar gives the contest
  with ID 301; the start at 14:00 realm time; Riggle's yell carries GUID 15077 and is not secret; Riggle's
  coordinates; Jang's prizes; the aura 1299323 on a winner.

## 12. Update of 2026-12-09 (before the spec)

New research two weeks after section 11, with the addon of 1.9.0 (specs 024, 034, 035, 036, 037 built since). Section 11
stays the base; this section lists what changed or was found since, and the details the second quiz settles. Same
tags as above; **[forum]** a player's post on Blizzard's forums, **[hotfix]** Blizzard's hotfix post.

### The contest in Forever

- [hotfix] 2026-12-03: "Tastyfish schools now continue to spawn for the remainder of the event duration after all
  winners have been declared"
  (`https://us.forums.blizzard.com/en/wow/t/wow-forever-hotfixes-december-7-2026/2403040`). Before it, the schools
  stopped about 25 minutes in (2026-11-22 US, 2026-11-29 EU, two winners announced). On 2026-12-06 (EU PvE) a player
  still reached 40 at about 43 minutes, after the first winners at about 22 minutes [forum]. So the first winner no
  longer means the schools vanish; the section 11 notice "the schools may vanish" is out of date.
- [forum] Winners seem to be announced per layer; layer hopping is reported as an unfair advantage. Still "the first
  250 per ruleset" by the guides; no winner totals published.
- Realm time: foreverdb.net lists the contest from the calendar of build 71346 (Sunday 14:00-16:00 realm time); the
  wiki says "region time (Central European or Pacific)", a US player saw 14:00 server as 15:00 EST (Central). The
  zone is not settled, which does not matter while the addon reads realm time from the API. OCE players get it on
  Monday morning and have no contest of their own.
- Second end yell of Riggle (likely the end of the turn-in hour): "And the Tastyfish have gone for the week! Thank you to
  all who chose to participate!" [WH-F]. Jang's yell as in section 6. Only the start yell is said to be zone-wide.
- Jang's coin prizes are five, 1 coin each: 276272-276275 and the Hook of the Master Angler 19979 [web-F; FishFry's
  data]. Coin bags 276278-276280 for 1, 5, 10 Tastyfish; Message in a Bottle not sold live.
- Guides: skill 225 for no escapes on the coast, 300 at Jaguero Isle; casts catch from 130. Level 60s fish outside
  Booty Bay's north exit, lower levels near Grom'gol and west of Zuul'Kunda.

### Game data and API (build 1.60.1.71346; the author's export of 70685 is identical for every file below)

- Holidays 301 unchanged. `Enum.CalendarHolidayFilterType.Weekly = 0` (its `CalendarFilterType`), `HolidayFlags.IsRegionwide = 1`
  (its `Flags`). The weekly filter (`calendarShowWeeklyHolidays`, per character, default 1) is applied in the client,
  not in Lua: with it off, the API most likely leaves the contest out (inferred; to check in game).
- `C_Calendar.GetDayEvent` is `SecretInChatMessagingLockdown`: read it in the open world or check `issecretvalue`.
  No calendar call the addon needs is restricted; Blizzard itself calls `OpenCalendar`. The month cursor is shared
  with Blizzard's calendar frame (`SetAbsMonth` while it is shown makes it jump): offsets from `GetMonthInfo(0)`, no
  `SetAbsMonth` while `CalendarFrame` is shown. `eventID` 301 still to check in game.
- Time: `GetGameTime()` (realm), `GetLocalGameTime()` (local), `GetServerTime()`, `C_DateAndTime.GetServerTimeLocal()`.
  The game's clock: `GameTime_GetTime` takes local time when `timeMgrUseLocalTime` is on, else `GetGameTime()`;
  24-hour format by `timeMgrUseMilitaryTime` (both account-wide, default 0).
- `CHAT_MSG_MONSTER_YELL` (and `_EMOTE`, `CHAT_MSG_RAID_BOSS_EMOTE`): `SecretInChatMessagingLockdown`; text, names and
  the GUID (12th value) can be secret, `C_ChatInfo.InChatMessagingLockdown()` tells. `BroadcastText` still has no yell
  text: the winner yell can only be told by Riggle's NPC ID.
- `QUEST_TURNED_IN (questID, xpReward, moneyReward)`, not secret. The title "Master Angler %s" is CharTitles 1313,
  **Mask_ID 37** (`IsTitleKnown(37)`, `KNOWN_TITLES_UPDATE`), readable in a fight, unlike the aura. The aura 1299323
  lasts **156 h (6 d 12 h)**, not a full week. Items: 19807 and the rare fish expire 4 h after the catch
  (`DurationInInventory` 14400); 19808 still has no `ItemSparse` row.
- `GameObjects` has no row for 180248 (it spawns only during the contest).

### Data we hold

- The seed (epoch 20): 1505 Speckled Tastyfish in 48 cells, all on map 1434, from 46 players; 15 of them caught 40
  or more over time. Top places: Yojamba Isle / Zuuldaia (217), Grom'gol / Savage Coast (204 and 165), the Bloodsail
  Compound coast (184 and 181), Nek'mani (133). Rare fish: 19803 6, 19805 3, 19806 4, 19808 0. Cells carry no time and
  no pool part, so a contest's own miss rate or pace cannot be read from them; the catalog's spots of 19807 are the
  contest's places, because the school is its only source.
- The author's own record: 63 Tastyfish (37 at Yojamba Isle); no rare fish, coin, pole, title or quest.

### Other addons (CurseForge, updated 2026-11-29 to 2026-12-09)

OneCast (the fullest: countdown, checklist, pace forecast, alert and waypoint at 40, a result summary, records,
win by quest or coin), Forever Fishing (the dates in realm and local time), FishMate (countdown and counter), Hooked
(a chime 15 min before, counter, a crown for the week, a "Scan fish prices" button above the auction house), Fishbringer
Reloaded (countdown, a notice 15 min before). None reads the calendar or tells the winner yell by NPC ID. Players ask
on the forums for: schools that stay up, fairness between layers, a time for OCE, a longer title. The Hooked features
above are from its CurseForge page: the copy in `static/examples/` (2.9.13) has no notice before the start, no
counter, and its scan control is a frame on `UIParent`, not on the auction house.

### The copies in `static/examples/` (updated by the author 2026-12-09)

- **ForeverFishing 0.9.315**: an "Upcoming events" tab in its journal with cards (requirements, where to fish, what
  to do, tips; skill numbers coloured by the player's skill), the next Sundays in realm and local time
  (`C_DateAndTime.GetCurrentCalendarTime` stepped by `AdjustTimeByDays`, absolute times from `GetServerTime()`:
  right in any realm zone), the running contest as "Now"; 14:00-16:00 fixed, the turn-in hour ignored, no calendar.
  A chat link to Jang at 27.4, 76.8; school spawns not tracked. Its own achievements need Tastyfish and the rare fish.
  No notices, counter, yells, quest or title. Its guide says the pools stay up until the end (matches the hotfix) and,
  wrongly, that Riggle's apprentice pays for Tastyfish in fives (Classic).
- **FishingForever 2.3.16**: `FB_Tournament.lua` is a guild/raid tournament of its own, not the Extravaganza;
  `FBI.Extravaganza` is still dead code. A status line on Sundays ("Today at 14:00 (Starts in ...)", "LIVE NOW!
  (... left in STV)", "Ended for today") in its tooltip, watcher panel and HUD; realm hour with the local weekday
  (wrong near midnight). A catch of 19807 or a rare contest fish logs a "School of Tastyfish" at the player's position,
  so the player builds a school map. Trophy tags for the rare fish and 19808; its codex gives the Classic either/or
  prize.
- **FishFry 2.1.8**: reference data and guide text only, no runtime contest code. Jang at **26.73, 76.33**, marked
  verified from players; three broad coast points (north 25.06, 19.13; east 41.68, 59.22; south 32.53, 81.68); Jang's
  five prizes for the coin; Surfer Shoes: water walking 5 min on use, ended by an attack or damage, 1 h cooldown; the
  Hook: water breathing and 25 % swim speed. Still says "first 50".
- **ClassicFishinVibes** (new): a vendor-gold tracker with a guild leaderboard; nothing of the contest, and broken on
  Forever (`GetItemInfo`, the pole found by its English name).
- OneCast 1.0.9 and Hooked 2.9.13 unchanged (2026-11-23). None of the copies anchors anything to `AuctionHouseFrame`.

### The addon of 1.9.0 (integration)

- The window has three tabs (What can be caught here, Catalog, Best places): the contest's would be the fourth. Tabs
  are chained from x = 12 without wrapping in a 580 px window; four auto-sized tabs come to about 520-560 px in
  English (not measured), so longer translations may not fit.
- The minimap menu already has "Catalog" (spec 024); its texts are built when it opens (a countdown entry is fixed
  for that opening). Toasts have three kinds (`default`, `gain`, `warning`, spec 034); a red warning plays the warning
  sound. The rare loot sound plays only in fishing mode with the fishing sounds on (`Fishing/Sound.lua`), already for
  every green item, so the rare contest fish have it there.
- `MapPin.Set` is documented as answering a player's click and may raise the "replace the pin" popup: an automatic pin
  at 40 needs a decision.
- No realm-time, calendar, yell or quest code in the addon yet; `Camp.lua`'s timers are the model for thresholds.
- Indicator: a line under the session timer can follow its 1 s update.

### The auction house button (the second change)

> Superseded: spec 038 was redesigned on 2026-12-09 and shipped in 1.9.1 as the auction house's "Fish" tab
> (`UI/AuctionTab.lua`, LibAHTab, `settings.auctionTab`; `specs/038-auction-scan-button/`). `UI/AuctionButton.lua`
> never shipped. The notes below are kept as they were.

- `AuctionHouseFrame` is 800 x 538, not movable, MEDIUM strata; nothing of Blizzard's sits above its top edge (the
  close button rises 3 px, the metal corner maybe a few). Auctionator puts nothing above the top edge (its tabs are at
  the bottom, its frames inside). TSM adds its own toggle button to Blizzard frames; UI packs and skins may move or
  resize the frame. One Forever addon (WoWCensus) moved its scan button into the search row after it overlapped
  Auctionator's tabs (2026-11-28).
- Hiding must touch only `UI/AuctionButton.lua`: `ns.UpdateScanButton` and `Auction.IsOffered` also drive the
  statistics window's scan button. A scan stays possible from the statistics window, the minimap menu and `/okf scan`.

## 13. Decisions agreed with the author (2026-12-09)

The second quiz, after section 12. Where it differs from section 11, this section wins; the rest of section 11 stands.

### Release

- Two releases: the scan button option first, as a small spec **038** and patch **1.9.1**; the contest helper (spec
  **025**) in the next release (1.10.0), after its in-game checks on a Sunday.

### 038: the scan button on the auction house

> Superseded by spec 038's redesign (the "Fish" tab, 1.9.1; see the note in section 12): the button, its Shift drag
> and "Reset position" never shipped.

- A checkbox "Show the scan button on the auction house" on the "Auction prices" page, on by default, applied at once
  (also with the auction house open). With the button hidden, a line says the scan is in the statistics window, the
  minimap menu and `/okf scan`. Only `UI/AuctionButton.lua` follows it, not the statistics window's scan button.
- The button moves by **Shift + drag**; a plain click still scans. Its place is kept relative to the auction house
  window, per account; a "Reset position" button on the same page; the button's tooltip names the Shift drag.
- While the prices come from Auctionator (`Prices.UsesAuctionator()`), the button is hidden anyway (spec 019), so the
  checkbox and "Reset position" are disabled; the checkbox keeps its value and takes effect again once Auctionator's
  prices are off.

### 025: the contest helper (changes to section 11)

- **Calendar**: the calendar only corrects the time when it lists the contest; a contest missing from it (the weekly
  holidays filter off) changes nothing, the realm clock's Sunday 14:00-16:00 rules.
- **First winners**: a toast "First winners: N" once per contest, at Riggle's first winner yell heard (told by NPC ID),
  with the warning sound of the Notifications page (its own switch); no warning about the schools (they stay since the
  hotfix of 2026-12-03). Under the "notices during the contest" switch. The window shows the winners heard (on the
  player's layer).
- **Pin on Riggle at 40**: set automatically, once per contest, when the count first reaches 40, also over the
  player's own pin (the game asks to replace it). Removed by the player, it is not set again; the window has the pin
  on a click.
- **A window of its own** instead of a tab: opened only by hand (the minimap menu's entry with its countdown,
  `/okf event`, a click on a contest toast), never by itself. Its contents are section 11's tab: status and countdown;
  progress; preparation; where to fish; rewards and exchange.
- **Where to fish**: the catalog's place list for Speckled Tastyfish (subzones and spots with chance and skill, a pin
  on a click), plus rows for Riggle, Jang and Fishbot with pins.
- **Own win**: at the turn-in of quest 8193, a loud toast "You are this week's Master Angler!" with the warning sound;
  the window shows "Master Angler until <date, time>" from the title (mask 37) and the aura's end.
- **Counter with pace**: "Tastyfish 23/40, ~18 min to 40, 1:12 left": the forecast after 3 or more Tastyfish and
  5 minutes of fishing in the contest, red when it falls after 16:00; no notice for it. Shown in the fishing mode
  indicator, the window and the compact statistics view, during the contest while the player is in Stranglethorn Vale.
- **The counter in the indicator** (the author's choice of three sketches): two short lines under the session timer,
  "Tastyfish 23/40" (white, green at 40) and "~0:18 to 40 · 1:12" (the forecast red when late; "1:12 left" before a
  forecast exists; "Bring them to Riggle" in green at 40). With the session timer off, the counter takes its line. It
  follows the timer's 1 s update. Two switches on the "Extravaganza" page, on by default: one for the indicator's
  lines, one for the compact statistics view; the window always shows the counter.
- **Compact statistics view**: the counter line during the contest (as above) and "Master Angler until <date>" while
  the title lasts.
- **Sounds of the loud toasts**: 40 Tastyfish and a rare contest fish play the rare loot sound (in fishing mode, by
  the fishing sounds' switch); the own win plays the warning sound (anywhere, by its switch).
- **No reminder** in the turn-in hour after 16:00 (the end notice at 16:00 says one hour is left to turn in).
- **Settings**: a page "Extravaganza" of its own, every switch on by default:
  - **"Extravaganza helper"** first, the main switch: off, the other rows are grey and nothing of the contest comes
    (notices, the toasts for 40, a rare fish and the win, the counter, the pin, the minimap tooltip's line), and the
    minimap menu has no "Extravaganza" entry; the window still opens by `/okf event`.
  - "Notices before the start": one switch for all four thresholds (1 day, 1 h, 30 min, 5 min).
  - "Notices during the contest": the start, the first winners, the end.
  - "Show the Tastyfish counter under the indicator": the fishing mode indicator's two lines.
  - "Show the Tastyfish counter in the compact statistics": the compact view's counter line and its "Master Angler
    until" line.
  - "Pin Riggle at 40".
  - No switch for the chat lines: each notice is a toast and a chat line, as the next-rank advice.
- **Which characters**: notices and toasts only on a character that knows Fishing; no switch.
- **Instances and fights**: a notice that falls in a dungeon, a raid, a battleground or a fight waits until the player
  is out, with the time it gives brought up to date, and is dropped once it no longer applies (the contest it announces
  has started or ended); no switch.
- **No summary** after the contest and no history of contests (as section 11).

## 14. Research: contest areas on the world map and the minimap (2026-12-09)

The author's request: a setting (on by default) that shows, on the world map and the minimap, where Speckled
Tastyfish and the rare contest fish were caught, as soft "fog" areas coloured by chance in 3-5 bands, green the best,
red the worst. No code yet; the quiz follows.

### What our data can show

- A place is `<map>:<range>:<cell>` on a 10 x 10 grid: on map 1434 a cell is about 638 x 425 yd (map size from
  `UiMapAssignment`; to check with `C_Map.GetMapWorldSize`). A cell keeps **one average point** of all its casts
  (`px`, `py`), not one per item, so a coastal cell's point can fall on land. Subzone groups are too coarse ("The Savage
  Coast" spans 6 cells): **one soft circle per cell**, radius about 100-150 yd, fits the data.
- The seed (epoch 20) holds Tastyfish in 17 cells (15 with 50 catches or more): 217, 204, 184, 181, 165, 133, 106,
  62, 59 ... down to 9. The rare fish are 1-2 catches per cell (19803 6 in all, 19805 3, 19806 4, 19808 none): bands
  of them would be noise.
- **The catalog's chance is diluted**: a cell's catches are the whole week's fishing, and the Tastyfish exist only in
  the contest. Its share says mostly how little else is fished there (cell 33: second most Tastyfish, 2.9 %; cell
  10: 47 catches, 80.9 %). A contest-only share cannot be computed: no cast keeps its time, and a school's catch has
  the bobber as its source like open water (V3). The **number of Tastyfish caught per cell** (normalised to the best
  cell) is the robust measure; it also reflects where players chose to fish, and the 1/5 weight cap per player.
- Filters: Tastyfish is caught from skill 75-149 up (13 in the lowest range); camp parts and the Water filter add
  nothing useful (no pool data).

### Drawing on the world map (client code, build 70685 = 71346 for these files)

- Forever does not change `Blizzard_MapCanvas`. `WorldMapFrame:AddDataProvider` is supported, and the canvas runs
  each provider's callbacks through `secureexecuterange`. The risk is `AcquirePin`: it marks the canvas dirty (writes
  `ScrollContainer.currentScale`) and calls the protected `SetPassThroughButtons` through
  `CheckMouseButtonPassthrough`.
- Forever reports (November 2026): hooks on `WorldMapFrame` (`hooksecurefunc` on `OnMapChanged`, `OnShow`, scale)
  tainted `currentScale` and broke the map in fights (forever-quest-markers #197, KstyleUI #680); pins drawn straight
  on the canvas vanished in fights (Hooked's journal note); HereBeDragons-Pins (BSD) no-ops `SetPassThroughButtons`
  for the same reason.
- Safe pattern: a data provider added once at login out of combat; **one permanent pin** acquired in `OnAdded`, its
  mouse off and `CheckMouseButtonPassthrough` a no-op, at an existing frame level type (`PIN_FRAME_LEVEL_FOG_OF_WAR`
  or `..._MAP_HIGHLIGHT`); the areas are textures of that pin's own pool, redrawn in `RefreshAllData`,
  `OnMapChanged` and `OnCanvasSizeChanged`, never by acquiring pins again. No hook on `WorldMapFrame`, no map ID, zoom
  or pan set, the map never opened. The zone map (`Blizzard_BattlefieldMap`, load on demand) takes the same provider.
- Sizes: the pin covers the canvas (`DenormalizeHorizontalSize(1)`), each area a texture at `x * w, -y * h`, its
  radius in yards over `C_Map.GetMapWorldSize(1434)`. On a parent map, `C_Map.GetMapRectOnMap(1434, shown)` places
  them; on the continent they shrink to a few pixels.
- Texture: no Blizzard soft "blob" fits (quest and dig site blobs are drawn by the engine from server data). Ship an
  own white radial gradient (alpha falloff) under `Media/`, tinted with `SetVertexColor`, `BLEND` mode.

### Drawing on the minimap

- `Blizzard_HybridMinimap` draws map art on the minimap itself: a child of `Minimap` with `clipChildren` and a mask;
  scale from `C_Minimap.GetViewRadius()` (yards, no zoom tables), the player from `C_Map.GetPlayerMapPosition`.
- Forever's minimap is always round (mask atlas `ui-hud-minimap-frame-generic-mask`, re-applied on a `rotateMinimap`
  change). Rotation: `rotateMinimap` and `GetPlayerFacing()` (nilable). None of these calls returns a secret value;
  `Minimap` is not protected. No report of minimap pins failing in Forever.
- Cost: move one container every frame (or a 0.05 s throttle), rebuild the textures only on `MINIMAP_UPDATE_ZOOM`, a
  zone change, or facing in rotate mode; nothing outside map 1434.

### Prior art

- No Forever addon draws areas: the examples draw point icons (FishingForever's school pins by hooks on the map,
  Hooked through HereBeDragons-Pins, ForeverFishing through a data provider). Questie's route layer (GPL, not to copy)
  is the nearest to soft areas on the minimap (a clipped child with a mask). Explorer's Footprint (MIT, retail) draws a
  heat map of a grid through a world map data provider.

### To check in game (VERIFY)

No blocked action in a fight after the map was opened with the areas on; the areas show on the map and stay in a
fight; the mask clips the minimap areas, also rotating; `GetViewRadius` indoors; the texture's look; the map size.

## 15. Decisions: contest areas on the maps (2026-12-09)

The quiz after section 14; part of spec 025.

- **What is drawn** (changed after the review, section 17): many small soft areas along the coast, one per square of a
  fine grid where players caught Speckled Tastyfish in the contest, not one circle per cell. The rare contest fish have
  no areas or marks of their own (too few catches; they come from the same schools).
- **Colour**: the number of Tastyfish caught in the square against the best square, in **4 bands**: green 75 % or
  more, yellow 50-75 %, orange 25-50 %, red under 25 %. Not the catalog's chance: it is diluted by the rest of the
  week's fishing (section 14).
- **Data**: everything the addon holds (the seed's contest map, other players' records, the own record), every skill
  range; the catalog's filters do not apply.
- **Maps**: the world map on Stranglethorn Vale, the zone map (Shift+M) and the minimap; not the continent map.
- **Settings** (on the "Extravaganza" page, grey with the main switch off; no switch in the contest window):
  - "Show catch areas on the maps": a checkbox, on by default; its tooltip carries the colours' legend.
  - "When": a choice of "On contest day" (the default: Sunday 13:00-16:00 realm time, from an hour before the start to
    the end) or "Always".
  - No opacity slider: one fixed opacity, checked in game.
- **No mouse** on the areas (no tooltip): the safe pattern of section 14.

## 16. Review of the decisions (2026-12-09)

A read of sections 11, 13 and 15 together, before the specs. What holds, what clashes, and the proposals the author
settled (marked **decided**: the author accepted all five on 2026-12-09).

### What holds

- The schedule (realm clock, the calendar only correcting it), the notices and their rules (one per account and
  threshold, only on a character with Fishing, held in instances and fights), the toasts with their sounds, the pin,
  the counter with pace, the settings (the main switch greys the page) and the window opened only by hand fit
  together, and each rests on an API fact of sections 7 and 12.
- The scan button option (038) is independent and small.

### Does the map show where to fish best?

Partly. The areas show **where the most Tastyfish were caught**, not where a school is most likely: the count follows
where players chose to fish (near Booty Bay and Grom'gol), the 1/5 weight cap per player, and the cell's single point
(the average of all casts in about 640 x 425 yd, which can fall on land). For a contest whose schools spawn all along
the coast this still answers the player's question "where do people catch them", and it is the only measure the data
supports (section 14). Two clashes:

1. **The window's "Where to fish" list uses the catalog's chance**, which is diluted (section 14), while the map uses
   counts: the list and the map would rank the places differently. **Decided**: the contest window's list shows and
   sorts by the Tastyfish caught (the map's measure, with its colour band), not the catalog's chance.
2. **"Paler with fewer than 50 catches"** uses the cell's catches of the whole week, which says nothing about the
   contest (cell 10 has 47 catches, 38 of them Tastyfish, and would be pale). **Decided**: paler when the cell holds
   fewer than 20 Tastyfish (one player's short session), not by the cell's total. Replaced by section 17: with the
   fine grid, paler when a square's Tastyfish come from a single player.

The legend (the setting's tooltip) should say what the colours mean: "where most Speckled Tastyfish were caught by
players of the addon".

### Does the window hold everything a player needs?

The status, the progress, the checklist, the places and the rewards are there. Missing is **the instruction**: how
the contest works and how to prepare. **Decided**: the window gets two tabs:

- **"Contest"**: the status and countdown, the progress (counter with pace, rare fish in the bags, first winners heard,
  Master Angler until), the preparation checklist (each line checked against the character, with a short advice when
  it fails), and where to fish (the list above, with the NPC rows).
- **"Guide"**: the rules (40 Speckled Tastyfish to Riggle Bassbait, the first 250 per game mode, schools only along the
  coast from 14:00 to 16:00 realm time, Riggle accepts fish one more hour, the fish expire 4 h after the catch), the
  preparation advice (Fishing 225 for no escapes, a lure, Hearthstone set to Booty Bay, free bag slots, the level of
  the coast's monsters and PvP in Stranglethorn on a PvP game mode), the rare fish and Fishbot's rewards, the coin and
  Jang's prizes and coin bags, where the NPCs stand. Static text through `ns.L`, with item links and icons.

The checklist's advice lines: Fishing below 225 (with the skill needed by the catch database's ranges), no pole in the
bags, no lure, fewer than 4 free bag slots (the rare fish and the coin need room).

### Smaller points

- **The first winners toast**: at the first yell the count is 1, so "First winners: N" always reads 1. **Decided**:
  the text "The first winner is announced" without a number; the window keeps the count.
- **The counter after a win or past 40**: after the turn-in the bags hold 0, and "Tastyfish 0/40" means nothing to a
  winner. **Decided**: after the player's win the indicator and the compact view show "Master Angler" instead of the
  counter for the rest of the contest; past 40 the first line reads "Tastyfish 45/40" and the second "Bring them to
  Riggle".
- Colours: green to red is hard for red-green colour blindness; the tooltip's legend with the band names and the
  paleness keep it readable. No colour-blind mode (not asked).
- The layers: the winners heard are the player's layer's (section 12); the window says so. No advice to change layers
  (reported as unfair on the forums).

## 17. Decision: the contest map from players' own points (2026-12-09)

The review (section 16) showed that one circle per cell sits at the average of all the week's casts in about 640 x
425 yd. The author wants a guide "fish here": every place shown, each in its colour, as patches along the coast.

### The data that allows it

- The harvest input (`seed/contributions.json`) keeps each player's record per cell with that player's own point
  (`px`, `py`, the sum over the record's casts). On map 1434, **162** player-cells hold Tastyfish, and **106** of them
  are at least half Tastyfish: a player who came for the contest, whose point is where they fished the schools (for
  example 13 of 14 catches at 24.7, 58.7; 17 of 20 at 33.5, 36.3; 9 of 9 at 31.8, 36.7).
- The addon itself holds the same kind of records at runtime: other players' records from the exchange
  (`CountedOthers()`) and the own record, each with its own point per cell. The bundled seed is merged into one point
  per cell, so it needs a table of its own.

### Decided

- **The contest map**: a fine grid of squares about 2 % of the map (about 130 x 85 yd on map 1434). Each "contest
  point" (a player's cell on map 1434 whose catches are at least half Speckled Tastyfish) adds its Tastyfish, with the
  catalog's weights, to the square under its point.
- **In the seed**: `npm run harvest` builds this grid from the harvest input and ships it in the seed as a new table
  (squares and their weighted Tastyfish, and how many players a square holds): no player IDs, names or epochs. The
  addon adds the contest points of the records it holds that the seed does not already hold (the rule of
  `CatchDB/Index.lua`) and of the own record.
- **Drawing**: one soft area per square that holds Tastyfish, a little larger than the square so the neighbours run
  together into patches along the coast; colour by the 4 bands of section 15 against the best square. **Paler** when a
  square's Tastyfish come from a single player (replacing "fewer than 20 Tastyfish" of section 16, which fits cells,
  not squares).
- **The window's "Where to fish" list** keeps the catalog's places (subzones and spots, a pin on a click) but shows and
  sorts them by the Tastyfish of the contest map summed over each place, with the colour band of its best square.
- **No change to the exchange**: the records and the protocol stay as they are; the seed format gains the table (an
  older client ignores it).
- The legend says what the colours mean: "where players of the addon caught the most Speckled Tastyfish in the
  contest". The areas still show where schools were fished, not how often a school spawned (the game records no
  spawns); since players fish where the schools are, the two nearly agree.
- To settle in the spec: the exact square size and area radius (checked on the map in game), the 50 % rule's edge
  cases (a cell fished both in and out of the contest by the same player), and the seed table's format and its test.
