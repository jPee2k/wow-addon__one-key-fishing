-- Collection mode's settings page and its entry of the minimap menu (specs/045-collection-mode, contracts/collect.md).

OneKeyFishingDB = { shareNotice = true, settings = { shareDB = true } }
load_addon_with_collect()

local Collect, Share = ns.Collect, ns.Share
local page = settings_pages["Collection mode"]

local function Entry()
    OneKeyFishing_OnAddonCompartmentClick(nil, "RightButton")
    return menu_entries[#menu_entries]
end

local function ClickBox()
    page.box:SetChecked(not page.box:GetChecked()) -- the game changes the check before OnClick
    page.box.scripts.OnClick(page.box, "LeftButton")
end

test("the page is the last one and empty before its first show", function()
    eq(settings_order[#settings_order], "Collection mode")
    eq(page.box, nil)
    eq(page:IsShown(), false)
end)

test("the first show makes it whole: the checkbox, the length, the state", function()
    page:Show()
    eq(page.box:GetChecked(), false)
    eq(page.box:IsEnabled(), true)
    eq(page.length.text, "Length: 2 h 00 min")
    eq(page.status.text, "Off.")
end)

test("the length buttons change it by 30 minutes, within the bounds", function()
    click("-30 min", page)
    eq(page.length.text, "Length: 1 h 30 min")
    for _ = 1, 5 do
        click("-30 min", page)
    end
    eq(page.length.text, "Length: 0 h 30 min")
    click("+30 min", page)
    eq(page.length.text, "Length: 1 h 00 min")
end)

test("the checkbox turns the mode on and off; the time is redrawn once a second only while it is on", function()
    eq(page:GetScript("OnUpdate"), nil)
    ClickBox()
    eq(Collect.IsActive(), true)
    eq(page.box:GetChecked(), true)
    eq(page.status.text, "On, 1 h 00 min left. New records: 0, reminders: 0.")
    advance(120)
    tick(page, 0.5)
    eq(page.status.text, "On, 1 h 00 min left. New records: 0, reminders: 0.")
    tick(page, 0.5)
    eq(page.status.text, "On, 0 h 58 min left. New records: 0, reminders: 0.")
    ClickBox()
    eq(Collect.IsActive(), false)
    eq(page.status.text, "Off.")
    eq(page:GetScript("OnUpdate"), nil)
end)

test("the page follows a change made elsewhere, and its time running out", function()
    Collect.Start(30)
    eq(page.box:GetChecked(), true)
    eq(page.length.text, "Length: 0 h 30 min")
    advance(30 * 60)
    eq(page.box:GetChecked(), false)
    eq(page.status.text, "Off.")
end)

test("the checkbox cannot be used while sharing and the mode are off", function()
    Share.SetEnabled(false)
    eq(page.box:IsEnabled(), false)
    ClickBox() -- refused all the same: the check goes back
    eq(page.box:GetChecked(), false)
    Share.SetEnabled(true)
    eq(page.box:IsEnabled(), true)
end)

test("a page hidden during a change shows the present state again", function()
    page:Hide()
    Collect.Start(60)
    page:Show()
    eq(page.box:GetChecked(), true)
    page:Hide()
    Collect.Stop()
    page:Show()
    eq(page.box:GetChecked(), false)
    eq(page:GetScript("OnUpdate"), nil)
end)

test("the menu's last entry says what a click does and does it", function()
    local entry = Entry()
    eq(entry.text, "Start collecting (1 h 00 min)")
    entry.onClick()
    eq(Collect.IsActive(), true)
    advance(60)
    entry = Entry()
    eq(entry.text, "Stop collecting (0 h 59 min left)")
    entry.onClick()
    eq(Collect.IsActive(), false)
end)
