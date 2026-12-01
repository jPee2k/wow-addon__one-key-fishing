# Notifications and messages

Every way the addon tells the player something: the channels it uses, how they differ, and each notice with its
text, channel, source and setting. Read it before adding a notice, so a new one takes the channel its kind already
uses. The texts are the English keys of `Locales/enUS.lua`; the player sees them in the addon's language.

## The channels

| Channel | How it shows | Code | How long | Switched by | Used for |
|---|---|---|---|---|---|
| Toast | a coloured line that rises and fades above the indicator; up to 4 lines, a new one pushes the others up | `ns.Toast(text, r, g, b, always)`, `UI/Toast.lua` | 3 s, the last second fading | "Show catch notifications" (`settings.toasts`), unless `always` | events of the moment while fishing: a catch, a miss, a warning the player should see now |
| Raid warning | the game's large text in the middle of the screen, with its sound | `RaidNotice_AddMessage(RaidWarningFrame, ...)`, `Fishing/Skill.lua` | the game's | "Remind me about the next Fishing rank" (`settings.skillCapWarning`) | the one notice that must not be missed: the skill cap |
| Chat line | a line in the default chat frame, prefixed with the addon's name | `ns.Print(msg, ...)`, `Core/Core.lua` | stays in the chat log | none | the answer to a key press or a command, and a problem the player acts on later (bag space, a missing key, an auction scan) |
| Popup | the game's dialog (`StaticPopup`) with buttons | `ns.ShowPopup(key, text, onAccept, acceptText, cancelText, onCancel, onHide)`, `Core/Core.lua` | until a button is pressed | none | a question (reset, replace, reload) or a one-time notice that needs to be read |
| Sound | a sound file of the addon (`Media/Sounds/VolumeNN/`) | `Fishing/Sound.lua` (`PlaySoundFile`) | the sound's length; every sound stops in a fight | "Play fishing sounds" (`settings.fishingSounds`) and its volume; only in fishing mode | the cast, the hook's answer, a rare catch |
| Indicator | the small frame of the fishing key: an icon, a label, the key, the session's time | `UI/Indicator.lua` | always while shown | "Show the action indicator and cast timer" (`settings.indicator`), "Show session fishing time under the indicator" (`settings.sessionTimer`) | what the fishing key does next, and why it cannot |
| Tooltip | lines in a tooltip on hover | `UI/ItemHooks.lua`, `ns.ShowItemTooltip`, row and button tooltips of `UI/` | while hovered | "Show catch chances in tooltips" (`settings.tooltipChances`) for the item lines | facts to look up: chances, places, a tag's meaning, why a button is disabled |
| Copy window | a window with selectable text | `ns.ShowCopyWindow(title, text)`, `UI/CopyWindow.lua` | until closed | none | `/okf debug` (English, not localized) |
| Chat filter | hides lines the game would print | `ChatFrameUtil.AddMessageEventFilter`, `Exchange/Channel.lua`, `Exchange/Comm.lua` | | none | the hidden channel's own lines; "No player named ..." after an addon whisper to a player who went offline |

How they differ:

- **Toast or chat.** A toast is for what happens at the water (it is gone in 3 seconds and cannot be scrolled
  back); a chat line is for what the player may need later, or the answer to something they pressed. A warning about
  the next rank goes to both.
- **`always` toasts.** A toast passes `always` when it answers the player's own click (the map pin) or has a setting of
  its own (the skill, camp bonus and Luremaster warnings, a new trophy); catch and miss lines follow "Show catch
  notifications".
- **Colours of a toast.** White: a fact (a catch, the map pin). Gold (`1, 0.82, 0`): a warning or a new trophy. Orange
  (`1, 0.55, 0.1`): the skill cap. Red (`1, 0.4, 0.4`): nothing caught, the game refused the pin.
- **Layers.** A module of layers 1 and 2 never shows a frame: it fires a message (`SKILL_WARNING`,
  `CAMP_BONUS_WARNING`, `LURE_WARNING`, `MAP_PIN_SET`, `ITEM_FIRST_CAUGHT`) and `UI/Toast.lua` shows it. `ns.Print`
  and `ns.ShowPopup` are layer 0 and may be called from any layer; the raid warning of `Fishing/Skill.lua` is the game's
  own frame.
