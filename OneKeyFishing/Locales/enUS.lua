-- English, the base language. Keys are the English text itself and every entry is `true` ("use the key").
-- Every text the code looks up through L is listed here and vice versa (`npm run check`). A translation is a
-- Locales/<code>.lua file listed after this one in the TOC; it registers itself through ns.AddTranslation
-- (see Localization.lua and docs/languages.md).
local _, ns = ...
local L = ns.L

ns.AddTranslation("enUS", "English", function() end)

-- Core.lua
L["Fishing action (cast / hook)"] = true
L["Toggle fishing mode"] = true
L["Your saved data comes from a newer version of OneKeyFishing. Update the addon to avoid problems."] = true
L["Your game client has no translation, so the addon is in English. Others, such as %s, are in /okf config."] = true

-- Gear.lua
L["Fishing pole set."] = true
L["This item cannot be used as fishing gear."] = true
L["Already in the list."] = true
L["Added."] = true
L["Fishing pole: automatic (best in bags)."] = true
L["Removed from fishing gear."] = true
L["No fishing pole found in your bags."] = true
L["Not in your bags: %s"] = true
L["Not in your bags."] = true
L["No free bag space to take off %s."] = true
L["Fishing mode needs a free bag slot for %s."] = true
L["an item"] = true

-- Bags.lua
L["Cannot apply %s, skipping it until fishing mode is turned on again."] = true
L["Not enough bag space to loot %s. It will be opened again when you free a bag slot."] = true
L["Cannot open %s, skipping it for this session."] = true

-- Action.lua
L["You have not learned Fishing."] = true
L["No key is bound to 'Fishing action'. Bind one in Options -> Keybindings -> OneKeyFishing."] =
    true

-- Mode.lua
L["Cannot enter fishing mode in combat."] = true
L["Cannot enter fishing mode while dead."] = true
L["Fishing mode %s."] = true
L["ON"] = true
L["OFF"] = true
L["Restored game settings from an unfinished fishing session."] = true
L["Fishing mode is off. Press your 'Toggle fishing mode' key first."] = true
L["The fishing key is paused in combat."] = true
L["Leaving fishing mode after combat."] = true
L["Press %s to take your weapons back."] = true

-- Auction.lua
L["Scanning %d/%d"] = true
L["Scan fish prices"] = true
L["Auction scan finished: %d of %d price(s) found."] = true
L["Open the auction house first."] = true
L["Nothing to scan yet: catch some fish first."] = true
L["Scanning auction prices of %d item(s)..."] = true
L["Auction scan stopped: %d of %d price(s) found."] = true
L["Auction scan stopped: the auction house does not answer (%d of %d price(s) found). Log out and back in."] = true
L["The auction house does not answer. Log out and back in to bring it back."] = true
L["Auction house not answering"] = true

-- Skill.lua
L["Apprentice"] = true
L["Journeyman"] = true
L["Expert"] = true
L["Artisan"] = true
L["Any fishing trainer teaches it (capitals and towns; the minimap can track trainers)."] = true
L["Buy the book \"%s\" from %s in %s, %s."] = true
L["Do the quest \"%s\" from %s at %s, %s."] = true
L["%s Fishing needs character level %d."] = true
L["Map pin"] = true
L["Fishing skill capped (%d/%d): learn %s Fishing to go on."] = true
L["You can learn %s Fishing now."] = true
L["Next rank: %s Fishing, from skill %d."] = true
L["Next rank: %s Fishing, from skill %d and character level %d."] = true
L["Next rank: %s Fishing, from character level %d."] = true
L["Next rank: %s Fishing, ready to learn."] = true

-- UI/CopyWindow.lua
L["Click the text, then Ctrl+A and Ctrl+C to copy."] = true

-- UI/Indicator.lua
L["Cast"] = true
L["Hook!"] = true
L["Apply lure"] = true
L["Open"] = true
L["No bobber"] = true
L["Paused in combat"] = true
L["Drag to move. Lock it in the settings."] = true

-- UI/Toast.lua
L["Caught: %s"] = true
L["Nothing caught"] = true

-- Core/MapPin.lua and its toasts in UI/Toast.lua
L["The game did not accept the map pin."] = true
L["Map pin: %s. Open the world map to see it."] = true
L["Replace your map pin with this place?"] = true
L["Replace"] = true

