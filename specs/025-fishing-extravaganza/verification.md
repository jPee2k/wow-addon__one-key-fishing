# Verification: The Stranglethorn Fishing Extravaganza Helper

The assumptions only the game can confirm; the code carries a `-- VERIFY(<id>)` marker for each until the author
confirms it in game or accepts it without a check. Steps: [quickstart.md](quickstart.md), "In game", and
`docs/checklists/extravaganza.md` (to write with the tasks). Most need a contest Sunday.

| ID | Where | Assumption | How to check | Status |
|---|---|---|---|---|
| V107 | `Contest/Schedule.lua`, the calendar | `C_Calendar.GetDayEvent` lists the contest on its Sunday as `calendarType` `"HOLIDAY"` with `eventID` 301 when the weekly holidays are shown in the calendar, with its realm start and end; with them hidden it lists none; `OpenCalendar` from addon code taints nothing | checklist step 2 | Open |
| V108 | `Contest/Schedule.lua`, the realm clock | The contest starts at 14:00 of `C_DateAndTime.GetCurrentCalendarTime` on the author's realm and ends at 16:00; Riggle takes fish until 17:00 | steps 1, 5, 10 | Open |
| V109 | `Contest/Notices.lua`, the yells | Riggle's winner yells come as `CHAT_MSG_MONSTER_YELL` whose 12th value is a readable GUID with NPC ID 15077 in Stranglethorn Vale; no yell of his in the first 5 minutes is a winner's | step 6 | Open |
| V110 | `GameData/Extravaganza.lua`, the NPC points | Riggle Bassbait, Jang and Fishbot 5000 stand at the points of the data file on map 1434 (sources differ: 27.4, 76.8; 27.6, 77.6; 26.73, 76.33) | step 7 | Open |
| V111 | `Contest/Progress.lua`, the win | The turn-in of quest 8193 fires `QUEST_TURNED_IN` with 8193; `IsTitleKnown(37)` is true after it; the aura 1299323's end is read out of combat | step 9 | Open |
| V112 | `UI/ContestWindow.lua`, the chat link | A `|Haddon:OneKeyFishing:event|h` link in a chat line is clickable and reaches `EventRegistry`'s `SetItemRef`; opening the window from it leaves nothing tainted | step 8 | Open |
| V113 | `UI/ContestMapLayer.lua`, the world map | One data provider with one permanent pin (mouse off, pass-through a no-op) draws the areas on the world map and the zone map and causes no blocked action in a later fight | step 3 | Open |
| V114 | `UI/ContestMapLayer.lua`, the minimap | The masked, clipping child of `Minimap` shows the areas inside the round edge, scaled by `C_Minimap.GetViewRadius()` and turned with `GetPlayerFacing()` when the minimap rotates, also indoors | step 4 | Open |
| V115 | `UI/ContestMapLayer.lua`, `Media/Textures/contest_area.tga` | The soft spot texture, an area of 1.6 squares and the fixed opacity make patches along the coast that read well on the map and the minimap; `C_Map.GetMapWorldSize(1434)` gives the map's yards | step 4 | Open |
| V121 | `GameData/Extravaganza.lua`, `WATER_WALKING` | 8827 is the Draught of Water Walking in Forever, as in the classic game (the guide names it) | the guide's Preparation names the draught; `/run print(C_Item.GetItemNameByID(8827))` | Open |
| V122 | `UI/ContestWindow.lua`, the camera buttons | `C_CVar.SetCVar("cameraDistanceMaxZoomFactor", "4")` from the guide's button out of combat lets the camera zoom out as far as `/console cameraDistanceMaxZoomFactor 4`; `C_CVar.GetCVarDefault` gives the game's default for "Default camera"; nothing is tainted | the guide's two buttons, then a fight | Open |
| V123 | `UI/ContestWindow.lua`, the guide's item links | A frame with `SetHyperlinksEnabled(true)` and the mouse off gets `OnHyperlinkEnter` / `OnHyperlinkClick` for the links of its font strings (the water walking items' tooltip and chat link), and the window still drags from the guide | the guide's water walking sentence: hover, Shift+click, drag | Open |
