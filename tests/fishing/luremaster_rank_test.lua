-- The Luremaster talent's rank (spec 028, FR-001, FR-002, research P2): from the Legacy professions tree by ID, the
-- talent's spell when the tree is not readable, nothing in a fight; read again at the talent events and at a cast's
-- start while unknown.

local TREE, NODE, SPELL = 1187, 110293, 1225455
player_map_id = 1415
fishing_rank = 300

load_addon()
local Luremaster = ns.Luremaster

local function reset()
    traits = { configs = {}, nodes = {} }
    known_spells = {}
    in_combat = false
end

local function talent(rank)
    traits.configs[TREE] = 4711
    traits.nodes[NODE] = { activeRank = rank }
end

test("the rank comes from the talent tree", function()
    reset()
    talent(1)
    fire("PLAYER_ENTERING_WORLD", false, false)
    local rank, source = Luremaster.Rank()
    eq(rank, 1, "rank 1")
    eq(source, "traits", "from the tree")
    talent(0)
    fire("TRAIT_CONFIG_UPDATED", 4711)
    eq((Luremaster.Rank()), 0, "rank 0 after a change")
end)

test("the spell known without a readable tree: known, rank unknown", function()
    reset()
    known_spells[SPELL] = true
    ns.Luremaster.private.Forget()
    fire("PLAYER_ENTERING_WORLD", false, false)
    local rank, source = Luremaster.Rank()
    eq(rank, nil, "no rank")
    eq(source, "spell", "from the spell")
end)

test("nothing readable: unknown", function()
    reset()
    ns.Luremaster.private.Forget()
    fire("PLAYER_ENTERING_WORLD", false, false)
    local rank, source = Luremaster.Rank()
    eq(rank, nil, "no rank")
    eq(source, "none", "nothing")
end)

test("the tree becomes readable after a login", function()
    reset()
    ns.Luremaster.private.Forget()
    fire("PLAYER_ENTERING_WORLD", true, false)
    eq(select(2, Luremaster.Rank()), "none", "not yet")
    talent(1)
    fire("TRAIT_CONFIG_LIST_UPDATED")
    eq((Luremaster.Rank()), 1, "read when the configs came")
end)

test("the talent's node and tree changes read again; another node's does not", function()
    reset()
    talent(1)
    fire("TRAIT_CONFIG_LIST_UPDATED")
    traits.nodes[NODE] = { activeRank = 2 }
    fire("TRAIT_NODE_CHANGED", 99999)
    eq((Luremaster.Rank()), 1, "another node: no read")
    fire("TRAIT_NODE_CHANGED", NODE)
    eq((Luremaster.Rank()), 2, "the talent's node")
    traits.nodes[NODE] = { activeRank = 1 }
    fire("TRAIT_TREE_CHANGED", 1188)
    eq((Luremaster.Rank()), 2, "another tree: no read")
    fire("TRAIT_TREE_CHANGED", TREE)
    eq((Luremaster.Rank()), 1, "the talent's tree")
end)

test("no read in a fight: the last answer stands", function()
    reset()
    talent(1)
    fire("TRAIT_CONFIG_LIST_UPDATED")
    in_combat = true
    traits.nodes[NODE] = { activeRank = 2 }
    eq(Luremaster.Read(), false, "no read in a fight")
    fire("TRAIT_NODE_CHANGED", NODE)
    eq((Luremaster.Rank()), 1, "the rank before the fight")
    in_combat = false
    fire("PLAYER_REGEN_ENABLED")
    eq((Luremaster.Rank()), 2, "read after the fight")
end)

test("a cast's start reads the rank while it is unknown", function()
    reset()
    ns.Luremaster.private.Forget()
    fire("PLAYER_ENTERING_WORLD", false, false)
    talent(1)
    ns.Fire("FISHING_CAST_START", 7620)
    eq((Luremaster.Rank()), 1, "read at the cast's start")
    ns.Fire("FISHING_CAST_STOP", 7620)
    advance(2)
end)