-- UI/StatsFrame.lua
L["Pin"] = true
L["Time fishing"] = true
L["Time casting"] = true
L["Casts"] = true
L["Cut short"] = true
L["Catches"] = true
L["Catches per hour"] = true
L["Value"] = true
L["Gold per hour"] = true
L["OneKeyFishing - Statistics"] = true
L["Session"] = true
L["This zone"] = true
L["All time"] = true
L["Best catches (all time)"] = true
L["Best catches (this session)"] = true
L["Quality"] = true
L["Rarity"] = true
L["Nothing caught this session yet."] = true
L["Pieces caught: %d"] = true
L["Value when caught: %s"] = true
L["Per piece: %s"] = true
L["Fold to the session"] = true
L["Unfold the window"] = true
L["%dk"] = true
L["Zones (all time)"] = true
L["Reset session"] = true
L["Reset the fishing statistics of this session?"] = true
L["Reset all"] = true
L["Delete ALL fishing statistics of this character?"] = true
L["Scan auction prices"] = true
L["Fishing skill: %d/%d %s%s"] = true
L["(+%d this session)"] = true
L["Fishing is not learned."] = true
L["Values: higher of vendor and auction price (scanned %s)"] = true
L["%dm"] = true
L["%dh %02dm"] = true
L["Values: vendor price (scan the auction house for market prices)"] = true
L["%d catches, %s"] = true
L["1 catch, %s"] = true
L["No catches yet."] = true
L["Time"] = true
L["Results"] = true
L["Money"] = true
L["Refresh"] = true
L["Time in fishing mode. Paused while AFK if that option is on."] = true
L["Time with the bobber in the water."] = true
L["Fishing casts made in fishing mode."] = true
L["Casts that brought loot."] = true
L["Casts the game ended without loot: no fish hooked, or the line ran out. Not those you cut short."] = true
L["Casts you ended before the game did: a recast, a step, another spell."] = true
L["Catches per hour of fishing time. Updated with every cast and with Refresh."] = true
L["Items caught, at the higher of vendor and auction price; with few lots listed, the vendor price."] = true
L["Each catch keeps the price of the moment it was caught."] = true
L["Waiting for a fresh auction price (up to 7 days): %d"] = true
L["Value per hour of fishing time. Updated with every cast and with Refresh."] = true

-- UI/CatchHere.lua and the tabs of UI/StatsFrame.lua
L["Statistics"] = true
L["What can be caught here"] = true
L["Skill: Up to %d"] = true
L["Skill: All"] = true
L["Up to %d"] = true
L["Up to %d (yours)"] = true
L["All (%d+)"] = true
L["All (%d+) (yours)"] = true
L["Catches with skill up to %d."] = true
L["Catches with any skill."] = true
L["Misses only with skill %s."] = true
L["Nothing caught: little data"] = true
L["Source: %s"] = true
L["All"] = true
L["Only mine"] = true
L["%d catches"] = true
L["1 catch"] = true
L["Nothing caught: %s"] = true
L["Numbers for the whole map: few catches at this spot."] = true
L["Little data"] = true
L["Nothing has been caught here yet."] = true
L["and %d more"] = true
L["No bundled data in this version: only your own catches are shown."] = true
L["No bundled data in this version."] = true
L["The game does not show this place on the map."] = true
L["Item"] = true
L["Chance"] = true
L["Per catch"] = true
L["Price"] = true


-- Prices (the few-lots mark in both tabs)
L["few lots"] = true
L["Auction price (OneKeyFishing): %s (few lots)"] = true
L["Auction price (OneKeyFishing): %s"] = true

-- Debug.lua
L["OneKeyFishing - debug report"] = true

