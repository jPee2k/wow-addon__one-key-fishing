-- PoolMapLayer: the fishing pools' spots (spec 040, research R20) on the world map, the zone map and the minimap: one
-- icon per spot of Pools.Spots, its first kind's signature item, bright when confirmed and faint (dimmed, desaturated)
-- when only the bundled data holds it. Built like UI/ContestMapLayer.lua: one data provider per map canvas, added once
-- out of combat, with one permanent pin taking no mouse and its textures pooled; the minimap gets a clipped, masked
-- child of Minimap. The world map's tooltip comes from the canvas's cursor position, so the pin keeps taking no mouse.
-- Shown while settings.poolMap is on.
local _, ns = ...
local L = ns.L

local PoolLayer = {}
ns.PoolLayer = PoolLayer

local PIN_TEMPLATE = "OneKeyFishingPoolPinTemplate"
local WORLD_SIZE, MINIMAP_SIZE = 14, 10 -- pixels
local FAINT = 0.45 -- the alpha of a spot only the bundled data holds
local MINIMAP_STEP = 0.05 -- seconds between two moves of the minimap's icons
local TOOLTIP_STEP = 0.1 -- seconds between two reads of the world map's cursor
local TOOLTIP_PIXELS = 8
local MASK = "ui-hud-minimap-frame-generic-mask"

-- Whether the Pools folder loaded: it is new with spec 040, and a file an update adds loads only after a game restart.
local function Ready()
    return ns.Pools ~= nil and ns.Pools.Spots ~= nil
end

local function Shown()
    return Ready() and ns.db.settings.poolMap == true
end

-- The signature item of a spot's first kind that has one (School of Fish has none), or nil.
local function SignItem(spot)
    for _, id in ipairs(ns.Pools.KindIDs(spot.mask)) do
        local kind = ns.GameData.Pools.KINDS[id]
        if kind and kind.sign then
            return kind.sign
        end
    end
end
PoolLayer.SignItem = SignItem

-- The icon is kept in the spot (Pools.Spots) once the game gives it: false for a spot without a signature item.
local function Icon(spot)
    if spot.icon == nil then
        local item = SignItem(spot)
        if item then
            spot.icon = C_Item.GetItemIconByID(item)
        else
            spot.icon = false
        end
    end
    return spot.icon or ns.GameData.Icons.unknownItem
end

-- A texture of `owner`'s pool (index), made the first time.
local function PoolTexture(owner, index)
    owner.icons = owner.icons or {}
    local texture = owner.icons[index]
    if not texture then
        texture = owner:CreateTexture(nil, "OVERLAY")
        if owner.mask then
            texture:AddMaskTexture(owner.mask)
        end
        owner.icons[index] = texture
    end
    return texture
end

local function HideFrom(owner, first)
    for index = first, #(owner.icons or {}) do
        owner.icons[index]:Hide()
    end
end

local function Paint(texture, spot)
    texture:SetTexture(Icon(spot))
    texture:SetDesaturated(not spot.confirmed)
    texture:SetAlpha(spot.confirmed and 1 or FAINT)
end

---------------------------------------------------------------------------
-- The world map and the zone map
---------------------------------------------------------------------------
local PinMixin = CreateFromMixins(MapCanvasPinMixin)

function PinMixin:OnLoad()
    self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI")
    self:EnableMouse(false)
end

-- The canvas asks every acquired pin to set its mouse pass-through, a protected call (research section 14 of spec
-- 025): this pin takes no mouse, so there is nothing to set.
function PinMixin:CheckMouseButtonPassthrough() end

function PinMixin:ApplyCurrentScale()
    self:SetScale(1)
    if self.normalizedX then
        self:ApplyCurrentPosition()
    end
end

function PinMixin:ApplyCurrentAlpha() end

local function AddPinPool(map)
    if map.pinPools[PIN_TEMPLATE] then
        return
    end
    map.pinPools[PIN_TEMPLATE] = CreateUnsecuredObjectPool(function()
        return Mixin(CreateFrame("Frame", nil, map:GetCanvas()), PinMixin)
    end, function(_, pin)
        pin:Hide()
    end)
end

-- The canvas's zoom: an icon keeps its size in pixels.
local function CanvasScale(map)
    local scale = type(map.GetCanvasScale) == "function" and map:GetCanvasScale() or 1
    return (type(scale) == "number" and scale > 0) and scale or 1
end

