-- The notice when the talent has no lure (spec 028 FR-020, research P14): at the first cast after fishing mode
-- starts, with the talent known, no lure enchant on the pole and no lure in the bags; once per entry; a setting turns
-- it off. The toast shows it with catch notifications off.

player_map_id = 1415
fishing_rank = 300
load_addon()
ns.IsFishingPoleEquipped = function() return true end
local L = ns.L
local TEXT = L["Luremaster works only with a lure on the pole, and there is none in your bags."]

local fired = 0
ns.On("LURE_WARNING", function(text)
    eq(text, TEXT, "the text")
    fired = fired + 1
end)

local function talent(rank)
    traits = { configs = { [1187] = 4711 }, nodes = { [110293] = { activeRank = rank } } }
    fire("TRAIT_CONFIG_LIST_UPDATED")
end

local function cast()
    ns.Fire("FISHING_CAST_START", 7620)
    advance(10)
    ns.Fire("FISHING_CAST_STOP", 7620)
    advance(2)
end

-- Enters fishing mode, casts twice and leaves; returns the notices fired.
local function session()
    fired = 0
    ns.Mode.IsActive = function() return true end
    ns.Fire("MODE_CHANGED", true)
    cast()
    cast()
    ns.Mode.IsActive = function() return false end
    ns.Fire("MODE_CHANGED", false)
    return fired
end

test("the talent, no lure on the pole and none in the bags: one notice per entry", function()
    talent(1)
    temp_enchant, bag_items = nil, {}
    eq(session(), 1, "one notice")
    eq(session(), 1, "again at the next entry")
end)

test("no notice with a lure in the bags (also on cooldown) or on the pole", function()
    talent(1)
    bag_items = { [6532] = 3 }
    eq(session(), 0, "Bright Baubles in the bags")
    item_cooldowns[6532] = { GetTime(), 60 }
    eq(session(), 0, "a lure on cooldown is still a lure")
    item_cooldowns[6532] = nil
    bag_items = {}
    temp_enchant = { enchantID = 8773 }
    eq(session(), 0, "Camper's Lure on the pole")
    temp_enchant = { enchantID = 2629 }
    eq(session(), 1, "an oil is no lure")
    temp_enchant = nil
end)

test("no notice with \"Secret\" Bait in the bags or the Wide-Brimmed Fishing Hat worn", function()
    talent(1)
    temp_enchant = nil
    bag_items = { [268880] = 1 }
    eq(session(), 0, "\"Secret\" Bait")
    bag_items = {}
    worn_items = { [259846] = true }
    eq(session(), 0, "the hat worn")
    worn_items = {}
    eq(session(), 1, "neither")
end)

test("a cast before the rank is read leaves the notice to a later cast", function()
    bag_items, temp_enchant = {}, nil
    ns.Luremaster.private.Forget()
    traits = { configs = {}, nodes = {} }
    known_spells = {}
    fired = 0
    ns.Mode.IsActive = function() return true end
    ns.Fire("MODE_CHANGED", true)
    cast()
    eq(fired, 0, "nothing known yet")
    talent(1) -- the tree answers a few seconds after the login
    cast()
    eq(fired, 1, "the next cast tells it")
    ns.Mode.IsActive = function() return false end
    ns.Fire("MODE_CHANGED", false)
end)

test("a cast whose pole enchant cannot be read leaves the notice to a later cast", function()
    talent(1)
    bag_items, temp_enchant = {}, nil
    local paperDoll, weapon = C_PaperDollInfo, GetWeaponEnchantInfo
    -- an enchant without its ID: not readable
    C_PaperDollInfo, GetWeaponEnchantInfo = {}, function() return true, 0, 0, nil end
    fired = 0
    ns.Mode.IsActive = function() return true end
    ns.Fire("MODE_CHANGED", true)
    cast()
    eq(fired, 0, "not readable")
    C_PaperDollInfo, GetWeaponEnchantInfo = paperDoll, weapon
    cast()
    eq(fired, 1, "readable at the next cast")
    ns.Mode.IsActive = function() return false end
    ns.Fire("MODE_CHANGED", false)
end)

test("no notice without the talent, with its rank unknown, or with the setting off", function()
    bag_items = {}
    talent(0)
    eq(session(), 0, "rank 0")
    ns.Luremaster.private.Forget()
    traits = { configs = {}, nodes = {} }
    known_spells = {}
    fire("PLAYER_ENTERING_WORLD", false, false)
    eq(session(), 0, "nothing known")
    known_spells[1225455] = true
    fire("PLAYER_ENTERING_WORLD", false, false)
    eq(session(), 1, "the spell known, the rank not readable: the talent is known")
    talent(1)
    ns.db.settings.luremasterWarning = false
    eq(session(), 0, "the setting off")
    ns.db.settings.luremasterWarning = true
end)

test("the setting is on by default", function()
    eq(ns.db.settings.luremasterWarning, true, "on")
end)

test("the toast shows it as a warning, also with catch notifications off", function()
    ns.db.settings.toasts = false
    local shown, kind
    local toast = ns.Toast
    ns.Toast = function(text, k) shown, kind = text, k end
    ns.Fire("LURE_WARNING", TEXT)
    ns.Toast = toast
    ns.db.settings.toasts = true
    eq(shown, TEXT, "shown")
    eq(kind, "warning", "red (spec 034)")
end)
