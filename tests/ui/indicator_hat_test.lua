-- UI/Indicator.lua: the worn Wide-Brimmed Fishing Hat, ready on a bare pole, shows on the indicator as a lure does:
-- the hat's icon and "Apply lure" (specs/037-simple-batch research R5).

local HAT, HAT_ICON = 259846, 7654321

load_addon()
local L = ns.L

test("the worn ready hat gives the idle icon and the lure label", function()
    ns.db.settings.indicator, ns.db.settings.lure = true, true
    enter_fishing_mode()
    ns.IsFishingPoleEquipped = function() return true end
    item_icons[HAT] = HAT_ICON
    inventory[1], worn_items[HAT] = HAT, true
    weapon_enchant = false
    ns.Indicator.Update()
    eq(OneKeyFishingIndicator.icon.texture, HAT_ICON, "the hat's icon")
    assert(find_frame(L["Apply lure"], OneKeyFishingIndicator), "the lure label")
end)