local function DrawCanvas(provider)
    local map, pin = provider:GetMap(), provider.pin
    if not (map and pin) then
        return
    end
    local used = 0
    pin.spots = nil
    local mapID = map:GetMapID()
    if mapID and Shown() then
        local width, height = map:DenormalizeHorizontalSize(1), map:DenormalizeVerticalSize(1)
        pin:SetSize(width, height)
        pin:SetPosition(0.5, 0.5)
        local size = WORLD_SIZE / CanvasScale(map)
        pin.spots = ns.Pools.Spots(mapID)
        for _, spot in ipairs(pin.spots) do
            used = used + 1
            local texture = PoolTexture(pin, used)
            texture:SetSize(size, size)
            texture:ClearAllPoints()
            texture:SetPoint("CENTER", pin, "TOPLEFT", spot.x * width, -spot.y * height)
            Paint(texture, spot)
            texture:Show()
        end
    end
    HideFrom(pin, used + 1)
    pin:SetShown(used > 0)
end

-- The spot under the canvas's cursor (the nearest within TOOLTIP_PIXELS), or nil.
local function SpotUnderCursor(map, spots)
    local container = map.ScrollContainer
    if not (spots and container and type(container.GetNormalizedCursorPosition) == "function") then
        return nil
    end
    -- The canvas reaches past the clipped view when zoomed in: only a cursor over the map itself counts.
    if type(container.IsMouseOver) == "function" and not container:IsMouseOver() then
        return nil
    end
    local cx, cy = container:GetNormalizedCursorPosition()
    if type(cx) ~= "number" or type(cy) ~= "number" then
        return nil
    end
    local width, height = map:DenormalizeHorizontalSize(1), map:DenormalizeVerticalSize(1)
    local scale = CanvasScale(map)
    local best, bestPixels
    for _, spot in ipairs(spots) do
        local pixels = math.sqrt(((spot.x - cx) * width) ^ 2 + ((spot.y - cy) * height) ^ 2) * scale
        if pixels <= TOOLTIP_PIXELS and (not bestPixels or pixels < bestPixels) then
            best, bestPixels = spot, pixels
        end
    end
    return best
end

-- The tooltip of a spot: its kinds by their signature items' names, and its state.
function PoolLayer.ShowTooltip(owner, spot)
    GameTooltip:SetOwner(owner, "ANCHOR_CURSOR")
    local shown = {}
    for _, id in ipairs(ns.Pools.KindIDs(spot.mask)) do
        local kind = ns.GameData.Pools.KINDS[id]
        if kind and kind.sign and not shown[kind.sign] then
            shown[kind.sign] = true
            local name, icon = ns.ItemDisplay(kind.sign)
            GameTooltip:AddLine(("|T%s:0|t %s"):format(tostring(icon), name))
        end
    end
    if not next(shown) then
        GameTooltip:AddLine(L["Fishing pools"])
    end
    GameTooltip:AddLine(spot.confirmed and L["Confirmed by players"] or L["Possible spot"], 1, 1, 1)
    GameTooltip:Show()
end

-- The item icons show on the world map and the minimap at their spots, faint ones dimmed, and the world map's tooltip
-- follows the cursor over a spot (V129, confirmed 2026-12-18)
local function WatchCursor(pin, map)
    local elapsed = 0
    pin:SetScript("OnHide", function(self)
        -- The map closed with the tooltip up (M, Escape): the tooltip, anchored to the cursor, closes with it, and
        -- shows again over the same spot when the map opens.
        self.tooltipSpot = nil
        if GameTooltip:GetOwner() == self then
            GameTooltip:Hide()
        end
    end)
    pin:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed < TOOLTIP_STEP then
            return
        end
        elapsed = 0
        local spot = SpotUnderCursor(map, pin.spots)
        if spot then
            if pin.tooltipSpot ~= spot then
                pin.tooltipSpot = spot
                PoolLayer.ShowTooltip(pin, spot)
            end
        elseif pin.tooltipSpot then
            pin.tooltipSpot = nil
            if GameTooltip:GetOwner() == pin then
                GameTooltip:Hide()
            end
        end
    end)
end

local providers = {}

local function NewProvider()
    local provider = CreateFromMixins(MapCanvasDataProviderMixin)
    function provider:OnAdded(map)
        MapCanvasDataProviderMixin.OnAdded(self, map)
        if not self.pin then
            AddPinPool(map)
            self.pin = map:AcquirePin(PIN_TEMPLATE)
            WatchCursor(self.pin, map)
        end
        DrawCanvas(self)
    end
    function provider:RemoveAllData()
        if self.pin then
            HideFrom(self.pin, 1)
        end
    end
    function provider:RefreshAllData()
        DrawCanvas(self)
    end
    function provider:OnMapChanged()
        DrawCanvas(self)
    end
    function provider:OnCanvasSizeChanged()
        DrawCanvas(self)
    end
    function provider:OnCanvasScaleChanged()
        DrawCanvas(self)
    end
    return provider
