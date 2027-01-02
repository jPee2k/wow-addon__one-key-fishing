-- WoW API stubs and test helpers. tests/run.mjs loads this file before every *_test.lua, in a fresh Lua state,
-- and sets ADDON_DIR, TOC_FILES (the addon's Lua files in TOC order) and COLLECT_FILES (collection mode's, spec 045).
--
-- The tests run in fengari, which is Lua 5.3; the game runs Lua 5.1. The library parts that only 5.2/5.3 have
-- are removed below, so code that needs them fails here as in the game. The addon also avoids behaviour that
-- differs between the two, such as string.format("%d") with a fraction (5.3 rejects it, 5.1 truncates): use
-- math.floor. A test that fails only because of some other 5.3 difference is fixed in the test or the stub.
--
-- Test helpers: test(name, fn), eq, near, and with(changes, fn): game data set for one body and put back after it,
-- also when it fails (spec 031); auctionator_api(prices, ages): a stand-in for Auctionator's API.
--
-- Game data a test can set (before load_addon() where a module reads it at load time):
--   bag_items[itemID] = count           C_Item.GetItemCount (plus 1 for a worn item, as the game counts it)
--   worn_items[itemID] = true           C_Item.IsEquippedItem
--   item_stats[itemID] = { ITEM_MOD_FISHING_SHORT = 5 }   C_Item.GetItemStats (nil: the stats are not given)
--   item_tooltip_lines[itemID] = { "...", ... }   C_TooltipInfo.GetItemByID's left texts (nil: no tooltip data)
--   modified_clicks[action] = true      IsModifiedClick(action), e.g. "CHATLINK" (specs/037-simple-batch)
--   mouse_button = "RightButton"        GetMouseButtonClicked (default "LeftButton"; "" for a click path with none,
--                                       specs/039-gear-alt-click)
--   inserted_links, insert_link_result  ChatFrameUtil.InsertLink's calls (read) and its answer (default true)

