-- ContestWindow: the Stranglethorn Fishing Extravaganza's window (spec 025, research R13, R14, R16): "Contest" (the
-- status, the player's progress, the checklist, where to fish with the NPCs first) and "Guide" (the rules, the
-- preparation, the rare fish, the rewards, where the NPCs stand). Opened only by the player: the minimap menu,
-- /okf event and the link in a contest notice's chat line. The data comes from ns.Contest; nothing is computed here.
local _, ns = ...
local L = ns.L

local ContestWindow = {}
ns.ContestWindow = ContestWindow

local GLOBAL_NAME = "OneKeyFishingContestFrame"
local WIDTH, HEIGHT = 560, 520
local X = 16 -- the content's left edge
local LINE = 16
local FULL_EVERY = 10 -- seconds between the "Contest" tab's full redraws (the checklist and the list) while open
local ICON, ICON_GAP = 28, 4
local LINK = "addon:OneKeyFishing:event" -- the chat line's link (Contest/Notices.lua)
local READY = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t "
local NOT_READY = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:14|t "
local GREY = { 0.6, 0.6, 0.6 }

local frame, pages, list
local selected = 1 -- the tab shown, kept for the session
local elapsed = 0

local function Ready()
    return ns.Contest ~= nil and ns.Contest.Places ~= nil
end

local function Text(parent, template, y, width)
    local text = ns.CreateText(parent, template or "GameFontHighlight")
    text:SetPoint("TOPLEFT", X, y)
    text:SetWidth(width or WIDTH - 2 * X)
    text:SetWordWrap(true)
    return text
end

---------------------------------------------------------------------------
-- The "Contest" tab
---------------------------------------------------------------------------

-- The three NPCs: their point's key in GameData.Extravaganza.NPCS, name and role (built when drawn: the texts need the
-- language, which is set after the files load).
local function Npcs()
    return {
        { key = "riggle", name = L["Riggle Bassbait"], role = L["takes the 40 Speckled Tastyfish"] },
        { key = "jang", name = L["Jang"], role = L["trades the coins for prizes"] },
        { key = "fishbot", name = L["Fishbot 5000"], role = L["takes the rare fish"] },
    }
end

-- The NPC rows of "Where to fish": name, role and pin, before the places.
local function NpcRows()
    local rows = {}
    for _, npc in ipairs(Npcs()) do
        local point = ns.GameData.Extravaganza.NPCS[npc.key]
        table.insert(rows, { npc = true, name = npc.name .. " - " .. npc.role, pinName = npc.name,
            pin = ns.MapPin.Target({ ns.GameData.Extravaganza.MAP }, point.x, point.y) })
    end
    return rows
end

local function PlaceCells(element)
    local place = element.place
    if element.kind == "zone" or place.npc then
        return {}
    end
    if place.noData then
        return { nameColor = GREY }
    end
    return { tasty = place.band and ("%.0f"):format(place.tasty) or "-",
        nameColor = ns.ContestLayer.COLORS[place.band] }
end

local function PlaceTooltip(row)
    local place = row.element and row.element.place
    if not (place and place.band) then
        return
    end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:AddLine(place.name)
    GameTooltip:AddLine(L["Speckled Tastyfish on the contest map: %d"]:format(math.floor(place.tasty + 0.5)), 1, 1, 1)
    GameTooltip:Show()
end