-- UI/Settings.lua
L["Auto loot while fishing"] = true
L["Show the interact icon over the bobber"] = true
L["Leave fishing mode when attacked"] = true
L["Equip fishing pole and fishing gear"] = true
L["Apply lures automatically"] = true
L["Open clams and fished containers"] = true
L["Show the action indicator and cast timer"] = true
L["Lock the indicator position"] = true
L["Show catch notifications"] = true
L["Show session fishing time under the indicator"] = true
L["Open the compact statistics with fishing mode"] = true
L["Pause the fishing timer while AFK"] = true
L["Remind me about the next Fishing rank"] = true
L["Use auction prices for catch value"] = true
L["Zoom the camera while fishing"] = true
L["Show the minimap button"] = true
L["not bound"] = true
L["Keys"] = true
L["Change them in Options -> Keybindings -> OneKeyFishing."] = true
L["WoW names punctuation keys (' ; [ , .) by keyboard language: bind them in both slots, once per language."] = true
L["Features"] = true
L["Auto loot, bobber icon and gear changes apply the next time you enter fishing mode."] = true
L["Camera distance while fishing:"] = true
L["Actions"] = true
L["Debug report"] = true
L["Open statistics"] = true
L["Reset indicator position"] = true
L["Fishing action: %s      Toggle fishing mode: %s"] = true
L["Remove"] = true
L["Fishing gear"] = true
L["Fishing pole"] = true
L["Use the best pole automatically"] = true
L["Add an item"] = true
L["Your items"] = true
L["Add all"] = true
L["Lure hat"] = true
L["Slot taken by %s"] = true
L["No fishing gear in your bags."] = true
L["Add an item from Your items above, or Alt+Click it in your bags when this window is closed."] = true
L["Alt+Click it again to remove it. You can also type an item's name."] = true
L["Add an item from Your items above, or type its name. Remove it with Remove in the list."] = true
L["Alt+Click items to add or remove fishing gear"] = true
L["Item not found. Check the name, or Alt+Click the item in your bags."] = true
L["Item not found. Check the name."] = true
L["Add"] = true
L["Added %d item(s)."] = true
L["No new items with a fishing bonus found."] = true
L["Extra fishing gear"] = true
L["No items yet."] = true
L["Chosen: %s (+%d)"] = true
L["Automatic, best in your bags: %s (+%d)"] = true
L["Automatic: no fishing pole in your bags."] = true
L["Settings cannot be opened in combat."] = true
L["Settings panel is not available in this client."] = true
L["Language:"] = true
L["Interface language"] = true
L["Game client language"] = true
L["Korean and Chinese may show as squares on a game client in another language."] = true
L["Pick English to get a readable interface back."] = true
L["The language changes after reloading the interface."] = true
L["Reload now"] = true
L["Later"] = true
L["Yes"] = true
L["No"] = true
L["Cancel"] = true

-- UI/ItemHooks.lua
L["OneKeyFishing: fishing gear (Alt+Click to remove)"] = true
L["OneKeyFishing: fishing gear"] = true
L["OneKeyFishing: Alt+Click to add to fishing gear"] = true

-- UI/Minimap.lua
L["Pin: next Fishing rank"] = true
L["Leave fishing mode"] = true
L["Enter fishing mode"] = true
L["Settings"] = true
L["Fishing mode: %s"] = true
L["Fishing skill: %d/%d %s"] = true
L["Session: %d catches, %s"] = true
L["Session: 1 catch, %s"] = true
L["Fishing key:"] = true
L["Toggle mode key:"] = true
L["How to use: press the toggle key, then the fishing key to cast,"] = true
L["and the same key again when the bobber splashes."] = true
L["Alt+Click items in your bags to add fishing gear."] = true
L["Left-click: toggle fishing mode"] = true
L["Shift+Left-click: statistics"] = true
L["Right-click: menu"] = true
L["Drag: move this button"] = true

-- Share.lua
L["OneKeyFishing now shares your catches under a random ID with your guild, group and friends who use it."] = true
L["No character names are sent, but the players you exchange with can tell which ID is yours."] = true
L["Turn it off in Options -> AddOns -> OneKeyFishing -> Shared database."] = true
L["Got it"] = true
L["Shared database"] = true
L["Shared catch database is off"] = true
L["Waiting for you to read the notice"] = true
L["Exchange unavailable: the game refuses addon messages"] = true
L["Exchange paused: in combat"] = true
L["Exchange paused: in an instance"] = true
L["Exchange paused: loading screen"] = true
L["Exchange paused: the game restricts addon messages here"] = true
L["Exchange paused: the game asked to slow down"] = true
L["Nobody to exchange with right now"] = true
L["Exchange: %d players, %s ago"] = true
L["Exchange: 1 player, %s ago"] = true
L["Exchange: waiting for the first exchange"] = true
L["Bundled data: version %d, %d places"] = true
L["Records held: %d, %d places"] = true
L["Players heard in the last hour: guild %d, group %d, friends %d, Battle.net %d"] = true
L["Players exchanged with in the last hour: %d"] = true
L["Last exchange: %s ago"] = true
L["Last exchange: none yet"] = true
L["Traffic in the last hour: %d KB"] = true

