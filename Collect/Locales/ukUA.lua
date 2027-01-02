-- Ukrainian texts of collection mode (specs/045-collection-mode). Keys are the English texts of enUS.lua.
local _, ns = ...

ns.Collect.Translate("ukUA", function(L)
    -- Mode.lua
    L["%d h %02d min"] = "%d год %02d хв"
    L["Off."] = "Вимкнено."
    L["On, %s left. New records: %d, reminders: %d."] = "Увімкнено, залишилося %s. Нових записів: %d, нагадувань: %d."
    L["Collection mode: %s"] = "Режим збору: %s"
    L["Collection mode is on for %s."] = "Режим збору увімкнено на %s."
    L["Collection mode has ended: its time is over. New records: %d, reminders: %d."] =
        "Режим збору завершено: час вийшов. Нових записів: %d, нагадувань: %d."
    L["Collection mode is off. New records: %d, reminders: %d."] =
        "Режим збору вимкнено. Нових записів: %d, нагадувань: %d."
    L["Collection mode has ended: sharing was turned off. New records: %d, reminders: %d."] =
        "Режим збору завершено: обмін вимкнено. Нових записів: %d, нагадувань: %d."
    L["Turn on the shared database first."] = "Спершу увімкніть спільну базу уловів."

    -- Reminder.lua
    L["You have been away for a while: the game logs you out in about 5 minutes. Move your character to stay."] =
        "Вас довго немає: приблизно за 5 хвилин гра виведе вас зі світу. Щоб залишитися, зруште персонажа з місця."
    L["You have been away for a while: the game may log you out soon. Move your character to stay."] =
        "Вас довго немає: гра може невдовзі вивести вас зі світу. Щоб залишитися, зруште персонажа з місця."
    L["The game is logging you out for inactivity. Press Cancel in its window to stay."] =
        "Гра виводить вас зі світу через бездіяльність. Щоб залишитися, натисніть «Скасувати» в її вікні."
    L["This is a test of the reminder."] = "Це перевірка нагадування."
    L["The test rings in 10 seconds: put the game in the background."] =
        "Перевірка пролунає за 10 секунд: згорніть гру або перейдіть до іншого вікна."
    L["Turn on collection mode first."] = "Спершу увімкніть режим збору."

    -- Page.lua
    L["Collection mode"] = "Режим збору"
    L["Asks other players for their catch records more often than usual and sends only your own."] =
        "Просить в інших гравців записи про улов частіше, ніж зазвичай, а надсилає лише ваші."
    L["Meant for preparing the bundled database."] = "Призначено для підготовки вбудованої бази даних."
    L["While it is on, the addon reminds you before the game logs you out for inactivity."] =
        "Поки він увімкнений, аддон попередить вас, перш ніж гра виведе вас зі світу через бездіяльність."
    L["Collect catch records"] = "Збирати записи про улов"
    L["Length: %s"] = "Тривалість: %s"
    L["-30 min"] = "-30 хв"
    L["+30 min"] = "+30 хв"
    L["Start collecting (%s)"] = "Почати збір (%s)"
    L["Stop collecting (%s left)"] = "Зупинити збір (залишилося %s)"
end)