local function CreateContestPage(f)
    local page = CreateFrame("Frame", nil, f)
    page:SetAllPoints()
    -- Fixed places above the list: the status and each check stay on one line (cut, never wrapped into the next), the
    -- progress holds at most four lines (the counter, the rare fish, the winners, the title).
    page.status = Text(page, "GameFontNormal", -32)
    page.status:SetWordWrap(false)
    page.progress = Text(page, "GameFontHighlight", -54)
    page.checklistTitle = Text(page, "GameFontNormal", -130)
    page.checklistTitle:SetText(L["Preparation"])
    page.checks = {}
    for index = 1, 4 do
        page.checks[index] = Text(page, "GameFontHighlightSmall", -130 - index * (LINE + 2))
        page.checks[index]:SetWordWrap(false)
    end
    page.whereTitle = Text(page, "GameFontNormal", -240)
    page.whereTitle:SetText(L["Where to fish"])
    local columns = { -- the list's cells and its headers
        { key = "name", x = 20, width = 360, justify = "LEFT", label = function() return L["Place"] end },
        { key = "tasty", x = 380, width = 90, justify = "RIGHT", label = function() return L["Tastyfish"] end },
    }
    list = ns.PlaceList.Create(page, -262 - LINE, columns,
        { cells = PlaceCells, tooltip = PlaceTooltip, changed = function() ContestWindow.Refresh(true) end })
    ns.PlaceList.Headers(page, -262 - LINE, columns)
    list.Toggle(ns.GameData.Extravaganza.MAP) -- the one zone is open
    page.list = list
    return page
end

local function ProgressLines()
    local Contest = ns.Contest
    local lines = {}
    local phase = Contest.Phase()
    if phase == "on" then
        table.insert(lines, Contest.CounterText())
    end
    local rare = {}
    for _, held in ipairs(Contest.RareHeld()) do
        table.insert(rare, ("%s x%d"):format((ns.ItemDisplay(held.itemID)), held.count))
    end
    if #rare > 0 then
        table.insert(lines, L["Rare fish in the bags: %s"]:format(table.concat(rare, ", ")))
    end
    if phase == "on" or phase == "turnin" then
        table.insert(lines, L["Winners heard on your layer: %d"]:format(Contest.Winners()))
    end
    local titleUntil = Contest.TitleUntil()
    if titleUntil then
        table.insert(lines, L["Master Angler until %s"]:format(Contest.DayText(titleUntil)))
    end
    return lines
end

-- The whole tab; `light` (the 1 s tick) only the status and the progress, the lines that change by the second: the
-- checklist walks the bags and the list sorts the spots, so they follow the data's changes and every 10 s.
local function RefreshContest(page, retain, light)
    local Contest = ns.Contest
    page.status:SetText(Contest.Status().text)
    page.progress:SetText(table.concat(ProgressLines(), "\n"))
    if light then
        return
    end
    for index, row in ipairs(Contest.Checklist()) do
        local text = (row.ok and READY or NOT_READY) .. row.text
        if row.advice then
            text = text .. " - " .. row.advice
        end
        page.checks[index]:SetText(text)
    end
    local places = Contest.Places()
    list.Show({ { mapID = ns.GameData.Extravaganza.MAP, name = ns.Catalog.ZoneName(ns.GameData.Extravaganza.MAP) } },
        function()
            local rows = NpcRows()
            if #places == 0 then
                table.insert(rows, { noData = true, name = L["No contest data yet"] })
            end
            for _, place in ipairs(places) do
                table.insert(rows, place)
            end
            return rows
        end, retain)
end

---------------------------------------------------------------------------
-- The "Guide" tab
---------------------------------------------------------------------------