-- UI/Settings.lua: the Shared database page
L["Use the shared catch database"] = true
L["Your catches (items, counts, map cells, the average spot you fish from) are shared under a random ID."] = true
L["They go to addon users in your guild, group and friends list. No names or gear."] = true
L["The players you exchange with can tell which ID is yours."] = true
L["Turned off: nothing is sent or received, and other players' data is not counted."] = true

-- UI/CatchHere.lua: other players' catches
L["%d catches from %d players"] = true

-- UI/CatchHere.lua: items the game client does not know yet (part 3)
L["Unknown item"] = true
L["The game has not shown this item yet."] = true
L["Reported by %d players on this map"] = true
L["In the bundled data"] = true
L["Item ID: %d"] = true

-- Channel.lua: the hidden public channel (part 3)
L["OneKeyFishing left its hidden channel to free a chat channel slot. Try joining again."] = true

-- UI/Settings.lua: the public channel (part 3)
L["Use the public channel"] = true
L["With the public channel on, they also go to every other addon user, through a hidden chat channel."] = true
L["Anyone who joins that channel by its name can see which characters in it use the addon."] = true

-- Share.lua: the public channel (part 3)
L["OneKeyFishing now shares your catches under a random ID with other players who use it."] = true
L["It reaches your guild, group and friends, and anyone else through a hidden chat channel."] = true
L["Public channel: in use"] = true
L["Public channel: in use (fallback channel %d)"] = true
L["Public channel: off"] = true
L["Public channel: no free chat channel slot"] = true
L["Public channel: locked or refused by the game"] = true
L["Public channel: you left it, back at the next login"] = true
L["Public channel: waiting"] = true
L["Players heard in the last hour: guild %d, group %d, friends %d, Battle.net %d, channel %d"] = true

-- Catalog.lua: the catch catalog (part 4)
L["Unknown zone (%d)"] = true

-- Catalog.lua: spots
L["%s (%s)"] = true
L["No exact spot"] = true

-- UI/CatalogTab.lua, UI/StatsFrame.lua, UI/CatchHere.lua: the catch catalog (part 4)
L["Catch catalog"] = true
L["Search by item name"] = true
L["Zones: %d"] = true
L["Back"] = true
L["Place"] = true
L["Skill"] = true
L["Counting the catch..."] = true
L["Nothing has been caught yet."] = true
L["The catalog fills with your catches, the bundled data and, with sharing on, other players' catches."] = true
L["You have not caught anything yet."] = true
L["No item matches the search."] = true
L["No data for this item under these filters."] = true
L["Click an item to see where else it is caught."] = true

-- UI/CatalogTab.lua: the map pin (part 4)
L["Set a map pin here"] = true

-- Catalog.lua, UI/ItemHooks.lua, UI/Minimap.lua, UI/Settings.lua: catch chances in tooltips (part 4)
L["%s (%d players)"] = true
L["Caught in:"] = true
L["Likely catch here:"] = true
L["Show catch chances in tooltips"] = true

