std = "lua51"
max_line_length = 120
self = false
-- The third-party libraries are unchanged copies (constitution 1.8.0, OneKeyFishing/Libs/README.md).
exclude_files = { ".git/", "static/", "OneKeyFishing/Libs/" }

-- Unused arguments are common in WoW event callbacks.
unused_args = false

globals = {
    "OneKeyFishingDB",
    "OneKeyFishingCharDB",
    "SLASH_ONEKEYFISHING1",
    "SLASH_ONEKEYFISHING2",
    "SlashCmdList",
    "UISpecialFrames",
    "BINDING_HEADER_ONEKEYFISHING",
    "BINDING_NAME_ONEKEYFISHING_ACTION",
    "BINDING_NAME_ONEKEYFISHING_TOGGLE",
    "OneKeyFishing_ToggleMode",
    "OneKeyFishing_ActionKeyIdle",
    "OneKeyFishing_OnAddonCompartmentClick",
    "OneKeyFishing_OnAddonCompartmentEnter",
    "OneKeyFishing_OnAddonCompartmentLeave",
}

read_globals = {
    -- Lua extensions provided by the client
    "strsplit", "strtrim", "wipe", "unpack", "time", "date", "bit",

    -- Frames and UI
    "CreateFrame", "UIParent", "DEFAULT_CHAT_FRAME", "ChatFontNormal", "GameTooltip", "Minimap",
    "AddonCompartmentFrame", "AuctionHouseFrame", "Settings", "SettingsPanel", "Enum",
    "StaticPopupDialogs", "StaticPopup_Show", "StaticPopup_Hide", "ReloadUI",
    "ChatFrameUtil",
    "TooltipDataProcessor", "ItemLocation", "ItemRefTooltip",
    "PanelTemplates_SetTab", "PanelTemplates_SetNumTabs", "PanelTemplates_TabResize",
    "CreateScrollBoxListLinearView", "ScrollUtil", "CreateDataProvider", "CreateVector2D",

    -- Namespaced APIs
    "C_AddOns", "C_CVar", "C_Spell", "C_SpellBook", "C_Item", "C_Container", "C_AuctionHouse", "C_Map",
    "C_Timer", "C_TooltipInfo", "C_QuestLog", "C_SuperTrack", "C_GameRules", "UiMapPoint",
    "C_RestrictedActions", "C_Traits", "C_PaperDollInfo",
    "C_ChatInfo", "C_BattleNet", "C_FriendList", "C_EncodingUtil",
    "C_Texture",
    "C_UnitAuras", "C_Secrets",

    -- Other addons (optional; only their public API is read: Catch/Prices.lua)
    "Auctionator",
    -- The third-party libraries' stub (OneKeyFishing/Libs/, loaded first; spec 038: UI/AuctionTab.lua, Core/Debug.lua)
    "LibStub",

    -- Global API
    "GetAddOnMetadata", "GetBuildInfo", "GetLocale", "InCombatLockdown", "UnitAffectingCombat", "IsPlayerSpell",
    "GetProfessions", "GetProfessionInfo", "GetTime", "GetMoneyString",
    "GetBindingKey", "GetBindingText", "SetOverrideBinding", "SetOverrideBindingClick", "ClearOverrideBindings",
    "RegisterStateDriver", "hooksecurefunc", "DisplayInterfaceActionBlockedMessage", "HandleModifiedItemClick",
    "IsAltKeyDown", "IsShiftKeyDown", "IsControlKeyDown", "IsModifiedClick", "GetMouseButtonClicked",
    "GetCursorPosition",
    "TOOLTIP_ITEM_STAT_SKILL_FISHING_INCREASE",
    "GetInventoryItemID", "GetInventoryItemLink", "GetWeaponEnchantInfo", "GetItemCount", "GetItemCooldown",
    "GetInventoryItemCooldown",
    "PickupInventoryItem", "PutItemInBackpack", "PutItemInBag",
    "IsFishingLoot", "GetNumLootItems", "GetLootSlotLink", "GetLootSlotInfo", "GetLootSourceInfo",
    "UnitChannelInfo", "UnitCastingInfo", "UnitIsDeadOrGhost", "UnitIsFeignDeath", "UnitGUID", "UnitIsAFK", "UnitLevel",
    "UnitFactionGroup", "GetUnitName",
    "GetNormalizedRealmName", "GetZoneText", "GetSubZoneText",
    "GetCameraZoom", "CameraZoomIn", "CameraZoomOut",
    "IsInGuild", "IsInGroup", "IsInRaid", "IsInInstance", "GetNumGroupMembers", "BNGetNumFriends",
    "PlaySoundFile", "PlaySound", "StopSound", "ERR_FISH_ESCAPED", "ERR_FISH_NOT_HOOKED", "MinimalSliderWithSteppersMixin",
    "issecretvalue", "debugprofilestop", "Constants", "geterrorhandler", "debugstack",
    "GetCallstackHeight", "SetErrorCallstackHeight",
    "JoinTemporaryChannel", "LeaveChannelByName", "GetChannelName", "GetChannelList",
    "SetChannelPassword", "DisplayChannelOwner",
    "CaseAccentInsensitiveParse", "strcmputf8i",
    -- Collection mode (Collect/, spec 045)
    "FlashClientIcon",

    -- Constants
    "WOW_PROJECT_ID", "DECIMAL_SEPERATOR",
    "NUM_BAG_SLOTS",
    "LE_PARTY_CATEGORY_HOME", "BNET_CLIENT_WOW", "ERR_CHAT_PLAYER_NOT_FOUND_S", "ERR_TOO_MANY_CHAT_CHANNELS",
    "NUM_CHAT_WINDOWS",
    -- The Stranglethorn Fishing Extravaganza helper (spec 025): the realm clock, the calendar, the title, chat links
    "C_DateAndTime", "GetServerTime", "C_Calendar", "CalendarFrame", "IsTitleKnown", "EventRegistry", "GetRealmName",
    -- the contest map (spec 025): the world map's canvas, its mixins and pools, the minimap's view
    "WorldMapFrame", "BattlefieldMapFrame", "Mixin", "CreateFromMixins", "CreateUnsecuredObjectPool",
    "MapCanvasDataProviderMixin", "MapCanvasPinMixin", "C_Minimap", "GetPlayerFacing", "UnitPosition",
    -- The fishing pools (spec 040): the object under the mouse and the bobber's name
    "GetMouseFoci", "WorldFrame", "IsMouselooking", "UnitName",
}
