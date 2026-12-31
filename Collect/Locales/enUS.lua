-- Collection mode (specs/045-collection-mode, docs/architecture/collect.md): an optional part no package holds. Only
-- `npm run install-addon` with OKF_COLLECT=1 adds these files, after every file of the addon.
-- This file: the module's table, its English texts (the key is the text, as in the addon's own Locales/enUS.lua) and
-- the helper of its translations. A text the addon already has is not repeated here.
local _, ns = ...
local L = ns.L

ns.Collect = {}

-- Adds the mode's texts to the addon's translation `code`: the addon's fill runs first, then this one. The addon runs
-- the fill of the language in use once, in its ADDON_LOADED, after every file has loaded.
function ns.Collect.Translate(code, fill)
    local translation = ns.translations[code]
    local addonFill = translation.fill
    translation.fill = function(texts)
        addonFill(texts)
        fill(texts)
    end
end

-- Mode.lua
L["%d h %02d min"] = true
L["Off."] = true
L["On, %s left. New records: %d, reminders: %d."] = true
L["Collection mode: %s"] = true
L["Collection mode is on for %s."] = true
L["Collection mode has ended: its time is over. New records: %d, reminders: %d."] = true
L["Collection mode is off. New records: %d, reminders: %d."] = true
L["Collection mode has ended: sharing was turned off. New records: %d, reminders: %d."] = true
L["Turn on the shared database first."] = true

-- Reminder.lua
L["You have been away for a while: the game logs you out in about 5 minutes. Move your character to stay."] = true
L["You have been away for a while: the game may log you out soon. Move your character to stay."] = true
L["The game is logging you out for inactivity. Press Cancel in its window to stay."] = true
L["This is a test of the reminder."] = true
L["The test rings in 10 seconds: put the game in the background."] = true
L["Turn on collection mode first."] = true

-- Page.lua
L["Collection mode"] = true
L["Asks other players for their catch records more often than usual and sends only your own."] = true
L["Meant for preparing the bundled database."] = true
L["While it is on, the addon reminds you before the game logs you out for inactivity."] = true
L["Collect catch records"] = true
L["Length: %s"] = true
L["-30 min"] = true
L["+30 min"] = true
L["Start collecting (%s)"] = true
L["Stop collecting (%s left)"] = true
