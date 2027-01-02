-- Collection mode in every language (specs/045-collection-mode, FR-017, SC-007). `npm run check` holds the lists of
-- keys together; this proves what the game shows.

local CODES = { "enUS", "deDE", "esES", "esMX", "frFR", "ukUA", "koKR", "ptBR", "zhTW", "zhCN" }
local MARKS = "%%%d*[a-zA-Z%%]"

local function Marks(text)
    local marks = {}
    for mark in text:gmatch(MARKS) do
        table.insert(marks, mark)
    end
    return table.concat(marks, " ")
end

-- The English keys of the mode, from a load of its enUS.lua alone.
local keys = {}
assert(loadfile(ADDON_DIR .. "/../Collect/Locales/enUS.lua"))("OneKeyFishing", {
    translations = {}, L = setmetatable({}, { __newindex = function(_, key, value)
        eq(value, true, key)
        table.insert(keys, key)
    end }),
})

test("each translation has every text, with the marks of the English one in their order", function()
    assert(#keys >= 20, #keys)
    for _, code in ipairs(CODES) do
        if code ~= "enUS" then
            local texts = {}
            assert(loadfile(ADDON_DIR .. "/../Collect/Locales/" .. code .. ".lua"))("OneKeyFishing", {
                Collect = { Translate = function(registered, fill)
                    eq(registered, code)
                    fill(texts)
                end },
            })
            for _, key in ipairs(keys) do
                local text = texts[key]
                assert(type(text) == "string" and text ~= "", code .. ": " .. key)
                eq(Marks(text), Marks(key), code .. ": " .. key)
            end
        end
    end
end)

for _, code in ipairs(CODES) do
    test(code .. ": the page, the menu and the chat lines, beside the addon's own texts", function()
        forget_addon()
        chat = {}
        login_with({ shareNotice = true, settings = { shareDB = true, language = code } }, nil, true, false, true)
        local L = ns.L
        eq(ns.language, code)
        eq(table.concat(ns.earlyLookups, " | "), "", "looked up while the files load")
        if code ~= "enUS" then
            local _, addonTexts = load_translation(code)
            eq(L["Settings"], addonTexts["Settings"], "the addon's own texts are there")
        end
        for _, key in ipairs(keys) do
            -- Two languages write "%d h %02d min" and the length buttons as English does.
            if code == "enUS" or #key > 20 then
                eq(L[key] == key, code == "enUS", key)
            end
        end
        local page = assert(settings_pages[L["Collection mode"]], "the page's name")
        page:Show()
        for _, key in ipairs({ "Collection mode", "Collect catch records", "-30 min", "Off." }) do
            assert(find_frame(L[key], page), key)
        end
        OneKeyFishing_OnAddonCompartmentClick(nil, "RightButton")
        eq(menu_entries[#menu_entries].text, L["Start collecting (%s)"]:format(L["%d h %02d min"]:format(2, 0)))
        ns.Collect.Start(60)
        assert(chat_contains(L["Collection mode is on for %s."]:format(L["%d h %02d min"]:format(1, 0))))
        fire("PLAYER_CAMPING")
        assert(chat_contains(L["The game is logging you out for inactivity. Press Cancel in its window to stay."]))
        ns.Collect.Stop()
        assert(chat_contains(L["Collection mode is off. New records: %d, reminders: %d."]:format(0, 1)))
    end)
end