-- UI/CatchHere.lua, UI/CatalogTab.lua: the Water filter (part 4)
L["Water: %s"] = true
L["Everywhere"] = true
L["Open water"] = true
L["Pools"] = true
-- Fishing/Sound.lua, UI/Settings.lua, UI/Minimap.lua: the fishing sounds (spec 013)
L["Sound effects"] = true
L["Play fishing sounds"] = true
L["A bell rings when you cast, and a sound plays when you hook."] = true
L["A notification follows when the loot holds an Uncommon or better item."] = true
L["Only while fishing mode is on; silent in a fight."] = true
L["Turn fishing sounds on"] = true
L["Turn fishing sounds off"] = true
-- UI/Settings.lua: the volume of the fishing sounds (spec 013)
L["Volume"] = true
L["%d%%"] = true
-- UI/Settings.lua: game sound in the background while fishing (spec 013)
L["Fishing sound in the background"] = true
L["All game sound keeps playing while the game window is in the background."] = true
L["Only while fishing mode is on; your own game setting comes back when the mode ends."] = true
-- UI/Settings.lua: the splash focus (spec 013)
L["Splash focus while fishing"] = true
L["Music, ambience and dialog are silenced and sound effects raised, so the bobber's splash stands out."] = true
L["Lifted in a fight; everything comes back when fishing mode ends."] = true
-- Catalog.lua, UI/CatchHere.lua, UI/CatalogTab.lua: the item kinds (spec 014)
L["Fish"] = true
L["Containers"] = true
L["Potions & drinks"] = true
L["Reagents & herbs"] = true
L["Other"] = true
-- Catalog.lua, UI/CatalogTab.lua, UI/Toast.lua: the kinds Trophies and Quest, the trophy collection (spec 023)
L["Trophies"] = true
L["Quest"] = true
L["%s (%d/%d)"] = true
L["New trophy: %s (%d/%d)"] = true
-- Catalog/BestPlaces.lua, UI/BestPlacesTab.lua, UI/PlaceList.lua, UI/Minimap.lua: the best places (spec 024)
L["Best places"] = true
L["Catalog"] = true
L["Level"] = true
L["No subzone"] = true
L["Safe for me: %s"] = true
L["A town of the Alliance"] = true
L["A town of the Horde"] = true
L["Every spot here is in a town of the other faction."] = true
L["On"] = true
L["Off"] = true
L["Continent: %s"] = true
L["Nothing matches the filters."] = true
L["%d%% of the catch here has no price: the gold may be higher."] = true
L["%s: %s chance, %s each, %d%% of the gold"] = true
L["Kinds: All"] = true
L["Kinds: %d of %d"] = true
L["The kind filter hides every item."] = true
L["The kind filter hides the matches."] = true
-- Catalog.lua, UI/CatalogTab.lua: the order of the catalog's list (spec 017)
L["Sort: %s"] = true
L["Name"] = true
L["No price"] = true

-- Auctionator as a price source (specs/019-auctionator-prices): Auction.lua, Settings.lua, StatsFrame.lua
L["Prices come from Auctionator."] = true
L["Auction prices"] = true
L["Take prices from Auctionator"] = true
-- UI/Settings.lua: the auction house's Fish tab (UI/AuctionTab.lua, spec 038; the tab is named L["Fish"])
L["Show the Fish tab on the auction house"] = true
L["The scan stays in the statistics window, the minimap menu and /okf scan."] = true
L["Auctionator is not installed."] = true
L["This version of Auctionator is not supported."] = true
L["Auctionator failed this session: the addon's own scan is in use."] = true
L["Prices come from the addon's own scan (last scan %s)."] = true
L["Prices come from the addon's own scan (no scan yet)."] = true
L["Auction prices are off: catch values use vendor prices."] = true
L["Your catches: %d priced by Auctionator, %d by the addon's scan, %d at vendor price, %d without a price."] = true
L["Values: higher of vendor and Auctionator price."] = true
L["%d of your catches have no Auctionator price: run its scan."] = true

-- Camp bonus tag and filter values (specs/020-camp-buffs): Catalog.lua
L["Fishing Rack bonus"] = true
L["Fishing Hut bonus"] = true
L["Bonus catch: comes only with the buff of a Fishing Rack (Uncommon Fishing)."] = true
L["Bonus catch: comes only with the buff of a Fishing Hut (Rare Fishing)."] = true
L["Bonus catch: comes only with the buff of a Fishing Rack or a Fishing Hut."] = true
L["%s with the bonus"] = true
L["All catches"] = true
L["No camp bonus"] = true
L["Fishing Rack"] = true
L["Fishing Hut"] = true

-- The Camp bonus filter button (specs/020-camp-buffs): CatchHere.lua, CatalogTab.lua
L["Camp bonus"] = true
L["Show the catches made with a camp bonus: the fishing buff of a Fishing Rack or a Fishing Hut by a campfire."] = true
L["\"No camp bonus\" also holds older catches for which the bonus is not known."] = true

-- The camp bonus notices and their setting (specs/020-camp-buffs): Camp.lua, Settings.lua
L["The Fishing Rack bonus ends in 5 minutes."] = true
L["The Fishing Rack bonus has ended."] = true
L["The Fishing Hut bonus ends in 5 minutes."] = true
L["The Fishing Hut bonus has ended."] = true
L["Warn when a camp bonus is ending"] = true

-- The camp bonus rows of the statistics (specs/020-camp-buffs): StatsFrame.lua
L["Casts with a camp bonus"] = true
L["Bonus catches"] = true

