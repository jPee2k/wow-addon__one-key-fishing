-- Catch.lua: the items of FISH_CAUGHT carry their item ID, read from the loot link, and Stats and CatchDB count by
-- it, also for an item the client does not know yet (spec 004 FR-017a).

local KNOWN, UNKNOWN = 6303, 88888
unknown_items[UNKNOWN] = true
player_map_id = 1415
fishing_rank = 100

load_addon()
ns.Mode.IsActive = function() return true end

test("a caught item has its item ID, also one the client does not know", function()
    local caught
    ns.On("FISH_CAUGHT", function(items) caught = items end)
    fish_cast({ { KNOWN, 2 }, { UNKNOWN, 1 } })
    eq(#caught, 2, "both items")
    eq(caught[1].itemID, KNOWN, "the known item's ID")
    eq(caught[1].quantity, 2, "its quantity")
    eq(caught[2].itemID, UNKNOWN, "the unknown item's ID, from its link")
end)

test("Stats counts both items by their IDs", function()
    local items = ns.Stats.GetTotal().items
    eq(items[KNOWN], 2, "the known item")
    eq(items[UNKNOWN], 1, "the unknown item")
end)

test("CatchDB records both items in the own cell", function()
    local seen, unknown
    for _, cell in pairs(ns.db.shared.mine) do
        seen = seen or cell.i[KNOWN]
        unknown = unknown or cell.i[UNKNOWN]
    end
    eq(seen and seen[2], 2, "pieces of the known item")
    eq(unknown and unknown[1], 1, "one catch of the unknown item")
    eq(unknown and unknown[2], 1, "one piece of it")
end)

-- Spec 013 research R2: each item carries its quality, from the loot slot, else from the item ID, else nil.
test("a caught item carries the loot slot's quality, else the item's, else none", function()
    local caught
    ns.On("FISH_CAUGHT", function(items) caught = items end)
    item_qualities[KNOWN] = 3
    fish_cast({ { KNOWN, 1, 2 }, { KNOWN, 1 }, { UNKNOWN, 1 } })
    eq(caught[1].quality, 2, "the slot's quality")
    eq(caught[2].quality, 3, "the item's quality when the slot has none")
    eq(caught[3].quality, nil, "an unknown item without a slot quality has none")
end)

-- Spec 028, research P6: each item carries the quantity its loot source gives (GetLootSourceInfo's GUID, quantity
-- pairs, summed), nil when the source gives none.
test("a caught item carries the quantity of its loot source", function()
    local caught
    ns.On("FISH_CAUGHT", function(items) caught = items end)
    fish_cast({ { KNOWN, 2 }, { 13422, 3 }, { 6358, 2 } }, nil, nil, { 1, 3, { 1, 1 } })
    eq(caught[1].sourceQuantity, 1, "a merged slot of 2 from a source of 1")
    eq(caught[1].quantity, 2, "the slot's quantity stays")
    eq(caught[2].sourceQuantity, 3, "a stack by nature")
    eq(caught[3].sourceQuantity, 2, "two pairs summed")
end)

test("without a source quantity the item has none, and nothing else changes", function()
    local caught
    ns.On("FISH_CAUGHT", function(items) caught = items end)
    fish_cast({ { KNOWN, 2 } })
    eq(caught[1].sourceQuantity, nil, "no source quantity")
    eq(caught[1].quantity, 2, "the quantity")
    eq(caught[1].itemID, KNOWN, "the ID")
end)
