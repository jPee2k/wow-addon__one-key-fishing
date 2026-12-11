-- ContestMapLayer: the Extravaganza's contest areas (spec 025, research R20 to R22) on the world map, the zone map and
-- the minimap: one soft spot (Media/Textures/contest_area.tga) per square of Contest.Squares(), tinted by its band,
-- paler where one player caught there. The world and zone maps take one data provider each, added once out of combat,
-- with one permanent pin acquired once; no hook on the map, no map, zoom or pan set, the map never opened. The
-- minimap gets a clipped, masked child of Minimap. Drawn only on map 1434 while Contest.AreasShown().
local _, ns = ...

local ContestLayer = {}
ns.ContestLayer = ContestLayer

local MAP = ns.GameData.Extravaganza.MAP
local TEXTURE = "Interface\\AddOns\\OneKeyFishing\\Media\\Textures\\contest_area.tga"
local PIN_TEMPLATE = "OneKeyFishingContestPinTemplate"
-- VERIFY(V115): the soft spot, 1.6 squares wide at this opacity, makes patches along the coast that read well on the
-- map and the minimap without hiding the coast's shape
local AREA_SQUARES = 1.6
local ALPHA = 0.55
-- On the minimap the areas lie over its own icons (the fishing pools, the player's arrow): fainter there.
local MINIMAP_ALPHA = 0.35
local PALE = 0.5 -- the alpha's factor where only one player caught (research R19)
-- The bands' colours (research R19), also the window's list and the settings page's legend.
local COLORS = {
    green = { 0.1, 0.85, 0.1 },
    yellow = { 1, 0.85, 0.1 },
    orange = { 1, 0.5, 0.05 },
    red = { 0.9, 0.12, 0.1 },
}
ContestLayer.COLORS = COLORS
local MINIMAP_STEP = 0.05 -- seconds between two moves of the minimap's areas
local TICK = 60 -- the day's window opens and closes without a message (research R22)
local MASK = "ui-hud-minimap-frame-generic-mask"

-- Whether the Contest folder loaded: it is new with spec 025, and a file an update adds loads only after a game
-- restart.
local function Ready()
    return ns.Contest ~= nil and ns.Contest.Squares ~= nil
end

local function Shown()
    return Ready() and ns.Contest.AreasShown()
end

-- A texture of `owner`'s pool (index), made the first time.
local function PoolTexture(owner, index)
    owner.areas = owner.areas or {}
    local texture = owner.areas[index]
    if not texture then
        texture = owner:CreateTexture(nil, "ARTWORK")
        texture:SetTexture(TEXTURE)
        texture:SetBlendMode("BLEND")
        if owner.mask then
            texture:AddMaskTexture(owner.mask)
        end
        owner.areas[index] = texture
    end
    return texture
end

local function HideFrom(owner, first)
    for index = first, #(owner.areas or {}) do
        owner.areas[index]:Hide()
    end
end

local function Paint(texture, square, best, alpha)
    local color = COLORS[ns.Contest.Band(square.t, best)]
    texture:SetVertexColor(color[1], color[2], color[3], (alpha or ALPHA) * (square.p == 1 and PALE or 1))
end

---------------------------------------------------------------------------
-- The world map and the zone map
---------------------------------------------------------------------------
local PinMixin = CreateFromMixins(MapCanvasPinMixin)

function PinMixin:OnLoad()
    self:UseFrameLevelType("PIN_FRAME_LEVEL_FOG_OF_WAR")
    self:EnableMouse(false)
end

-- The canvas asks every acquired pin to set its mouse pass-through, a protected call (research section 14): this pin
-- takes no mouse, so there is nothing to set.
function PinMixin:CheckMouseButtonPassthrough() end

-- The pin covers the canvas and scales with it (no counter-scaling and no global pin scale, as a map icon has).
function PinMixin:ApplyCurrentScale()
    self:SetScale(1)
    if self.normalizedX then
        self:ApplyCurrentPosition()
    end
end

function PinMixin:ApplyCurrentAlpha() end

-- Each canvas gets the pin pool of this template before its first AcquirePin, as the canvas builds pools only from
-- XML templates.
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

local function DrawCanvas(provider)
    local map, pin = provider:GetMap(), provider.pin
    if not (map and pin) then
        return
    end
    local used = 0
    if map:GetMapID() == MAP and Shown() then
        local width, height = map:DenormalizeHorizontalSize(1), map:DenormalizeVerticalSize(1)
        pin:SetSize(width, height)
        pin:SetPosition(0.5, 0.5)
        local squares, best, grid = ns.Contest.Squares()
        for index, square in pairs(squares) do
            used = used + 1
            local texture = PoolTexture(pin, used)
            local col, row = index % grid, math.floor(index / grid)
            texture:SetSize(width / grid * AREA_SQUARES, height / grid * AREA_SQUARES)
            texture:ClearAllPoints()
            texture:SetPoint("CENTER", pin, "TOPLEFT", (col + 0.5) / grid * width, -(row + 0.5) / grid * height)
            Paint(texture, square, best)
            texture:Show()
        end
    end
    HideFrom(pin, used + 1)
    pin:SetShown(used > 0)
end

local providers = {}

local function NewProvider()
    local provider = CreateFromMixins(MapCanvasDataProviderMixin)
    function provider:OnAdded(map)
        MapCanvasDataProviderMixin.OnAdded(self, map)
        if not self.pin then
            AddPinPool(map)
            self.pin = map:AcquirePin(PIN_TEMPLATE)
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
    return provider
end

-- VERIFY(V113): one provider with one permanent pin causes no blocked action in a later fight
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
local areas = {} -- the minimap's areas: { x, y, square } in map coordinates (0..1)

local function Rotating()
    return C_CVar.GetCVar("rotateMinimap") == "1"
end

-- The areas to place on the minimap: rebuilt on a zoom, a zone, a data or a setting change and on the ticker.
local function BuildMinimap()
    wipe(areas)
    if not (overlay and Shown() and ns.Contest.InZone()) then
        if overlay then
            HideFrom(overlay, 1)
            overlay:Hide()
        end
        return
    end
    local squares, best, grid = ns.Contest.Squares()
    for index, square in pairs(squares) do
        local col, row = index % grid, math.floor(index / grid)
        table.insert(areas, { x = (col + 0.5) / grid, y = (row + 0.5) / grid, square = square })
    end
    for i, area in ipairs(areas) do
        Paint(PoolTexture(overlay, i), area.square, best, MINIMAP_ALPHA)
    end
    HideFrom(overlay, #areas + 1)
    overlay.grid = grid
    overlay:SetShown(#areas > 0) -- no squares: no placing 20 times a second for nothing
end

-- Moves the minimap's areas around the player: the view radius in yards over the map's size in yards, turned by the
-- facing when the minimap rotates; only the areas within the view are shown.
local function PlaceMinimap()
    if not (overlay and overlay:IsShown()) then
        return
    end
    local position = C_Map.GetPlayerMapPosition(MAP, "player")
    local px, py
    if position then
        px, py = position:GetXY()
    end
    local mapWidth, mapHeight = C_Map.GetMapWorldSize(MAP)
    local radius = C_Minimap.GetViewRadius()
    if not (px and py and mapWidth and mapWidth > 0 and mapHeight > 0 and radius and radius > 0) then
        HideFrom(overlay, 1)
        return
    end
    local scale = (Minimap:GetWidth() / 2) / radius -- pixels per yard
    local size = mapWidth / overlay.grid * AREA_SQUARES
    local facing = Rotating() and GetPlayerFacing() or nil
    local sin, cos = math.sin(facing or 0), math.cos(facing or 0)
    for i, area in ipairs(areas) do
        local texture = overlay.areas[i]
        local dx, dy = (area.x - px) * mapWidth, (area.y - py) * mapHeight
        if facing then
            dx, dy = dx * cos - dy * sin, dx * sin + dy * cos
        end
        if math.sqrt(dx * dx + dy * dy) - size / 2 > radius then
            texture:Hide()
        else
            texture:SetSize(size * scale, size * scale)
            texture:ClearAllPoints()
            texture:SetPoint("CENTER", Minimap, "CENTER", dx * scale, -dy * scale)
            texture:Show()
        end
    end
end

-- VERIFY(V114): this masked, clipping child of Minimap shows the areas inside the round edge, scaled by the view
-- radius and turned with the facing when the minimap rotates, also indoors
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
end

---------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------

local ticking = false
local Tick

-- Redraws every layer: the maps' pins and the minimap's areas. The first redraw that finds the realm's clock starts
-- the minute's ticker (the clock may answer only after the login).
function ContestLayer.Refresh()
    for _, provider in pairs(providers) do
        DrawCanvas(provider)
    end
    BuildMinimap()
    PlaceMinimap()
    if not ticking and Ready() and ns.Contest.Current() then
        ticking = true
        C_Timer.After(TICK, Tick)
    end
end

local function Refresh()
    ContestLayer.Refresh()
end

-- Every minute while the realm's clock answers (Contest.Current): the day's window opens and closes without a
-- message. It stops without a clock; the next redraw that finds one starts it again.
Tick = function()
    ticking = false
    ns.Safe("ContestLayer", Refresh)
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
ns.RegisterEvent("PLAYER_ENTERING_WORLD", Refresh)
ns.RegisterEvent("CVAR_UPDATE", function(_, name)
    if name == "rotateMinimap" then
        Refresh() -- the areas turn with the minimap at once, not at the next tick
    end
end)
ns.On("CONTEST_CHANGED", Refresh)
ns.On("SETTINGS_CHANGED", Refresh)
