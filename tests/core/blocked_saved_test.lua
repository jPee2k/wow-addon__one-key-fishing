-- The error log at the load (Core.lua, specs/031-tech-debt-batch FR-010): a blocked action recorded before the saved
-- variables load takes the newer stack into the saved entry of the same version, as a later block does through
-- ns.RecordEntry; a Lua error keeps the first stack it was seen with. Its own file: it loads the addon again.

load_addon()

local function Entry(context, message, stack, count)
    return { context = context, message = message, stack = stack, version = ns.version, first = 1, last = 2,
        count = count }
end

-- The log of the first load stands for the entries recorded before this load (as tests/core/errors_load_test.lua):
-- the blocked actions through ns.RecordEntry, as the addon records them, a Lua error as RecordError writes it. The
-- rule lives in RecordEntry (review of spec 031): any context it records keeps the newest stack, also one of code
-- loaded after the addon (OTHER_BLOCK).
local memory = ns.GetErrors()
wipe(memory)
ns.RecordEntry("ADDON_ACTION_FORBIDDEN", "SetRaidTarget()", "in combat: yes\nnew stack")
ns.RecordEntry("INTERFACE_ACTION_BLOCKED", "UI/Fake.lua:3", "in combat: yes\nnew block stack")
ns.RecordEntry("ADDON_ACTION_BLOCKED", "CastSpell()", "in combat: no\nnew blocked stack")
ns.RecordEntry("OTHER_BLOCK", "Other()", "in combat: yes\nnew other stack")
table.insert(memory, Entry("SomeHandler", "boom", "second stack", 1))
-- A Lua error of the event handler itself runs under the event's name (ns.Safe): it is not a recorded block.
table.insert(memory, Entry("ADDON_ACTION_BLOCKED", "Core.lua:1: oops", "second error stack", 1))
OneKeyFishingDB = { schema = 1, errors = {
    Entry("ADDON_ACTION_FORBIDDEN", "SetRaidTarget()", "in combat: no\nold stack", 2),
    Entry("INTERFACE_ACTION_BLOCKED", "UI/Fake.lua:3", "in combat: no\nold block stack", 1),
    Entry("ADDON_ACTION_BLOCKED", "CastSpell()", "in combat: no\nold blocked stack", 1),
    Entry("OTHER_BLOCK", "Other()", "in combat: no\nold other stack", 1),
    Entry("SomeHandler", "boom", "first stack", 4),
    Entry("ADDON_ACTION_BLOCKED", "Core.lua:1: oops", "first error stack", 1),
} }
fire("ADDON_LOADED", "OneKeyFishing")

local function Find(context)
    for _, entry in ipairs(ns.GetErrors()) do
        if entry.context == context then
            return entry
        end
    end
end

test("a blocked action before the load takes the newer stack and state into the saved entry", function()
    local forbidden = assert(Find("ADDON_ACTION_FORBIDDEN"), "the entry")
    eq(forbidden.count, 3, "the counts are added")
    eq(forbidden.stack, "in combat: yes\nnew stack", "the newer state and stack")
    eq(assert(Find("INTERFACE_ACTION_BLOCKED")).stack, "in combat: yes\nnew block stack", "the game's message")
    eq(assert(Find("ADDON_ACTION_BLOCKED")).stack, "in combat: no\nnew blocked stack", "a blocked call")
    eq(assert(Find("OTHER_BLOCK")).stack, "in combat: yes\nnew other stack", "any context ns.RecordEntry records")
end)

test("a Lua error before the load keeps the first stack it was seen with", function()
    local errorEntry = assert(Find("SomeHandler"), "the entry")
    eq(errorEntry.count, 5, "the counts are added")
    eq(errorEntry.stack, "first stack", "the first stack")
    local handlerError
    for _, entry in ipairs(ns.GetErrors()) do
        if entry.message == "Core.lua:1: oops" then
            handlerError = entry
        end
    end
    eq(assert(handlerError, "the handler's error").stack, "first error stack",
        "also an error under a context a block was recorded with (review of spec 031)")
end)