- **Language.** Every text goes through `ns.L`, except the `/okf` command list and the debug report.

## Every notice

### Toasts (`UI/Toast.lua`)

| Notice | Text | Colour | Source | Setting |
|---|---|---|---|---|
| A catch | "Caught: %s" (the items, "x2" for a stack) | white | `FISH_CAUGHT` (`Catch/Catch.lua`) | catch notifications |
| A miss | "Nothing caught" | red | `FISH_MISSED` | catch notifications |
| A new trophy | "New trophy: %s (%d/%d)", in place of its "Caught" line | gold | `ITEM_FIRST_CAUGHT` (`CatchDB/CatchDB.lua`) with the cast's `FISH_CAUGHT` (spec 023) | always |
| A rank can be learned | "You can learn %s Fishing now." | gold | `SKILL_WARNING(text, false)` (`Fishing/Skill.lua`); also a chat line | "Remind me about the next Fishing rank" (`skillCapWarning`) |
| The skill cap | "Fishing skill capped (%d/%d): learn %s Fishing to go on." and, with a low level, "%s Fishing needs character level %d." | orange | `SKILL_WARNING(text, true)`; also a raid warning (once per rank) and a chat line | `skillCapWarning` |
| A camp bonus ends soon | "The Fishing Rack bonus ends in 5 minutes." / "The Fishing Hut bonus ends in 5 minutes." | gold | `CAMP_BONUS_WARNING` (`Fishing/Camp.lua`, spec 020) | "Warn when a camp bonus is ending" (`campBonusWarning`) |
| A camp bonus ended | "The Fishing Rack bonus has ended." / "The Fishing Hut bonus has ended." | gold | `CAMP_BONUS_WARNING` | `campBonusWarning` |
| Luremaster has no lure | "Luremaster works only with a lure on the pole, and there is none in your bags." (the first cast of fishing mode once the rank and the pole's enchant are read) | gold | `LURE_WARNING` (`Fishing/Luremaster.lua`, spec 028) | "Warn when Luremaster has no lure" (`luremasterWarning`) |
| The map pin is set | "Map pin: %s. Open the world map to see it." | white | `MAP_PIN_SET(placeName)` (`Core/MapPin.lua`) | always (answers a click) |
| The map pin was refused | "The game did not accept the map pin." | red | `MAP_PIN_SET(nil)` | always |

### Raid warning

| Notice | Text | Source | Setting |
|---|---|---|---|
| The skill cap | the cap toast's text | `Fishing/Skill.lua`, once per rank | `skillCapWarning` |

### Chat lines (`ns.Print`)

| Notice | Text | Source |
|---|---|---|
| Fishing mode on / off | "Fishing mode %s." with "ON" (green) or "OFF" (red) | `Fishing/Mode.lua` |
| Fishing mode refused | "Cannot enter fishing mode in combat."; "Cannot enter fishing mode while dead." (spec 033); "Fishing mode needs a free bag slot for %s." | `Fishing/Mode.lua`, `Fishing/Gear.lua` |
| A fight starts during a Fishing cast with "Leave fishing mode when attacked" on (the weapons stay in the bags) | "Press %s to take your weapons back." with the first toggle key (instead of "Leaving fishing mode after combat."; spec 033) | `Fishing/Mode.lua` |
| The fishing key pressed when it cannot act (the same line at most every 5 s) | "Fishing mode is off. Press your 'Toggle fishing mode' key first."; "Leaving fishing mode after combat."; "The fishing key is paused in combat." | `Fishing/Mode.lua` |
| Settings restored after a crash or a logout in fishing mode | "Restored game settings from an unfinished fishing session." | `Fishing/Mode.lua` |
| The toggle key without Fishing or a binding | "You have not learned Fishing."; "No key is bound to 'Fishing action'. Bind one in Options -> Keybindings -> AddOns -> OneKeyFishing." | `Fishing/Action.lua` |
| The gear swap cannot find or store something | "No fishing pole found in your bags."; "%d fishing item(s) are not in your bags."; "No free bag space to take off %s." | `Fishing/Gear.lua` |
| Alt-click on an item (add or remove it as a fishing item) | the item's link and the result; red when refused | `UI/ItemHooks.lua` |
| A lure or a fished container fails | "Cannot apply %s, skipping it until fishing mode is turned on again."; "Not enough bag space to loot %s. It will be opened again when you free a bag slot."; "Cannot open %s, skipping it for this session." | `Fishing/Bags.lua` |
| The next rank | the rank toast's text with the trainer's map link (`MapPin.Link`); the cap line at every entry into fishing mode | `Fishing/Skill.lua` |
| The auction scan | "Scanning auction prices of %d item(s)..."; "Auction scan finished: %d of %d price(s) found."; "Auction scan stopped: %d of %d price(s) found."; "Auction scan stopped: the auction house does not answer (%d of %d price(s) found). Log out and back in."; "Nothing to scan yet: catch some fish first."; why a scan cannot start | `Catch/Auction.lua` |
| The hidden channel gave up its slot | "OneKeyFishing left its hidden channel to free a chat channel slot. Try joining again." | `Exchange/Channel.lua` |
| `/okf share` | "Shared database" and the state lines | `Exchange/ShareGame.lua` |
| Saved data of a newer version | "Your saved data comes from a newer version of OneKeyFishing. Update the addon to avoid problems." | `Core/Core.lua` |
| The client's language has no translation (once) | "Your game client has no translation, so the addon is in English. Others, such as %s, are in /okf config." | `Core/Core.lua` |
| `/okf` | the command list (English) | `Core/Core.lua` |
| Settings cannot open | "Settings cannot be opened in combat."; "Settings panel is not available in this client." | `UI/Settings.lua` |

### Popups (`ns.ShowPopup`)

| Popup | Text | Buttons | Source |
|---|---|---|---|
| The catch exchange notice (once, nothing is exchanged before it is closed) | "OneKeyFishing now shares your catches under a random ID ..." and how to turn it off | "Got it", "Settings" | `UI/ShareNotice.lua` (`Share.NoticeOwed`) |
| Reset the session's statistics | "Reset the fishing statistics of this session?" | "Yes", "No" | `UI/StatsFrame.lua` |
| Reset every statistic | "Delete ALL fishing statistics of this character?" | "Yes", "No" | `UI/StatsFrame.lua` |
| Replace the map pin | "Replace your map pin with this place?" | "Replace", "Cancel" | `Core/MapPin.lua` |
| A new language | "The language changes after reloading the interface." | "Reload now", "Later" | `UI/Settings.lua` |
| The game's channel password popup | (the game's) | closed by the addon when its hidden channel turns out to be locked | `Exchange/Channel.lua` |

