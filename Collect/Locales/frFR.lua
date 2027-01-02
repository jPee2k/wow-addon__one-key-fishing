-- French texts of collection mode (specs/045-collection-mode). Keys are the English texts of enUS.lua.
local _, ns = ...

ns.Collect.Translate("frFR", function(L)
    -- Mode.lua
    L["%d h %02d min"] = "%d h %02d min"
    L["Off."] = "Désactivé."
    L["On, %s left. New records: %d, reminders: %d."] =
        "Activé, encore %s. Nouveaux enregistrements : %d, rappels : %d."
    L["Collection mode: %s"] = "Mode collecte : %s"
    L["Collection mode is on for %s."] = "Le mode collecte est activé pour %s."
    L["Collection mode has ended: its time is over. New records: %d, reminders: %d."] =
        "Le mode collecte est terminé : le temps est écoulé. Nouveaux enregistrements : %d, rappels : %d."
    L["Collection mode is off. New records: %d, reminders: %d."] =
        "Le mode collecte est désactivé. Nouveaux enregistrements : %d, rappels : %d."
    L["Collection mode has ended: sharing was turned off. New records: %d, reminders: %d."] =
        "Le mode collecte est terminé : le partage a été désactivé. Nouveaux enregistrements : %d, rappels : %d."
    L["Turn on the shared database first."] = "Activez d'abord la base de données de prises partagée."

    -- Reminder.lua
    L["You have been away for a while: the game logs you out in about 5 minutes. Move your character to stay."] =
        "Vous êtes absent depuis un moment : le jeu vous déconnecte dans environ 5 minutes. Déplacez votre " ..
        "personnage pour rester."
    L["You have been away for a while: the game may log you out soon. Move your character to stay."] =
        "Vous êtes absent depuis un moment : le jeu risque de vous déconnecter bientôt. Déplacez votre " ..
        "personnage pour rester."
    L["The game is logging you out for inactivity. Press Cancel in its window to stay."] =
        "Le jeu vous déconnecte pour inactivité. Cliquez sur Annuler dans sa fenêtre pour rester."
    L["This is a test of the reminder."] = "Ceci est un test du rappel."
    L["The test rings in 10 seconds: put the game in the background."] =
        "Le test sonne dans 10 secondes : mettez le jeu en arrière-plan."
    L["Turn on collection mode first."] = "Activez d'abord le mode collecte."

    -- Page.lua
    L["Collection mode"] = "Mode collecte"
    L["Asks other players for their catch records more often than usual and sends only your own."] =
        "Demande aux autres joueurs leurs enregistrements de prises plus souvent que d'habitude et n'envoie " ..
        "que les vôtres."
    L["Meant for preparing the bundled database."] = "Prévu pour préparer la base de données fournie."
    L["While it is on, the addon reminds you before the game logs you out for inactivity."] =
        "Tant qu'il est activé, l'addon vous prévient avant que le jeu ne vous déconnecte pour inactivité."
    L["Collect catch records"] = "Collecter les enregistrements de prises"
    L["Length: %s"] = "Durée : %s"
    L["-30 min"] = "-30 min"
    L["+30 min"] = "+30 min"
    L["Start collecting (%s)"] = "Démarrer la collecte (%s)"
    L["Stop collecting (%s left)"] = "Arrêter la collecte (encore %s)"
end)