-- The Camp bonus button and Bonus catches only (spec 020 follow-up): Catalog.lua, CatchHere.lua
L["Bonus catches only"] = true
L["Camp bonus: All"] = true
L["Camp bonus: No bonus"] = true
L["Camp bonus: Bonus only"] = true
L["Camp bonus: Rack"] = true
L["Camp bonus: Hut"] = true
L["No bonus catch has been recorded here yet."] = true
L["No bonus catch has been recorded yet."] = true

-- Import and export (specs/027-import-export): UI/TransferPage.lua
L["Import and export"] = true
L["Import"] = true
L["Import a string"] = true
L["Export my data"] = true
L["Move catch data between players without both being online: export it, send the text, import it."] = true
L["Imported data counts even with the shared database off."] = true
L["Data you imported still counts."] = true
L["Preparing..."] = true
L["Nothing to export yet: catch some fish first."] = true
L["Your own data is still being prepared: choose Export my data again in a minute."] = true
L["%d records, %d KB. Press Ctrl+C to copy, then paste it where the other player can read it."] = true
L["It holds anonymous IDs and catch counts per place, no names."] = true
L["Importing: %d of %d records checked..."] = true
L["Paste a string with Ctrl+V, then press Import."] = true
L["Pasted %d KB. Press Import."] = true
L["No catch data found in the text."] = true
L["The text is incomplete: copy the whole string again."] = true
L["This string comes from a newer version of the addon: update OneKeyFishing."] = true
L["The text is damaged: copy the whole string again."] = true
L["Imported: %d new, %d already known, %d your own, %d refused."] = true

-- The Luremaster switch and its tooltip line (spec 028): Catalog.lua
L["Luremaster: Off"] = true
L["Luremaster: Rank 1"] = true
L["Luremaster: Rank 2"] = true
L["Without Luremaster: %s, with rank %d: %s"] = true

-- The Luremaster button's menu and tooltip (spec 028): CatchHere.lua
L["Rank %d"] = true
L["Rank %d (yours)"] = true
L["Adds the extra fish of the Luremaster talent at the chosen rank to the chances, pieces and gold per hour."] = true

-- The Luremaster rows of the statistics (spec 028): StatsFrame.lua
L["Luremaster extra fish"] = true
L["Luremaster value"] = true
L["Extra pieces the Luremaster talent brought."] = true
L["Value of the extra pieces of the Luremaster talent."] = true

-- The Luremaster notice and its setting (spec 028): Fishing/Luremaster.lua, Settings.lua
L["Luremaster works only with a lure on the pole, and there is none in your bags."] = true
L["Warn when Luremaster has no lure"] = true

-- The notifications page, the toasts' place and the warning sound (spec 034): Settings.lua, Toast.lua
L["Notifications"] = true
L["Warnings"] = true
L["Show a notice when nothing is caught"] = true
L["Show a notice for a new trophy"] = true
L["Fishing sounds: %s. Warning sound: %s."] = true
L["Position"] = true
L["Move notifications"] = true
L["Drag to place the notifications."] = true
L["A notice"] = true
L["Good news"] = true
L["A warning"] = true
L["Done"] = true
L["Reset"] = true
L["Notifications cannot be moved in combat."] = true
L["Play a sound with warnings"] = true
L["Red warnings (skill cap, camp bonus, Luremaster) play the game's warning sound. Silent in a fight."] = true

