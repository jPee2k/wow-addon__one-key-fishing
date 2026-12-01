-- Fishing/Gear.lua and a death (specs/033-weapons-interrupted US1, contracts/weapons-key.md G3-G5): the game refuses
-- an equip while the character is dead or a ghost (spike of 2026-11-30: UI_ERROR_MESSAGE 174, no answer), so the
-- restore asks nothing then and keeps every record; the revival (PLAYER_UNGHOST, or PLAYER_ALIVE with the character
-- alive) runs it, in a fight at the fight's end. Fishing mode stays off in this file. The tests run in order and share
-- one login.

load_addon()

local function SwapEntries()
    local count = 0
    for _ in pairs(ns.charDB.gearSwap or {}) do
        count = count + 1
    end
    return count
end

local function Restoring()
    for _, entry in pairs(ns.charDB.gearSwap or {}) do
        if entry.restoring then
            return true
        end
    end
    return false
end

-- Gear owed in three slots, the character dead, the restore asked: nothing goes to the game.
local function OweWhileDead()
    player_dead, player_ghost = false, false
    owe_gear()
    equip_calls = {}
    player_dead = true
    ns.Gear.Restore()
end

test("dead: the restore asks nothing and keeps the three records", function()
    OweWhileDead()
    eq(#equip_calls, 0, "no equip call while dead")
    eq(SwapEntries(), 3, "every record kept")
    eq(Restoring(), false, "no slot marked as restoring")
    eq(ns.Gear.DescribeWait(), "revival", "the report: waits for the revival")
end)

test("the release (a ghost at PLAYER_ALIVE) still asks nothing", function()
    player_dead, player_ghost = false, true
    fire("PLAYER_ALIVE")
    eq(#equip_calls, 0, "no equip call as a ghost")
    ns.Gear.RestoreWeapons()
    eq(#equip_calls, 0, "the weapons' restore asks nothing either")
    eq(SwapEntries(), 3, "every record kept")
end)

test("the revival at the corpse (PLAYER_UNGHOST) restores every owed slot once", function()
    player_ghost = false
    fire("PLAYER_UNGHOST")
    local slots = equipped_slots()
    eq(slots[16], 1, "main hand")
    eq(slots[17], 1, "off hand")
    eq(slots[1], 1, "head")
    eq(#equip_calls, 3, "no other equip call")
    eq(ns.Gear.DescribeWait(), nil, "nothing waits any more")
    fire("PLAYER_UNGHOST")
    eq(#equip_calls, 3, "a second revival event asks nothing again")
end)

test("a revival in a fight waits for the fight's end", function()
    OweWhileDead()
    player_dead = false
    in_combat = true
    fire("PLAYER_UNGHOST")
    eq(#equip_calls, 0, "no equip call in the lockdown")
    eq(ns.Gear.DescribeWait(), "the fight's end", "the report: waits for the fight's end")
    in_combat = false
    fire("PLAYER_REGEN_ENABLED")
    eq(#equip_calls, 3, "the three slots after the fight")
end)

test("a resurrection before the release (PLAYER_ALIVE, alive) restores", function()
    OweWhileDead()
    player_dead = false
    fire("PLAYER_ALIVE")
    eq(#equip_calls, 3, "the three slots")
end)

test("a revival with nothing owed asks nothing", function()
    ns.charDB.gearSwap = nil
    equip_calls = {}
    player_dead = true
    ns.Gear.Restore()
    player_dead = false
    fire("PLAYER_UNGHOST")
    eq(#equip_calls, 0, "no equip call")
    eq(ns.Gear.DescribeWait(), nil, "nothing waits")
end)

test("a /reload while dead with gear owed: nothing until the revival", function()
    player_dead, player_ghost = false, false
    owe_gear()
    equip_calls = {}
    player_ghost = true
    enter_world(false, true)
    advance(1)
    eq(#equip_calls, 0, "no equip call as a ghost after the reload")
    player_ghost = false
    fire("PLAYER_UNGHOST")
    eq(#equip_calls, 3, "the three slots at the revival")
end)

test("a restore waiting for the cast's end, then a death: nothing at the cast's end, all at the revival", function()
    player_dead, player_ghost = false, false
    owe_gear()
    equip_calls = {}
    channel_info = { "Fishing", "", 0, GetTime() * 1000, GetTime() * 1000 + 30000, false, false, 7620 }
    ns.Gear.Restore()
    eq(ns.Gear.DescribeWait(), "the cast's end", "the report: waits for the cast's end")
    player_dead = true
    channel_info = nil
    fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, 7620)
    advance(0.3)
    eq(#equip_calls, 0, "no equip call while dead")
    player_dead = false
    fire("PLAYER_UNGHOST")
    eq(#equip_calls, 3, "the three slots at the revival")
end)

test("Feign Death is not death: the restore goes on as usual", function()
    player_dead, player_ghost = false, false
    owe_gear()
    equip_calls = {}
    player_dead, player_feign = true, true -- the game may read a feigning hunter as dead
    ns.Gear.Restore()
    eq(#equip_calls, 3, "the three slots asked")
    eq(ns.Gear.DescribeWait(), nil, "nothing waits for a revival")
    player_dead, player_feign = false, false
end)

test("a revival event before the state turns alive is looked at once more a second later", function()
    OweWhileDead()
    fire("PLAYER_ALIVE") -- still dead when the event comes
    eq(#equip_calls, 0, "nothing while dead")
    player_dead = false
    advance(1)
    eq(#equip_calls, 3, "the three slots a second later")
end)

test("a revival with fishing mode on again clears the wait without a restore", function()
    OweWhileDead()
    player_dead = false
    enter_fishing_mode()
    fire("PLAYER_UNGHOST")
    eq(#equip_calls, 0, "the mode owns the gear")
    eq(ns.Gear.DescribeWait(), nil, "no stale wait in the report")
    ns.Mode.Exit()
end)

test("a death after a restore the fight refused: the revival owns it, no stale wait for a fight's end", function()
    player_dead, player_ghost = false, false
    owe_gear()
    equip_calls = {}
    in_combat = true
    ns.Gear.Restore() -- refused in the lockdown: waits for the fight's end
    eq(ns.Gear.DescribeWait(), "the fight's end", "waits for the fight's end")
    player_dead = true
    in_combat = false
    fire("PLAYER_REGEN_ENABLED") -- the death ends the fight
    eq(#equip_calls, 0, "nothing while dead")
    player_dead = false
    enter_fishing_mode() -- back in fishing mode before the revival event
    fire("PLAYER_UNGHOST")
    eq(ns.Gear.DescribeWait(), nil, "no stale wait left")
    ns.Mode.Exit()
end)

test("a restore asked just before the death is tried again at the revival", function()
    player_dead, player_ghost = false, false
    owe_gear()
    equip_calls = {}
    ns.Gear.Restore() -- asked while alive; the game refuses the answer at the death that follows
    eq(#equip_calls, 3, "the three slots asked")
    advance(6) -- no answer comes
    player_dead = true
    fire("PLAYER_DEAD")
    eq(ns.Gear.DescribeWait(), "revival", "the revival owes it")
    player_dead = false
    equip_calls = {}
    fire("PLAYER_UNGHOST")
    eq(#equip_calls, 3, "asked again at the revival")
end)

test("a revival whose alive state comes a few seconds late is still caught", function()
    OweWhileDead()
    fire("PLAYER_ALIVE")
    advance(2)
    eq(#equip_calls, 0, "still dead after two looks")
    player_dead = false
    advance(1)
    eq(#equip_calls, 3, "the three slots once alive")
end)

test("gear owed for another reason (no restore under way) is not retried by every death", function()
    player_dead, player_ghost = false, false
    owe_gear() -- records, nothing asked, nothing waiting
    equip_calls = {}
    player_dead = true
    fire("PLAYER_DEAD")
    player_dead = false
    fire("PLAYER_UNGHOST")
    eq(#equip_calls, 0, "nothing asked at the revival")
    ns.charDB.gearSwap = nil
end)

test("a cast's wait whose end never came is settled by the revival's full restore", function()
    player_dead, player_ghost = false, false
    owe_gear()
    equip_calls = {}
    channel_info = { "Fishing", "", 0, GetTime() * 1000, GetTime() * 1000 + 30000, false, false, 7620 }
    ns.Gear.Restore() -- waits for the cast's end
    channel_info = nil -- the channel ends without a CHANNEL_STOP reaching Gear
    player_dead = true
    fire("PLAYER_DEAD")
    player_dead = false
    fire("PLAYER_UNGHOST")
    eq(#equip_calls, 3, "the three slots at the revival")
    eq(ns.Gear.DescribeWait(), nil, "no stale wait for the cast's end")
end)
