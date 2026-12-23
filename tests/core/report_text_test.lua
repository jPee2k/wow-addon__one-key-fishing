-- The text rules of the problem report (Core/Data.lua, specs/041-author-reports research R4): ns.ReportText cleans a
-- context or a message, ns.ReportStackLine keeps a stack line of the addon's own folder. Pure functions.

load_addon()

local Text, Line = ns.ReportText, ns.ReportStackLine
local OWN_PATH = "Interface/AddOns/OneKeyFishing/"

-- Every input of this file, for the idempotence check at the end.
local inputs = {}
local function T(text, max)
    table.insert(inputs, { text, max or 160 })
    return Text(text, max or 160)
end

test("a path of the addon's folder becomes its path inside the folder, in every form the game gives", function()
    eq(T("Interface/AddOns/OneKeyFishing/Catch/Stats.lua:120: attempt to index a nil value (field 'cells')"),
        "Catch/Stats.lua:120: attempt to index a nil value (field 'cells')")
    eq(T("Interface\\AddOns\\OneKeyFishing\\Catch\\Stats.lua:120: attempt to call a nil value"),
        "Catch/Stats.lua:120: attempt to call a nil value")
    eq(T('[string "@Interface/AddOns/OneKeyFishing/Core/Core.lua"]:12: bad argument #1'),
        "Core/Core.lua:12: bad argument #1")
    eq(T("Interface/AddOns/OneKeyFishing/UI/Widgets.lua:535"), "UI/Widgets.lua:535", "a blocked action's lead")
end)

test("a path of another folder, of a folder that begins with the addon's name, or outside any folder is masked",
    function()
        eq(T("Interface/AddOns/SomeOtherAddon/Hook.lua:7: boom"), "?:7: boom")
        eq(T("Interface/AddOns/OneKeyFishingExtra/Core.lua:3: boom"), "?:3: boom", "a name that only begins so")
        eq(T("Interface/AddOns/Blizzard_SharedXML/Mixin.lua:9: boom"), "?:9: boom", "the game's own code")
        eq(T("Interface/FrameXML/ChatFrame.lua:42: boom"), "?:42: boom", "outside an addon folder")
        eq(T("Foo.lua:7: boom"), "?:7: boom", "a bare file")
        eq(T('[string "/run print(1)"]:1: boom'), "?:1: boom", "a chunk that is not a file")
    end)

test("a quoted identifier stays, a quoted value is masked", function()
    eq(T("bad argument #1 to 'SetText' (string expected, got nil)"),
        "bad argument #1 to 'SetText' (string expected, got nil)")
    eq(T('attempt to call field "x.y" (a nil value)'), 'attempt to call field "x.y" (a nil value)')
    eq(T("attempt to call method 'Frame:Hide' (a nil value)"), "attempt to call method 'Frame:Hide' (a nil value)")
    eq(T("whisper to 'Jane Doe' failed"), "whisper to '?' failed", "a name")
    eq(T('said "hello there"'), 'said "?"', "a chat text, its quotes kept")
    eq(T("`" .. ("a"):rep(41) .. "'"), "`?'", "an identifier longer than 40 bytes")
    eq(T("can't find 'Jane Doe' and `x y'"), "can't find '?'", "an apostrophe is not a quote; through the last quote")
    eq(T("you're 'Jane' and it's 'Jane Doe'"), "you're 'Jane' and it's '?'", "apostrophes between letters")
    eq(T("`GetItemInfo' is gone"), "`GetItemInfo' is gone", "the game's own quotes")
end)