--   item_cooldowns[itemID] = { start, duration }   C_Container.GetItemCooldown
--   slot_cooldowns[slot] = { start, duration }      GetInventoryItemCooldown (else the worn item's item_cooldowns)
--   item_prices[itemID] = copper        vendor price from C_Item.GetItemInfo
--   weapon_enchant = true               GetWeaponEnchantInfo (a lure on the pole)
--   in_combat = true                    InCombatLockdown
--   loot = { fishing = true, items = { { itemID, quantity } } }   the open loot window (fire LOOT_READY)
--   addon_version = "@project-version@"   the TOC's Version field (C_AddOns.GetAddOnMetadata)
--   CLIENT_LOCALE = "deDE"              GetLocale (the game client's language), set before load_addon()
--   bindings[name] = { "`", "'" }       GetBindingKey (the keys of a binding, in the game's order)
--   settings_pages[name]                the frames registered with the Settings panel (read, not set)
--   player_map_id = 1415                C_Map.GetBestMapForUnit("player") (default 1)
--   map_names[mapID] = "Elwynn Forest"  the name in C_Map.GetMapInfo (default "Test Zone")
--   player_map_position = { x, y }      C_Map.GetPlayerMapPosition (nil: no position, as in an instance)
--   fishing_rank = 150                  the Fishing rank from GetProfessions / GetProfessionInfo (nil: not learned)
--   loot_sources[slot] = guid           GetLootSourceInfo of the open loot window
--   loot_source_quantities[slot] = n    GetLootSourceInfo also returns the quantity (n, or a list { n1, n2 } of
--                                       several sources: GUID, quantity pairs); nil: the GUID only (spec 028)
--   temp_enchant = { enchantID = n }    the main hand's temporary enchant: C_PaperDollInfo's
--                                       GetTemporaryEnchantmentInfo(16) and GetWeaponEnchantInfo's 4th value
--   traits = { configs = { [treeID] = configID }, nodes = { [nodeID] = { activeRank = n } } }   C_Traits (spec 028)
--   soft_target_guid = guid             UnitGUID("softinteract") (default nil: no soft target)
--   build_version = "1.60.2"            the version string of GetBuildInfo (default "1.60.1")
--   commodity_results[itemID] = { { unitPrice, quantity } }, commodity_total[itemID] = n,
--   item_results[itemID] = { { buyoutAmount, quantity } }   auction search results (fire the result event);
--                                                            buyoutAmount is one piece's price, quantity the pieces
-- The auction house's request line (specs/018-auction-scan):
--   auction_ready = false               C_AuctionHouse.IsThrottledMessageSystemReady (default true); a search or a
--                                       page request sets it false, auction_answer() sets it true again
--   auction_requests                    { kind = "search" | "more", itemID, at, notReady, answered } per request
--   auction_key_info = { [id] = {} }    GetItemKeyInfo answers only these IDs (the table merged into the info);
--                                       nil: every ID; the asked IDs are appended to auction_key_requests
--   item_quality[itemID], item_bind[itemID]   the 3rd and 14th value of C_Item.GetItemInfo (default 1 and 0)
--   item_info_missing[itemID] = true    C_Item.GetItemInfo returns nothing (the client has not loaded the item)
-- Helpers: auction_answer(itemID, kind), auction_run(limit), auction_key_arrives(itemID, info),
-- auction_searched().
--   panel_tabs                          calls of PanelTemplates_SetNumTabs / SetTab / TabResize, as
--                                       { name, frame or tab, value }; set PanelTemplates_SetTab = nil to test
--                                       the fallback without the game's tab functions
--   known_items = { [itemID] = true }   C_Item.GetItemInfoInstant knows only these item IDs (nil: every ID)
--   item_classes[itemID] = { classID, subClassID }  C_Item.GetItemInfoInstant returns the seven values with these
--                                       class numbers (specs/014-catch-filters)
--   settings_pages[name] = frame        the canvas pages registered as settings subcategories (read only)
--   settings_order                      the names of the settings category and subcategories, in registration order
--   settings_closed                     SettingsPanel:Close calls, the argument of each (read; SettingsPanel is
--                                       hidden until a test shows it; SettingsPanel.unapplied = true: it has game
--                                       settings not applied, HasUnappliedSettings; specs/034-notification-settings)
--   sound_kits                          PlaySound calls, the sound kit of each (read; spec 034)
--   Frame:GetPoint(i), frame.mouse      GetPoint gives the i-th recorded SetPoint (the first without i) as point,
--                                       relativeTo, relativePoint, x, y; EnableMouse is stored in frame.mouse
--                                       (IsMouseEnabled: false until set)
--   popup_frames_busy = true            StaticPopup_Show shows nothing and returns nil (every dialog frame taken)
-- Fishing mode in a fight (specs/009-pin-combat-fixes):
--   equip_calls                         C_Item.EquipItemByName calls, { item, slot } (read)
--   inventory[slot] = itemID            GetInventoryItemID("player", slot)
--   override_bindings[owner][key]       SetOverrideBinding / SetOverrideBindingClick ("CLICK <button>:<mouse>"),
--                                       emptied by ClearOverrideBindings (read)
--   channel_info = { name, ... }        UnitChannelInfo("player") returns these values (nil: not channeling)
--   known_spells[spellID] = true        C_SpellBook.IsSpellKnown and IsSpellKnown
--   Frame:SetAttribute / GetAttribute   stored per frame (a secure snippet can be read back)
--   player_dead = true, player_ghost = true   UnitIsDead / UnitIsGhost / UnitIsDeadOrGhost("player"); player_feign =
--                                       true: UnitIsFeignDeath("player")
--                                       (specs/033-weapons-interrupted; default false: alive)
--   spell_names[spellID] = "Fishing"    C_Spell.GetSpellName (nil by default)
-- Helpers: work_runner(schedule) (the env.work of an exchange node),
--          enter_fishing_mode(), owe_gear(), equipped_slots(), chat_count(text), cut_cast(seconds) (a cast cut short
-- before a bite, specs/032-honest-misses).
-- The fishing sounds (specs/013-fishing-sounds):
--   sound_calls                         PlaySoundFile calls, { path, channel } (read; emptied by enter_fishing_mode)
--   sound_stops                         StopSound calls, { handle, fadeout } (read; emptied by enter_fishing_mode)
--   sound_play_result = false           PlaySoundFile and PlaySound return false (default: true, a new handle)
--   loot.items[i][3] = quality          the 5th value of GetLootSlotInfo (the slot's item quality; nil by default)
--   menu_entries                        the addon's last menu (ns.OpenMenu): { kind, text, isSelected, onClick };
--                                       menu_entry(text) is the entry with that text; CreateCheckbox and CreateRadio
--                                       entries (kind "checkbox", "radio") keep isSelected
--   frame.points, frame.textColor       SetPoint calls (raw arguments, one per point; ClearAllPoints empties
--                                       them) and the last SetTextColor { r, g, b, a } (read); anchor(frame,
--                                       point) is the recorded point named `point` ("TOPLEFT", "LEFT", ...), or
--                                       the first one without it
--   frame.alpha                         the last SetAlpha of a frame or texture (GetAlpha: 1 until set)
--   frame.fontObject                    the last SetFontObject of a font string (nil until set; spec 038)
--   texture.texture, texture.texCoord   the last SetTexture and SetTexCoord { left, right, top, bottom }
--   frame.backdrop                      the last SetBackdrop table of a BackdropTemplate frame (read)
--   string_widths[text] = n             a button's font string reads its text n px wide (GetUnboundedStringWidth;
--                                       nil by default: a button keeps its minimum width, ns.CreateButton); a font
--                                       string's own GetUnboundedStringWidth / GetStringWidth read it too
--   ui_parent_size = { w, h }           UIParent:GetWidth() / GetHeight() (default 1920 x 1080; specs/036)
--   Frame:GetLeft(), Frame:GetTop()     computed from the first recorded SetPoint: the point on the relative frame
--                                       (UIParent from 0, 0; another frame by its own first point), the offset and
--                                       the frame's size; nil without a point (specs/036-stats-window)
--   frame.mouseWheel                    the last EnableMouseWheel (nil until set)
--   Frame:GetBottom()                   the bottom edge from the same anchors (specs/038-auction-scan-button)
--   frame.mouse_over                    IsMouseMotionFocus() answers frame.mouse_over == true: the frame under the
--                                       pointer that gets its motion scripts (spec 038)
-- The auction house's tabs (spec 038: the Fish tab, made with the real LibAHTab of the TOC):
--   AuctionHouseFrame                   hidden until open_auction_house(); its Tabs (Buy, Sell, Auctions: buttons of
--                                       AuctionHouseFrameDisplayModeTabTemplate, tab.displayMode, tab.selected), the
--                                       subframes of each AuctionHouseFrameDisplayMode (Buy, ItemSell, Auctions);
--                                       SetDisplayMode(mode) as the game's (a mode already set returns early; the
--                                       other modes' subframes hidden, the mode's shown, its tab selected and the
--                                       title set), recording every call in modesSet and the last in displayMode;
--                                       SetTitle (title)
--   open_auction_house(), close_auction_house()   the window shown (its OnShow sets the Buy mode, as the game's),
--                                       PLAYER_INTERACTION_MANAGER_FRAME_SHOW (Auctioneer) and AUCTION_HOUSE_SHOW;
--                                       hidden, the _HIDE event and AUCTION_HOUSE_CLOSED
--   hooksecurefunc(name, hook), hooksecurefunc(table, name, hook)   as the game's: the hook runs after the original
--                                       with the same arguments
--   PanelTemplates_SelectTab / DeselectTab (tab.selected), SetNumTabs / SetTab / TabResize (recorded in panel_tabs);
--   Frame:SetHitRectInsets (frame.hitRectInsets), Frame:IsObjectType (the CreateFrame type; "Frame" for any frame)
--   MinimalSliderWithSteppersTemplate   CreateFrame gives a slider with Init, SetValue (fires OnValueChanged),
--                                       Slider:GetValue (not on the frame, as in the game), SetEnabled /
--                                       IsSliderEnabled, RegisterCallback
-- The catch exchange (Comm.lua, Share.lua):
--   addon_prefixes[prefix] = true       prefixes registered with C_ChatInfo.RegisterAddonMessagePrefix (read)
--   addon_sent                          C_ChatInfo.SendAddonMessage calls, { prefix, text, chatType, target, at }
--   addon_send_result[chatType] = n,    the result SendAddonMessage returns per chat type, else .default, else 0
--   addon_send_result.default = n
--   chat_lockdown = true                C_ChatInfo.InChatMessagingLockdown
--   addon_chat_restricted = true        C_ChatInfo.AreOutgoingAddonChatMessagesRestricted
--   bn_sent                             C_BattleNet.SendGameData calls, { gameAccountID, prefix, text, at }
--   bn_send_result = n                  what SendGameData returns (default 0)
--   bn_friends[i] = { { gameAccountID, clientProgram, wowProjectID, isOnline }, ... }   Battle.net friends and
--                                       their game accounts
--   friends[i] = { name, connected }    character friends (C_FriendList)
--   player_full_name = "Ann Lee"        GetUnitName("player", true) (default "First Last")
--   in_guild = true                     IsInGuild
--   group_type = "party" | "raid"       IsInGroup / IsInRaid (nil: no group)
--   group_members = n                   GetNumGroupMembers (default 2 in a group, 0 outside)
--   in_instance = true                  IsInInstance
--   restrictions[Enum.AddOnRestrictionType.X] = true   C_RestrictedActions.IsAddOnRestrictionActive
--   chat_filters[event] = { fn, ... }   filters added with ChatFrameUtil.AddMessageEventFilter (read)
-- Helpers: receive_addon(prefix, text, chatType, sender, target, localID, name), receive_bn(prefix, text,
-- gameAccountID), filter_hides(event, ...).
-- The public channel (Channel.lua, specs/004-public-channel-sync):
--   channel_off = true                  (before loading) switches the channel off (the kill switch; it ships on,
--                                       spec 016)
--   channels_joined                     { name, number } of the channels joined through JoinTemporaryChannel
--   channel_extra = n                   the player's own other channels (numbers 1..n, counted as active)
--   channel_join_result[name] = { ... } what JoinTemporaryChannel returns for that name ({}: nil)
--   general_local_id = n / false        the number of General while no `general` entry is in channels_joined
--   game_channel_join(name, zone, general)  a channel of the game joins at the lowest free number
--   channel_swaps, channel_swap_dead    the SwapChatChannelsByChannelIndex calls; true: they change nothing
--   channel_joins, channel_leaves, channel_passwords, channel_owner_queries   calls recorded (read)
--   window_removals                     { window, name } of each ChatFrameN:RemoveChannel (read)
--   popups_hidden                       keys passed to StaticPopup_Hide (read)
--   secret_values[value] = true         issecretvalue(value) is true; strsplit raises on such a text, as the game does
--   tooltip_cleared                     GameTooltip:ClearLines was called since the last SetOwner (read)
--   tooltip_owner                       the frame of the last GameTooltip:SetOwner, GetOwner's answer (read)
--   unknown_items[itemID] = true        an item the client does not know (GetItemInfoInstant nil)
--   item_load_requests                  IDs passed to C_Item.RequestLoadItemDataByID (read)
--   bit_unsigned = true                 the bit stub returns unsigned results
--   real_proof = true                   (before loading) the real SHA-256 ns.ProofStep instead of the fast stand-in
-- Helpers: chat_window_add(i, name), channel_notice(event, token, channelName, player, actor),
-- channel_text(channelName, text, sender), enter_world(isInitialLogin, isReloadingUi), item_loaded(itemID, ok),
-- proof_for(secret, seq, top), prove(record, secret, top).
-- The catch catalog (specs/005-catch-catalog). Every test file runs in a fresh Lua state, so these start at their
-- defaults in each file:
--   map_types[mapID] = Enum.UIMapType.X  mapType of C_Map.GetMapInfo (default 3, Zone)
--   map_parents[mapID] = parentID       parentMapID of C_Map.GetMapInfo (default 0)
--   map_info_missing[mapID] = true      C_Map.GetMapInfo returns nil
--   map_at_position[mapID] = { mapID = 1413, mapType = 3 }  C_Map.GetMapInfoAtPosition on that map (nil: none)
--   player_map_positions[mapID] = { x, y }  C_Map.GetPlayerMapPosition on that map (else player_map_position)
--   waypoint_maps[mapID] = true         C_Map.CanSetUserWaypointOnMap is true (default false)
--   user_waypoint                       the user waypoint (C_Map.Get/Has/Clear/SetUserWaypoint; nil: none)
--   waypoint_sets                       every point passed to C_Map.SetUserWaypoint (read)
--   waypoint_result = false             C_Map.SetUserWaypoint refuses and stores nothing (default true)
--   map_world[mapID] = { continent, left, top, width, height }   the map in world space
--                                       (C_Map.GetWorldPosFromMapPos / GetMapPosFromWorldPos)
--   super_tracked                       C_SuperTrack.SetSuperTrackedUserWaypoint (read; default false)
--   game_rules[Enum.GameRule.X] = true  C_GameRules.IsGameRuleActive
--   world_maps_opened                   map IDs passed to OpenWorldMap (read)
--   sub_zone = "Crystal Lake"           GetSubZoneText (default "")
--   area_names[areaID] = "Crystal Lake" C_Map.GetAreaInfo
--   item_names[itemID] = "Trout"        C_Item.GetItemNameByID (default "Item <id>"; nil for unknown_items)
--   item_qualities[itemID] = n          C_Item.GetItemQualityByID (default 1; nil for unknown_items)
--   missing_atlases[name] = true        C_Texture.GetAtlasInfo returns nil for that atlas (default: every atlas)
--   game_fold = true                    (before loading) defines CaseAccentInsensitiveParse and strcmputf8i
--   no_scroll_templates = true          (before loading) CreateFrame with the scroll and search templates fails
--   no_window_template = true           (before loading) CreateFrame with BasicFrameTemplateWithInset fails
--   no_unit_events = true               (before loading) frames have no RegisterUnitEvent, as an older client
--   tooltip_post_calls[dataType]        functions given to TooltipDataProcessor.AddTooltipPostCall (read)
--   itemref_lines                       lines of ItemRefTooltip (read), like tooltip_lines of GameTooltip
--   profile_ms = n, profile_step = n    debugprofilestop returns profile_ms, then adds profile_step to it (nil:
--                                       debugprofilestop is undefined, as a clock missing)
--   item_icons[itemID] = fileID         C_Item.GetItemIconByID for that item (default 134400)
-- Helpers: scroll_rows(box), list_rows(list), type_text(box, text), show_item_tooltip(tooltip, itemID),
-- run_item_post_calls(tooltip, itemID) (the item post calls on a tooltip as it stands, without SetOwner).
--   GameTooltip:HookScript("OnHide", fn), GetScript, IsShown; Hide runs the OnHide hooks
-- The camp buffs (specs/020-camp-buffs):
--   auras[spellID] = { expirationTime, duration }   C_UnitAuras.GetPlayerAuraBySpellID (the player's auras)
--   auras_restricted = true             C_Secrets.ShouldAurasBeSecret; GetPlayerAuraBySpellID returns nothing then
-- The error log (specs/006-error-log): geterrorhandler() collects the errors the addon hands on in lua_errors.
--   take_errors()                       the collected errors as a list, and a new empty one (a test that expects
--                                       an error takes it; any other one fails the test)
--   check_no_errors()                   stops the file on an error handed on outside a test (test(), load_addon
--                                       and tests/run.mjs call it)
--   GetErrorCallstackHeight()           what the addon last set with SetErrorCallstackHeight (nil when cleared)
-- The Stranglethorn Fishing Extravaganza (specs/025-fishing-extravaganza):
--   set_realm_clock(epoch, offset)      the server's epoch now (GetServerTime) and the realm's wall time ahead of it by
--                                       `offset` seconds (C_DateAndTime.GetCurrentCalendarTime); both follow advance()
--                                       from then on. realm_clock = nil (the default): neither gives anything
--   realm_epoch(year, month, day, hour, minute, offset)   the epoch of a realm wall time
--   calendar_events["Y-M-D"] = { event, ... }   C_Calendar.GetDayEvent's events of a day (startTime / endTime as
--                                       { year, month, monthDay, hour, minute }); calendar_view = { month, year }: the
--                                       calendar's shown month (default the realm's); calendar_opened counts
--                                       C_Calendar.OpenCalendar, calendar_abs_month records SetAbsMonth (read),
--                                       which moves calendar_view
--   titles_known[titleID] = true        IsTitleKnown
--   map_world_sizes[mapID] = { w, h }   C_Map.GetMapWorldSize (yards)
--   minimap_radius = n                  C_Minimap.GetViewRadius (default 233)
--   player_facing = r                   GetPlayerFacing (nil: no facing, as in an instance)
--   player_position = { y, x }          UnitPosition("player") (nil: none, as in an instance)
--   WorldMapFrame                       a map canvas (AddDataProvider, AcquirePin from its pinPools, GetMapID,
--                                       Denormalize*Size); world_map_id (default 1434) and world_map_size the shown map
--                                       and the canvas; world_map_providers / world_map_acquired (read);
--                                       WorldMapFrame:ChangeMap(id) and :ResizeCanvas(w, h) call the providers;
--                                       make_battlefield_map() creates BattlefieldMapFrame (nil until then)
--   Mixin, CreateFromMixins, CreateUnsecuredObjectPool, MapCanvasDataProviderMixin, MapCanvasPinMixin
--   texture:SetVertexColor(r, g, b, a)  remembered as texture.vertexColor
--   EventRegistry                       RegisterCallback / TriggerEvent; click_addon_link(link) clicks a chat line's
--                                       addon link ("addon:OneKeyFishing:event")
-- Helpers: yell(text, guid) fires CHAT_MSG_MONSTER_YELL with the sender's GUID as the 12th value.
-- tests/run.mjs also sets read_addon_file(path): the text of an addon file (path inside the addon folder), or nil.
-- Every global not defined here is a permissive stub: it can be called and indexed and returns nil
-- (except the addon's own OneKeyFishing* globals, which are nil until set).

---------------------------------------------------------------------------
-- Lua 5.1 standard library: hide what only Lua 5.3 has, so addon code that needs it fails here too
---------------------------------------------------------------------------
local tunpack = table.unpack
table.unpack, table.move, table.pack = nil, nil, nil
rawlen = nil
local load53 = load
loadstring = load53 -- Lua 5.1 loads a string chunk with loadstring
function load(chunk, ...)
    if type(chunk) == "string" then
        error("load() with a string is Lua 5.2+; the game (Lua 5.1) needs loadstring()", 2)
    end
    return load53(chunk, ...)
end
-- Lua 5.1 functions that fengari no longer has, with their 5.1 behaviour.
math.pow = function(x, y) return x ^ y end
math.mod = math.fmod
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local log53 = math.log
math.log10 = function(x) return log53(x, 10) end
math.ldexp = function(m, e) return m * 2 ^ e end
table.getn = function(t) return #t end
table.maxn = function(t)
    local max = 0
    for key in pairs(t) do
        if type(key) == "number" and key > max then
            max = key
        end
    end
    return max
end
string.gfind = string.gmatch
math.log = function(x) return log53(x) end -- Lua 5.1 has no base argument

-- Lua 5.1 string.format("%s") takes only strings and numbers; 5.3 converts anything with tostring.
local format53 = string.format
string.format = function(format, ...)
    local index = 0
    for flags, conversion in tostring(format):gmatch("%%([-+ #0]*%d*%.?%d*)(.)") do
        if conversion ~= "%" then
            index = index + 1
            local value = select(index, ...)
            if conversion == "s" and type(value) ~= "string" and type(value) ~= "number" then
                error(("bad argument #%d to 'format' (string expected, got %s)"):format(index + 1, type(value)), 2)
            end
        end
    end
    return format53(format, ...)
end

-- Lua 5.1 functions that fengari does not have: an error instead of a silent stub. The 5.3 behaviour of
-- __pairs, __ipairs and __len metamethods cannot be switched off; do not rely on them.
local MISSING_51 = { getfenv = true, setfenv = true, gcinfo = true, newproxy = true }
math.frexp = function() error("math.frexp exists in the game (Lua 5.1) but not in the test runtime", 2) end
math.type, math.tointeger, math.ult, math.maxinteger, math.mininteger = nil, nil, nil, nil, nil
string.pack, string.unpack, string.packsize = nil, nil, nil
coroutine.isyieldable = nil
utf8 = nil
unpack = tunpack -- a global in Lua 5.1

-- The game's bit library (specs/004-public-channel-sync/research.md R9). The operators are compiled from a string
-- with loadstring: npm run check parses the tests as Lua 5.1, which has no bitwise operators, while fengari (Lua
-- 5.3) has them. Results are signed 32-bit numbers as LuaBitOp gives them; bit_unsigned = true gives them unsigned
-- (the game's signedness is not documented, and ns.SHA256 must not depend on it). Two operands, as the addon uses.
-- fengari's integers are 32-bit, so an operand goes in as a signed 32-bit value (a float above 2^31 has no integer
-- representation there), and its shifts and complements wrap at 32 bits, as LuaBitOp's do.
local bitOps = loadstring([[
    local M = 4294967296
    local function S(a)
        a = a % M
        if a >= 2147483648 then
            a = a - M
        end
        return a | 0 -- an integer: fengari's unary ~ rejects a float
    end
    return {
        band = function(a, b) return S(a) & S(b) end,
        bor = function(a, b) return S(a) | S(b) end,
        bxor = function(a, b) return S(a) ~ S(b) end,
        bnot = function(a) return ~S(a) end,
        lshift = function(a, n) return S(a) << n end,
        rshift = function(a, n) return S(a) >> n end,
    }
]])()
local function BitResult(value)
    value = value % 4294967296
    if not rawget(_G, "bit_unsigned") and value >= 2147483648 then
        return value - 4294967296
    end
    return value
end
bit = {}
for name, op in pairs(bitOps) do
    bit[name] = function(...)
        return BitResult(op(...))
    end
end

---------------------------------------------------------------------------
-- Test helpers
---------------------------------------------------------------------------
tests_passed, tests_failed = 0, 0

-- Errors the addon handed to the game's error handler (ns.Safe catches them in the dispatchers). The default
-- handler collects them here; a test that expects one takes them (take_errors), any other one fails the test.
lua_errors = {}
local function CollectError(err) -- returns nothing, like the game's handler (HandleLuaError)
    table.insert(lua_errors, tostring(err))
end

function geterrorhandler()
    return CollectError
end

-- The game's error stack height (FrameScript): GetCallstackHeight is the caller's depth; the addon sets the error
-- height around the call of the error handler, as Blizzard's CallErrorHandler does.
local errorCallstackHeight
function GetCallstackHeight()
    local height = 0
    while debug.getinfo(height + 2, "l") do
        height = height + 1
    end
    return height
end

function SetErrorCallstackHeight(height)
    errorCallstackHeight = height
end

function GetErrorCallstackHeight()
    return errorCallstackHeight
end

-- The errors collected since the last call, as a list; the collection starts empty again.
function take_errors()
    local taken = lua_errors
    lua_errors = {}
    return taken
end

-- debugstack(level, top): the stack from `level` (1 = the caller), its first `top` lines.
function debugstack(level, top)
    local text = debug.traceback("", (level or 1) + 1):gsub("^\n?stack traceback:\n", "")
    local lines = {}
    for line in text:gmatch("[^\n]+") do
        if top and #lines >= top then
            break
        end
        table.insert(lines, line)
    end
    return table.concat(lines, "\n") .. "\n"
end

-- The collected errors as one message, and the list wiped; nil when there were none.
local function TakeErrors()
    local taken = take_errors()
    if #taken > 0 then
        return "error handed to the game's error handler:\n  " .. table.concat(taken, "\n  ")
    end
end

-- Stops the file when an error was handed on outside a test (top-level code), as an uncaught error did before
-- ns.Safe caught the dispatchers' errors. Called by test(), load_addon and, after each file, tests/run.mjs.
function check_no_errors()
    local caught = TakeErrors()
    if caught then
        error(caught, 2)
    end
end

-- Runs one named test; a failing assert marks it FAIL and the next test still runs. An error left in lua_errors
-- fails the test too (before ns.Safe it would have stopped the test), reported with the test's own failure if any.
function test(name, fn)
    check_no_errors()
    local ok, err = xpcall(fn, debug.traceback)
    local caught = TakeErrors()
    if caught then
        ok, err = false, ok and caught or tostring(err) .. "\n" .. caught
    end
    if ok then
        tests_passed = tests_passed + 1
        print("  ok   " .. name)
    else
        tests_failed = tests_failed + 1
        print("  FAIL " .. name .. "\n" .. tostring(err))
    end
end

-- Runs fn with values set for it and puts the old ones back afterwards, also when fn fails (the error is raised again,
-- so test still reports it): one failing test leaves no game data behind for the next (spec 031). `changes` is a list
-- of { table, key, value }; a global is { _G, "player_faction", "Horde" }. Returns what fn returned.
function with(changes, fn)
    local old = {}
    for i, change in ipairs(changes) do
        old[i] = rawget(change[1], change[2])
        change[1][change[2]] = change[3]
    end
    local function Restore(ok, ...)
        for i = #changes, 1, -1 do
            changes[i][1][changes[i][2]] = old[i]
        end
        if not ok then
            error((...), 0)
        end
        return ...
    end
    return Restore(xpcall(fn, debug.traceback))
end

-- A stand-in for Auctionator's public API with both functions the addon needs (`prices`: item ID -> price). A test
-- sets it as the global `Auctionator` (nil until then, as in a game without the addon) and back to nil. With `ages`
-- (item ID -> whole days) the API also has GetAuctionAgeByItemID (spec 035); without, it lacks that function.
function auctionator_api(prices, ages)
    local v1 = {
        GetAuctionPriceByItemID = function(_, itemID) return prices and prices[itemID] end,
        RegisterForDBUpdate = function() end,
    }
    if ages then
        v1.GetAuctionAgeByItemID = function(_, itemID) return ages[itemID] end
    end
    return { API = { v1 = v1 } }
end

-- assert(actual == expected) with both values in the message.
function eq(actual, expected, what)
    if actual ~= expected then
        error(("%s: expected %s, got %s"):format(what or "value", tostring(expected), tostring(actual)), 2)
    end
end

-- Like eq for tables: the same keys with the same values, compared deeply; the first difference in the message.
local function Show(value)
    if type(value) ~= "table" then
        return tostring(value)
    end
    local keys = {}
    for key in pairs(value) do
        table.insert(keys, key)
    end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for _, key in ipairs(keys) do
        table.insert(parts, tostring(key) .. "=" .. Show(value[key]))
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

local function Differs(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return a ~= b
    end
    for key, value in pairs(a) do
        if Differs(value, b[key]) then
            return true
        end
    end
    for key in pairs(b) do
        if a[key] == nil then
            return true
        end
    end
    return false
end

function same(actual, expected, what)
    if Differs(actual, expected) then
        error(("%s: expected %s, got %s"):format(what or "value", Show(expected), Show(actual)), 2)
    end
end

-- Like eq for numbers that may carry rounding errors.
function near(actual, expected, what)
    if type(actual) ~= "number" or math.abs(actual - expected) > 1e-6 then
        error(("%s: expected %s, got %s"):format(what or "value", tostring(expected), tostring(actual)), 2)
    end
end

-- Chat lines printed by the addon (ns.Print), oldest first.
chat = {}

-- The number of chat lines that contain text (each line starts with the addon's prefix).
function chat_count(text)
    local count = 0
    for _, line in ipairs(chat) do
        if line:find(text, 1, true) then
            count = count + 1
        end
    end
    return count
end

function chat_contains(text)
    return chat_count(text) > 0
end

---------------------------------------------------------------------------
-- Time and timers
---------------------------------------------------------------------------
now = 1000
timers = {} -- { at = GetTime() when it runs, fn = callback }, in the order they were created
local MAX_TIMER_RUNS = 10000 -- per advance() or flush_timers(): more means a timer reschedules itself forever

function GetTime()
    return now
end

C_Timer = {
    After = function(delay, fn)
        table.insert(timers, { at = now + delay, fn = fn })
    end,
}

-- Moves the clock forward and runs the timers that are due by then, earliest first, each with the clock at
-- its own due time; timers they create run too if they fall inside the window.
function advance(seconds)
    local target = now + seconds
    local runs = 0
    while true do
        local index
        for i, timer in ipairs(timers) do
            if timer.at <= target and (not index or timer.at < timers[index].at) then
                index = i
            end
        end
        if not index then
            break
        end
        runs = runs + 1
        if runs > MAX_TIMER_RUNS then
            error("more than " .. MAX_TIMER_RUNS .. " timer runs: a timer keeps rescheduling itself", 2)
        end
        local timer = table.remove(timers, index)
        now = math.max(now, timer.at)
        timer.fn()
    end
    now = target
end

-- One frame: the timers due now, not the ones they create.
function run_frame()
    local due = {}
    for i = #timers, 1, -1 do
        if timers[i].at <= now then
            table.insert(due, 1, table.remove(timers, i))
        end
    end
    for _, timer in ipairs(due) do
        timer.fn()
    end
end

-- Runs every pending timer (and the ones they create), moving the clock as far as needed.
function flush_timers()
    local passes = 0
    while #timers > 0 do
        passes = passes + 1
        if passes > MAX_TIMER_RUNS then
            error("more than " .. MAX_TIMER_RUNS .. " timer runs: a timer keeps rescheduling itself", 2)
        end
        local last = now
        for _, timer in ipairs(timers) do
            last = math.max(last, timer.at)
        end
        advance(last - now)
    end
end

-- A job runner of a test's own (the env.work of an exchange node: two nodes in one Lua state must not share the names
-- of ns.Work): one chunk per frame step, armed with schedule(fn) (C_Timer.After(0) when nil).
function work_runner(schedule)
    schedule = schedule or function(fn) C_Timer.After(0, fn) end
    local steps = {}
    return function(name, step)
        local running = steps[name] ~= nil
        steps[name] = step
        if running then
            return
        end
        local function Frame()
            if steps[name]() then
                schedule(Frame)
            else
                steps[name] = nil
            end
        end
        schedule(Frame)
    end
end

time = os.time
date = os.date

---------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------
frames = {} -- every frame created, in order

local Frame = {}

function Frame:RegisterEvent(event)
    self.events[event] = true
end

-- As the game's: the frame hears the event only for the given units (fire passes the unit as the first argument).
function Frame:RegisterUnitEvent(event, ...)
    local units = {}
    for _, unit in ipairs({ ... }) do
        units[unit] = true
    end
    self.events[event] = units
end

function Frame:UnregisterEvent(event)
    self.events[event] = nil
end

function Frame:SetScript(name, fn)
    self.scripts[name] = fn
end

function Frame:GetScript(name)
    return self.scripts[name]
end

function Frame:HookScript(name, fn)
    local previous = self.scripts[name]
    self.scripts[name] = function(...)
        if previous then
            previous(...)
        end
        fn(...)
    end
end

function Frame:Show()
    local wasShown = self.shown
    self.shown = true
    if not wasShown and self.scripts.OnShow then
        self.scripts.OnShow(self)
    end
end

function Frame:Hide()
    local wasShown = self.shown
    self.shown = false
    if wasShown and self.scripts.OnHide then
        self.scripts.OnHide(self)
    end
end

-- A window's stacking: the strata, top-level (a click raises it with its children) and the count of Raise calls.
function Frame:SetFrameStrata(strata)
    self.strata = strata
end

-- Whether the frame is the mouse motion focus (the pointer on it, no frame above it taking the motion):
-- frame.mouse_over, set by a test (spec 038).
function Frame:IsMouseMotionFocus()
    return self.mouse_over == true
end

function Frame:SetToplevel(toplevel)
    self.toplevel = toplevel and true or false
end

function Frame:Raise()
    self.raised = (self.raised or 0) + 1
end

function Frame:SetShown(shown)
    if shown then
        self:Show()
    else
        self:Hide()
    end
end

function Frame:IsShown()
    return self.shown
end

-- Keyboard focus, one frame at a time (focused_frame, read or set): SetFocus, ClearFocus, HasFocus.
focused_frame = nil
function Frame:SetFocus()
    focused_frame = self
end

function Frame:ClearFocus()
    if focused_frame == self then
        focused_frame = nil
    end
end

function Frame:HasFocus()
    return focused_frame == self
end

-- Visible: shown, and every parent too (a page in the closed Settings panel is shown but not visible). The walk
-- stops at a parent that is not a frame of this file: every field of a permissive stub (the end of this file) is
-- another stub, so a stub parent's `parent` chain has no end (spec 038 ran out of memory that way).
function Frame:IsVisible()
    local meta = getmetatable(self)
    local frame = self
    while frame and getmetatable(frame) == meta do
        if not frame.shown then
            return false
        end
        frame = frame.parent
    end
    return true
end

function Frame:SetText(text)
    self.text = text
end

-- The look of a BackdropTemplate frame (the windows' fallback, specs/031-tech-debt-batch FR-005).
function Frame:SetBackdrop(backdrop)
    self.backdrop = backdrop
end

-- A button's font string: its text's width from string_widths (nil: unknown, the button keeps its minimum width).
string_widths = {}
function Frame:GetFontString()
    local frame = self
    local function Width()
        return string_widths[frame.text]
    end
    return { GetUnboundedStringWidth = Width, GetStringWidth = Width }
end

-- Buttons and check buttons: enabled unless SetEnabled(false) or Disable() (read with IsEnabled).
function Frame:SetEnabled(enabled)
    self.enabled = enabled and true or false
end

function Frame:Enable()
    self.enabled = true
end

function Frame:Disable()
    self.enabled = false
end

function Frame:IsEnabled()
    return self.enabled ~= false
end

function Frame:SetMotionScriptsWhileDisabled(on)
    self.motionWhileDisabled = on and true or false
end

function Frame:SetChecked(checked)
    self.checked = checked and true or false
end

function Frame:GetChecked()
    return self.checked == true
end

function Frame:GetText()
    return self.text
end

function Frame:SetFormattedText(format, ...)
    self.text = format:format(...)
end

-- Sizes are remembered; an unsized frame is 100 x 100.
function Frame:SetWidth(width)
    self.width = width
end

function Frame:GetWidth()
    return self.width or 100
end

-- A font string's line limit (SetMaxLines), remembered for the tests.
function Frame:SetMaxLines(lines)
    self.maxLines = lines
end

function Frame:GetMaxLines()
    return self.maxLines or 0
end

function Frame:SetHeight(height)
    self.height = height
end

function Frame:GetHeight()
    return self.height or 100
end

function Frame:SetSize(width, height)
    self.width, self.height = width, height
end

-- A texture's tint (SetVertexColor), remembered as { r, g, b, a } for the tests (spec 025).
function Frame:SetVertexColor(r, g, b, a)
    self.vertexColor = { r, g, b, a or 1 }
end

-- Anchors are remembered as the raw SetPoint arguments, in order (specs/017-catalog-sort: the layout tests); as in
-- the game, a second SetPoint of the same point replaces the first.
function Frame:SetPoint(point, ...)
    self.points = self.points or {}
    for index, args in ipairs(self.points) do
        if args[1] == point then
            self.points[index] = { point, ... }
            return
        end
    end
    table.insert(self.points, { point, ... })
end

function Frame:ClearAllPoints()
    self.points = {}
end

-- The recorded anchor as the game's GetPoint gives it: point, relativeTo, relativePoint, x, y (spec 034).
function Frame:GetPoint(index)
    local args = (self.points or {})[index or 1]
    if args then
        return args[1], args[2], args[3], args[4], args[5]
    end
end

-- The frame's edges from its first anchor (specs/036-stats-window): left, bottom, width, height in UIParent's
-- coordinates, or nil without a point (or a relative frame without one).
ui_parent_size = { 1920, 1080 }
local function PointOffset(point, width, height)
    local x = point:find("LEFT") and 0 or point:find("RIGHT") and width or width / 2
    local y = point:find("TOP") and height or point:find("BOTTOM") and 0 or height / 2
    return x, y
end

local function Rect(frame, depth)
    if frame == UIParent then
        return 0, 0, ui_parent_size[1], ui_parent_size[2]
    end
    local args = (frame.points or {})[1]
    if not args or depth > 10 then
        return nil
    end
    local point, relative, relativePoint, x, y = args[1], args[2], args[3], args[4], args[5]
    if type(relative) ~= "table" then -- SetPoint(point, x, y): on the parent, the same point
        relative, relativePoint, x, y = frame.parent or UIParent, point, args[2], args[3]
    elseif type(relativePoint) ~= "string" then -- SetPoint(point, relativeTo, x, y)
        relativePoint, x, y = point, args[3], args[4]
    end
    local left, bottom, width, height = Rect(relative, depth + 1)
    if not left then
        return nil
    end
    local ax, ay = PointOffset(relativePoint, width, height)
    local ownWidth, ownHeight = frame:GetWidth(), frame:GetHeight()
    local px, py = PointOffset(point, ownWidth, ownHeight)
    return left + ax + (x or 0) - px, bottom + ay + (y or 0) - py, ownWidth, ownHeight
end

function Frame:GetLeft()
    local left = Rect(self, 0)
    return left
end

function Frame:GetTop()
    local left, bottom, _, height = Rect(self, 0)
    return left and bottom + height
end

function Frame:GetBottom()
    local left, bottom = Rect(self, 0)
    return left and bottom
end

-- The mouse wheel: the last EnableMouseWheel (specs/036-stats-window).
function Frame:EnableMouseWheel(on)
    self.mouseWheel = on and true or false
end

-- A font string's text width from string_widths (nil: unknown), as a button's font string reads it.
function Frame:GetUnboundedStringWidth()
    return string_widths[self.text]
end
Frame.GetStringWidth = Frame.GetUnboundedStringWidth

-- Whether the frame takes the mouse: the last EnableMouse (false until set; spec 034).
function Frame:EnableMouse(on)
    self.mouse = on and true or false
end

function Frame:IsMouseEnabled()
    return self.mouse == true
end

-- A font string's color: the last SetTextColor.
function Frame:SetTextColor(r, g, b, a)
    self.textColor = { r, g, b, a }
end

-- A font string's font object: the last SetFontObject (spec 038: a greyed label).
function Frame:SetFontObject(fontObject)
    self.fontObject = fontObject
end

-- The recorded SetPoint arguments whose first one is `point`, or without `point` the first recorded; nil if none.
function anchor(frame, point)
    for _, args in ipairs(frame.points or {}) do
        if point == nil or args[1] == point then
            return args
        end
    end
end

-- A texture (CreateTexture makes a frame here): the file or file ID it shows, or its atlas. The game's SetAtlas
-- answers nothing (the client export, SimpleTextureBaseAPIDocumentation.lua).
function Frame:SetTexture(texture)
    self.texture = texture
end

-- A texture shown in grey (spec 028: the Luremaster button while off).
function Frame:SetDesaturated(desaturated)
    self.desaturated = desaturated and true or false
end

-- A frame's or texture's alpha (1 until set).
function Frame:SetAlpha(alpha)
    self.alpha = alpha
end

function Frame:GetAlpha()
    return self.alpha or 1
end

-- A texture's coordinates: { left, right, top, bottom } of the last SetTexCoord (nil until set).
function Frame:SetTexCoord(left, right, top, bottom)
    self.texCoord = { left, right, top, bottom }
end

function Frame:SetAtlas(atlas)
    self.atlas = atlas
end

-- A frame's type: the first argument of CreateFrame; every frame is a "Frame" too (spec 038: LibAHTab checks it).
function Frame:IsObjectType(kind)
    return self.objectType ~= nil and (kind == self.objectType or kind == "Frame")
end

-- The clickable area's insets of a button (spec 038): { left, right, top, bottom } (read).
function Frame:SetHitRectInsets(left, right, top, bottom)
    self.hitRectInsets = { left, right, top, bottom }
end

local NewFrame

-- An unknown CamelCase key is either a method or a template child (frame.CloseButton, frame.Text):
-- this member can be called as a no-op method and used as a child whose methods are no-ops.
local memberMeta = {}
memberMeta.__call = function() end
memberMeta.__index = function()
    return setmetatable({}, memberMeta)
end

-- Unknown lowercase keys (fields) are nil.
local frameMeta = {
    __index = function(frame, key)
        if key == "RegisterUnitEvent" and rawget(_G, "no_unit_events") then
            return nil
        end
        if Frame[key] then
            return Frame[key]
        end
        if type(key) == "string" and key:find("^Create") then
            return function(self)
                return NewFrame(self)
            end
        end
        -- The close button exists only where a template made it (CreateFrame below).
        if key == "CloseButton" then
            return nil
        end
        if type(key) == "string" and key:find("^%u") then
            local member = setmetatable({}, memberMeta)
            rawset(frame, key, member)
            return member
        end
    end,
}

-- Frames start shown, as in the game.
NewFrame = function(parent)
    local frame = setmetatable({ events = {}, scripts = {}, shown = true, parent = parent }, frameMeta)
    table.insert(frames, frame)
    return frame
end

-- The scroll list and search box templates (UI/CatalogTab.lua); no_scroll_templates makes them fail, as a client
-- without them would.
local SCROLL_TEMPLATES = { WowScrollBoxList = true, MinimalScrollBar = true, SearchBoxTemplate = true }

-- The game's panel manager (UIParentPanelManager.lua): it refuses addon code in combat without an error or an
-- event, and a frame that is not a registered panel is simply hidden.
function HideUIPanel(frame)
    if not frame or not frame:IsShown() or in_combat then
        return
    end
    frame:Hide()
end

-- The game's close button script (UIPanelCloseButton_OnClick): it hides its parent through the panel manager.
local function CloseButtonOnClick(self)
    HideUIPanel(self.parent)
end

function CreateFrame(frameType, name, parent, template)
    if SCROLL_TEMPLATES[template] and rawget(_G, "no_scroll_templates") then
        error("unknown template " .. template, 2)
    end
    if template == "BasicFrameTemplateWithInset" and rawget(_G, "no_window_template") then
        error("unknown template " .. template, 2)
    end
    local frame = NewFrame(parent)
    frame.template = template
    frame.objectType = frameType
    if template == "BasicFrameTemplateWithInset" then
        frame.CloseButton = NewFrame(frame)
        frame.CloseButton.template = "UIPanelCloseButton"
        frame.CloseButton.scripts.OnClick = CloseButtonOnClick
    elseif template == "UIPanelCloseButton" then
        frame.scripts.OnClick = CloseButtonOnClick
    end
    if template == "MinimalSliderWithSteppersTemplate" then
        frame.callbacks = {}
        function frame:Init(value, minValue, maxValue, steps, formatters)
            self.value, self.minValue, self.maxValue, self.steps, self.formatters = value, minValue, maxValue, steps,
                formatters
        end
        -- As the export's MinimalSliderWithSteppersMixin: the outer frame has no GetValue; the value lives on its
        -- child Slider, and a new value fires OnValueChanged (also when the addon sets it).
        frame.Slider = NewFrame(frame)
        -- The stubs answer every unknown method with a no-op; this one must fail as the game's nil method does.
        function frame:GetValue()
            error("attempt to call method 'GetValue' (a nil value)", 2)
        end
        function frame.Slider:GetValue()
            return frame.value
        end
        function frame:SetValue(value)
            self.value = value
            for _, callback in ipairs(self.callbacks) do
                callback.fn(callback.owner, value)
            end
        end
        function frame:RegisterCallback(event, fn, owner)
            if event == MinimalSliderWithSteppersMixin.Event.OnValueChanged then
                table.insert(self.callbacks, { fn = fn, owner = owner })
            end
        end
        function frame:SetEnabled(enabled)
            self.sliderEnabled = enabled and true or false
        end
        function frame:IsSliderEnabled()
            return self.sliderEnabled ~= false
        end
    end
    if template == "SearchBoxTemplate" then
        frame.Instructions = NewFrame(frame)
        -- the clear button: SetText(""), so OnTextChanged with userInput false
        frame.clearButton = NewFrame(frame)
        frame.clearButton.scripts.OnClick = function()
            frame:SetText("")
            if frame.scripts.OnTextChanged then
                frame.scripts.OnTextChanged(frame, false)
            end
        end
    end
    if name then
        _G[name] = frame
    end
    return frame
end

-- A scroll box: the data provider it shows (SetDataProvider) and the view ScrollUtil gave it.
function Frame:SetDataProvider(provider, retainScroll)
    self.provider, self.retainScroll = provider, retainScroll
end

function Frame:GetDataProvider()
    return self.provider
end

function CreateDataProvider(list)
    local provider = { elements = {} }
    for _, element in ipairs(list or {}) do
        table.insert(provider.elements, element)
    end
    function provider:Insert(...)
        for i = 1, select("#", ...) do
            table.insert(self.elements, (select(i, ...)))
        end
    end
    function provider:Flush()
        self.elements = {}
    end
    function provider:GetSize()
        return #self.elements
    end
    function provider:Enumerate()
        local i = 0
        return function()
            i = i + 1
            if self.elements[i] ~= nil then
                return i, self.elements[i]
            end
        end
    end
    return provider
end

function CreateScrollBoxListLinearView()
    local view = {}
    function view:SetElementInitializer(template, fn)
        self.template, self.initializer = template, fn
    end
    function view:SetElementExtent(extent)
        self.extent = extent
    end
    return view
end

ScrollUtil = {
    InitScrollBoxListWithScrollBar = function(box, bar, view)
        box.view, box.scrollBar = view, bar
    end,
}

-- One row frame per element of the box's data provider, each set up by the view's initializer, as the game does
-- for the rows in sight.
function scroll_rows(box)
    local rows = {}
    for _, element in box.provider:Enumerate() do
        local row = NewFrame(box)
        box.view.initializer(row, element)
        table.insert(rows, row)
    end
    return rows
end

-- The rows a list of ns.CreateList shows (UI/Widgets.lua): the scroll list's, made as the game makes the rows in
-- sight, or the fallback's shown rows; kind headers included.
function list_rows(list)
    if list.box then
        return scroll_rows(list.box)
    end
    local shown = {}
    for _, row in ipairs(list.rows) do
        if row:IsShown() then
            table.insert(shown, row)
        end
    end
    return shown
end

-- The elements of a scroll box's data provider, in order.
function scroll_elements(box)
    local elements = {}
    for _, element in box.provider:Enumerate() do
        table.insert(elements, element)
    end
    return elements
end

-- Types into a search box: its text, then OnTextChanged with userInput true.
function type_text(box, text)
    box:SetText(text)
    box.scripts.OnTextChanged(box, true)
end

-- Sends a game event to every frame registered for it.
function fire(event, ...)
    local targets = {}
    for _, frame in ipairs(frames) do
        local registered = frame.events[event] -- true, or the units of a unit event
        if registered and (registered == true or registered[(...)]) and frame.scripts.OnEvent then
            table.insert(targets, frame)
        end
    end
    for _, frame in ipairs(targets) do
        frame.scripts.OnEvent(frame, event, ...)
    end
end

local function IsInside(frame, ancestor)
    while frame and (frame == ancestor or getmetatable(frame) == frameMeta) do -- a stub's parents never end
        if frame == ancestor then
            return true
        end
        frame = frame.parent
    end
    return false
end

-- The first frame whose text is `text` (a button label, for example), inside `within` if given.
function find_frame(text, within)
    for _, frame in ipairs(frames) do
        if frame.text == text and (not within or IsInside(frame, within)) then
            return frame
        end
    end
end

-- Clicks a button found by its label, inside `within` if given (labels repeat across windows).
function click(text, within)
    local button = assert(find_frame(text, within), "no frame with text " .. text)
    assert(button.scripts.OnClick, "frame " .. text .. " has no OnClick")
    button.scripts.OnClick(button, "LeftButton")
end

-- Runs one OnUpdate of a frame, as if `delta` seconds passed since the last one. Like the game, it does
-- nothing for a hidden frame.
function tick(frame, delta)
    assert(frame.scripts.OnUpdate, "the frame has no OnUpdate script")
    if frame.shown then
        frame.scripts.OnUpdate(frame, delta or 1)
    end
end

-- The game tooltip: SetOwner starts over, AddLine and SetItemByID are recorded (tooltip_lines, tooltip_item), Show
-- and Hide set tooltip_shown; any other method does nothing.
-- AddDoubleLine records "left | right".
local function DoubleLine(left, right)
    return tostring(left) .. " | " .. tostring(right)
end
tooltip_lines, tooltip_item, tooltip_shown, tooltip_cleared, tooltip_owner = {}, nil, false, false, nil
local tooltipScripts = {} -- GameTooltip's scripts by name (HookScript chains them, Hide runs OnHide)
GameTooltip = setmetatable({
    SetOwner = function(_, owner)
        tooltip_lines, tooltip_item, tooltip_cleared, tooltip_owner = {}, nil, false, owner
    end,
    GetOwner = function() return tooltip_owner end,
    ClearLines = function() tooltip_lines, tooltip_cleared = {}, true end,
    AddLine = function(_, text) table.insert(tooltip_lines, text) end,
    AddDoubleLine = function(_, left, right) table.insert(tooltip_lines, DoubleLine(left, right)) end,
    SetItemByID = function(_, itemID) tooltip_item = itemID end,
    Show = function() tooltip_shown = true end,
    Hide = function(self)
        local wasShown = tooltip_shown
        tooltip_shown = false
        if wasShown and tooltipScripts.OnHide then
            tooltipScripts.OnHide(self)
        end
    end,
    IsShown = function() return tooltip_shown end,
    GetScript = function(_, name) return tooltipScripts[name] end,
    HookScript = function(_, name, fn)
        local previous = tooltipScripts[name]
        tooltipScripts[name] = function(...)
            if previous then
                previous(...)
            end
            fn(...)
        end
    end,
}, { __index = function() return function() end end })

-- The tooltip of chat item links, with its own lines.
itemref_lines = {}
ItemRefTooltip = setmetatable({
    SetOwner = function() itemref_lines = {} end,
    AddLine = function(_, text) table.insert(itemref_lines, text) end,
    AddDoubleLine = function(_, left, right) table.insert(itemref_lines, DoubleLine(left, right)) end,
}, { __index = function() return function() end end })

-- TooltipDataProcessor keeps the post calls; show_item_tooltip runs the item ones as the game does when a tooltip
-- shows an item.
tooltip_post_calls = {}
TooltipDataProcessor = {
    AddTooltipPostCall = function(dataType, fn)
        tooltip_post_calls[dataType] = tooltip_post_calls[dataType] or {}
        table.insert(tooltip_post_calls[dataType], fn)
    end,
}

function show_item_tooltip(tooltip, itemID)
    tooltip:SetOwner(UIParent, "ANCHOR_NONE")
    run_item_post_calls(tooltip, itemID)
end

-- The item post calls on a tooltip as it stands (no SetOwner): the game's hook inside SetItemByID.
function run_item_post_calls(tooltip, itemID)
    for _, fn in ipairs(tooltip_post_calls[Enum.TooltipDataType.Item] or {}) do
        fn(tooltip, { id = itemID })
    end
end

UIParent = CreateFrame("Frame", "UIParent")
function UIParent:GetWidth()
    return ui_parent_size[1]
end
function UIParent:GetHeight()
    return ui_parent_size[2]
end
Minimap = CreateFrame("Frame", "Minimap")
-- The auction house window (Blizzard_AuctionHouseUI, the client export's Blizzard_AuctionHouseFrame.lua and .xml; spec
-- 038): hidden until open_auction_house(), with its three tabs and the subframes of its display modes.
AuctionHouseFrameDisplayMode = {
    Buy = { "CategoriesList", "SearchBar", "BrowseResultsFrame" },
    ItemSell = { "ItemSellFrame", "ItemSellList" },
    Auctions = { "AuctionsFrame" },
}
local AUCTION_TABS = { { "Buy", "Buy" }, { "Sell", "ItemSell" }, { "Auctions", "Auctions" } }

-- A new auction house window (the global AuctionHouseFrame), as the game makes it when its UI loads.
function new_auction_house()
    local window = CreateFrame("Frame", "AuctionHouseFrame", UIParent)
    window:Hide()
    window.modesSet = {}
    for _, mode in pairs(AuctionHouseFrameDisplayMode) do
        for _, subframe in ipairs(mode) do
            window[subframe] = rawget(window, subframe) or CreateFrame("Frame", nil, window)
        end
    end
    window.Tabs, window.tabsForDisplayMode = {}, {}
    for i, tab in ipairs(AUCTION_TABS) do
        local button = CreateFrame("Button", nil, window, "AuctionHouseFrameDisplayModeTabTemplate")
        button:SetText(tab[1])
        button.displayMode = AuctionHouseFrameDisplayMode[tab[2]]
        if i == 1 then
            button:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 20, -28)
        else
            button:SetPoint("LEFT", window.Tabs[i - 1], "RIGHT", -15, 0)
        end
        button:SetScript("OnClick", function()
            window:SetDisplayMode(button.displayMode)
        end)
        window.Tabs[i] = button
        window.tabsForDisplayMode[button.displayMode] = i
    end
    -- The game's SetDisplayMode, a field of the window as a mixin's function is (so hooksecurefunc wraps it there).
    function window.SetDisplayMode(self, mode)
        table.insert(self.modesSet, mode)
        if self.displayMode == mode then
            return
        end
        self.displayMode = mode
        local shown = {}
        for _, each in pairs(AuctionHouseFrameDisplayMode) do
            for _, subframe in ipairs(each) do
                shown[subframe] = shown[subframe] or each == mode
            end
        end
        for subframe, show in pairs(shown) do
            if not show then
                self[subframe]:Hide()
            end
        end
        for _, subframe in ipairs(mode) do
            self[subframe]:Show()
        end
        local index = self.tabsForDisplayMode[mode]
        if index then -- PanelTemplates_SetTab on the window, by the game's own code (not recorded in panel_tabs)
            for i, tab in ipairs(self.Tabs) do
                tab.selected = i == index
            end
            self:SetTitle(AUCTION_TABS[index][1])
        end
    end
    function window.SetTitle(self, title)
        self.title = title
    end
    window:SetScript("OnShow", function(self)
        self:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)
    end)
    AuctionHouseFrame = window
    return window
end
new_auction_house()

-- The player opens the auction house: the game shows its window (Buy), then the addons hear the interaction event.
function open_auction_house()
    AuctionHouseFrame:Show()
    fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", Enum.PlayerInteractionType.Auctioneer)
    fire("AUCTION_HOUSE_SHOW")
end

function close_auction_house()
    AuctionHouseFrame:Hide()
    fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", Enum.PlayerInteractionType.Auctioneer)
    fire("AUCTION_HOUSE_CLOSED")
end
DEFAULT_CHAT_FRAME = {
    AddMessage = function(_, message)
        table.insert(chat, message)
    end,
}
UISpecialFrames, SlashCmdList, StaticPopupDialogs = {}, {}, {}

-- Shows a popup: records it as the last one and returns a dialog, as the game does; while popup_frames_busy is true
-- (in the game: every dialog frame is taken) nothing is shown, the dialog's OnCancel runs without a dialog and nil
-- comes back, as Blizzard_StaticPopup/StaticPopup.lua does. As in the game, the popup hides after either button, so
-- its OnHide runs too.
popup_frames_busy = false
function StaticPopup_Show(key)
    if popup_frames_busy == true then
        if StaticPopupDialogs[key].OnCancel then
            StaticPopupDialogs[key].OnCancel(nil)
        end
        return nil
    end
    last_popup = key
    return { which = key }
end

local function HidePopup(key)
    if StaticPopupDialogs[key].OnHide then
        StaticPopupDialogs[key].OnHide()
    end
end

function accept_popup()
    local key = assert(rawget(_G, "last_popup"), "no popup was shown")
    if StaticPopupDialogs[key].OnAccept then
        StaticPopupDialogs[key].OnAccept({ which = key }) -- the game passes the dialog, then its data
    end
    HidePopup(key)
end

-- Declines the popup that was shown last (its second button).
function cancel_popup()
    local key = assert(rawget(_G, "last_popup"), "no popup was shown")
    if StaticPopupDialogs[key].OnCancel then
        StaticPopupDialogs[key].OnCancel({ which = key }, nil, "clicked") -- as the game: dialog, data, reason
    end
    HidePopup(key)
end

popups_hidden = {} -- every key passed to StaticPopup_Hide, in order
function StaticPopup_Hide(key)
    table.insert(popups_hidden, key)
    if rawget(_G, "last_popup") == key then
        last_popup = nil
        HidePopup(key)
    end
end

-- Forgets the last popup, so a test can assert that no new one was shown.
function reset_popup()
    last_popup = nil
end

-- ReloadUI only counts: reload_count is how often the addon asked for a reload.
reload_count = 0
function ReloadUI()
    reload_count = reload_count + 1
end

settings_pages = {} -- name -> the frame registered with the Settings panel
settings_opened = {} -- category IDs passed to Settings.OpenToCategory
settings_order = {} -- the registered category names, in order (spec 034)
settings_closed = {} -- SettingsPanel:Close calls: the argument of each (spec 034)
local categoryCount = 0
local function NewCategory()
    categoryCount = categoryCount + 1
    local id = categoryCount
    return { GetID = function() return id end }
end
Settings = {
    RegisterCanvasLayoutCategory = function(frame, name)
        settings_pages[name] = frame
        table.insert(settings_order, name)
        return NewCategory()
    end,
    RegisterCanvasLayoutSubcategory = function(_, frame, name)
        settings_pages[name] = frame
        table.insert(settings_order, name)
        local category = NewCategory()
        frame.categoryID = category:GetID()
        return category
    end,
    RegisterAddOnCategory = function() end,
    OpenToCategory = function(id)
        table.insert(settings_opened, id)
    end,
}

-- The game's Settings panel (Blizzard_SettingsPanel.lua): Close(true) commits and hides it without opening the game
-- menu (the spike of spec 034, S1). Hidden until a test shows it.
SettingsPanel = CreateFrame("Frame", "SettingsPanel")
SettingsPanel.shown = false
function SettingsPanel:Close(skipTransition)
    table.insert(settings_closed, skipTransition)
    self:Hide()
end

-- Game settings changed but not applied (a test sets SettingsPanel.unapplied): Close would show the discard popup.
function SettingsPanel:HasUnappliedSettings()
    return self.unapplied == true
end

---------------------------------------------------------------------------
-- Game state and API
---------------------------------------------------------------------------
bag_items = {}
worn_items = {}

bindings = {} -- binding name -> its keys, in the game's order
item_cooldowns = {}
item_prices = {}
weapon_enchant = false
in_combat = false

WOW_PROJECT_ID = 18
WOW_PROJECT_MAINLINE, WOW_PROJECT_CAMELOT = 1, 18 -- the client export's ProjectConstants.lua
NUM_BAG_SLOTS = 4

addon_version = "1.0.0-test" -- the TOC's "## Version:" field
C_AddOns = {
    GetAddOnMetadata = function(addon, field)
        if addon == "OneKeyFishing" and field == "Version" then
            return addon_version
        end
    end,
}

-- The sound CVars start at the game's defaults (CVars.lua of the Forever export); others read "0".
local cvars = {
    Sound_EnableSoundWhenGameIsInBG = "0",
    Sound_MusicVolume = "0.4",
    Sound_AmbienceVolume = "0.6",
    Sound_DialogVolume = "1.0",
    Sound_EnableSFX = "1",
    Sound_SFXVolume = "1.0",
}

C_CVar = {
    GetCVar = function(name)
        return cvars[name] or "0"
    end,
    SetCVar = function(name, value)
        cvars[name] = value
    end,
}

-- Maps and the game's map pin (Core/MapPin.lua, for the next rank and the catch catalog): map_info_missing,
-- waypoint_maps, user_waypoint, game_rules, super_tracked, world_maps_opened and area_names, described at the top
-- of this file.
player_map_id = 1
map_names = {}
player_map_position = nil
map_types, map_parents, map_info_missing = {}, {}, {}
waypoint_maps, waypoint_sets, map_world, area_names = {}, {}, {}, {}
user_waypoint, waypoint_result = nil, nil

function CreateVector2D(x, y)
    return { x = x, y = y, GetXY = function(self) return self.x, self.y end }
end

UiMapPoint = {
    CreateFromCoordinates = function(mapID, x, y, z)
        return { uiMapID = mapID, position = CreateVector2D(x, y), z = z }
    end,
}

C_Map = {
    GetBestMapForUnit = function(unit)
        if unit == "player" then
            return player_map_id
        end
    end,
    GetMapInfo = function(mapID)
        if map_info_missing[mapID] then
            return nil
        end
        return { mapID = mapID, name = map_names[mapID] or "Test Zone", mapType = map_types[mapID] or 3,
            parentMapID = map_parents[mapID] or 0 }
    end,
    GetAreaInfo = function(areaID)
        return area_names[areaID]
    end,
    CanSetUserWaypointOnMap = function(mapID)
        return waypoint_maps[mapID] == true
    end,
    SetUserWaypoint = function(point)
        table.insert(waypoint_sets, point)
        if rawget(_G, "waypoint_result") == false then
            return false
        end
        user_waypoint = point
        return true
    end,
    HasUserWaypoint = function()
        return rawget(_G, "user_waypoint") ~= nil
    end,
    GetUserWaypoint = function()
        return rawget(_G, "user_waypoint")
    end,
    ClearUserWaypoint = function()
        user_waypoint = nil
    end,
    GetWorldPosFromMapPos = function(mapID, pos)
        local world = map_world[mapID]
        if world then
            return world[1], CreateVector2D(world[2] + pos.x * world[4], world[3] + pos.y * world[5])
        end
    end,
    GetMapPosFromWorldPos = function(continent, worldPos, overrideMapID)
        local world = map_world[overrideMapID]
        if world and world[1] == continent then
            return overrideMapID, CreateVector2D((worldPos.x - world[2]) / world[4], (worldPos.y - world[3]) / world[5])
        end
    end,
    GetMapInfoAtPosition = function(mapID)
        local found = map_at_position and map_at_position[mapID]
        if found then
            return { mapID = found.mapID, name = map_names[found.mapID] or "Test Zone", mapType = found.mapType }
        end
    end,
    GetPlayerMapPosition = function(mapID, unit)
        local position = player_map_positions and player_map_positions[mapID] or player_map_position
        if unit == "player" and position then
            return { GetXY = function() return position[1], position[2] end }
        end
    end,
}

-- Names the client knows by ID (User Story 3), nil until a test sets them, as for data the client has not loaded:
--   item_names[itemID] (C_Item.GetItemNameByID gives "Item <id>" without one; nil for unknown_items),
--   quest_titles[questID], spell_subtexts[spellID], tooltip_names[npcID] (a creature link)
--   requested_items[itemID], requested_quests[questID], requested_spells[spellID]: the addon asked the client to
--   load them
item_names, quest_titles, spell_subtexts, tooltip_names = {}, {}, {}, {}
requested_items, requested_quests = {}, {}

C_QuestLog = {
    GetTitleForQuestID = function(questID)
        return quest_titles[questID]
    end,
    RequestLoadQuestByID = function(questID)
        requested_quests[questID] = true
    end,
}

requested_spells = {}
spell_textures = {} -- spellID -> fileID for C_Spell.GetSpellTexture (spec 028); nil: no icon
C_Spell = {
    GetSpellTexture = function(spellID)
        return spell_textures[spellID]
    end,
    GetSpellSubtext = function(spellID)
        return spell_subtexts[spellID] or ""
    end,
    RequestLoadSpellData = function(spellID)
        requested_spells[spellID] = true
    end,
}

C_TooltipInfo = {
    GetItemByID = function(itemID)
        local texts = item_tooltip_lines[itemID]
        if not texts then
            return nil
        end
        local lines = {}
        for _, text in ipairs(texts) do
            table.insert(lines, { leftText = text })
        end
        return { lines = lines }
    end,
    GetHyperlink = function(link)
        local npcID = tonumber(tostring(link):match("^unit:Creature%-0%-0%-0%-0%-(%d+)%-"))
        local name = npcID and tooltip_names[npcID]
        if name then
            return { lines = { { leftText = name } } }
        end
    end,
    -- The object under the mouse in the 3D world (spec 040): world_cursor, or nil when the mouse is on nothing
    GetWorldCursor = function()
        return rawget(_G, "world_cursor")
    end,
}

-- The fishing pools (spec 040): the mouse over the world and the bobber's name
--   world_cursor = { type = 4, lines = { { type = 0, leftText = "Oily Blackmouth School" } } }
--                                       C_TooltipInfo.GetWorldCursor (nil: nothing under the mouse)
--   mouse_foci = { frame, ... }         GetMouseFoci (default {}: the mouse over the 3D world, as the game gives it,
--                                       seen 2026-12-18; { WorldFrame } is taken for the world too)
--   mouselooking = true                 IsMouselooking
--   soft_target_name = "Fishing Bobber" UnitName("softinteract")
WorldFrame = WorldFrame or { name = "WorldFrame" }
mouse_foci = nil
mouselooking = false
soft_target_name = nil
function GetMouseFoci()
    return rawget(_G, "mouse_foci") or {}
end
function IsMouselooking()
    return mouselooking == true
end

-- The Fishing skill and the character (User Story 3): fishing_skill = { rank, maxRank } or nil (not learned);
-- fishing_rank = rank is the short form with the maximum 300.
fishing_skill = nil
fishing_rank = nil
player_level = 60
-- player_faction = "Alliance" | "Horde" | "Neutral" | nil: UnitFactionGroup("player")'s tag (spec 026)
player_faction = "Horde"

-- The current skill as { rank, maxRank }, or nil.
local function FishingSkill()
    local skill, rank = rawget(_G, "fishing_skill"), rawget(_G, "fishing_rank")
    return skill or (rank and { rank, 300 }) or nil
end

function GetProfessions()
    if FishingSkill() then
        return nil, nil, nil, 4 -- prof1, prof2, archaeology, fishing
    end
end

-- name, icon, rank, maxRank, numSpells, spellOffset, skillLine
function GetProfessionInfo(index)
    local skill = FishingSkill()
    if index == 4 and skill then
        return "Fishing", 136245, skill[1], skill[2], 0, 0, 356
    end
end

function UnitLevel()
    return player_level
end

-- factionGroupTag, localized (the tests use the tag for both)
function UnitFactionGroup(unit)
    if unit == "player" and player_faction then
        return player_faction, player_faction
    end
end

-- The item stats and the tooltip data of an item (specs/037-simple-batch R1).
item_stats, item_tooltip_lines = {}, {}
-- The client's constant fishing bonus line (GlobalStrings, enUS); a test sets another language's.
TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE = "Equip: Increased Fishing +%1$d."

-- The item ID of an item string or link ("item:6365", "|Hitem:6365:...|h"), or of a number.
local function ItemOf(item)
    return tonumber(item) or tonumber(tostring(item):match("item:(%d+)"))
end

C_Item = {
    -- The game counts the worn items too.
    GetItemCount = function(itemID)
        return (bag_items[itemID] or 0) + (worn_items[itemID] and 1 or 0)
    end,
    GetItemStats = function(link)
        return item_stats[ItemOf(link)]
    end,
    IsEquippedItem = function(itemID)
        return worn_items[itemID] == true
    end,
    IsUsableItem = function()
        return true
    end,
    -- name, link, quality, level, minLevel, type, subType, stackCount, equipLoc, icon, sellPrice
    -- ..., sellPrice, classID, subclassID, bindType (item_quality, item_bind; nothing for item_info_missing)
    GetItemInfo = function(itemID)
        if item_info_missing[itemID] then
            return nil
        end
        return "Item " .. itemID, "[Item " .. itemID .. "]", item_quality[itemID] or 1, 1, 1, "Trade Goods", "Fish",
            20, "", 134400, item_prices[itemID] or 0, 0, 0, item_bind[itemID] or 0
    end,
    GetItemIconByID = function(item)
        return item_icons[tonumber(item)] or 134400
    end,
    GetItemInfoInstant = function(item)
        local itemID = tonumber(item) or tonumber(tostring(item):match("item:(%d+)"))
        local known = rawget(_G, "known_items")
        if (known and not known[itemID]) or unknown_items[itemID] then
            return nil
        end
        local class = item_classes[itemID]
        if class then
            return itemID, "", "", "", 134400, class[1], class[2]
        end
        return itemID
    end,
    DoesItemExistByID = function(item)
        return not unknown_items[tonumber(item)]
    end,
    -- No request is sent by this one (C_Item.GetItemInfo asks the server for an item that is not cached).
    IsItemDataCachedByID = function(item)
        return not item_info_missing[tonumber(item)]
    end,
    RequestLoadItemDataByID = function(item)
        requested_items[tonumber(item)] = true
        table.insert(item_load_requests, tonumber(item))
    end,
    GetItemNameByID = function(item)
        local itemID = tonumber(item)
        if unknown_items[itemID] then
            return nil
        end
        return item_names[itemID] or ("Item " .. itemID)
    end,
    GetItemQualityByID = function(item)
        local itemID = tonumber(item)
        if unknown_items[itemID] then
            return nil
        end
        return item_qualities[itemID] or 1
    end,
}
item_qualities = {}
item_icons = {}

-- The map pin, the navigation arrow, the game rules and the world map (specs/005-catch-catalog, research R6).
super_tracked, game_rules, world_maps_opened = false, {}, {}
C_SuperTrack = {
    SetSuperTrackedUserWaypoint = function(on)
        super_tracked = on
    end,
    IsSuperTrackingUserWaypoint = function()
        return super_tracked
    end,
}
C_GameRules = {
    IsGameRuleActive = function(rule)
        return game_rules[rule] == true
    end,
}
function OpenWorldMap(mapID)
    table.insert(world_maps_opened, mapID)
end

-- Atlases: every name exists unless missing_atlases[name] is true.
missing_atlases = {}
C_Texture = {
    GetAtlasInfo = function(atlas)
        if not missing_atlases[atlas] then
            return { file = 0, width = 16, height = 16 }
        end
    end,
}

-- The game's folding of case and accents, with game_fold: lower case, and the capital and small e acute to "e".
local function GameFold(text)
    return (text:lower():gsub("\195\137", "e"):gsub("\195\169", "e"))
end
local GAME_FOLD = {
    CaseAccentInsensitiveParse = GameFold,
    strcmputf8i = function(a, b)
        a, b = GameFold(a), GameFold(b)
        return a < b and -1 or (a > b and 1 or 0)
    end,
}

-- The frame clock, with profile_ms.
local function ProfileClock()
    local value = profile_ms
    if rawget(_G, "profile_step") then
        profile_ms = profile_ms + profile_step
    end
    return value
end

-- Items the game client does not know yet (WoW Forever reveals some only when found): GetItemInfoInstant returns
-- nil and DoesItemExistByID false for them. item_load_requests: the IDs passed to RequestLoadItemDataByID.
unknown_items, item_load_requests = {}, {}
-- itemID -> { classID, subClassID } for GetItemInfoInstant (the kinds of spec 014).
item_classes = {}

-- The game answers a RequestLoadItemDataByID: on success the client knows the item from then on.
function item_loaded(itemID, success)
    if success then
        unknown_items[itemID] = nil
    end
    fire("ITEM_DATA_LOAD_RESULT", itemID, success)
end

C_Container = {
    GetItemCooldown = function(itemID)
        local cooldown = item_cooldowns[itemID]
        if cooldown then
            return cooldown[1], cooldown[2], 1
        end
        return 0, 0, 1
    end,
    GetContainerNumSlots = function()
        return 0
    end,
    GetContainerNumFreeSlots = function()
        return 0, 0
    end,
}

loot = nil

-- rawget: a test sets loot = nil, and a nil global would otherwise read as a stub.
local function Loot()
    return rawget(_G, "loot")
end

function IsFishingLoot()
    local current = Loot()
    return current ~= nil and current.fishing == true
end

function GetNumLootItems()
    local current = Loot()
    return current and #current.items or 0
end

function GetLootSlotLink(slot)
    local current = Loot()
    local item = current and current.items[slot]
    -- A loot link as the game gives it: the ID is in it also for an item the client does not know yet.
    return item and ("|cffffffff|Hitem:%d::::::::|h[Item %d]|h|r"):format(item[1], item[1])
end

-- icon, name, quantity, currencyID, quality (loot.items[slot][3], nil when not given)
function GetLootSlotInfo(slot)
    local current = Loot()
    local item = current and current.items[slot]
    if item then
        return 134400, "Item " .. item[1], item[2], nil, item[3]
    end
end

---------------------------------------------------------------------------
-- Sounds (specs/013-fishing-sounds)
---------------------------------------------------------------------------
sound_calls, sound_stops = {}, {}
sound_play_result = true
local nextSoundHandle = 0

function PlaySoundFile(path, channel)
    table.insert(sound_calls, { path = path, channel = channel })
    if not sound_play_result then
        return false
    end
    nextSoundHandle = nextSoundHandle + 1
    return true, nextSoundHandle
end

-- The game's sound kits (PlaySound, spec 034: the warning sound), the kit of each call.
sound_kits = {}
function PlaySound(kit)
    table.insert(sound_kits, kit)
    return sound_play_result
end

function StopSound(handle, fadeout)
    table.insert(sound_stops, { handle = handle, fadeout = fadeout })
end

-- The game's own lines (GlobalStrings, enUS) the hook sound waits for.
ERR_FISH_ESCAPED = "Your fish got away!"
ERR_FISH_NOT_HOOKED = "No fish are hooked."

-- The paths of the sounds played since the last reset, in order (only the file name: "bell.ogg").
function sounds_played()
    local list = {}
    for _, call in ipairs(sound_calls) do
        table.insert(list, call.path:match("([^\\]+)$"))
    end
    return list
end

-- The addon's own menu (UI/Widgets.lua, ns.OpenMenu; spec 029): the entries of the last menu built, { kind, text,
-- isSelected, onClick, enabled } (set by load_files). The game's MenuUtil is not used by the addon.
menu_entries = {}

-- The entry of the last menu whose text is `text`, or nil.
function menu_entry(text)
    for _, entry in ipairs(menu_entries) do
        if entry.text == text then
            return entry
        end
    end
end

MinimalSliderWithSteppersMixin = {
    Event = { OnValueChanged = "OnValueChanged" },
    Label = { Left = 1, Right = 2, Top = 3, Min = 4, Max = 5 },
}

-- The values do not matter, only that the names exist and compare as numbers.
Enum = {
    AuctionHouseSortOrder = { Price = 0 },
    ItemClass = { Weapon = 2 },
    ItemWeaponSubclass = { Fishingpole = 20 },
    TooltipDataType = { Item = 0, Object = 4 },
    UIMapType = { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4, Micro = 5, Orphan = 6 },
    GameRule = { WorldMapTrackingPinDisabled = 1 }, -- a stand-in value
    ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4 },
    -- These three as in the 1.60.1 export: the values matter for the results the addon reads.
    AddOnRestrictionType = { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4, Chat = 5 },
    SendAddonMessageResult = { Success = 0, InvalidPrefix = 1, InvalidMessage = 2, AddonMessageThrottle = 3,
        InvalidChatType = 4, NotInGroup = 5, TargetRequired = 6, InvalidChannel = 7, ChannelThrottle = 8,
        GeneralError = 9, NotInGuild = 10, AddOnMessageLockdown = 11, TargetOffline = 12 },
    CompressionMethod = { Deflate = 0, Zlib = 1, Gzip = 2 },
    PlayerInteractionType = { Auctioneer = 21 }, -- as in the export (spec 038)
}

auction_queries = {} -- item keys sent with C_AuctionHouse.SendSearchQuery
commodity_results = {} -- itemID -> { { unitPrice, quantity }, ... } in the order the game returns them
commodity_total = {} -- itemID -> the total listed (GetCommoditySearchResultsQuantity); default: the sum
item_results = {} -- itemID -> { { buyoutAmount, quantity }, ... } for items that are not commodities
commodity_full = {} -- itemID -> false while more commodity results are on their way (HasFullCommoditySearchResults)
commodity_more_requests = {} -- item IDs asked for with RequestMoreCommoditySearchResults
auction_ready = true
auction_requests = {}
auction_key_requests = {}
item_quality, item_bind, item_info_missing = {}, {}, {}

local function AuctionRequest(kind, itemID)
    table.insert(auction_requests, { kind = kind, itemID = itemID, at = GetTime(), notReady = not auction_ready })
    auction_ready = false
end

C_AuctionHouse = {
    IsThrottledMessageSystemReady = function()
        return auction_ready
    end,
    MakeItemKey = function(itemID)
        return { itemID = itemID }
    end,
    GetItemKeyInfo = function(itemKey)
        local itemID = itemKey.itemID
        local known = rawget(_G, "auction_key_info")
        if known and not known[itemID] then
            table.insert(auction_key_requests, itemID)
            return nil
        end
        local info = { itemID = itemID, itemName = "Item " .. itemID, quality = 1, isCommodity = true,
            iconFileID = 134400 }
        for key, value in pairs(known and known[itemID] or {}) do
            info[key] = value
        end
        return info
    end,
    SendSearchQuery = function(itemKey)
        table.insert(auction_queries, itemKey)
        AuctionRequest("search", itemKey.itemID)
    end,
    GetNumCommoditySearchResults = function(itemID)
        return #(commodity_results[itemID] or {})
    end,
    GetCommoditySearchResultInfo = function(itemID, index)
        local result = (commodity_results[itemID] or {})[index]
        if result then
            return { itemID = itemID, unitPrice = result[1], quantity = result[2] }
        end
    end,
    GetCommoditySearchResultsQuantity = function(itemID)
        if commodity_total[itemID] then
            return commodity_total[itemID]
        end
        local total = 0
        for _, result in ipairs(commodity_results[itemID] or {}) do
            total = total + result[2]
        end
        return total
    end,
    HasFullCommoditySearchResults = function(itemID)
        return commodity_full[itemID] ~= false
    end,
    RequestMoreCommoditySearchResults = function(itemID)
        table.insert(commodity_more_requests, itemID)
        AuctionRequest("more", itemID)
    end,
    GetNumItemSearchResults = function(itemKey)
        return #(item_results[itemKey.itemID] or {})
    end,
    GetItemSearchResultInfo = function(itemKey, index)
        local result = (item_results[itemKey.itemID] or {})[index]
        if result then
            return { itemKey = itemKey, buyoutAmount = result[1], quantity = result[2] }
        end
    end,
}

-- The newest request, answered by the server: the response, the result event (kind "item": an item search;
-- a page request: COMMODITY_SEARCH_RESULTS_ADDED; else COMMODITY_SEARCH_RESULTS_UPDATED), then the line is ready.
function auction_answer(itemID, kind)
    local request = assert(auction_requests[#auction_requests], "no auction request to answer")
    assert(not request.answered, "the newest auction request is already answered")
    request.answered = true
    itemID = itemID or request.itemID
    fire("AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED")
    if kind == "item" then
        fire("ITEM_SEARCH_RESULTS_UPDATED", { itemID = itemID })
    elseif request.kind == "more" then
        fire("COMMODITY_SEARCH_RESULTS_ADDED", itemID)
    else
        fire("COMMODITY_SEARCH_RESULTS_UPDATED", itemID)
    end
    auction_ready = true
    fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
end

-- Moves the clock a second at a time and answers each new request, until a second passes without one.
function auction_run(limit)
    local answered = 0
    for _ = 1, limit or 500 do
        advance(1)
        local request = auction_requests[#auction_requests]
        if not request or request.answered then
            break
        end
        auction_answer()
        answered = answered + 1
    end
    return answered
end

-- The item key info of itemID arrives from the server.
function auction_key_arrives(itemID, info)
    auction_key_info = auction_key_info or {}
    auction_key_info[itemID] = info or {}
    fire("ITEM_KEY_ITEM_INFO_RECEIVED", itemID)
end

-- The item IDs of the search requests, in the order they were sent.
function auction_searched()
    local list = {}
    for _, request in ipairs(auction_requests) do
        if request.kind == "search" then
            table.insert(list, request.itemID)
        end
    end
    return list
end

---------------------------------------------------------------------------
-- The catch exchange: addon messages, Battle.net, friends, guild and group, restrictions, encoding
---------------------------------------------------------------------------
addon_prefixes, addon_sent, addon_send_result = {}, {}, {}
chat_lockdown, addon_chat_restricted = false, false
bn_sent, bn_send_result, bn_friends = {}, nil, {}
friends = {}
in_guild, group_type, group_members, in_instance = false, nil, nil, false
restrictions = {}
chat_filters = {}

BNET_CLIENT_WOW = "WoW"
ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
LE_PARTY_CATEGORY_HOME = 1

C_ChatInfo = {
    RegisterAddonMessagePrefix = function(prefix)
        addon_prefixes[prefix] = true
        return 0
    end,
    SendAddonMessage = function(prefix, text, chatType, target)
        assert(#text <= 255, "an addon message longer than 255 bytes: " .. #text)
        assert(not text:find("\0", 1, true), "an addon message with a NUL byte")
        table.insert(addon_sent, { prefix = prefix, text = text, chatType = chatType, target = target, at = now })
        return addon_send_result[chatType] or addon_send_result.default or 0
    end,
    InChatMessagingLockdown = function()
        return chat_lockdown
    end,
    AreOutgoingAddonChatMessagesRestricted = function()
        return addon_chat_restricted
    end,
}

C_BattleNet = {
    SendGameData = function(gameAccountID, prefix, text)
        assert(#text <= 255, "Battle.net game data longer than 255 bytes: " .. #text)
        table.insert(bn_sent, { gameAccountID = gameAccountID, prefix = prefix, text = text, at = now })
        return rawget(_G, "bn_send_result") or 0
    end,
    GetFriendNumGameAccounts = function(index)
        return #(bn_friends[index] or {})
    end,
    GetFriendGameAccountInfo = function(index, accountIndex)
        return (bn_friends[index] or {})[accountIndex]
    end,
}

function BNGetNumFriends()
    return #bn_friends
end

C_FriendList = {
    GetNumFriends = function()
        return #friends
    end,
    GetFriendInfoByIndex = function(index)
        return friends[index]
    end,
}

function IsInGuild()
    return in_guild
end

function IsInGroup()
    return rawget(_G, "group_type") ~= nil
end

function IsInRaid()
    return rawget(_G, "group_type") == "raid"
end

function GetNumGroupMembers()
    return rawget(_G, "group_members") or (rawget(_G, "group_type") and 2 or 0)
end

function IsInInstance()
    return in_instance, in_instance and "party" or "none"
end

C_RestrictedActions = {
    IsAddOnRestrictionActive = function(restriction)
        return restrictions[restriction] == true
    end,
}

-- The links the addon hands to the chat box (specs/037-simple-batch R15), and the game's answer: true when a box
-- took it.
inserted_links, insert_link_result = {}, true
ChatFrameUtil = {
    AddMessageEventFilter = function(event, fn)
        chat_filters[event] = chat_filters[event] or {}
        table.insert(chat_filters[event], fn)
    end,
    InsertLink = function(text)
        table.insert(inserted_links, text)
        return insert_link_result
    end,
}

-- The modified clicks the player holds: modified_clicks.CHATLINK = true is a Shift+Left Click by default.
modified_clicks = {}
function IsModifiedClick(action)
    return modified_clicks[action] == true
end

-- The mouse button of the click being handled (specs/039-gear-alt-click): the left one unless a test sets another.
mouse_button = "LeftButton"
function GetMouseButtonClicked()
    return mouse_button
end

-- True when a chat filter added for `event` hides a line with these event arguments (the text first).
function filter_hides(event, ...)
    for _, fn in ipairs(chat_filters[event] or {}) do
        if fn(DEFAULT_CHAT_FRAME, event, ...) then
            return true
        end
    end
    return false
end

-- The full CHAT_MSG_ADDON payload: prefix, text, chat type, sender, target, zoneChannelID, localID, name, instanceID.
function receive_addon(prefix, text, chatType, sender, target, localID, name)
    fire("CHAT_MSG_ADDON", prefix, text, chatType, sender, target, 0, localID, name, 0)
end

function receive_bn(prefix, text, gameAccountID)
    fire("BN_CHAT_MSG_ADDON", prefix, text, "WHISPER", gameAccountID)
end

---------------------------------------------------------------------------
-- The public channel (Channel.lua): chat channels, chat windows, channel notices
---------------------------------------------------------------------------
-- { name, number } of every channel the player is in that a test or the addon joined. A channel of the game also has
-- zone = its zone channel ID, general = true for General, and disabled = true while the game only keeps its number.
channels_joined = {}
general_local_id = 1 -- General's number while channels_joined has no General (false: the player is not in General)
channel_swaps = {} -- { first, second } of every SwapChatChannelsByChannelIndex call
channel_swap_dead = false -- true: the game ignores the swap
channel_extra = 0 -- the player's own other channels, numbered 1..channel_extra (counted as active)
channel_joins, channel_leaves, channel_passwords, channel_owner_queries = {}, {}, {}, {}
channel_join_result = {} -- name -> the values JoinTemporaryChannel returns instead ({}: nil)
window_removals = {} -- { window, name } for every ChatFrameN:RemoveChannel call
secret_values = {} -- value -> true: issecretvalue(value) is true (chat lockdown)

Constants = { ChatFrameConstants = { MaxChatChannels = 20, MaxChatWindows = 10 } }
ERR_TOO_MANY_CHAT_CHANNELS = "You can only be in %d channels at a time."
NUM_CHAT_WINDOWS = 10

function issecretvalue(value)
    return value ~= nil and secret_values[value] == true
end

local function JoinedChannel(nameOrNumber)
    for _, entry in ipairs(channels_joined) do
        if entry.name == nameOrNumber or entry.number == nameOrNumber then
            return entry
        end
    end
end

-- type, name as the game returns them; the lowest free number above the player's own channels.
function JoinTemporaryChannel(name, password, frameID)
    table.insert(channel_joins, { name = name, password = password, frameID = frameID })
    local forced = channel_join_result[name]
    if forced then
        return tunpack(forced)
    end
    if not JoinedChannel(name) then
        local number = channel_extra + 1
        while JoinedChannel(number) do
            number = number + 1
        end
        table.insert(channels_joined, { name = name, number = number })
    end
    return 0, name
end

-- A channel of the game joins (General, Trade, a city's channel): the lowest free number, as for any join, or the
-- number the game kept for it. Returns the number.
function game_channel_join(name, zone, general)
    local entry = JoinedChannel(name)
    if entry then
        entry.disabled = nil
        return entry.number
    end
    local number = channel_extra + 1
    while JoinedChannel(number) do
        number = number + 1
    end
    table.insert(channels_joined, { name = name, number = number, zone = zone or 1, general = general or nil })
    return number
end

function LeaveChannelByName(name)
    table.insert(channel_leaves, name)
    for i, entry in ipairs(channels_joined) do
        if entry.name == name then
            table.remove(channels_joined, i)
            break
        end
    end
end

function GetChannelName(nameOrNumber)
    local entry = JoinedChannel(nameOrNumber)
    if entry and not entry.disabled then
        return entry.number, entry.name, 0, false
    end
    return 0
end

function GetChannelList()
    local sorted, out = {}, {}
    for _, entry in ipairs(channels_joined) do
        table.insert(sorted, entry)
    end
    table.sort(sorted, function(a, b) return a.number < b.number end)
    for _, entry in ipairs(sorted) do
        table.insert(out, entry.number)
        table.insert(out, entry.name)
        table.insert(out, entry.disabled == true)
    end
    return tunpack(out)
end

function SetChannelPassword(name, password)
    table.insert(channel_passwords, { name = name, password = password })
end

-- The game answers with a CHANNEL_OWNER notice (a test fires it with channel_notice).
function DisplayChannelOwner(name)
    table.insert(channel_owner_queries, name)
end

C_ChatInfo.GetNumActiveChannels = function()
    local count = channel_extra
    for _, entry in ipairs(channels_joined) do
        count = count + (entry.disabled and 0 or 1)
    end
    return count
end

-- General's number, or nothing while the player is not in General.
C_ChatInfo.GetGeneralChannelLocalID = function()
    for _, entry in ipairs(channels_joined) do
        if entry.general then
            return (not entry.disabled) and entry.number or nil
        end
    end
    return general_local_id or nil
end

-- A channel the player is in, by its name or its number as text.
C_ChatInfo.GetChannelInfoFromIdentifier = function(identifier)
    local entry = JoinedChannel(identifier) or JoinedChannel(tonumber(identifier))
    if entry and not entry.disabled then
        return { name = entry.name, shortcut = entry.name, localID = entry.number, instanceID = 0,
            zoneChannelID = entry.zone or 0, channelType = entry.zone and 1 or 3 }
    end
end

-- What dragging a row of Chat Settings > Channels calls: the two numbers change places (one may be empty).
C_ChatInfo.SwapChatChannelsByChannelIndex = function(first, second)
    table.insert(channel_swaps, { first = first, second = second })
    if channel_swap_dead then
        return
    end
    local a, b = JoinedChannel(first), JoinedChannel(second)
    if a then
        a.number = second
    end
    if b then
        b.number = first
    end
end

-- Chat windows with their channel lists (ChatFrameMixin's ContainsChannel and RemoveChannel).
local ChatWindow = {}
ChatWindow.__index = ChatWindow
function ChatWindow:ContainsChannel(name)
    for _, listed in ipairs(self.channelList) do
        if listed == name then
            return true
        end
    end
    return false
end
function ChatWindow:RemoveChannel(name)
    for i, listed in ipairs(self.channelList) do
        if listed == name then
            table.remove(self.channelList, i)
            table.insert(window_removals, { window = self.index, name = name })
            return
        end
    end
end
for i = 1, NUM_CHAT_WINDOWS do
    _G["ChatFrame" .. i] = setmetatable({ index = i, channelList = {} }, ChatWindow)
end

function chat_window_add(i, name)
    table.insert(_G["ChatFrame" .. i].channelList, name)
end

-- A channel notice as the game sends it: token, player, "", "<number>. <name>", actor, "", zone ID, number, name.
function channel_notice(event, token, channelName, player, actor)
    local entry = JoinedChannel(channelName)
    local number = entry and entry.number or 0
    fire(event, token, player or "", "", number .. ". " .. channelName, actor or "", "", 0, number, channelName)
end

-- True when a CHAT_MSG_CHANNEL filter discards a line typed into a channel.
function channel_text(channelName, text, sender)
    local entry = JoinedChannel(channelName)
    local number = entry and entry.number or 0
    return filter_hides("CHAT_MSG_CHANNEL", text, sender, "", number .. ". " .. channelName, sender, "", 0, number,
        channelName)
end

-- Enters the world as the game does after a login (isInitialLogin) or a /reload (isReloadingUi).
function enter_world(isInitialLogin, isReloadingUi)
    fire("PLAYER_ENTERING_WORLD", isInitialLogin, isReloadingUi)
end

-- The addon messages sent after the first `from`, only those of `chatType` when given.
function addon_sent_since(from, chatType)
    local out = {}
    for i = from + 1, #addon_sent do
        if not chatType or addon_sent[i].chatType == chatType then
            table.insert(out, addon_sent[i])
        end
    end
    return out
end

-- A SUM of session `sid` whose 32 bucket hashes (7 characters each) differ from any real database.
function sum_text(sid)
    return "S" .. sid .. " " .. ("a"):rep(7 * 32)
end

-- C_EncodingUtil: a deterministic serializer (keys sorted) for the CBOR pair, identity for compression and a real
-- Base64 with the standard alphabet, so a record goes through the addon's whole chain.
local TYPE_ORDER = { number = 1, string = 2, boolean = 3 }

local function SortedKeys(tbl)
    local keys = {}
    for key in pairs(tbl) do
        table.insert(keys, key)
    end
    table.sort(keys, function(a, b)
        if type(a) ~= type(b) then
            return TYPE_ORDER[type(a)] < TYPE_ORDER[type(b)]
        end
        if type(a) == "boolean" then
            return not a and b
        end
        return a < b
    end)
    return keys
end

local function Serialize(value, out)
    local kind = type(value)
    if kind == "string" then
        table.insert(out, "s" .. #value .. ":" .. value)
    elseif kind == "number" then
        table.insert(out, "n" .. tostring(value) .. ";")
    elseif kind == "boolean" then
        table.insert(out, value and "T" or "F")
    elseif kind == "table" then
        table.insert(out, "{")
        for _, key in ipairs(SortedKeys(value)) do
            Serialize(key, out)
            Serialize(value[key], out)
        end
        table.insert(out, "}")
    else
        error("cannot serialize a " .. kind)
    end
end

local function Deserialize(text, position)
    local tag = text:sub(position, position)
    if tag == "s" then
        local length, start = text:match("^(%d+):()", position + 1)
        assert(length, "bad string")
        return text:sub(start, start + length - 1), start + length
    elseif tag == "n" then
        local number, after = text:match("^([^;]+);()", position + 1)
        return assert(tonumber(number), "bad number"), after
    elseif tag == "T" or tag == "F" then
        return tag == "T", position + 1
    elseif tag == "{" then
        local result = {}
        position = position + 1
        while text:sub(position, position) ~= "}" do
            assert(position <= #text, "unterminated table")
            local key, value
            key, position = Deserialize(text, position)
            value, position = Deserialize(text, position)
            result[key] = value
        end
        return result, position + 1
    end
    error("bad serialized data at " .. position)
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64_INDEX = {}
for i = 1, #B64 do
    B64_INDEX[B64:sub(i, i)] = i - 1
end

local function B64Char(n)
    return B64:sub(n + 1, n + 1)
end

C_EncodingUtil = {
    SerializeCBOR = function(value)
        local out = {}
        Serialize(value, out)
        return table.concat(out)
    end,
    DeserializeCBOR = function(text)
        local value, after = Deserialize(text, 1)
        assert(after == #text + 1, "trailing data")
        return value
    end,
    CompressString = function(text)
        return text
    end,
    DecompressString = function(text)
        return text
    end,
    EncodeBase64 = function(text)
        local out = {}
        for i = 1, #text, 3 do
            local a, b, c = text:byte(i, i + 2)
            local n = a * 65536 + (b or 0) * 256 + (c or 0)
            table.insert(out, B64Char(math.floor(n / 262144) % 64) .. B64Char(math.floor(n / 4096) % 64)
                .. (b and B64Char(math.floor(n / 64) % 64) or "=") .. (c and B64Char(n % 64) or "="))
        end
        return table.concat(out)
    end,
    DecodeBase64 = function(text)
        if #text % 4 ~= 0 then
            return nil
        end
        local out = {}
        for i = 1, #text, 4 do
            local chunk = text:sub(i, i + 3)
            local pad = #(chunk:match("=*$"))
            if pad > 2 or chunk:sub(1, 4 - pad):find("=", 1, true) or (pad > 0 and i + 3 < #text) then
                return nil
            end
            local n = 0
            for j = 1, 4 do
                local char = chunk:sub(j, j)
                local value = char == "=" and 0 or B64_INDEX[char]
                if not value then
                    return nil
                end
                n = n * 64 + value
            end
            local bytes = string.char(math.floor(n / 65536) % 256, math.floor(n / 256) % 256, n % 256)
            table.insert(out, bytes:sub(1, 3 - pad))
        end
        return table.concat(out)
    end,
}

-- The API tables above answer only what the tests need; any other field is a stub, like an unknown global.
local function WithStubFallback(name, api)
    return setmetatable(api, {
        __index = function(_, key)
            local full = name .. "." .. tostring(key)
            RejectInTests(full, 3)
            return _G[full]
        end,
    })
end
for _, name in ipairs({ "C_AddOns", "C_CVar", "C_Map", "C_Item", "C_Container", "C_AuctionHouse", "C_Timer",
    "Settings", "UiMapPoint", "C_SuperTrack", "C_GameRules", "C_QuestLog", "C_Spell", "C_TooltipInfo",
    "C_ChatInfo", "C_BattleNet", "C_FriendList", "C_RestrictedActions", "ChatFrameUtil", "C_EncodingUtil",
    "ScrollUtil", "TooltipDataProcessor", "C_Texture" }) do
    WithStubFallback(name, _G[name])
end

-- Units, casts and loot sources: nothing targeted, nothing being cast
soft_target_guid = nil
function UnitGUID(unit)
    if unit == "softinteract" then
        return soft_target_guid
    end
end
function UnitName(unit)
    if unit == "player" then
        return "Me"
    end
    if unit == "softinteract" then
        return soft_target_name
    end
end
function GetNormalizedRealmName()
    return "Realm"
end
-- The realm's name (spec 025 keys the account's contest notices by it): realm_name, default "Realm"
realm_name = "Realm"
function GetRealmName()
    return realm_name
end
-- The full name, as the game gives it on Forever ("First Last"); other units: nil
function GetUnitName(unit)
    if unit == "player" then
        return rawget(_G, "player_full_name") or "First Last"
    end
end
loot_sources = {}
loot_source_quantities = {}
function GetLootSourceInfo(slot)
    local quantity = loot_source_quantities[slot]
    if quantity == nil then
        return loot_sources[slot]
    end
    local guid = loot_sources[slot] or "GameObject-0-0-0-0-35591-0000000000"
    if type(quantity) == "table" then
        local values = {}
        for _, n in ipairs(quantity) do
            values[#values + 1] = guid
            values[#values + 1] = n
        end
        return unpack(values)
    end
    return guid, quantity
end
function UnitChannelInfo(unit)
    local info = rawget(_G, "channel_info")
    if unit == "player" and info then
        return unpack(info)
    end
end
function UnitCastingInfo() end

function GetWeaponEnchantInfo()
    local enchant = rawget(_G, "temp_enchant")
    if enchant then
        return true, 600000, 0, enchant.enchantID
    end
    return weapon_enchant
end

C_PaperDollInfo = {
    GetTemporaryEnchantmentInfo = function(slot)
        local enchant = rawget(_G, "temp_enchant")
        if slot == 16 and enchant then
            return { enchantID = enchant.enchantID, remainingTimeMs = 0, chargesRemaining = 0,
                hasExpirationTime = true }
        end
    end,
}

-- The Legacy talent trees (spec 028): traits.configs[treeID] -> configID, traits.nodes[nodeID] -> the node info.
traits = { configs = {}, nodes = {} }
C_Traits = {
    GetConfigIDByTreeID = function(treeID)
        return traits.configs[treeID]
    end,
    GetNodeInfo = function(configID, nodeID)
        if configID == nil then
            return nil
        end
        return traits.nodes[nodeID]
    end,
}

function GetBindingKey(name)
    return unpack(bindings[name] or {})
end

-- The game writes modifiers its own way ("SHIFT-`" reads "Shift-`"); the stub does the same, so a test can
-- see that the text went through GetBindingText.
function GetBindingText(key)
    return (key:gsub("SHIFT%-", "Shift-"))
end

function InCombatLockdown()
    return in_combat
end

-- The player's auras (specs/020-camp-buffs): auras[spellID] = { expirationTime, duration }; while auras_restricted
-- (a fight, as the game hides them) the call returns nothing for an aura that is up.
auras = {}
auras_restricted = false
C_UnitAuras = {
    GetPlayerAuraBySpellID = function(spellID)
        local aura = auras[spellID]
        if auras_restricted or not aura then
            return nil
        end
        return { spellId = spellID, expirationTime = aura.expirationTime, duration = aura.duration }
    end,
}
C_Secrets = {
    ShouldAurasBeSecret = function()
        return auras_restricted
    end,
}
WithStubFallback("C_UnitAuras", C_UnitAuras)
WithStubFallback("C_Secrets", C_Secrets)

function GetMoneyString(copper)
    return copper .. "c"
end

function GetZoneText()
    return "Test Zone"
end

sub_zone = ""
function GetSubZoneText()
    return sub_zone
end

CLIENT_LOCALE = "enUS"
function GetLocale()
    return CLIENT_LOCALE
end

-- The decimal separator of the game client (Blizzard spells it SEPERATOR); a test may set "," for a German client.
DECIMAL_SEPERATOR = "."

build_version = "1.60.1"
function GetBuildInfo()
    return build_version, "70450", "Oct 15 2026", 16001
end

-- The character's away mark, and the game's logout and exit (collection mode hooks them, spec 045).
player_away = false
function UnitIsAFK()
    return player_away
end
function Logout() end
function Quit() end

-- The game's tab helpers (SharedUIPanelTemplates): SetNumTabs, SetTab and TabResize only recorded; SelectTab and
-- DeselectTab mark a tab (tab.selected).
function PanelTemplates_SelectTab(tab)
    tab.selected = true
end
function PanelTemplates_DeselectTab(tab)
    tab.selected = false
end
panel_tabs = {}
function PanelTemplates_SetNumTabs(frame, count)
    table.insert(panel_tabs, { "SetNumTabs", frame, count })
end
function PanelTemplates_SetTab(frame, index)
    table.insert(panel_tabs, { "SetTab", frame, index })
end
function PanelTemplates_TabResize(tab, padding)
    table.insert(panel_tabs, { "TabResize", tab, padding })
end

-- Lua extensions of the game client

strmatch = string.match

-- The game's hooksecurefunc, both forms (spec 038): (name, hook) for a global, (table, name, hook) for a table's
-- function. The hook runs after the original with the same arguments; the original's result comes back. The original
-- is read with a plain index, not rawget: a stub frame's methods live in its metatable.
function hooksecurefunc(target, name, hook)
    if type(target) == "string" then
        target, name, hook = _G, target, name
    end
    local original = target[name]
    assert(original ~= nil, "hooksecurefunc: no function " .. tostring(name))
    target[name] = function(...)
        local result = original(...)
        hook(...)
        return result
    end
end

function wipe(t)
    for key in pairs(t) do
        t[key] = nil
    end
    return t
end

-- strsplit(delimiters, text, pieces): every character of `delimiters` splits; with `pieces`, the last piece
-- keeps the rest of the text.
function strsplit(delimiters, text, pieces)
    if issecretvalue(text) then
        error("attempt to perform string conversion on a secret string value", 2)
    end
    local set = "[" .. delimiters:gsub("[%]%^%-%%]", "%%%0") .. "]"
    local parts, start = {}, 1
    while not pieces or #parts < pieces - 1 do
        local from, to = text:find(set, start)
        if not from then
            break
        end
        table.insert(parts, text:sub(start, from - 1))
        start = to + 1
    end
    table.insert(parts, text:sub(start))
    return tunpack(parts)
end

function strtrim(text)
    return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

---------------------------------------------------------------------------
-- Fishing
---------------------------------------------------------------------------
-- One cast in fishing mode: start, `seconds` (default 10), the loot `items` ({ { itemID, quantity } }) or none
-- (a miss), stop, and the second Catch.lua waits before it counts a miss. `sources`: loot_sources of that loot,
-- `quantities`: its loot_source_quantities (spec 028).
function fish_cast(items, seconds, sources, quantities)
    ns.Fire("FISHING_CAST_START", 7620)
    advance(seconds or 10)
    if items then
        loot = { fishing = true, items = items }
        loot_sources = sources or {}
        loot_source_quantities = quantities or {}
        fire("LOOT_READY")
        loot, loot_sources, loot_source_quantities = nil, {}, {}
    end
    ns.Fire("FISHING_CAST_STOP", 7620)
    advance(2)
end

-- A page of the open statistics window ("herePage", "catalogPage" or "bestPage"), which its tab builds when it is first
-- selected (specs/044-performance): the tab is clicked, then the one open before again.
function stats_page(field)
    local window = _G.OneKeyFishingStatsFrame
    local open = ns.db.statsTab
    local index = { stats = 1, here = 2, catalog = 3, best = 4 }
    for _, key in ipairs({ field:match("^(%a+)Page$"), open }) do
        local tab = window.Tabs[index[key]]
        tab.scripts.OnClick(tab)
    end
    return window[field]
end

-- A cast the player cuts short (specs/032-honest-misses): the channel's end is known (channel_info, 30 s), the
-- channel stops after `seconds` (default 5) with no loot and no fish line; channel_info is cleared afterwards.
function cut_cast(seconds)
    channel_info = { "Fishing", "", 0, GetTime() * 1000, GetTime() * 1000 + 30000, false, false, 7620 }
    ns.Fire("FISHING_CAST_START", 7620)
    advance(seconds or 5)
    channel_info = nil
    ns.Fire("FISHING_CAST_STOP", 7620)
    advance(2)
end

-- A catch database cell (CatchDB.lua) with c catches, m misses, 10 s of casting per cast and the items.
function catch_cell(c, m, items)
    return { c = c, m = m, t = (c + m) * 10, i = items or {} }
end

---------------------------------------------------------------------------
-- Loading the addon
---------------------------------------------------------------------------
ns = {} -- the addon namespace, shared by every file as in the game

-- SHA-256 in fengari costs milliseconds per call, and an own record's chain takes thousands of them, so every test
-- but tests/core/proof_test.lua (which sets real_proof = true before loading) runs with this fast stand-in for
-- ns.ProofStep: deterministic, 16 base32 characters, not one-way. ns.real_ProofStep keeps the real one.
local function FastProofStep(link)
    local a, b = 7, 13
    for i = 1, #link do
        local byte = link:byte(i)
        a = (a * 31 + byte) % 1048573
        b = (b * 37 + byte) % 1048571
    end
    return ns.Base32(a, 4) .. ns.Base32(b, 4) .. ns.Base32((a * 7 + b) % 1048573, 4)
        .. ns.Base32((b * 11 + a) % 1048571, 4)
end

-- Loads addon files (paths relative to the addon folder) in the given order.
function load_files(files)
    for _, file in ipairs(files) do
        local chunk = assert(loadfile(ADDON_DIR .. "/" .. file))
        chunk("OneKeyFishing", ns)
        if file:match("[^/]+$") == "Data.lua" and ns.ProofStep and not rawget(_G, "real_proof") then
            ns.real_ProofStep, ns.ProofStep = ns.ProofStep, FastProofStep
        end
        if file:match("[^/]+$") == "Channel.lua" and rawget(_G, "channel_off") then
            ns.Channel.AVAILABLE = false -- a release without the channel (spec 010); it ships on (spec 016)
        end
        if file:match("[^/]+$") == "Widgets.lua" and ns.OpenMenu then
            -- menu_entries: the entries of the addon's menu built last (UI/Widgets.lua, ns.OpenMenu)
            local open = ns.OpenMenu
            ns.OpenMenu = function(...)
                open(...)
                menu_entries = ns.MenuEntries()
            end
        end
    end
end

-- Link `seq` of a version chain of `top` links (default 256) made from `secret`, as the owner's client makes it
-- (specs/004-public-channel-sync/data-model.md "The version chain"): link top = ProofStep(secret), every lower link
-- the ProofStep of the one above. Chains are kept per secret and top, so the versions of one record agree.
local chains = {}
function proof_for(secret, seq, top)
    top = top or 256
    assert(seq <= top, "seq above the chain's top")
    local key = secret .. "@" .. top
    local chain = chains[key]
    if not chain then
        assert(ns.ProofStep, "ProofStep not loaded")
        chain = { [top] = ns.ProofStep(secret) }
        for i = top - 1, 0, -1 do
            chain[i] = ns.ProofStep(chain[i + 1])
        end
        chains[key] = chain
    end
    return chain[seq]
end

-- Gives another player's record a valid proof for its seq (from `secret`, default its ID); returns the record.
function prove(record, secret, top)
    record.proof = proof_for(secret or record.id, record.seq, top)
    return record
end

-- Reads Locales/<code>.lua on its own: returns the native name and the translated texts (key -> text).
function load_translation(code)
    local name, texts = nil, {}
    assert(loadfile(ADDON_DIR .. "/Locales/" .. code .. ".lua"))("OneKeyFishing", {
        AddTranslation = function(registered, nativeName, fill)
            assert(registered == code, code .. ".lua registers " .. tostring(registered))
            name = nativeName
            fill(texts)
        end,
    })
    return name, texts
end

---------------------------------------------------------------------------
-- Fishing mode in a fight (specs/009-pin-combat-fixes): equipping, bindings, frame attributes
---------------------------------------------------------------------------
equip_calls = {}
inventory = {}
override_bindings = {}
known_spells = {}
player_dead, player_ghost = false, false
spell_names = {}

function UnitIsDead(unit)
    return unit == "player" and player_dead == true
end

function UnitIsGhost(unit)
    return unit == "player" and player_ghost == true
end

function UnitIsDeadOrGhost(unit)
    return UnitIsDead(unit) or UnitIsGhost(unit)
end

-- A hunter's Feign Death (player_feign = true): the game may read it as dead; the addon must not.
function UnitIsFeignDeath(unit)
    return unit == "player" and player_feign == true
end

C_Spell.GetSpellName = function(spellID)
    return spell_names[spellID]
end

C_Item.EquipItemByName = function(item, slot)
    table.insert(equip_calls, { item = item, slot = slot })
end

function GetInventoryItemID(unit, slot)
    if unit == "player" then
        return inventory[slot]
    end
end

-- The cooldown of a worn item by its slot: slot_cooldowns[slot], else the worn item's item_cooldowns (the slot shows
-- the item's use cooldown too, and the one of putting it on, which the item ID does not: seen 2026-12-04).
slot_cooldowns = {}
function GetInventoryItemCooldown(unit, slot)
    local cooldown = unit == "player" and (slot_cooldowns[slot] or item_cooldowns[inventory[slot]])
    if cooldown then
        return cooldown[1], cooldown[2], 1
    end
    return 0, 0, 1
end

function IsSpellKnown(spellID)
    return known_spells[spellID] == true
end
C_SpellBook = C_SpellBook or {}
C_SpellBook.IsSpellKnown = IsSpellKnown

function Frame:SetAttribute(name, value)
    self.attributes = self.attributes or {}
    self.attributes[name] = value
end

function Frame:GetAttribute(name)
    return self.attributes and self.attributes[name]
end

local function OwnerBindings(owner)
    override_bindings[owner] = override_bindings[owner] or {}
    return override_bindings[owner]
end

function SetOverrideBinding(owner, _, key, action)
    OwnerBindings(owner)[key] = action
end

function SetOverrideBindingClick(owner, _, key, buttonName, mouseButton)
    OwnerBindings(owner)[key] = "CLICK " .. buttonName .. ":" .. (mouseButton or "LeftButton")
end

function ClearOverrideBindings(owner)
    override_bindings[owner] = {}
end

-- What fishing mode needs to start: Fishing is known and the action key is bound. It touches neither ns.db nor
-- in_combat, so a test can call it before the addon loads (a /reload that resumes the mode, spec 015) or in a fight.
function fishing_ready()
    known_spells[7620] = true
    bindings["ONEKEYFISHING_ACTION"] = { "`" }
end

-- Turns fishing mode on out of combat without a gear swap or a camera zoom (fishing_ready), then starts the equip
-- and chat records afresh.
function enter_fishing_mode()
    fishing_ready()
    ns.db.settings.gear, ns.db.settings.camera = false, false
    in_combat = false
    ns.Mode.Enter()
    sound_calls, sound_stops = {}, {}
    assert(ns.Mode.IsActive(), "fishing mode did not turn on")
    equip_calls, chat = {}, {}
end

-- The equip calls per slot since the last reset of equip_calls: { [slot] = count }.
function equipped_slots()
    local slots = {}
    for _, call in ipairs(equip_calls) do
        slots[call.slot] = (slots[call.slot] or 0) + 1
    end
    return slots
end

-- Gear the addon owes the player: its swap in both weapon slots and the head, each slot still holding what the
-- addon put there, and the game's answer to each swap (PLAYER_EQUIPMENT_CHANGED: since spec 030 Gear waits for it
-- before it judges a slot again, as the stub C_Item.EquipItemByName never answers). Returns the slots.
function owe_gear()
    local slots = ns.GameData.EquipSlots
    local head = slots.byEquipLoc.INVTYPE_HEAD[1]
    local swap = {}
    for i, slot in ipairs({ slots.mainHand, slots.offHand, head }) do
        swap[slot] = { previous = 100 + i, equipped = 200 + i }
        inventory[slot] = 200 + i
    end
    ns.charDB.gearSwap = swap
    for _, slot in ipairs({ slots.mainHand, slots.offHand, head }) do
        fire("PLAYER_EQUIPMENT_CHANGED", slot, false)
    end
    return { slots.mainHand, slots.offHand, head }
end

---------------------------------------------------------------------------
-- The realm clock, the calendar and the contest's game data (specs/025-fishing-extravaganza)
---------------------------------------------------------------------------
realm_clock = nil -- { epoch, at = GetTime() then, offset }: set_realm_clock
calendar_events, calendar_abs_month = {}, {}
calendar_view, calendar_opened = nil, 0
titles_known, map_world_sizes = {}, {}
minimap_radius = 233
player_facing = nil

-- Days since 1970-01-01 of a civil date, and back (H. Hinnant's algorithms), so the stubs need no time zone.
local function DaysFromCivil(y, m, d)
    y = m <= 2 and y - 1 or y
    local era = math.floor(y / 400)
    local yoe = y - era * 400
    local doy = math.floor((153 * (m + (m > 2 and -3 or 9)) + 2) / 5) + d - 1
    local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
    return era * 146097 + doe - 719468
end
local function CivilFromDays(z)
    z = z + 719468
    local era = math.floor(z / 146097)
    local doe = z - era * 146097
    local yoe = math.floor((doe - math.floor(doe / 1460) + math.floor(doe / 36524) - math.floor(doe / 146096)) / 365)
    local doy = doe - (365 * yoe + math.floor(yoe / 4) - math.floor(yoe / 100))
    local mp = math.floor((5 * doy + 2) / 153)
    local d = doy - math.floor((153 * mp + 2) / 5) + 1
    local m = mp < 10 and mp + 3 or mp - 9
    return yoe + era * 400 + (m <= 2 and 1 or 0), m, d
end

function realm_epoch(year, month, day, hour, minute, offset)
    return DaysFromCivil(year, month, day) * 86400 + hour * 3600 + minute * 60 - (offset or 0)
end

function set_realm_clock(epoch, offset)
    realm_clock = { epoch = epoch, at = now, offset = offset or 0 }
end

function GetServerTime()
    local clock = rawget(_G, "realm_clock")
    if clock then
        return math.floor(clock.epoch + now - clock.at)
    end
end

-- The realm's wall time now: { year, month, monthDay, weekday (1 = Sunday), hour, minute }.
local function RealmWallTime()
    local epoch = GetServerTime()
    if not epoch then
        return nil
    end
    local wall = epoch + realm_clock.offset
    local days = math.floor(wall / 86400)
    local year, month, day = CivilFromDays(days)
    local rest = wall - days * 86400
    return { year = year, month = month, monthDay = day, weekday = (days + 4) % 7 + 1,
        hour = math.floor(rest / 3600), minute = math.floor(rest % 3600 / 60) }
end

C_DateAndTime = {
    GetCurrentCalendarTime = function()
        return RealmWallTime()
    end,
}

local function CalendarMonth(offset)
    local view = rawget(_G, "calendar_view") or RealmWallTime()
    if not view then
        return nil
    end
    local index = view.year * 12 + (view.month - 1) + (offset or 0)
    return math.floor(index / 12), index % 12 + 1
end

C_Calendar = {
    OpenCalendar = function()
        calendar_opened = calendar_opened + 1
    end,
    GetMonthInfo = function(offset)
        local year, month = CalendarMonth(offset)
        if year then
            return { month = month, year = year, numDays = 31, firstWeekday = 1 }
        end
    end,
    SetAbsMonth = function(month, year)
        table.insert(calendar_abs_month, { month, year })
        calendar_view = { month = month, year = year }
    end,
    GetNumDayEvents = function(offset, day)
        local year, month = CalendarMonth(offset)
        local list = year and calendar_events[("%d-%d-%d"):format(year, month, day)]
        return list and #list or 0
    end,
    GetDayEvent = function(offset, day, index)
        local year, month = CalendarMonth(offset)
        local list = year and calendar_events[("%d-%d-%d"):format(year, month, day)]
        return list and list[index]
    end,
}

function IsTitleKnown(titleID)
    return titles_known[titleID] == true
end

C_Map.GetMapWorldSize = function(mapID)
    local size = map_world_sizes[mapID]
    if size then
        return size[1], size[2]
    end
    return 0, 0
end

C_Minimap = {
    GetViewRadius = function()
        return minimap_radius
    end,
}

function UnitPosition(unit)
    if unit == "player" and player_position then
        return player_position[1], player_position[2], 0, 0
    end
end

function GetPlayerFacing()
    return player_facing
end


WithStubFallback("C_DateAndTime", C_DateAndTime)
WithStubFallback("C_Calendar", C_Calendar)

-- The world map's canvas (Blizzard_MapCanvas, spec 025 research R20): data providers, pin pools, the shown map.
-- world_map_id: the map the canvas shows (default 1434); world_map_size: the canvas in pixels.
-- world_map_providers: every provider added, in order; world_map_acquired: the pins acquired, in order.
world_map_id = 1434
world_map_size = { 1000, 667 }
world_map_providers, world_map_acquired = {}, {}

function Mixin(object, ...)
    for i = 1, select("#", ...) do
        for key, value in pairs((select(i, ...))) do
            object[key] = value
        end
    end
    return object
end

function CreateFromMixins(...)
    return Mixin({}, ...)
end

function CreateUnsecuredObjectPool(create, reset)
    local pool = { active = {}, free = {} }
    function pool:Acquire()
        local object = table.remove(self.free)
        local new = object == nil
        object = object or create(self)
        self.active[object] = true
        return object, new
    end
    function pool:Release(object)
        self.active[object] = nil
        if reset then
            reset(self, object)
        end
        table.insert(self.free, object)
    end
    return pool
end

MapCanvasDataProviderMixin = {}
function MapCanvasDataProviderMixin:OnAdded(map) self.owningMap = map end
function MapCanvasDataProviderMixin:OnRemoved() self.owningMap = nil end
function MapCanvasDataProviderMixin:GetMap() return self.owningMap end
function MapCanvasDataProviderMixin:RemoveAllData() end
function MapCanvasDataProviderMixin:RefreshAllData() end
function MapCanvasDataProviderMixin:OnMapChanged() self:RefreshAllData() end

MapCanvasPinMixin = {}
function MapCanvasPinMixin:OnLoad() end
function MapCanvasPinMixin:OnAcquired() end
function MapCanvasPinMixin:GetMap() return self.owningMap end
function MapCanvasPinMixin:SetPosition(x, y)
    self.normalizedX, self.normalizedY = x, y
    self:GetMap():SetPinPosition(self, x, y)
end
function MapCanvasPinMixin:UseFrameLevelType(levelType) self.frameLevelType = levelType end

-- A map canvas frame (the world map, the zone map) with the canvas's own functions.
local function MapCanvas(name)
    local map = CreateFrame("Frame", name, UIParent)
    map.pinPools, map.dataProviders = {}, {}
    map.canvas = CreateFrame("Frame", nil, map)
    function map:GetCanvas() return self.canvas end
    function map:GetMapID() return world_map_id end
    function map:AddDataProvider(provider)
        self.dataProviders[provider] = true
        table.insert(world_map_providers, provider)
        provider:OnAdded(self)
    end
    function map:AcquirePin(template, ...)
        local pool = assert(self.pinPools[template], "no pin pool for " .. tostring(template))
        local pin, new = pool:Acquire()
        pin.pinTemplate, pin.owningMap = template, self
        if new and pin.OnLoad then
            pin:OnLoad()
        end
        if pin.CheckMouseButtonPassthrough then
            pin:CheckMouseButtonPassthrough("LeftButton")
        end
        pin:OnAcquired(...)
        table.insert(world_map_acquired, pin)
        return pin
    end
    function map:DenormalizeHorizontalSize(size) return size * world_map_size[1] end
    function map:DenormalizeVerticalSize(size) return size * world_map_size[2] end
    -- MapCanvasMixin:OnShow of the client
    map:SetScript("OnShow", function(self)
        for provider in pairs(self.dataProviders) do
            provider:RefreshAllData(true)
        end
    end)
    function map:SetPinPosition(pin, x, y)
        pin:ClearAllPoints()
        pin:SetPoint("CENTER", self.canvas, "TOPLEFT", x * world_map_size[1], -y * world_map_size[2])
    end
    -- What the canvas does on a map change or a resize: every provider's callback.
    function map:ChangeMap(mapID)
        world_map_id = mapID
        for provider in pairs(self.dataProviders) do
            provider:OnMapChanged()
        end
    end
    function map:ResizeCanvas(width, height)
        world_map_size = { width, height }
        for provider in pairs(self.dataProviders) do
            if provider.OnCanvasSizeChanged then
                provider:OnCanvasSizeChanged()
            end
        end
    end
    return map
end
WorldMapFrame = MapCanvas("WorldMapFrame")

-- The game's callback registry (CallbackRegistryMixin): a function callback gets its owner first, then the event's
-- values. The chat's addon links trigger "SetItemRef" (ItemRefHandlersShared.lua); click_addon_link(link) does that.
EventRegistry = { callbacks = {} }
function EventRegistry:RegisterCallback(event, func, owner)
    self.callbacks[event] = self.callbacks[event] or {}
    table.insert(self.callbacks[event], { func = func, owner = owner or #self.callbacks[event] + 1 })
end
function EventRegistry:TriggerEvent(event, ...)
    for _, callback in ipairs(self.callbacks[event] or {}) do
        callback.func(callback.owner, ...)
    end
end
function click_addon_link(link, text)
    EventRegistry:TriggerEvent("SetItemRef", link, text or "[link]", "LeftButton", DEFAULT_CHAT_FRAME)
end
-- The zone map (Blizzard_BattlefieldMap, load on demand): make_battlefield_map() creates it, as its ADDON_LOADED would.
function make_battlefield_map()
    BattlefieldMapFrame = MapCanvas("BattlefieldMapFrame")
    return BattlefieldMapFrame
end
WithStubFallback("C_Minimap", C_Minimap)

-- A monster yell with its sender's GUID (the 12th value of CHAT_MSG_MONSTER_YELL).
function yell(text, guid)
    fire("CHAT_MSG_MONSTER_YELL", text, "Riggle Bassbait", "", "", "", "", 0, 0, "", 0, 0, guid)
end

-- Loads the whole addon in TOC order and logs in: ADDON_LOADED, PLAYER_LOGIN, PLAYER_ENTERING_WORLD.
-- The tests run on an empty bundled seed, whatever the harvest wrote into SeedData.lua (kept as bundled_seed for the
-- tests that check it); beforeLogin runs between the files and the login, e.g. to set a test's own seed (ns.SeedData).
-- collect: with collection mode (Collect/, spec 045), as a copy installed with OKF_COLLECT=1.
local function LoadAndEnter(beforeLogin, isInitialLogin, isReloadingUi, collect)
    -- Every load starts as a /reload does in the game (spec 038): no library loaded yet, so the TOC's Libs/ load anew
    -- with no tab of any addon (LibStub's NewLibrary of the same minor would keep the old state), and a new auction
    -- house window with its own three tabs.
    LibStub = nil
    new_auction_house()
    load_files(TOC_FILES)
    if collect then
        load_files(COLLECT_FILES)
    end
    bundled_seed = ns.SeedData
    ns.SeedData = { epoch = 0, built = "", build = "", absorbed = {}, resets = {}, cells = {} }
    if beforeLogin then
        beforeLogin()
    end
    fire("ADDON_LOADED", "OneKeyFishing")
    fire("PLAYER_LOGIN")
    fire("PLAYER_ENTERING_WORLD", isInitialLogin, isReloadingUi)
    check_no_errors() -- a handler that failed while loading stops the file
end

-- Before another login in the same file: the earlier load hears no event and has no timer any more, as after a /reload.
function forget_addon()
    timers = {}
    for _, frame in ipairs(frames) do
        frame.events = {}
    end
end

function load_addon(beforeLogin)
    LoadAndEnter(beforeLogin, true, false)
end

function load_addon_with_collect(beforeLogin)
    LoadAndEnter(beforeLogin, true, false, true)
end

-- A login or a /reload with the given saved data (spec 015): db and charDB become OneKeyFishingDB and
-- OneKeyFishingCharDB (nil: a character or an account never seen), then the load as load_addon, entering the world
-- as a real login (isInitialLogin) or a /reload (isReloadingUi), and the one second that Fishing/Mode.lua waits
-- before it resumes the mode (RESUME_DELAY). collect: with collection mode, as load_addon_with_collect.
function login_with(db, charDB, isInitialLogin, isReloadingUi, collect)
    OneKeyFishingDB, OneKeyFishingCharDB = db, charDB
    LoadAndEnter(nil, isInitialLogin, isReloadingUi, collect)
    advance(1)
end

---------------------------------------------------------------------------
-- Everything else: a permissive stub (callable, indexable, returns nil when called)
---------------------------------------------------------------------------
local stubMeta = {}
local function Stub(name)
    return setmetatable({ name = name }, stubMeta)
end
stubMeta.__index = function(stub, key)
    local child = Stub(rawget(stub, "name") .. "." .. tostring(key))
    rawset(stub, key, child)
    return child
end
stubMeta.__call = function() return nil end -- one nil, as the game API returns a value

-- Stubs are for the addon's API calls. In a test file an unknown name is a typo (eqq, C_Item.GetItemCont).
-- `level` is the stack level of the code that did the lookup, as seen from this function.
function RejectInTests(name, level)
    local caller = debug.getinfo(level, "S")
    if caller and caller.source:find("_test%.lua$") then
        error("unknown name '" .. tostring(name) .. "' in a test (a typo, or a stub missing in tests/wow.lua)",
            level)
    end
end

-- The addon's own globals (saved variables, named frames) stay nil until they are set, as in the game.
-- Other unknown names get one stub each, so `Foo == Foo` holds. A stub's calls return nil, so code whose
-- path depends on an API's answer needs a real stub above.
local stubs = {}
-- Game data the tests set that may be nil on purpose (see the top of this file): nil, not a stub.
local NIL_GAME_DATA = { player_map_id = true, player_map_position = true, fishing_rank = true, known_items = true,
    group_type = true, group_members = true, bn_send_result = true, user_waypoint = true, waypoint_result = true,
    profile_ms = true, profile_step = true, game_fold = true, no_scroll_templates = true,
    no_window_template = true,
    channel_info = true, channel_off = true, player_full_name = true, map_at_position = true,
    player_map_positions = true, auction_key_info = true,
    -- The contest's clock and data (spec 025): nil until a test sets them.
    realm_clock = true, calendar_view = true, player_facing = true, BattlefieldMapFrame = true,
    -- InCombatLockdown answers in_combat: nil means out of a fight, as false does.
    in_combat = true,
    -- The fishing pools (spec 040): nothing under the mouse, the default mouse foci
    world_cursor = true, mouse_foci = true,
    -- Another addon's global: nil while that addon is not loaded, as in the game (spec 031: Prices.AuctionatorStatus).
    Auctionator = true,
    -- The library stub's global: nil until the first LibStub.lua loads (spec 038, the addon's Libs/).
    LibStub = true,
    -- A game without it: the call of collection mode's reminder is guarded (spec 045).
    FlashClientIcon = true }
setmetatable(_G, {
    __index = function(_, key)
        if key == "utf8" or NIL_GAME_DATA[key] or (type(key) == "string" and key:find("^OneKeyFishing")) then
            return nil -- utf8: Lua 5.3 only, see the top of this file
        end
        -- Game functions a test switches on (see the top of this file); undefined otherwise, as in an older client.
        if GAME_FOLD[key] then
            return rawget(_G, "game_fold") and GAME_FOLD[key] or nil
        end
        if key == "debugprofilestop" then
            return rawget(_G, "profile_ms") and ProfileClock or nil
        end
        if MISSING_51[key] then
            error("'" .. key .. "' exists in the game (Lua 5.1) but not in the test runtime; add a stub", 2)
        end
        RejectInTests(key, 3)
        stubs[key] = stubs[key] or Stub(key)
        return stubs[key]
    end,
})
