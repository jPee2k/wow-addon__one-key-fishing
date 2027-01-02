-- Brazilian Portuguese texts of collection mode (specs/045-collection-mode). Keys are the English texts of enUS.lua.
local _, ns = ...

ns.Collect.Translate("ptBR", function(L)
    -- Mode.lua
    L["%d h %02d min"] = "%d h %02d min"
    L["Off."] = "Desativado."
    L["On, %s left. New records: %d, reminders: %d."] = "Ativado, restam %s. Registros novos: %d, lembretes: %d."
    L["Collection mode: %s"] = "Modo de coleta: %s"
    L["Collection mode is on for %s."] = "O modo de coleta está ativado por %s."
    L["Collection mode has ended: its time is over. New records: %d, reminders: %d."] =
        "O modo de coleta terminou: o tempo acabou. Registros novos: %d, lembretes: %d."
    L["Collection mode is off. New records: %d, reminders: %d."] =
        "O modo de coleta está desativado. Registros novos: %d, lembretes: %d."
    L["Collection mode has ended: sharing was turned off. New records: %d, reminders: %d."] =
        "O modo de coleta terminou: o compartilhamento foi desativado. Registros novos: %d, lembretes: %d."
    L["Turn on the shared database first."] = "Ative primeiro o banco de dados de capturas compartilhado."

    -- Reminder.lua
    L["You have been away for a while: the game logs you out in about 5 minutes. Move your character to stay."] =
        "Você está ausente há algum tempo: o jogo vai desconectar você em cerca de 5 minutos. Mova seu " ..
        "personagem para ficar."
    L["You have been away for a while: the game may log you out soon. Move your character to stay."] =
        "Você está ausente há algum tempo: o jogo pode desconectar você em breve. Mova seu personagem para ficar."
    L["The game is logging you out for inactivity. Press Cancel in its window to stay."] =
        "O jogo está desconectando você por inatividade. Clique em Cancelar na janela dele para ficar."
    L["This is a test of the reminder."] = "Este é um teste do lembrete."
    L["The test rings in 10 seconds: put the game in the background."] =
        "O teste toca em 10 segundos: deixe o jogo em segundo plano."
    L["Turn on collection mode first."] = "Ative primeiro o modo de coleta."

    -- Page.lua
    L["Collection mode"] = "Modo de coleta"
    L["Asks other players for their catch records more often than usual and sends only your own."] =
        "Pede aos outros jogadores os registros de capturas com mais frequência que o normal e envia só os seus."
    L["Meant for preparing the bundled database."] = "Feito para preparar o banco de dados incluído."
    L["While it is on, the addon reminds you before the game logs you out for inactivity."] =
        "Enquanto está ativado, o addon avisa você antes que o jogo o desconecte por inatividade."
    L["Collect catch records"] = "Coletar registros de capturas"
    L["Length: %s"] = "Duração: %s"
    L["-30 min"] = "-30 min"
    L["+30 min"] = "+30 min"
    L["Start collecting (%s)"] = "Iniciar coleta (%s)"
    L["Stop collecting (%s left)"] = "Parar coleta (restam %s)"
end)
