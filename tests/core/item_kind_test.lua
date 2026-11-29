-- The kind of an item in layer 0 (spec 028, research P7): the list by ID, then the client's class numbers, else
-- "other"; the catalog's kind is the same answer.

load_addon()

test("listed items take their kind from the list", function()
    eq(ns.ItemKind(13758), "fish", "Raw Redgill")
    eq(ns.ItemKind(13882), "trophies", "42 Pound Redgill")
    eq(ns.ItemKind(6645), "containers", "Bloated Mud Snapper")
    eq(ns.ItemKind(6149), "potions", "Greater Mana Potion")
    eq(ns.ItemKind(2772), "reagents", "Iron Ore")
    eq(ns.ItemKind(288206), "other", "Recipe: Draught of Water Walking")
end)

test("an unlisted item takes the kind of its class", function()
    item_classes[900001] = { 7, 8 }
    item_classes[900002] = { 7, 5 }
    item_classes[900003] = { 0, 1 }
    item_classes[900004] = { 12, 0 }
    item_classes[900005] = { 2, 4 }
    eq(ns.ItemKind(900001), "fish", "Trade Goods / Cooking")
    eq(ns.ItemKind(900002), "reagents", "other Trade Goods")
    eq(ns.ItemKind(900003), "potions", "Consumable")
    eq(ns.ItemKind(900004), "quest", "Questitem")
    eq(ns.ItemKind(900005), "other", "a weapon")
end)

test("an item the client does not know is other", function()
    known_items = { [13758] = true }
    eq(ns.ItemKind(900006), "other", "unknown")
    eq(ns.ItemKind(13758), "fish", "a listed item still has its kind")
    known_items = nil
end)

test("the catalog's kind is the same answer", function()
    item_classes[900007] = { 7, 8 }
    for _, itemID in ipairs({ 13758, 13882, 6645, 6149, 2772, 288206, 900007, 900008 }) do
        eq(ns.Catalog.ItemKind(itemID), ns.ItemKind(itemID), "item " .. itemID)
    end
end)
