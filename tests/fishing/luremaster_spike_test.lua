-- The spike's 667 catches replayed (spec 028 SC-001 to SC-005, research section 6 of
-- docs/research/luremaster-research.md):
-- every catch of tests/fishing/luremaster_spike_data.lua goes through the stubs (the rank, the lure, the Hut) into
-- the sort, the statistics and the catch database, one cell per map and session. The base equals the catches without
-- a lure; the base plus the talent part gives back the real amounts; no later slot lands on the wrong side.

local TREE, NODE, HUT, RACK = 1187, 110293, 1280342, 1280341
local data = assert(loadfile(ADDON_DIR .. "/../tests/fishing/luremaster_spike_data.lua"))()

fishing_rank = 300
player_map_id = 1450
player_map_position = { 0.05, 0.05 }
load_addon()
ns.IsFishingPoleEquipped = function() return true end

-- A group: one map, one session, a lure or none, the camp mask (the sim of research section 6 grouped the same way).
local function GroupKey(entry)
    return ("%d %s %s %d"):format(entry.map, entry.session, entry.lure and "lure" or "nolure", entry.camp)
end

-- The truth for SC-004: an item that came as a first slot on that map is the water's.
local water = {}
for _, entry in ipairs(data) do
    water[entry.map] = water[entry.map] or {}
    water[entry.map][entry.slots[1][1]] = true
end

local groups, order, positions = {}, {}, 0
local current -- the group of the catch being replayed
local wrong = {}
ns.On("FISH_CAUGHT", function(items, castID)
    -- Runs after the addon's handlers: the sort they used is the one asked here (one answer per cast).
    local sorted = ns.Luremaster.Sort(items, castID)
    local entry = current.entry
    for i = 2, #items do
        local side = sorted.camp[i] and "camp" or (sorted.talent[i] and "talent" or "none")
        local truth = (entry.lure and water[entry.map][items[i].itemID]) and "talent" or "camp"
        if side ~= truth then
            table.insert(wrong, ("%s slot %d item %d: %s, truth %s"):format(current.key, i, items[i].itemID, side,
                truth))
        end
    end
end)

for _, entry in ipairs(data) do
    local key = GroupKey(entry)
    local group = groups[key]
    if not group then
        positions = positions + 1
        group = { key = key, catches = 0, pieces = 0, map = entry.map,
            position = { 0.05 + 0.1 * (positions % 9), 0.05 + 0.1 * math.floor(positions / 9) },
            bonusBefore = nil, bonus = 0 }
        groups[key] = group
        table.insert(order, key)
    end
    current = { key = key, entry = entry }
    player_map_id = entry.map
    player_map_position = group.position
    traits = { configs = { [TREE] = 4711 }, nodes = { [NODE] = { activeRank = entry.rank or 0 } } }
    fire("TRAIT_CONFIG_LIST_UPDATED")
    temp_enchant = entry.lure and { enchantID = entry.lure } or nil
    auras = {}
    if entry.camp % 2 == 1 then
        auras[RACK] = { expirationTime = GetTime() + 3600, duration = 3600 }
    end
    if entry.camp >= 2 then
        auras[HUT] = { expirationTime = GetTime() + 3600, duration = 3600 }
    end
    fire("UNIT_AURA", "player")
    local items, quantities = {}, {}
    for i, slot in ipairs(entry.slots) do
        items[i] = { slot[1], slot[2] }
        quantities[i] = slot[3]
        group.pieces = group.pieces + slot[2]
    end
    group.catches = group.catches + 1
    local before = ns.Stats.GetTotal().bonusCatches or 0
    fish_cast(items, 10, nil, quantities)
    group.bonus = group.bonus + ((ns.Stats.GetTotal().bonusCatches or 0) - before)
end
temp_enchant, auras = nil, {}