-- Contest (spec 025: the Stranglethorn Fishing Extravaganza helper, Contest/ and its UI files)
L["now"] = true
L["in %d d"] = true
L["in %d d %d h"] = true
L["in %d h"] = true
L["in %d h %d min"] = true
L["in %d min"] = true
L["Extravaganza"] = true
L["Stranglethorn Fishing Extravaganza %s"] = true
L["The Extravaganza has begun"] = true
L["The first winner is announced"] = true
L["The schools are gone; Riggle Bassbait takes fish until %s"] = true
L["Master Angler"] = true
L["Tastyfish %d/%d"] = true
L["Bring them to Riggle"] = true
L["~%s to 40"] = true
L["%s left"] = true
L["Riggle Bassbait"] = true
L["40 Speckled Tastyfish: bring them to Riggle Bassbait"] = true
L["Master Angler until %s"] = true
L["The realm's time is not known yet"] = true
L["Next contest: %s (%s)"] = true
L["Extravaganza: %s"] = true
L["The contest is on: %s left"] = true
L["Extravaganza: on, %s left"] = true
L["Extravaganza: turn in until %s"] = true
L["Fishing %d or more keeps the fish from escaping."] = true
L["Restart the game to finish the update."] = true
L["Fishing skill %d"] = true
L["No Fishing skill"] = true
L["A fishing pole"] = true
L["Buy a fishing pole from a fishing supplier"] = true
L["Lures: %d"] = true
L["Bring lures: they raise the catch"] = true
L["Free bag slots: %d"] = true
L["Free at least %d bag slots"] = true
L["Stranglethorn Fishing Extravaganza"] = true
L["Contest"] = true
L["Guide"] = true
L["Preparation"] = true
L["Where to fish"] = true
L["Tastyfish"] = true
L["No contest data yet"] = true
L["Speckled Tastyfish on the contest map: %d"] = true
L["Rare fish in the bags: %s"] = true
L["Winners heard on your layer: %d"] = true
L["Jang"] = true
L["Fishbot 5000"] = true
L["takes the 40 Speckled Tastyfish"] = true
L["trades the coins for prizes"] = true
L["takes the rare fish"] = true
L["Rules"] = true
L["Catch 40 Speckled Tastyfish and bring them to Riggle Bassbait in Booty Bay."] = true
L["The first 250 players of each game mode win."] = true
L["The schools show along the coast of Stranglethorn Vale on Sundays, 14:00 to 16:00 realm time."] = true
L["Riggle takes fish one hour longer. The Tastyfish expire after 4 hours."] = true
L["Bring lures, set your Hearthstone in Booty Bay and free a few bag slots."] = true
L["The coast has monsters, and on a PvP game mode other players."] = true
L["A farther camera shows more of the water: click %s or type %s."] = true
L["Water walking takes you to the schools on the water: %s."] = true
L["Farther camera"] = true
L["Default camera"] = true
L["Rare fish"] = true
L["A rare contest fish can bite at the schools; Fishbot 5000 trades it for a reward."] = true
L["Rewards"] = true
L["The winner gets the Arcanite Fishing Pole, an Extravagant Extravaganza Coin and a title."] = true
L["Jang trades the coins for prizes and coin bags."] = true
L["Rare fish and their rewards"] = true
L["The winner's rewards, Jang's prizes and coin bags"] = true
L["Where the NPCs stand"] = true
L["Rare fish: %s! Fishbot 5000 gives %s for it. Expires in 4 h"] = true
L["Rare fish: %s! Expires in 4 h"] = true
L["You are this week's Master Angler!"] = true
L["Extravaganza helper"] = true
L["Notices, the Tastyfish counter, the pin on Riggle and the catch areas of the Sunday contest."] = true
L["The window and /okf event work with the helper off too."] = true
L["Notices before the start"] = true
L["A day, an hour, 30 minutes and 5 minutes before the start."] = true
L["Notices during the contest"] = true
L["The start, the first winner and the end."] = true
L["Show the Tastyfish counter under the indicator"] = true
L["During the contest in Stranglethorn Vale."] = true
L["Show the Tastyfish counter in the compact statistics"] = true
L["During the contest in Stranglethorn Vale, and the title's end while it lasts."] = true
L["Pin Riggle at 40"] = true
L["Once per contest, when the bags first hold 40 Speckled Tastyfish."] = true
L["Show catch areas on the maps"] = true
L["Where players of the addon caught Speckled Tastyfish, on the world map and the minimap:"] = true
L["Green: the most"] = true
L["Yellow: many"] = true
L["Orange: some"] = true
L["Red: few"] = true
L["Paler: from one player only"] = true
L["On contest day"] = true
L["Always"] = true
-- The contest's times: the weekday (the calendar's order) and the 12 hour clock
L["Sunday"] = true
L["Monday"] = true
L["Tuesday"] = true
L["Wednesday"] = true
L["Thursday"] = true
L["Friday"] = true
L["Saturday"] = true
L["%d:%02d AM"] = true
L["%d:%02d PM"] = true

-- Fishing pools (spec 040)
L["Fishing pools"] = true
L["Fishing pool notices"] = true
L["Hover a fishing pool with the mouse before you cast: its catches are then counted apart."] = true
L["Fishing pool nearby: %s"] = true
L["This zone has fishing pools."] = true
L["This subzone has fishing pools."] = true
L["This spot has fishing pools."] = true
L["Show fishing pools on the maps"] = true
L["Fishing pools: %d spots"] = true
L["Nearest fishing pool"] = true
L["Confirmed by players"] = true
L["Possible spot"] = true