-- The guide's camera buttons (the author's check of 2026-12-13): "Farther camera" raises the game's own zoom limit to
-- 4, as the console command does, and keeps the player's value and the addon's as the game reads it back
-- (charDB.farCamera = { before, set }: the game's slider, Max Camera Distance, sets 1.0 to 2.0; a client may cap the
-- 4); a limit of 4 or more, or the addon's own, is left alone. "Default camera" puts the player's value back only while
-- the limit still holds the addon's (as fishing mode's CVars), and otherwise turns a limit of 4 or more (the
-- console's) to the game's default and leaves a lower one, the player's own, alone. Never in a fight.
local FAR_CAMERA = 4
local CAMERA_CVAR = "cameraDistanceMaxZoomFactor"
local CAMERA_COMMAND = ("/console %s %d"):format(CAMERA_CVAR, FAR_CAMERA)

-- VERIFY(V122): the addon's SetCVar of cameraDistanceMaxZoomFactor out of combat lets the camera zoom out as far as
-- the console command does, its default comes back from GetCVarDefault, and nothing is tainted
local function SetCamera(far)
    if InCombatLockdown() then
        return
    end
    local current = C_CVar.GetCVar(CAMERA_CVAR)
    local kept = type(ns.charDB.farCamera) == "table" and ns.charDB.farCamera or nil
    local ours = kept ~= nil and kept.set == current and tonumber(kept.before) ~= nil
    local isFar = (tonumber(current) or 0) >= FAR_CAMERA
    if far then
        if ours or isFar then
            return
        end
        C_CVar.SetCVar(CAMERA_CVAR, tostring(FAR_CAMERA))
        ns.charDB.farCamera = { before = current, set = C_CVar.GetCVar(CAMERA_CVAR) }
        return
    end
    ns.charDB.farCamera = nil
    if ours then
        C_CVar.SetCVar(CAMERA_CVAR, kept.before)
    elseif isFar and C_CVar.GetCVarDefault then
        C_CVar.SetCVar(CAMERA_CVAR, C_CVar.GetCVarDefault(CAMERA_CVAR))
    end
end

-- An item as a link in the guide's text (its tooltip and chat link through the page's hyperlinks): the game's link
-- once the item is known, one made from its name before that, nil while the game has no name for it (a hidden item:
-- the guide's redraw on GET_ITEM_INFO_RECEIVED names it when it comes).
local function GuideLink(itemID)
    local text = ns.ItemDisplay(itemID)
    if text:find("|Hitem:", 1, true) then
        return text
    elseif text:find("^item:") then
        return nil
    end
    return ("|cffffffff|Hitem:%d|h[%s]|h|r"):format(itemID, text)
end

-- The sentence about water walking with the items the game can name, nil with none.
local function WaterWalking()
    local links = {}
    for _, itemID in ipairs(ns.GameData.Extravaganza.WATER_WALKING) do
        table.insert(links, GuideLink(itemID))
    end
    if #links == 0 then
        return nil
    end
    return L["Water walking takes you to the schools on the water: %s."]:format(table.concat(links, " / "))
end

-- The guide's paragraphs: { title, sentences... }, built when drawn (one key per sentence: each fits a line).
local function Guide()
    return {
        { L["Rules"],
            L["Catch 40 Speckled Tastyfish and bring them to Riggle Bassbait in Booty Bay."],
            L["The first 250 players of each game mode win."],
            L["The schools show along the coast of Stranglethorn Vale on Sundays, 14:00 to 16:00 realm time."],
            L["Riggle takes fish one hour longer. The Tastyfish expire after 4 hours."] },
        { L["Preparation"],
            L["Fishing %d or more keeps the fish from escaping."]:format(ns.GameData.Extravaganza.SKILL_ADVISED),
            L["Bring lures, set your Hearthstone in Booty Bay and free a few bag slots."],
            L["The coast has monsters, and on a PvP game mode other players."],
            L["A farther camera shows more of the water: click %s or type %s."]:format(L["Farther camera"],
                CAMERA_COMMAND),
            WaterWalking() },
        { L["Rare fish"],
            L["A rare contest fish can bite at the schools; Fishbot 5000 trades it for a reward."] },
        { L["Rewards"],
            L["The winner gets the Arcanite Fishing Pole, an Extravagant Extravaganza Coin and a title."],
            L["Jang trades the coins for prizes and coin bags."] },
    }
end
local GUIDE_PARAGRAPHS = 4

-- Puts a region under another one (the guide's blocks follow each other, however long a translation runs).
local function Below(region, anchor, gap)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -gap)
end

-- Item icons in a row under `anchor`: the icon, the item's tooltip, its link on a chat link click.
local function ItemRow(page, anchor, items)
    local icons = {}
    for index, itemID in ipairs(items) do
        local icon = CreateFrame("Button", nil, page)
        icon:SetSize(ICON, ICON)
        if index == 1 then
            Below(icon, anchor, 2)
        else
            icon:SetPoint("LEFT", icons[index - 1], "RIGHT", ICON_GAP, 0)
        end
        icon.texture = icon:CreateTexture(nil, "ARTWORK")
        icon.texture:SetAllPoints()
        icon.itemID = itemID
        icon:SetScript("OnEnter", function(self)
            ns.ShowItemTooltip(self, self.itemID)
            GameTooltip:Show()
        end)
        icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
        icon:SetScript("OnMouseUp", function(self, button) ns.LinkItemClick(self.itemID, button) end)
        icons[index] = icon
    end
    return icons
end

local function CreateGuidePage(f)
    local X_DATA = ns.GameData.Extravaganza
    local page = CreateFrame("Frame", nil, f)
    page:SetAllPoints()
    -- The items named in the text (water walking): the tooltip on the mouse, a chat link on a modified click.
    -- VERIFY(V123): a frame with hyperlinks on and the mouse off gets OnHyperlinkEnter and OnHyperlinkClick for the
    -- links of its font strings, and the window still drags
    page:SetHyperlinksEnabled(true)
    page:SetScript("OnHyperlinkEnter", function(self, link)
        local itemID = tonumber(tostring(link):match("^item:(%d+)"))
        if itemID then
            ns.ShowItemTooltip(self, itemID)
            GameTooltip:Show()
        end
    end)
    page:SetScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)
    page:SetScript("OnHyperlinkClick", function(_, link, _, button)
        ns.LinkItemClick(tonumber(tostring(link):match("^item:(%d+)")), button)
    end)
    for _, itemID in ipairs(X_DATA.WATER_WALKING) do
        C_Item.RequestLoadItemDataByID(itemID) -- the names for the next drawing
    end
    page.paragraphs = {}
    local last
    for index = 1, GUIDE_PARAGRAPHS do
        local title = Text(page, "GameFontNormal", -32)
        if last then
            Below(title, last, 8)
        end
        local body = Text(page, "GameFontHighlightSmall", 0)
        Below(body, title, 2)
        page.paragraphs[index] = { title = title, body = body }
        last = body
    end
    local rare = {}
    for itemID, reward in pairs(X_DATA.RARE) do
        table.insert(rare, itemID)
        if reward then
            table.insert(rare, reward)
        end
    end
    table.sort(rare)
    local rewards = { X_DATA.POLE, X_DATA.COIN }
    for _, itemID in ipairs(X_DATA.PRIZES) do
        table.insert(rewards, itemID)
    end
    for _, bag in ipairs(X_DATA.COIN_BAGS) do
        table.insert(rewards, bag[1])
    end
    page.rareTitle = Text(page, "GameFontNormal", 0)
    Below(page.rareTitle, last, 10)
    page.rareIcons = ItemRow(page, page.rareTitle, rare)
    page.rewardTitle = Text(page, "GameFontNormal", 0)
    Below(page.rewardTitle, page.rareIcons[1], 8)
    page.rewardIcons = ItemRow(page, page.rewardTitle, rewards)
    page.npcTitle = Text(page, "GameFontNormal", 0)
    Below(page.npcTitle, page.rewardIcons[1], 8)
    page.npcs = Text(page, "GameFontHighlightSmall", 0)
    Below(page.npcs, page.npcTitle, 2)
    page.defaultCamera = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    page.defaultCamera:SetSize(160, 22)
    page.defaultCamera:SetScript("OnClick", function() SetCamera(false) end)
    page.farCamera = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    page.farCamera:SetSize(160, 22)
    -- Under the last text, however long a translation runs: never over it.
    Below(page.farCamera, page.npcs, 10)
    page.farCamera:SetScript("OnClick", function() SetCamera(true) end)
    page.defaultCamera:SetPoint("LEFT", page.farCamera, "RIGHT", 8, 0)
    return page