end

-- No blocked action in a fight after the world map showed the pools layer and its tooltip (V130, confirmed 2026-12-18)
local function AddProvider(map)
    if map and not providers[map] and type(map.AddDataProvider) == "function" and not InCombatLockdown() then
        providers[map] = NewProvider()
        map:AddDataProvider(providers[map])
    end
end

local function AddProviders()
    AddProvider(WorldMapFrame)
    AddProvider(BattlefieldMapFrame)
end

---------------------------------------------------------------------------
-- The minimap
---------------------------------------------------------------------------
local overlay -- the clipped child of Minimap, made at login
local minimapMap -- the map whose spots the overlay holds

local function BuildMinimap()
    minimapMap = Shown() and C_Map.GetBestMapForUnit("player") or nil
    local spots = minimapMap and ns.Pools.Spots(minimapMap) or {}
    if not overlay then
        return
    end
    overlay.spots = spots
    for i, spot in ipairs(spots) do
        local texture = PoolTexture(overlay, i)
        texture:SetSize(MINIMAP_SIZE, MINIMAP_SIZE)
        Paint(texture, spot)
    end
    HideFrom(overlay, #spots + 1)
    ns.ForgetMinimapPlaces(overlay, overlay.icons)
    overlay:SetShown(#spots > 0) -- no spots: no placing 20 times a second for nothing
end

local function PlaceMinimap()
    if not (overlay and overlay:IsShown() and minimapMap) or ns.MinimapUnchanged(overlay) then
        return
    end
    local view = ns.MinimapView(minimapMap)
    if not view then
        HideFrom(overlay, 1)
        ns.ForgetMinimapPlaces(overlay, overlay.icons)
        return
    end
    for i, spot in ipairs(overlay.spots) do
        ns.PlaceOnMinimap(overlay.icons[i], ns.MinimapOffset(view, spot.x, spot.y))
    end
end
PoolLayer.PlaceMinimap = PlaceMinimap

local function CreateOverlay()
    overlay = CreateFrame("Frame", nil, Minimap)
    overlay:SetAllPoints()
    overlay:SetClipsChildren(true)
    overlay.mask = overlay:CreateMaskTexture()
    overlay.mask:SetAllPoints()
    overlay.mask:SetAtlas(MASK)
    overlay:Hide()
    local elapsed = 0
    overlay:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed >= MINIMAP_STEP then
            elapsed = 0
            PlaceMinimap()
        end
    end)
    PoolLayer.overlay = overlay
end

---------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------
function PoolLayer.Refresh()
    for map, provider in pairs(providers) do
        if map:IsVisible() then -- a map being shown refreshes its providers itself (MapCanvasMixin:OnShow)
            DrawCanvas(provider)
        end
    end
    BuildMinimap()
    PlaceMinimap()
end

local function Refresh()
    PoolLayer.Refresh()
end

local providersOwed = false
ns.RegisterEvent("PLAYER_LOGIN", function()
    CreateOverlay()
    if InCombatLockdown() then
        providersOwed = true -- a /reload in a fight: the providers come after it
    else
        AddProviders()
    end
    Refresh()
end)
ns.RegisterEvent("PLAYER_REGEN_ENABLED", function()
    if providersOwed then
        providersOwed = false
        AddProviders()
    end
end)
ns.RegisterEvent("ADDON_LOADED", function(_, name)
    if name == "Blizzard_BattlefieldMap" then
        if InCombatLockdown() then
            providersOwed = true
        else
            AddProvider(BattlefieldMapFrame)
        end
    end
end)
ns.RegisterEvent("MINIMAP_UPDATE_ZOOM", Refresh)
ns.RegisterEvent("ZONE_CHANGED_NEW_AREA", Refresh)
-- A subzone or a cave inside one zone: the player's map may change without a new area (a cave reports the continent).
local function FollowPlayerMap()
    if Shown() and C_Map.GetBestMapForUnit("player") ~= minimapMap then
        BuildMinimap()
        PlaceMinimap()
    end
end
ns.RegisterEvent("ZONE_CHANGED", FollowPlayerMap)
ns.RegisterEvent("ZONE_CHANGED_INDOORS", FollowPlayerMap)
ns.RegisterEvent("PLAYER_ENTERING_WORLD", Refresh)
ns.RegisterEvent("CVAR_UPDATE", function(_, name)
    if name == "rotateMinimap" then
        PlaceMinimap()
    end
end)
ns.On("POOLS_CHANGED", Refresh)
ns.On("SETTINGS_CHANGED", function(key)
    if key == "poolMap" then
        Refresh()
    end
end)