-- The cell of a group in the own lifetime counts.
local function CellOf(group)
    local found
    for cellKey, cell in pairs(ns.db.shared.mine) do
        if cellKey:find("^" .. group.map .. ":") and cell.c == group.catches then
            local x, y = group.position[1], group.position[2]
            local want = math.floor(x * 10) * 10 + math.floor(y * 10)
            if tonumber(cellKey:match(":(%d+)$")) == want then
                found = cell
            end
        end
    end
    if not found then
        local seen = {}
        for cellKey, cell in pairs(ns.db.shared.mine) do
            seen[#seen + 1] = cellKey .. "=" .. cell.c
        end
        error("the cell of " .. group.key .. " (" .. group.catches .. " catches): " .. table.concat(seen, " "))
    end
    return found
end

local function Numbers(key)
    local group = assert(groups[key], "group " .. key)
    local cell = CellOf(group)
    local base, extra = 0, 0
    for _, entry in pairs(cell.i) do
        base = base + entry[2]
    end
    local part = cell.l and cell.l["1"]
    for _, entry in pairs(part and part.i or {}) do
        extra = extra + entry[2]
    end
    return {
        real = group.pieces / group.catches,
        base = base / cell.c,
        withTalent = base / cell.c + (part and part.c > 0 and extra / part.c or 0),
        part = part, cell = cell, group = group,
    }
end

local function near(actual, expected, tolerance, label)
    assert(math.abs(actual - expected) <= tolerance,
        ("%s: expected %.3f within %.3f, got %.3f"):format(label, expected, tolerance, actual))
end

test("the replay holds 667 catches", function()
    local total = 0
    for _, group in pairs(groups) do
        total = total + group.catches
    end
    eq(total, 667, "catches")
    eq(groups["1450 B lure 0"].catches, 99, "Moonglade B with a lure")
end)

test("SC-001: the base of a lure session without a camp equals the catches without a lure", function()
    near(Numbers("1450 A nolure 0").base, 1.000, 0.0005, "Moonglade A")
    near(Numbers("1450 B lure 0").base, 1.000, 0.0005, "Moonglade B with Bright Baubles")
    near(Numbers("1450 B lure 0").real, 1.283, 0.001, "Moonglade B as caught")
    near(Numbers("1450 D lure 2").base, 1.161, 0.001, "Moonglade D: the Hut's extras stay")
end)

test("SC-002: the base plus the talent part gives back the real amounts", function()
    for _, key in ipairs(order) do
        local numbers = Numbers(key)
        if numbers.part and numbers.part.c == numbers.cell.c then
            near(numbers.withTalent, numbers.real, 0.01, key)
        end
    end
    near(Numbers("1450 D lure 2").withTalent, 1.404, 0.01, "Moonglade D")
    near(Numbers("1446 D lure 2").withTalent, 1.394, 0.01, "Tanaris D")
    near(Numbers("1446 E lure 2").withTalent, 1.250, 0.01, "Tanaris E")
end)

test("SC-004: no later slot under a lure and the Hut on the wrong side", function()
    eq(#wrong, 0, table.concat(wrong, "; "))
end)

test("SC-005: stacks by nature keep their full quantity in the base", function()
    -- Stonescale Eel (13422) came as stacks of 1 to 3 at Tanaris, each with the same quantity from its source.
    local caught = {}
    for _, entry in ipairs(data) do
        for _, slot in ipairs(entry.slots) do
            if slot[1] == 13422 then
                local key = GroupKey(entry)
                caught[key] = caught[key] or { 0, 0 }
                caught[key][1] = caught[key][1] + 1
                caught[key][2] = caught[key][2] + slot[2]
            end
        end
    end
    local seen = 0
    for key, real in pairs(caught) do
        local eel = Numbers(key).cell.i[13422]
        eq(eel and eel[2], real[2], key .. ": every piece of the eel in the base")
        eq(eel and eel[1], real[1], key .. ": its catches")
        seen = seen + 1
    end
    assert(seen >= 3, "the eel in three Tanaris sessions")
end)

test("SC-003: the camp bonus catches are the catches with a camp item", function()
    eq(groups["1450 C nolure 2"].bonus, 17, "Moonglade, the Hut without a lure (the statistics window showed 17)")
    eq(groups["1450 D lure 2"].bonus, 25, "Moonglade, the Hut and Bright Baubles (44 before spec 028)")
    eq(groups["1446 D lure 2"].bonus, 0, "Tanaris, the Hut and Camper's Lure (6 before)")
    eq(groups["1446 E lure 2"].bonus, 0, "Tanaris, the Hut and Bright Baubles (2 before)")
end)