end

local function RefreshGuide(page)
    for index, texts in ipairs(Guide()) do
        page.paragraphs[index].title:SetText(texts[1])
        page.paragraphs[index].body:SetText(table.concat(texts, " ", 2))
    end
    page.rareTitle:SetText(L["Rare fish and their rewards"])
    page.rewardTitle:SetText(L["The winner's rewards, Jang's prizes and coin bags"])
    for _, icon in ipairs(page.rareIcons) do
        icon.texture:SetTexture(select(2, ns.ItemDisplay(icon.itemID)))
    end
    for _, icon in ipairs(page.rewardIcons) do
        icon.texture:SetTexture(select(2, ns.ItemDisplay(icon.itemID)))
    end
    page.npcTitle:SetText(L["Where the NPCs stand"])
    local lines = {}
    for _, npc in ipairs(Npcs()) do
        local point = ns.GameData.Extravaganza.NPCS[npc.key]
        table.insert(lines, ("%s (%s): %s"):format(npc.name, ns.Catalog.Coordinates(point), npc.role))
    end
    page.npcs:SetText(table.concat(lines, "\n"))
    page.farCamera:SetText(L["Farther camera"])
    page.defaultCamera:SetText(L["Default camera"])
end

-- A water walking item's name came: the guide shown names it at once.
ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function(_, itemID)
    if not (frame and frame.guidePage:IsShown()) then
        return
    end
    for _, walking in ipairs(ns.GameData.Extravaganza.WATER_WALKING) do
        if walking == itemID then
            RefreshGuide(frame.guidePage)
            return
        end
    end
