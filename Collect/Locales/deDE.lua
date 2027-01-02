-- German texts of collection mode (specs/045-collection-mode). Keys are the English texts of enUS.lua.
local _, ns = ...

ns.Collect.Translate("deDE", function(L)
    -- Mode.lua
    L["%d h %02d min"] = "%d Std. %02d Min."
    L["Off."] = "Aus."
    L["On, %s left. New records: %d, reminders: %d."] = "An (noch %s). Neue Einträge: %d, Erinnerungen: %d."
    L["Collection mode: %s"] = "Sammelmodus: %s"
    L["Collection mode is on for %s."] = "Der Sammelmodus ist für %s eingeschaltet."
    L["Collection mode has ended: its time is over. New records: %d, reminders: %d."] =
        "Der Sammelmodus ist beendet: Die Zeit ist abgelaufen. Neue Einträge: %d, Erinnerungen: %d."
    L["Collection mode is off. New records: %d, reminders: %d."] =
        "Der Sammelmodus ist aus. Neue Einträge: %d, Erinnerungen: %d."
    L["Collection mode has ended: sharing was turned off. New records: %d, reminders: %d."] =
        "Der Sammelmodus ist beendet: Der Austausch wurde ausgeschaltet. Neue Einträge: %d, Erinnerungen: %d."
    L["Turn on the shared database first."] = "Schalte zuerst die gemeinsame Fangdatenbank ein."

    -- Reminder.lua
    L["You have been away for a while: the game logs you out in about 5 minutes. Move your character to stay."] =
        "Du bist schon länger abwesend: Das Spiel loggt dich in etwa 5 Minuten aus. Bewege deinen Charakter, " ..
        "um zu bleiben."
    L["You have been away for a while: the game may log you out soon. Move your character to stay."] =
        "Du bist schon länger abwesend: Das Spiel loggt dich vielleicht bald aus. Bewege deinen Charakter, " ..
        "um zu bleiben."
    L["The game is logging you out for inactivity. Press Cancel in its window to stay."] =
        "Das Spiel loggt dich wegen Inaktivität aus. Klicke in seinem Fenster auf Abbrechen, um zu bleiben."
    L["This is a test of the reminder."] = "Das ist ein Test der Erinnerung."
    L["The test rings in 10 seconds: put the game in the background."] =
        "Der Test ertönt in 10 Sekunden: Bring das Spiel in den Hintergrund."
    L["Turn on collection mode first."] = "Schalte zuerst den Sammelmodus ein."

    -- Page.lua
    L["Collection mode"] = "Sammelmodus"
    L["Asks other players for their catch records more often than usual and sends only your own."] =
        "Fragt andere Spieler öfter als sonst nach ihren Fangeinträgen und sendet nur deine eigenen."
    L["Meant for preparing the bundled database."] = "Gedacht für die Vorbereitung der mitgelieferten Datenbank."
    L["While it is on, the addon reminds you before the game logs you out for inactivity."] =
        "Solange er an ist, erinnert dich das Addon, bevor das Spiel dich wegen Inaktivität ausloggt."
    L["Collect catch records"] = "Fangeinträge sammeln"
    L["Length: %s"] = "Dauer: %s"
    L["-30 min"] = "-30 Min."
    L["+30 min"] = "+30 Min."
    L["Start collecting (%s)"] = "Sammeln starten (%s)"
    L["Stop collecting (%s left)"] = "Sammeln beenden (noch %s)"
end)
