-- The settings pages and the statistics window's tabs are built when they are first shown (specs/044-performance,
-- research R11). The tests share one login, in order; a test's CreateFrame count is of every frame made while it runs.

local creates = 0
local createFrame = CreateFrame
function CreateFrame(...)
    creates = creates + 1
    return createFrame(...)
end
player_map_id, player_map_position, fishing_rank = 1415, { 0.43, 0.78 }, 230
load_addon()
fish_cast({ { 6291, 1 } })

local L = ns.L
local NAMES = { "OneKeyFishing", L["Fishing gear"], L["Shared database"], L["Notifications"], L["Sound effects"],
    L["Auction prices"], L["Import and export"], L["Extravaganza"] }

local function Children(page)
    local count = 0
    for _, frame in ipairs(frames) do
        if frame.parent == page then
            count = count + 1
        end
    end
    return count
end

-- The checkbox with this label on a page.
local function Box(page, label)
    return assert(find_frame(label, page), label).parent
end

-- The frames made while fn runs.
local function Made(fn)
    local before = creates
    fn()
    return creates - before
end

test("after the login every page is registered, hidden and empty", function()
    eq(#settings_order, #NAMES)
    for _, name in ipairs(NAMES) do
        local page = assert(settings_pages[name], name)
        eq(page:IsShown(), false, name)
        eq(Children(page), 0, name)
    end
end)

test("a change of a setting reaches the unbuilt pages without an error, and a page built later shows it", function()
    local settings, errors = ns.db.settings, #ns.db.errors
    settings.gearAltClick = false
    ns.Fire("SETTINGS_CHANGED", "gearAltClick")
    ns.Channel.SetEnabled(false)
    ns.Share.SetEnabled(false)
    ns.Sound.SetEnabled(true)
    ns.Sound.SetWarningEnabled(false)
    settings.contestHelper = false
    ns.Fire("SETTINGS_CHANGED", "contestHelper")
    for _, event in ipairs({ "GET_ITEM_INFO_RECEIVED", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED" }) do
        fire(event, 1, true)
    end
    ns.Fire("PRICES_CHANGED")
    eq(#ns.db.errors, errors, "no error")
    for _, name in ipairs(NAMES) do
        eq(Children(settings_pages[name]), 0, name)
        settings_pages[name]:Show()
        assert(Children(settings_pages[name]) > 0, name .. " built")
    end
    eq(Box(settings_pages[L["Fishing gear"]], L["Alt+Click items to add or remove fishing gear"]):GetChecked(), false)
    local share = settings_pages[L["Shared database"]]
    eq(Box(share, L["Use the shared catch database"]):GetChecked(), false)
    eq(share.channelBox:GetChecked(), false)
    eq(share.channelBox:IsEnabled(), false)
    eq(share.status.text, ns.Share.StatusLine())
    local sound = settings_pages[L["Sound effects"]]
    eq(Box(sound, L["Play fishing sounds"]):GetChecked(), true)
    eq(Box(sound, L["Play a sound with warnings"]):GetChecked(), false)
    eq(settings_pages[L["Extravaganza"]].boxes[1]:GetChecked(), false)
    settings.gearAltClick, settings.contestHelper = true, true
    ns.Share.SetEnabled(true)
    ns.Channel.SetEnabled(true)
    eq(share.channelBox:GetChecked(), true, "a built page follows")
end)

test("a second show builds nothing", function()
    for _, name in ipairs(NAMES) do
        local page = settings_pages[name]
        eq(Made(function()
            page:Hide()
            page:Show()
        end), 0, name)
    end
end)

-- In the game a widget made while its page is shown gets no OnShow of its own; here no box's OnShow runs either.
test("every checkbox shows its setting after the first show, on or off", function()
    local rows = {
        [L["Auto loot while fishing"]] = "autoLoot", [L["Show the minimap button"]] = "minimapButton",
        [L["Show fishing pools on the maps"]] = "poolMap",
    }
    for _, value in ipairs({ true, false }) do
        forget_addon()
        OneKeyFishingDB, OneKeyFishingCharDB = nil, nil
        load_addon()
        for _, key in pairs(rows) do
            ns.db.settings[key] = value
        end
        ns.db.settings.toasts, ns.db.settings.backgroundSound, ns.db.settings.auctionTab = value, value, value
        for _, name in ipairs(NAMES) do
            settings_pages[name]:Show()
        end
        for label, key in pairs(rows) do
            eq(Box(settings_pages["OneKeyFishing"], label):GetChecked(), value, key)
        end
        eq(Box(settings_pages[L["Notifications"]], L["Show catch notifications"]):GetChecked(), value)
        eq(Box(settings_pages[L["Sound effects"]], L["Fishing sound in the background"]):GetChecked(), value)
        eq(Box(settings_pages[L["Auction prices"]], L["Show the Fish tab on the auction house"]):GetChecked(), value)
    end
end)

-- The game shows the page of the category it opens.
local function Opened(fn)
    settings_opened = {}
    fn()
    eq(#settings_opened, 1)
    for _, page in pairs(settings_pages) do
        if page.categoryID == settings_opened[1] then
            page:Show()
            return page
        end
    end
end

test("a command opens an unbuilt page complete; import and export on the choice asked for", function()
    forget_addon()
    load_addon()
    local UI = ns.SettingsUI
    eq(Opened(UI.OpenShare).status.text, ns.Share.StatusLine())
    assert(find_frame(L["Play fishing sounds"], Opened(UI.OpenSounds)))
    assert(find_frame(L["Show catch notifications"], Opened(UI.OpenNotifications)))
    local page = Opened(function() UI.OpenTransfer("export") end)
    eq(page.Choice(), "export")
    eq(page.importButton:IsShown(), false)
    eq(page.choiceButton.text, L["Export my data"])
    Opened(function() UI.OpenTransfer("import") end)
    eq(page.Choice(), "import", "on the shown page")
    eq(page.importButton:IsShown(), true)
end)

test("a page of other code keeps its own frame and scripts", function()
    local frame, shown = CreateFrame("Frame"), 0
    local function OnShow() shown = shown + 1 end
    frame:SetScript("OnShow", OnShow)
    ns.SettingsUI.AddPage(frame, "Extra page")
    eq(settings_pages["Extra page"], frame)
    eq(frame:GetScript("OnShow"), OnShow)
    frame:Show()
    eq(shown, 1)
end)

test("the compact view builds no tab; prices, a scan and settings only touch the scan button", function()
    ns.db.statsFolded = true
    ns.StatsFrame.Toggle()
    local window = _G.OneKeyFishingStatsFrame
    eq(ns.StatsFrame.IsFolded(), true)
    eq(window.itemLines, nil, "the statistics")
    eq(window.statsPage:IsShown(), false)
    for _, field in ipairs({ "herePage", "catalogPage", "bestPage" }) do
        eq(window[field], nil, field)
    end
    local updates, errors, update = 0, #ns.db.errors, ns.UpdateScanButton
    with({ { ns, "UpdateScanButton", function(button)
        updates = updates + 1
        eq(button, window.scan)
        return update(button)
    end } }, function()
        ns.Fire("PRICES_CHANGED")
        ns.Fire("AUCTION_STATE")
        ns.Fire("SETTINGS_CHANGED", "auctionPrices")
    end)
    eq(updates, 3)
    ns.StatsFrame.Tick()
    ns.StatsFrame.Refresh()
    eq(#ns.db.errors, errors)
    eq(window.itemLines, nil)
end)

test("a tab builds its own page, once", function()
    local window = _G.OneKeyFishingStatsFrame
    local fields = { stats = "statsPage", here = "herePage", catalog = "catalogPage", best = "bestPage" }
    local built = {}
    ns.StatsFrame.OpenCatalog()
    built.catalog = true
    for _, key in ipairs({ "catalog", "best", "here", "stats" }) do
        local index = ({ stats = 1, here = 2, catalog = 3, best = 4 })[key]
        window.Tabs[index].scripts.OnClick(window.Tabs[index])
        built[key] = true
        for other, field in pairs(fields) do
            eq(window[field] ~= nil and window[field]:IsShown() or false, other == key, key .. ": " .. field)
            if other ~= "stats" then
                eq(window[field] ~= nil, built[other] == true, key .. " built " .. field)
            end
        end
        eq(window.itemLines ~= nil, built.stats == true, "the statistics' content")
        ns.StatsFrame.Tick()
        ns.StatsFrame.Refresh()
    end
    for index = 1, 4 do
        eq(Made(function()
            window.Tabs[index].scripts.OnClick(window.Tabs[index])
        end), 0, "tab " .. index .. " again")
    end
end)

-- The window's size on the catalog, with a scan button of `width`, after `prepare`, and after a change that hides
-- the button.
local function Sizes(width, prepare)
    forget_addon()
    OneKeyFishingDB, OneKeyFishingCharDB, _G.OneKeyFishingStatsFrame = nil, nil, nil
    load_addon()
    string_widths[L["Scan auction prices"]] = width
    prepare()
    ns.StatsFrame.OpenCatalog()
    local window = _G.OneKeyFishingStatsFrame
    local sizes = window:GetWidth() .. "x" .. window:GetHeight()
    with({ { ns.Prices, "UsesAuctionator", function() return true end } }, function()
        ns.Fire("PRICES_CHANGED")
        eq(window.scan:IsShown(), false)
        sizes = sizes .. " " .. window:GetWidth() .. "x" .. window:GetHeight()
    end)
    return sizes
end

test("the window opened on the catalog has the size it has with the statistics built", function()
    eq(Sizes(60, function() end), Sizes(60, function() ns.StatsFrame.OpenStats() end))
    local wrapped = Sizes(600, function() end)
    eq(wrapped, Sizes(600, function() ns.StatsFrame.OpenStats() end))
    local plain = Sizes(60, function() end)
    assert(wrapped ~= plain, "a wrapped button has its row: " .. wrapped .. " and " .. plain)
end)