end)

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

local function Select(index)
    selected = index
    for i, page in ipairs(pages) do
        page.frame:SetShown(i == index)
    end
    ns.SetTab(frame, index)
    ContestWindow.Refresh()
end

local function Create()
    local f = ns.CreateWindow(WIDTH, HEIGHT)
    f:SetPoint("CENTER")
    ns.SetupWindow(f, GLOBAL_NAME)
    local title = ns.CreateText(f, "GameFontHighlight", "CENTER")
    title:SetPoint("TOP", 0, -6)
    title:SetText(L["Stranglethorn Fishing Extravaganza"])
    f.title = title
    frame = f
    pages = {
        { label = L["Contest"], frame = CreateContestPage(f), refresh = RefreshContest },
        { label = L["Guide"], frame = CreateGuidePage(f), refresh = RefreshGuide },
    }
    f.contestPage, f.guidePage = pages[1].frame, pages[2].frame
    local labels = {}
    for index, page in ipairs(pages) do
        labels[index] = page.label
    end
    ns.CreateTabs(f, labels, Select)
    local ticks = 0
    f:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed >= 1 then
            elapsed = 0
            ticks = ticks + 1
            if selected == 1 then
                ContestWindow.Refresh(true, ticks % FULL_EVERY ~= 0)
            end
        end
    end)
    f:Hide()
    return f
end

-- Redraws the shown tab; retain keeps the list's scroll position, light only the lines that change by the second.
function ContestWindow.Refresh(retain, light)
    if not (frame and frame:IsShown()) then
        return
    end
    pages[selected].refresh(pages[selected].frame, retain, light)
end

-- Shows the window, never closes it: on `tab` (1 Contest, 2 Guide), else on the tab shown last this session (the
-- minimap menu); /okf event and a notice's chat link open "Contest".
function ContestWindow.Open(tab)
    if not Ready() then
        return
    end
    ns.Contest.OpenCalendar() -- with the helper off nothing asked for the calendar yet
    frame = frame or Create()
    frame:Show()
    Select(tab or selected)
end

ns.On("CONTEST_CHANGED", function()
    ContestWindow.Refresh(true)
end)

-- The link in a contest notice's chat line (research R13): the client passes an addon link to EventRegistry's
-- "SetItemRef"; only the addon's own link opens the window.
-- An addon link in a chat line reaches SetItemRef, and opening the window taints nothing (V112).
if EventRegistry and EventRegistry.RegisterCallback then
    EventRegistry:RegisterCallback("SetItemRef", function(_, link)
        if link == LINK then
            ns.Safe("ContestWindow", ContestWindow.Open, 1)
        end
    end, ContestWindow)
end