test("bytes outside printable ASCII are masked, spaces fold, the text is cut", function()
    eq(T("name \208\154\208\190\209\129\209\130\209\143 here"), "name ?????????? here", "a UTF-8 name")
    eq(T("a\tb\nc"), "a?b?c")
    eq(T("a     b"), "a b")
    local long = T(("x"):rep(300))
    eq(#long, 160)
    eq(#T(("y"):rep(100), 64), 64)
    eq(Text(nil, 160), nil)
    eq(Text(12, 160), nil)
end)

test("a stack line of the addon's own folder gives its place, every other line nothing", function()
    local at = "Interface/AddOns/OneKeyFishing/Core/Core.lua"
    eq(Line(at .. ":201: in function <" .. at .. ":190>"), "Core/Core.lua:201")
    eq(Line("  Interface\\AddOns\\OneKeyFishing\\Catch\\Stats.lua:120: in function 'Record'"), "Catch/Stats.lua:120")
    eq(Line('[string "@Interface/AddOns/OneKeyFishing/UI/Toast.lua"]:33: in function <...>'), "UI/Toast.lua:33")
    eq(Line("[Interface/AddOns/OneKeyFishing/UI/Toast.lua]:33: in function 'Show'"), "UI/Toast.lua:33",
        "the modern client's bracket form")
    eq(Line("[Interface/AddOns/SomeOtherAddon/Hook.lua]:7: in function"), nil, "another addon's, bracketed")
    eq(Line("Catch/Stats.lua:120"), "Catch/Stats.lua:120", "the cleaned form stays")
    eq(Line("Interface/AddOns/Blizzard_Menu/Menu.lua:10: in function"), nil, "the game's")
    eq(Line("Interface/AddOns/SomeOtherAddon/Hook.lua:7: in function"), nil, "another addon's")
    eq(Line("Interface/AddOns/OneKeyFishingExtra/Core.lua:3: in function"), nil, "a name that only begins so")
    eq(Line("[C]: in function 'xpcall'"), nil)
    eq(Line("in combat: yes, last addon menu: x 3 s ago, addon line: "
        .. "Interface/AddOns/OneKeyFishing/UI/Widgets.lua:535"), nil, "a blocked action's state line")
    eq(Line(nil), nil)
end)

test("a value never escapes its quotes: an unclosed quote masks the rest, contractions are no quotes", function()
    eq(T("bad 'Jon Doe'x end"), "bad '?", "a closing quote that looks like a contraction")
    eq(T("x'Jon Doe' end"), "x'?' end", "an opening quote after a letter")
    eq(T("'Jon's boat' sank"), "'?' sank", "a contraction inside a value")
    eq(T("bad `value"), "bad `?")
    eq(T('bad "value'), 'bad "?')
    eq(T("players' data 'Bob Smith'"), "players'?'", "a stray quote does not shift the pairs")
    eq(T("rock'n'roll 'Bob Smith'"), "rock'n'?'")
    eq(T("it'_'v SECRET'x"), "it'?'x", "a pair that touches a word is no pair")
    eq(T("got 'a'x and 'Bob Smith'"), "got '?'", "the second pair touches a word: masked")
    eq(T("unfinished string near ''hi Bob Smith'"), "unfinished string near '?'", "Lua's own message form")
    eq(T("to 'format' (got 'Jane Doe') at 'SetText'"), "to 'format' (got '?'", "a value masks through the last quote")
end)

test("a climb out of the own folder, a network path and a cut inside a quote or a path", function()
    eq(T("Interface/AddOns/OneKeyFishing/../Other/x.lua:3: boom"), "?:3: boom")
    eq(Line("Interface/AddOns/OneKeyFishing/../Other/x.lua:3: in function"), nil)
    eq(T("\\\\server\\Users\\Bob Smith\\Interface\\AddOns\\OneKeyFishing\\Core\\Core.lua:3: x"), "?:3: x")
    eq(T("x 'abcdef' y", 6), "x '?", "a cut inside a quote")
    eq(T("Interface/AddOns/OneKeyFishing/Media/x.tga", 25), "?", "a cut inside a path")
end)

test("a chunk with quotes, a drive path and any file of another addon's folder are masked whole", function()
    eq(T('[string "print("Jon Doe")"]:1: oops'), "?:1: oops")
    eq(T('[string "@' .. OWN_PATH .. 'Core/Core.lua"]:3: x [string "a"]:1: y'), "Core/Core.lua:3: x ?:1: y")
    eq(T("C:/Users/John Doe/Games/WoW/Interface/AddOns/Other/x.lua:7: boom"), "?:7: boom")
    eq(T("D:\\Users\\Jane\\x.lua:3: boom"), "?:3: boom")
    eq(T("Interface/AddOns/OtherAddon/media/a.tga not found"), "?")
    eq(T("Interface/AddOns/Some Addon/Core.lua:3: boom"), "?:3: boom", "a folder name with spaces")
    eq(T("Interface/AddOns/OneKeyFishing/UI/a.lua and Interface/AddOns/Other/b.tga"), "UI/a.lua and ?",
        "the own folder's rest searched again")
    eq(T("Interface/AddOns/OneKeyFishing/Media/a.tga"), "Interface/AddOns/OneKeyFishing/Media/a.tga",
        "the own folder's other files stay")
end)

test("the work per text is linear: thousands of unclosed quotes and apostrophes", function()
    local started = os.clock()
    for _ = 1, 20 do
        Text(("`"):rep(4096), 160)
        Text(("a'b "):rep(1024), 160)
        Text(("'x"):rep(2048), 160)
        Text(("a"):rep(4096), 160) -- one long run of path characters
        Text(("a/"):rep(2048) .. ".lua", 160)
        Text(('[string "'):rep(455), 160)
        Text(("AddOns/"):rep(585), 160)
        Text(("x.lua"):rep(819), 160)
    end
    assert(os.clock() - started < 2, "took " .. (os.clock() - started) .. " s")
end)

test("the cleaning is idempotent", function()
    for _, input in ipairs(inputs) do
        local once = Text(input[1], input[2])
        eq(Text(once, input[2]), once, input[1])
    end
end)