### Sounds (`Fishing/Sound.lua`)

| Sound | When |
|---|---|
| bell | the line is cast (`FISHING_CAST_START`) |
| hook | the hook press is answered: a catch (`FISH_CAUGHT`) or the fish got away (`FISH_ESCAPED`) |
| rare | a catch with an Uncommon or better item, or a trophy new to the account (`ITEM_FIRST_CAUGHT`), a moment after the hook; once per cast |

### Indicator (`UI/Indicator.lua`)

| State | Label |
|---|---|
| The key casts, hooks, applies a lure, opens a fished container | "Cast", "Hook!", "Apply lure", "Open" |
| The bobber is out of reach | "No bobber" (red) |
| A fight dropped the key | "Paused in combat" (gold) |
| Session time | the time fished this session, under the label; the cast timer while the line is out |
| Hover | "Drag to move. Lock it in the settings." |

### Tooltips

| Where | What it adds | Source |
|---|---|---|
| Any item tooltip (bags, auction house, links, the addon's rows) | "Caught in:" and up to three places with their chances; the best place's camp bonus line; its Luremaster line (spec 028); the auction price | `UI/ItemHooks.lua`, `Catch/Prices.lua` |
| A row of the catch lists | the item's tooltip with the row's camp bonus and Luremaster lines; an item the client does not know yet: "Unknown item", where it was reported, its ID | `ns.ShowItemTooltip`, `UI/CatchHere.lua`, `UI/CatalogTab.lua` |
| The minimap button | fishing mode's state, the next rank, "Likely catch here:", how to use the keys | `UI/Minimap.lua` |
| A filter button | its state and what it does (Skill, Camp bonus, Luremaster) | `UI/CatchHere.lua`, `ns.ShowSkillTooltip` |
| A disabled button | why it is disabled | `ns.ShowReasonOnHover` |
