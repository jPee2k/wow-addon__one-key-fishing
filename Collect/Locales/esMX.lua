-- Latin American Spanish texts of collection mode (specs/045-collection-mode). Keys are the English texts of enUS.lua.
local _, ns = ...

ns.Collect.Translate("esMX", function(L)
    -- Mode.lua
    L["%d h %02d min"] = "%d h %02d min"
    L["Off."] = "Desactivado."
    L["On, %s left. New records: %d, reminders: %d."] = "Activado, quedan %s. Registros nuevos: %d, avisos: %d."
    L["Collection mode: %s"] = "Modo de recopilación: %s"
    L["Collection mode is on for %s."] = "El modo de recopilación está activado durante %s."
    L["Collection mode has ended: its time is over. New records: %d, reminders: %d."] =
        "El modo de recopilación terminó: se acabó el tiempo. Registros nuevos: %d, avisos: %d."
    L["Collection mode is off. New records: %d, reminders: %d."] =
        "El modo de recopilación está desactivado. Registros nuevos: %d, avisos: %d."
    L["Collection mode has ended: sharing was turned off. New records: %d, reminders: %d."] =
        "El modo de recopilación terminó: se desactivó el intercambio. Registros nuevos: %d, avisos: %d."
    L["Turn on the shared database first."] = "Activa primero la base de datos de capturas compartida."

    -- Reminder.lua
    L["You have been away for a while: the game logs you out in about 5 minutes. Move your character to stay."] =
        "Llevas un rato ausente: el juego te desconectará en unos 5 minutos. Mueve a tu personaje para quedarte."
    L["You have been away for a while: the game may log you out soon. Move your character to stay."] =
        "Llevas un rato ausente: puede que el juego te desconecte pronto. Mueve a tu personaje para quedarte."
    L["The game is logging you out for inactivity. Press Cancel in its window to stay."] =
        "El juego te está desconectando por inactividad. Presiona Cancelar en su ventana para quedarte."
    L["This is a test of the reminder."] = "Esto es una prueba del aviso."
    L["The test rings in 10 seconds: put the game in the background."] =
        "La prueba sonará en 10 segundos: pon el juego en segundo plano."
    L["Turn on collection mode first."] = "Activa primero el modo de recopilación."

    -- Page.lua
    L["Collection mode"] = "Modo de recopilación"
    L["Asks other players for their catch records more often than usual and sends only your own."] =
        "Pide a otros jugadores sus registros de capturas con más frecuencia de lo normal y solo envía los tuyos."
    L["Meant for preparing the bundled database."] = "Pensado para preparar la base de datos incluida."
    L["While it is on, the addon reminds you before the game logs you out for inactivity."] =
        "Mientras está activado, el addon te avisa antes de que el juego te desconecte por inactividad."
    L["Collect catch records"] = "Recopilar registros de capturas"
    L["Length: %s"] = "Duración: %s"
    L["-30 min"] = "-30 min"
    L["+30 min"] = "+30 min"
    L["Start collecting (%s)"] = "Empezar a recopilar (%s)"
    L["Stop collecting (%s left)"] = "Dejar de recopilar (quedan %s)"
end)
