-- French translation. Keys are the English texts of Locales/enUS.lua.
local _, ns = ...

ns.AddTranslation("frFR", "Français", function(L)
    -- Core.lua
    L["Fishing action (cast / hook)"] = "Action de pêche (lancer / ferrer)"
    L["Toggle fishing mode"] = "Activer/désactiver le mode pêche"
    L["Your saved data comes from a newer version of OneKeyFishing. Update the addon to avoid problems."] =
        "Vos données sauvegardées viennent d'une version plus récente de OneKeyFishing. " ..
        "Mettez l'addon à jour pour éviter les problèmes."
    L["Your game client has no translation, so the addon is in English. Others, such as %s, are in /okf config."] =
        "Il n'y a pas de traduction pour votre client de jeu, l'addon est donc en anglais. " ..
        "D'autres langues, comme %s, sont dans /okf config."

    -- Gear.lua
    L["Fishing pole set."] = "Canne à pêche choisie."
    L["This item cannot be used as fishing gear."] = "Cet objet ne peut pas servir d'équipement de pêche."
    L["Already in the list."] = "Déjà dans la liste."
    L["Added."] = "Ajouté."
    L["Fishing pole: automatic (best in bags)."] = "Canne à pêche : automatique (la meilleure de vos sacs)."
    L["Removed from fishing gear."] = "Retiré de l'équipement de pêche."
    L["No fishing pole found in your bags."] = "Aucune canne à pêche dans vos sacs."
    L["Not in your bags: %s"] = "Absents de vos sacs : %s"
    L["Not in your bags."] = "Cet objet n'est pas dans vos sacs."
    L["No free bag space to take off %s."] = "Pas de place libre dans les sacs pour retirer %s."
    L["Fishing mode needs a free bag slot for %s."] = "Le mode pêche a besoin d'une place libre dans les sacs pour %s."
    L["an item"] = "un objet"

    -- Bags.lua
    L["Cannot apply %s, skipping it until fishing mode is turned on again."] =
        "Impossible d'appliquer %s, il est ignoré jusqu'à la prochaine activation du mode pêche."
    L["Not enough bag space to loot %s. It will be opened again when you free a bag slot."] =
        "Pas assez de place dans les sacs pour ramasser le contenu de %s. " ..
        "Il sera rouvert dès qu'un emplacement se libère."
    L["Cannot open %s, skipping it for this session."] = "Impossible d'ouvrir %s, il est ignoré pour cette session."

    -- Action.lua
    L["You have not learned Fishing."] = "Vous n'avez pas appris la Pêche."
    L["No key is bound to 'Fishing action'. Bind one in Options -> Keybindings -> OneKeyFishing."] =
        "Aucune touche n'est assignée à « Action de pêche ». " ..
        "Assignez-en une dans Options -> Raccourcis -> OneKeyFishing."

    -- Mode.lua
    L["Cannot enter fishing mode in combat."] = "Impossible d'activer le mode pêche en combat."
    L["Cannot enter fishing mode while dead."] = "Impossible d'activer le mode pêche quand vous êtes mort."
    L["Fishing mode %s."] = "Mode pêche %s."
    L["ON"] = "ACTIVÉ"
    L["OFF"] = "DÉSACTIVÉ"
    L["Restored game settings from an unfinished fishing session."] =
        "Paramètres du jeu restaurés après une session de pêche inachevée."
    L["Fishing mode is off. Press your 'Toggle fishing mode' key first."] =
        "Le mode pêche est désactivé. Appuyez d'abord sur votre touche « Activer/désactiver le mode pêche »."
    L["The fishing key is paused in combat."] = "La touche de pêche est en pause pendant le combat."
    L["Leaving fishing mode after combat."] = "Sortie du mode pêche après le combat."
    L["Press %s to take your weapons back."] = "Appuyez sur %s pour reprendre vos armes."

    -- Auction.lua
    L["Scanning %d/%d"] = "Analyse %d/%d"
    L["Scan fish prices"] = "Analyser les prix"
    L["Auction scan finished: %d of %d price(s) found."] =
        "Analyse de l'hôtel des ventes terminée : %d prix trouvé(s) sur %d."
    L["Open the auction house first."] = "Ouvrez d'abord l'hôtel des ventes."
    L["Nothing to scan yet: catch some fish first."] =
        "Rien à analyser pour l'instant : pêchez d'abord quelques poissons."
    L["Scanning auction prices of %d item(s)..."] = "Analyse des prix de %d objet(s) à l'hôtel des ventes..."
    L["Auction scan stopped: %d of %d price(s) found."] =
        "Analyse de l'hôtel des ventes interrompue : %d prix trouvé(s) sur %d."
    L["Auction scan stopped: the auction house does not answer (%d of %d price(s) found). Log out and back in."] =
        "Analyse de l'hôtel des ventes interrompue : il ne répond pas (%d prix trouvé(s) sur %d). " ..
        "Déconnectez-vous puis reconnectez-vous."
    L["The auction house does not answer. Log out and back in to bring it back."] =
        "L'hôtel des ventes ne répond pas. Déconnectez-vous puis reconnectez-vous pour le rétablir."
    L["Auction house not answering"] = "L'hôtel des ventes ne répond pas"

    -- Skill.lua
    L["Apprentice"] = "Apprenti"
    L["Journeyman"] = "Compagnon"
    L["Expert"] = "Expert"
    L["Artisan"] = "Artisan"
    L["Any fishing trainer teaches it (capitals and towns; the minimap can track trainers)."] =
        "N'importe quel maître de pêche l'enseigne (capitales et villes ; la minicarte peut suivre les maîtres)."
    L["Buy the book \"%s\" from %s in %s, %s."] = "Achetez le livre « %s » à %s (%s, %s)."
    L["Do the quest \"%s\" from %s at %s, %s."] = "Faites la quête « %s » de %s (%s, %s)."
    L["%s Fishing needs character level %d."] = "Le rang %s de Pêche requiert le niveau %d."
    L["Map pin"] = "Repère sur la carte"
    L["Fishing skill capped (%d/%d): learn %s Fishing to go on."] =
        "Pêche au maximum (%d/%d) : apprenez le rang %s de Pêche pour progresser."
    L["You can learn %s Fishing now."] = "Vous pouvez apprendre le rang %s de Pêche."
    L["Next rank: %s Fishing, from skill %d."] = "Rang suivant : %s de Pêche, dès la compétence %d."
    L["Next rank: %s Fishing, from skill %d and character level %d."] =
        "Rang suivant : %s de Pêche, dès la compétence %d et le niveau %d."
    L["Next rank: %s Fishing, from character level %d."] = "Rang suivant : %s de Pêche, dès le niveau %d."
    L["Next rank: %s Fishing, ready to learn."] = "Rang suivant : %s de Pêche, à apprendre maintenant."

    -- UI/CopyWindow.lua
    L["Click the text, then Ctrl+A and Ctrl+C to copy."] = "Cliquez sur le texte, puis Ctrl+A et Ctrl+C pour copier."

    -- UI/Indicator.lua
    L["Cast"] = "Lancer"
    L["Hook!"] = "Ferrer !"
    L["Apply lure"] = "Appâter"
    L["Open"] = "Ouvrir"
    L["No bobber"] = "Pas de bouchon"
    L["Paused in combat"] = "En pause en combat"
    L["Drag to move. Lock it in the settings."] = "Faites glisser pour déplacer. Verrouillez-le dans les options."

    -- UI/Toast.lua
    L["Caught: %s"] = "Prise : %s"
    L["Nothing caught"] = "Rien de pêché"

    -- Core/MapPin.lua and its toasts in UI/Toast.lua
    L["The game did not accept the map pin."] = "Le jeu n'a pas accepté le repère sur la carte."
    L["Map pin: %s. Open the world map to see it."] = "Repère sur la carte : %s. Ouvrez la carte du monde pour le voir."
    L["Replace your map pin with this place?"] = "Remplacer votre repère sur la carte par ce lieu ?"
    L["Replace"] = "Remplacer"

    -- UI/StatsFrame.lua
    L["Pin"] = "Repère"
    L["Time fishing"] = "Temps de pêche"
    L["Time casting"] = "Temps de lancer"
    L["Casts"] = "Lancers"
    L["Cut short"] = "Interrompus"
    L["Catches"] = "Prises"
    L["Catches per hour"] = "Prises par heure"
    L["Value"] = "Valeur"
    L["Gold per hour"] = "Or par heure"
    L["OneKeyFishing - Statistics"] = "OneKeyFishing - Statistiques"
    L["Session"] = "Session"
    L["This zone"] = "Cette zone"
    L["All time"] = "Total"
    L["Best catches (all time)"] = "Meilleures prises (total)"
    L["Best catches (this session)"] = "Meilleures prises (cette session)"
    L["Quality"] = "Qualité"
    L["Rarity"] = "Rareté"
    L["Nothing caught this session yet."] = "Rien pêché pendant cette session pour l'instant."
    L["Pieces caught: %d"] = "Pièces pêchées : %d"
    L["Value when caught: %s"] = "Valeur à la prise : %s"
    L["Per piece: %s"] = "Par pièce : %s"
    L["Fold to the session"] = "Réduire à la session"
    L["Unfold the window"] = "Déplier la fenêtre"
    L["%dk"] = "%dk"
    L["Zones (all time)"] = "Zones (total)"
    L["Reset session"] = "Réinitialiser la session"
    L["Reset the fishing statistics of this session?"] = "Réinitialiser les statistiques de pêche de cette session ?"
    L["Reset all"] = "Tout réinitialiser"
    L["Delete ALL fishing statistics of this character?"] =
        "Supprimer TOUTES les statistiques de pêche de ce personnage ?"
    L["Scan auction prices"] = "Analyser les prix de l'HV"
    L["Fishing skill: %d/%d %s%s"] = "Compétence de Pêche : %d/%d %s%s"
    L["(+%d this session)"] = "(+%d cette session)"
    L["Fishing is not learned."] = "La Pêche n'est pas apprise."
    L["Values: higher of vendor and auction price (scanned %s)"] =
        "Valeurs : le plus élevé du prix marchand et du prix de l'HV (analysé %s)"
    L["%dm"] = "%d min"
    L["%dh %02dm"] = "%d h %02d"
    L["Values: vendor price (scan the auction house for market prices)"] =
        "Valeurs : prix marchand (analysez l'hôtel des ventes pour les prix du marché)"
    L["%d catches, %s"] = "%d prises, %s"
    L["1 catch, %s"] = "1 prise, %s"
    L["No catches yet."] = "Aucune prise pour l'instant."
    L["Time"] = "Temps"
    L["Results"] = "Résultats"
    L["Money"] = "Argent"
    L["Refresh"] = "Actualiser"
    L["Time in fishing mode. Paused while AFK if that option is on."] =
        "Temps passé en mode pêche. En pause en cas d'absence (ABS) si cette option est activée."
    L["Time with the bobber in the water."] = "Temps passé avec le bouchon dans l'eau."
    L["Fishing casts made in fishing mode."] = "Lancers de pêche effectués en mode pêche."
    L["Casts that brought loot."] = "Lancers qui ont rapporté du butin."
    L["Casts the game ended without loot: no fish hooked, or the line ran out. Not those you cut short."] =
        "Lancers que le jeu a terminés sans butin : aucun poisson ferré, ou la ligne laissée jusqu'au bout. " ..
        "Ceux que vous arrêtez vous-même comptent dans Interrompus."
    L["Casts you ended before the game did: a recast, a step, another spell."] =
        "Lancers que vous avez arrêtés avant le jeu : un nouveau lancer, un pas, un autre sort."
    L["Catches per hour of fishing time. Updated with every cast and with Refresh."] =
        "Prises par heure de pêche. Mis à jour à chaque lancer et avec Actualiser."
    L["Items caught, at the higher of vendor and auction price; with few lots listed, the vendor price."] =
        "Objets pêchés, au plus élevé du prix marchand et du prix à l'hôtel des ventes ; avec peu de lots, le prix " ..
        "marchand."
    L["Each catch keeps the price of the moment it was caught."] =
        "Chaque prise garde le prix du moment où elle a été pêchée."
    L["Waiting for a fresh auction price (up to 7 days): %d"] =
        "En attente d'un prix récent à l'hôtel des ventes (jusqu'à 7 jours) : %d"
    L["Value per hour of fishing time. Updated with every cast and with Refresh."] =
        "Valeur par heure de pêche. Mise à jour à chaque lancer et avec Actualiser."

    -- UI/CatchHere.lua and the tabs of UI/StatsFrame.lua
    L["Statistics"] = "Statistiques"
    L["What can be caught here"] = "Ce qu'on pêche ici"
    L["Skill: Up to %d"] = "Compétence : Jusqu'à %d"
    L["Skill: All"] = "Compétence : Toutes"
    L["Up to %d"] = "Jusqu'à %d"
    L["Up to %d (yours)"] = "Jusqu'à %d (la vôtre)"
    L["All (%d+)"] = "Toutes (%d+)"
    L["All (%d+) (yours)"] = "Toutes (%d+) (la vôtre)"
    L["Catches with skill up to %d."] = "Prises avec une compétence jusqu'à %d."
    L["Catches with any skill."] = "Prises avec toute compétence."
    L["Misses only with skill %s."] = "Lancers sans prise seulement avec la compétence %s."
    L["Nothing caught: little data"] = "Rien de pêché : peu de données"
    L["Source: %s"] = "Source : %s"
    L["All"] = "Tout"
    L["Only mine"] = "Les miennes"
    L["%d catches"] = "%d prises"
    L["1 catch"] = "1 prise"
    L["Nothing caught: %s"] = "Rien de pêché : %s"
    L["Numbers for the whole map: few catches at this spot."] =
        "Chiffres de toute la carte : trop peu de prises à cet endroit."
    L["Little data"] = "Peu de données"
    L["Nothing has been caught here yet."] = "Rien n'a encore été pêché ici."
    L["and %d more"] = "et %d de plus"
    L["No bundled data in this version: only your own catches are shown."] =
        "Aucune donnée incluse dans cette version : seules vos propres prises sont affichées."
    L["No bundled data in this version."] = "Aucune donnée incluse dans cette version."
    L["The game does not show this place on the map."] = "Le jeu n'affiche pas cet endroit sur la carte."
    L["Item"] = "Objet"
    L["Chance"] = "Chance"
    L["Per catch"] = "Par prise"
    L["Price"] = "Prix"


    -- Prices (the few-lots mark in both tabs)
    L["few lots"] = "peu de lots"
    L["Auction price (OneKeyFishing): %s (few lots)"] = "Prix à l'hôtel des ventes (OneKeyFishing) : %s (peu de lots)"
    L["Auction price (OneKeyFishing): %s"] = "Prix à l'hôtel des ventes (OneKeyFishing) : %s"

    -- Debug.lua
    L["OneKeyFishing - debug report"] = "OneKeyFishing - rapport de débogage"

    -- UI/Settings.lua
    L["Auto loot while fishing"] = "Butin automatique pendant la pêche"
    L["Show the interact icon over the bobber"] = "Afficher l'icône d'interaction au-dessus du bouchon"
    L["Leave fishing mode when attacked"] = "Quitter le mode pêche en cas d'attaque"
    L["Equip fishing pole and fishing gear"] = "Équiper la canne à pêche et l'équipement de pêche"
    L["Apply lures automatically"] = "Appliquer les appâts automatiquement"
    L["Open clams and fished containers"] = "Ouvrir les palourdes et les coffres pêchés"
    L["Show the action indicator and cast timer"] = "Afficher l'indicateur d'action et le minuteur de lancer"
    L["Lock the indicator position"] = "Verrouiller la position de l'indicateur"
    L["Show catch notifications"] = "Afficher les notifications de prise"
    L["Show session fishing time under the indicator"] = "Afficher le temps de pêche de la session sous l'indicateur"
    L["Open the compact statistics with fishing mode"] = "Ouvrir les statistiques compactes avec le mode pêche"
    L["Pause the fishing timer while AFK"] = "Mettre en pause le temps de pêche en cas d'absence (ABS)"
    L["Remind me about the next Fishing rank"] = "Me rappeler le rang de Pêche suivant"
    L["Use auction prices for catch value"] = "Utiliser les prix de l'HV pour la valeur des prises"
    L["Zoom the camera while fishing"] = "Zoomer la caméra pendant la pêche"
    L["Show the minimap button"] = "Afficher le bouton de la minicarte"
    L["not bound"] = "non assignée"
    L["Keys"] = "Touches"
    L["Change them in Options -> Keybindings -> OneKeyFishing."] =
        "Modifiez-les dans Options -> Raccourcis -> OneKeyFishing."
    L["WoW names punctuation keys (' ; [ , .) by keyboard language: bind them in both slots, once per language."] =
        "WoW nomme les touches de ponctuation (' ; [ , .) selon la langue du clavier : " ..
        "assignez-les dans les deux emplacements, une fois par langue."
    L["Features"] = "Fonctions"
    L["Auto loot, bobber icon and gear changes apply the next time you enter fishing mode."] =
        "Le butin automatique, l'icône du bouchon et les changements d'équipement " ..
        "s'appliquent à la prochaine activation du mode pêche."
    L["Camera distance while fishing:"] = "Distance de la caméra pendant la pêche :"
    L["Actions"] = "Actions"
    L["Debug report"] = "Rapport de débogage"
    L["Open statistics"] = "Ouvrir les statistiques"
    L["Reset indicator position"] = "Réinitialiser la position de l'indicateur"
    L["Fishing action: %s      Toggle fishing mode: %s"] = "Action de pêche : %s      Mode pêche : %s"
    L["Remove"] = "Retirer"
    L["Fishing gear"] = "Équipement de pêche"
    L["Fishing pole"] = "Canne à pêche"
    L["Use the best pole automatically"] = "Utiliser automatiquement la meilleure canne"
    L["Add an item"] = "Ajouter un objet"
    L["Your items"] = "Vos objets"
    L["Add all"] = "Tout ajouter"
    L["Lure hat"] = "Chapeau à appât"
    L["Slot taken by %s"] = "Emplacement pris par %s"
    L["No fishing gear in your bags."] = "Aucun équipement de pêche dans vos sacs."
    L["Add an item from Your items above, or Alt+Click it in your bags when this window is closed."] =
        "Ajoutez un objet depuis « Vos objets » ci-dessus, ou faites Alt+Clic dessus dans vos sacs quand cette " ..
        "fenêtre est fermée."
    L["Alt+Click it again to remove it. You can also type an item's name."] =
        "Refaites Alt+Clic pour le retirer. Vous pouvez aussi saisir le nom d'un objet."
    L["Add an item from Your items above, or type its name. Remove it with Remove in the list."] =
        "Ajoutez un objet depuis « Vos objets » ci-dessus, ou saisissez son nom. Retirez-le avec « Retirer » dans " ..
        "la liste."
    L["Alt+Click items to add or remove fishing gear"] =
        "Alt+Clic sur des objets pour ajouter ou retirer de l'équipement de pêche"
    L["Item not found. Check the name, or Alt+Click the item in your bags."] =
        "Objet introuvable. Vérifiez le nom ou faites Alt+Clic sur l'objet dans vos sacs."
    L["Item not found. Check the name."] = "Objet introuvable. Vérifiez le nom."
    L["Add"] = "Ajouter"
    L["Added %d item(s)."] = "%d objet(s) ajouté(s)."
    L["No new items with a fishing bonus found."] = "Aucun nouvel objet avec un bonus de pêche trouvé."
    L["Extra fishing gear"] = "Équipement de pêche supplémentaire"
    L["No items yet."] = "Aucun objet pour l'instant."
    L["Chosen: %s (+%d)"] = "Choisie : %s (+%d)"
    L["Automatic, best in your bags: %s (+%d)"] = "Automatique, la meilleure de vos sacs : %s (+%d)"
    L["Automatic: no fishing pole in your bags."] = "Automatique : aucune canne à pêche dans vos sacs."
    L["Settings cannot be opened in combat."] = "Les options ne peuvent pas être ouvertes en combat."
    L["Settings panel is not available in this client."] = "Le panneau des options n'est pas disponible sur ce client."
    L["Language:"] = "Langue :"
    L["Interface language"] = "Langue de l'interface"
    L["Game client language"] = "Langue du client de jeu"
    L["Korean and Chinese may show as squares on a game client in another language."] =
        "Le coréen et le chinois peuvent s'afficher sous forme de carrés sur un client de jeu dans une autre langue."
    L["Pick English to get a readable interface back."] = "Choisissez English pour retrouver une interface lisible."
    L["The language changes after reloading the interface."] = "La langue change après le rechargement de l'interface."
    L["Reload now"] = "Recharger"
    L["Later"] = "Plus tard"
    L["Yes"] = "Oui"
    L["No"] = "Non"
    L["Cancel"] = "Annuler"

    -- UI/ItemHooks.lua
    L["OneKeyFishing: fishing gear (Alt+Click to remove)"] =
        "OneKeyFishing : équipement de pêche (Alt+Clic pour retirer)"
    L["OneKeyFishing: fishing gear"] = "OneKeyFishing : équipement de pêche"
    L["OneKeyFishing: Alt+Click to add to fishing gear"] =
        "OneKeyFishing : Alt+Clic pour ajouter à l'équipement de pêche"

    -- UI/Minimap.lua
    L["Pin: next Fishing rank"] = "Repère : rang de Pêche suivant"
    L["Leave fishing mode"] = "Quitter le mode pêche"
    L["Enter fishing mode"] = "Entrer en mode pêche"
    L["Settings"] = "Options"
    L["Fishing mode: %s"] = "Mode pêche : %s"
    L["Fishing skill: %d/%d %s"] = "Compétence de Pêche : %d/%d %s"
    L["Session: %d catches, %s"] = "Session : %d prises, %s"
    L["Session: 1 catch, %s"] = "Session : 1 prise, %s"
    L["Fishing key:"] = "Touche de pêche :"
    L["Toggle mode key:"] = "Touche du mode :"
    L["How to use: press the toggle key, then the fishing key to cast,"] =
        "Utilisation : appuyez sur la touche du mode, puis sur la touche de pêche pour lancer,"
    L["and the same key again when the bobber splashes."] =
        "et de nouveau sur la même touche quand le bouchon plonge."
    L["Alt+Click items in your bags to add fishing gear."] =
        "Alt+Clic sur des objets de vos sacs pour ajouter de l'équipement de pêche."
    L["Left-click: toggle fishing mode"] = "Clic gauche : activer/désactiver le mode pêche"
    L["Shift+Left-click: statistics"] = "Maj+Clic gauche : statistiques"
    L["Right-click: menu"] = "Clic droit : menu"
    L["Drag: move this button"] = "Glisser : déplacer ce bouton"

    -- Share.lua
    L["OneKeyFishing now shares your catches under a random ID with your guild, group and friends who use it."] =
        "OneKeyFishing partage désormais vos prises sous un identifiant aléatoire avec votre guilde, votre groupe " ..
        "et vos amis qui l'utilisent."
    L["No character names are sent, but the players you exchange with can tell which ID is yours."] =
        "Aucun nom de personnage n'est envoyé, mais les joueurs avec qui vous échangez peuvent savoir quel " ..
        "identifiant est le vôtre."
    L["Turn it off in Options -> AddOns -> OneKeyFishing -> Shared database."] =
        "Désactivez-le dans Options -> AddOns -> OneKeyFishing -> Base de données partagée."
    L["Got it"] = "Compris"
    L["Shared database"] = "Base de données partagée"
    L["Shared catch database is off"] = "La base de données de prises partagée est désactivée"
    L["Waiting for you to read the notice"] = "En attente : lisez d'abord l'avis"
    L["Exchange unavailable: the game refuses addon messages"] =
        "Échange indisponible : le jeu refuse les messages d'addon"
    L["Exchange paused: in combat"] = "Échange en pause : en combat"
    L["Exchange paused: in an instance"] = "Échange en pause : dans une instance"
    L["Exchange paused: loading screen"] = "Échange en pause : écran de chargement"
    L["Exchange paused: the game restricts addon messages here"] =
        "Échange en pause : le jeu restreint ici les messages d'addon"
    L["Exchange paused: the game asked to slow down"] = "Échange en pause : le jeu demande de ralentir"
    L["Nobody to exchange with right now"] = "Personne avec qui échanger pour le moment"
    L["Exchange: %d players, %s ago"] = "Échange : %d joueurs, il y a %s"
    L["Exchange: 1 player, %s ago"] = "Échange : 1 joueur, il y a %s"
    L["Exchange: waiting for the first exchange"] = "Échange : en attente du premier échange"
    L["Bundled data: version %d, %d places"] = "Données fournies : version %d, %d lieux"
    L["Records held: %d, %d places"] = "Contributions conservées : %d, %d lieux"
    L["Players heard in the last hour: guild %d, group %d, friends %d, Battle.net %d"] =
        "Joueurs entendus dans la dernière heure : guilde %d, groupe %d, amis %d, Battle.net %d"
    L["Players exchanged with in the last hour: %d"] = "Joueurs avec un échange dans la dernière heure : %d"
    L["Last exchange: %s ago"] = "Dernier échange : il y a %s"
    L["Last exchange: none yet"] = "Dernier échange : aucun pour l'instant"
    L["Traffic in the last hour: %d KB"] = "Trafic de la dernière heure : %d Ko"

    -- UI/Settings.lua: the Shared database page
    L["Use the shared catch database"] = "Utiliser la base de données de prises partagée"
    L["Your catches (items, counts, map cells, the average spot you fish from) are shared under a random ID."] =
        "Vos prises (objets, nombres, cases de carte, l'endroit moyen d'où vous pêchez) sont partagées sous un " ..
        "identifiant aléatoire."
    L["They go to addon users in your guild, group and friends list. No names or gear."] =
        "Elles vont aux utilisateurs de l'addon de votre guilde, groupe et liste d'amis. Ni noms, ni équipement."
    L["The players you exchange with can tell which ID is yours."] =
        "Les joueurs avec qui vous échangez peuvent savoir quel identifiant est le vôtre."
    L["Turned off: nothing is sent or received, and other players' data is not counted."] =
        "Désactivé : rien n'est envoyé ni reçu, et les données des autres joueurs ne sont pas comptées."

    -- UI/CatchHere.lua: other players' catches
    L["%d catches from %d players"] = "%d prises de %d joueurs"

    -- UI/CatchHere.lua: items the game client does not know yet (part 3)
    L["Unknown item"] = "Objet inconnu"
    L["The game has not shown this item yet."] = "Le jeu n'a pas encore montré cet objet."
    L["Reported by %d players on this map"] = "Signalé par %d joueurs sur cette carte"
    L["In the bundled data"] = "Dans les données fournies"
    L["Item ID: %d"] = "ID de l'objet : %d"

    -- Channel.lua: the hidden public channel (part 3)
    L["OneKeyFishing left its hidden channel to free a chat channel slot. Try joining again."] =
        "OneKeyFishing a quitté son canal caché pour libérer une place de canal de discussion. Réessayez."

    -- UI/Settings.lua: the public channel (part 3)
    L["Use the public channel"] = "Utiliser le canal public"
    L["With the public channel on, they also go to every other addon user, through a hidden chat channel."] =
        "Avec le canal public activé, elles vont aussi à tous les autres utilisateurs de l'addon, par un canal de " ..
        "discussion caché."
    L["Anyone who joins that channel by its name can see which characters in it use the addon."] =
        "Quiconque rejoint ce canal par son nom peut voir quels personnages y utilisent l'addon."

    -- Share.lua: the public channel (part 3)
    L["OneKeyFishing now shares your catches under a random ID with other players who use it."] =
        "OneKeyFishing partage désormais vos prises sous un identifiant aléatoire avec les autres joueurs qui " ..
        "l'utilisent."
    L["It reaches your guild, group and friends, and anyone else through a hidden chat channel."] =
        "Cela atteint votre guilde, votre groupe et vos amis, et n'importe qui d'autre par un canal de discussion " ..
        "caché."
    L["Public channel: in use"] = "Canal public : en service"
    L["Public channel: in use (fallback channel %d)"] = "Canal public : en service (canal de secours %d)"
    L["Public channel: off"] = "Canal public : désactivé"
    L["Public channel: no free chat channel slot"] = "Canal public : aucune place de canal de discussion libre"
    L["Public channel: locked or refused by the game"] = "Canal public : verrouillé ou refusé par le jeu"
    L["Public channel: you left it, back at the next login"] =
        "Canal public : vous l'avez quitté, de retour à la prochaine connexion"
    L["Public channel: waiting"] = "Canal public : en attente"
    L["Players heard in the last hour: guild %d, group %d, friends %d, Battle.net %d, channel %d"] =
        "Joueurs entendus dans la dernière heure : guilde %d, groupe %d, amis %d, Battle.net %d, canal %d"

    -- Catalog.lua: the catch catalog (part 4)
    L["Unknown zone (%d)"] = "Zone inconnue (%d)"

    -- Catalog.lua: spots
    L["%s (%s)"] = "%s (%s)"
    L["No exact spot"] = "Pas d'endroit précis"

    -- UI/CatalogTab.lua, UI/StatsFrame.lua, UI/CatchHere.lua: the catch catalog (part 4)
    L["Catch catalog"] = "Catalogue des prises"
    L["Search by item name"] = "Rechercher par nom d'objet"
    L["Zones: %d"] = "Zones : %d"
    L["Back"] = "Retour"
    L["Place"] = "Lieu"
    L["Skill"] = "Compétence"
    L["Counting the catch..."] = "Décompte des prises..."
    L["Nothing has been caught yet."] = "Rien n'a encore été pêché."
    L["The catalog fills with your catches, the bundled data and, with sharing on, other players' catches."] =
        "Le catalogue se remplit de vos prises, des données fournies et, avec le partage activé, des prises des autres "
        .. "joueurs."
    L["You have not caught anything yet."] = "Vous n'avez encore rien pêché."
    L["No item matches the search."] = "Aucun objet ne correspond à la recherche."
    L["No data for this item under these filters."] = "Aucune donnée pour cet objet avec ces filtres."
    L["Click an item to see where else it is caught."] = "Cliquez sur un objet pour voir où il se pêche ailleurs."

    -- UI/CatalogTab.lua: the map pin (part 4)
    L["Set a map pin here"] = "Placer un repère sur la carte ici"

    -- Catalog.lua, UI/ItemHooks.lua, UI/Minimap.lua, UI/Settings.lua: catch chances in tooltips (part 4)
    L["%s (%d players)"] = "%s (%d joueurs)"
    L["Caught in:"] = "Pêché à :"
    L["Likely catch here:"] = "Prise probable ici :"
    L["Show catch chances in tooltips"] = "Afficher les chances de prise dans les infobulles"

    -- UI/CatchHere.lua, UI/CatalogTab.lua: the Water filter (part 4)
    L["Water: %s"] = "Eau : %s"
    L["Everywhere"] = "Partout"
    L["Open water"] = "Eaux libres"
    L["Pools"] = "Bancs"
    -- Fishing/Sound.lua, UI/Settings.lua, UI/Minimap.lua: the fishing sounds (spec 013)
    L["Sound effects"] = "Effets sonores"
    L["Play fishing sounds"] = "Jouer les sons de pêche"
    L["A bell rings when you cast, and a sound plays when you hook."] =
        "Une cloche sonne au lancer, et un son retentit quand vous ferrez."
    L["A notification follows when the loot holds an Uncommon or better item."] =
        "Une notification suit quand le butin contient un objet inhabituel ou meilleur."
    L["Only while fishing mode is on; silent in a fight."] = "Uniquement en mode pêche ; silencieux en combat."
    L["Turn fishing sounds on"] = "Activer les sons de pêche"
    L["Turn fishing sounds off"] = "Désactiver les sons de pêche"
    -- UI/Settings.lua: the volume of the fishing sounds (spec 013)
    L["Volume"] = "Volume"
    L["%d%%"] = "%d%%"
    -- UI/Settings.lua: game sound in the background while fishing (spec 013)
    L["Fishing sound in the background"] = "Son de pêche en arrière-plan"
    L["All game sound keeps playing while the game window is in the background."] =
        "Tout le son du jeu continue quand la fenêtre du jeu est en arrière-plan."
    L["Only while fishing mode is on; your own game setting comes back when the mode ends."] =
        "Uniquement en mode pêche ; votre propre réglage du jeu revient à la fin du mode."
    -- UI/Settings.lua: the splash focus (spec 013)
    L["Splash focus while fishing"] = "Mettre en avant le plouf en pêchant"
    L["Music, ambience and dialog are silenced and sound effects raised, so the bobber's splash stands out."] =
        "La musique, l'ambiance et les dialogues se taisent et les effets montent, pour que le plouf du flotteur " ..
        "ressorte."
    L["Lifted in a fight; everything comes back when fishing mode ends."] =
        "Levé en combat ; tout revient à la fin du mode pêche."
    -- Item kinds (spec 014)
    L["Fish"] = "Poissons"
    L["Containers"] = "Conteneurs"
    L["Potions & drinks"] = "Potions et boissons"
    L["Reagents & herbs"] = "Composants et herbes"
    L["Other"] = "Autres"
    L["Trophies"] = "Trophées"
    L["Quest"] = "Objets de quête"
    L["%s (%d/%d)"] = "%s (%d/%d)"
    L["New trophy: %s (%d/%d)"] = "Nouveau trophée : %s (%d/%d)"
    L["Best places"] = "Meilleurs coins"
    L["Catalog"] = "Catalogue"
    L["Level"] = "Niveau"
    L["No subzone"] = "Sans sous-zone"
    L["Safe for me: %s"] = "Sûr pour moi : %s"
    L["A town of the Alliance"] = "Une ville de l'Alliance"
    L["A town of the Horde"] = "Une ville de la Horde"
    L["Every spot here is in a town of the other faction."] =
        "Chaque point ici se trouve dans une ville de l'autre faction."
    L["On"] = "Oui"
    L["Off"] = "Non"
    L["Continent: %s"] = "Continent : %s"
    L["Nothing matches the filters."] = "Rien ne correspond aux filtres."
    L["%d%% of the catch here has no price: the gold may be higher."] =
        "%d%% des prises ici n'ont pas de prix : l'or peut être plus élevé."
    L["%s: %s chance, %s each, %d%% of the gold"] = "%s : %s de chance, %s pièce, %d%% de l'or"
    L["Kinds: All"] = "Types : Tous"
    L["Kinds: %d of %d"] = "Types : %d sur %d"
    L["The kind filter hides every item."] = "Le filtre de types masque tous les objets."
    L["The kind filter hides the matches."] = "Le filtre de types masque les résultats."
    L["Sort: %s"] = "Tri : %s"
    L["Name"] = "Nom"
    L["No price"] = "Sans prix"

    -- Auctionator as a price source (specs/019-auctionator-prices): Auction.lua, Settings.lua, StatsFrame.lua
    L["Prices come from Auctionator."] = "Les prix viennent d'Auctionator."
    L["Auction prices"] = "Prix de l'HV"
    L["Take prices from Auctionator"] = "Prendre les prix d'Auctionator"
    L["Show the Fish tab on the auction house"] = "Afficher l'onglet « Poissons » à l'hôtel des ventes"
    L["The scan stays in the statistics window, the minimap menu and /okf scan."] =
        "L'analyse reste dans la fenêtre des statistiques, le menu de la minicarte et /okf scan."
    L["Auctionator is not installed."] = "Auctionator n'est pas installé."
    L["This version of Auctionator is not supported."] = "Cette version d'Auctionator n'est pas prise en charge."
    L["Auctionator failed this session: the addon's own scan is in use."] =
        "Auctionator a échoué pendant cette session : l'analyse de l'addon est utilisée."
    L["Prices come from the addon's own scan (last scan %s)."] =
        "Les prix viennent de l'analyse de l'addon (dernière analyse : %s)."
    L["Prices come from the addon's own scan (no scan yet)."] =
        "Les prix viennent de l'analyse de l'addon (pas encore d'analyse)."
    L["Auction prices are off: catch values use vendor prices."] =
        "Les prix de l'HV sont désactivés : la valeur des prises utilise les prix marchands."
    L["Your catches: %d priced by Auctionator, %d by the addon's scan, %d at vendor price, %d without a price."] =
        "Vos prises : %d au prix d'Auctionator, %d au prix de l'analyse de l'addon, %d au prix marchand " ..
        "seul, %d sans prix."
    L["Values: higher of vendor and Auctionator price."] =
        "Valeurs : le plus élevé du prix marchand et du prix d'Auctionator."
    L["%d of your catches have no Auctionator price: run its scan."] =
        "%d de vos prises n'ont pas de prix dans Auctionator : lancez son analyse."

    -- Camp bonus tag and filter values (specs/020-camp-buffs): Catalog.lua
    L["Fishing Rack bonus"] = "Bonus du râtelier de pêche"
    L["Fishing Hut bonus"] = "Bonus de la cabane de pêche"
    L["Bonus catch: comes only with the buff of a Fishing Rack (Uncommon Fishing)."] =
        "Prise bonus : ne vient qu'avec l'amélioration d'un râtelier de pêche (Pêche inhabituelle)."
    L["Bonus catch: comes only with the buff of a Fishing Hut (Rare Fishing)."] =
        "Prise bonus : ne vient qu'avec l'amélioration d'une cabane de pêche (Pêche rare)."
    L["Bonus catch: comes only with the buff of a Fishing Rack or a Fishing Hut."] =
        "Prise bonus : ne vient qu'avec l'amélioration d'un râtelier de pêche ou d'une cabane de pêche."
    L["%s with the bonus"] = "%s avec le bonus"
    L["All catches"] = "Toutes les prises"
    L["No camp bonus"] = "Sans bonus de camp"
    L["Fishing Rack"] = "Râtelier de pêche"
    L["Fishing Hut"] = "Cabane de pêche"

    -- The Camp bonus filter button (specs/020-camp-buffs): CatchHere.lua, CatalogTab.lua
    L["Camp bonus"] = "Bonus de camp"
    L["Show the catches made with a camp bonus: the fishing buff of a Fishing Rack or a Fishing Hut by a campfire."] =
        "Affiche les prises faites avec un bonus de camp : l'amélioration de pêche d'un râtelier de pêche ou d'une " ..
        "cabane de pêche placés près d'un feu de camp."
    L["\"No camp bonus\" also holds older catches for which the bonus is not known."] =
        "« Sans bonus de camp » contient aussi les prises plus anciennes dont le bonus n'est pas connu."

    -- The camp bonus notices and their setting (specs/020-camp-buffs): Camp.lua, Settings.lua
    L["The Fishing Rack bonus ends in 5 minutes."] = "Le bonus du râtelier de pêche se termine dans 5 minutes."
    L["The Fishing Rack bonus has ended."] = "Le bonus du râtelier de pêche est terminé."
    L["The Fishing Hut bonus ends in 5 minutes."] = "Le bonus de la cabane de pêche se termine dans 5 minutes."
    L["The Fishing Hut bonus has ended."] = "Le bonus de la cabane de pêche est terminé."
    L["Warn when a camp bonus is ending"] = "Prévenir quand un bonus de camp se termine"

    -- The camp bonus rows of the statistics (specs/020-camp-buffs): StatsFrame.lua
    L["Casts with a camp bonus"] = "Lancers avec un bonus de camp"
    L["Bonus catches"] = "Prises bonus"

    -- The Camp bonus button and Bonus catches only (spec 020 follow-up): Catalog.lua, CatchHere.lua
    L["Bonus catches only"] = "Prises bonus uniquement"
    L["Camp bonus: All"] = "Bonus de camp : Tout"
    L["Camp bonus: No bonus"] = "Bonus de camp : Sans"
    L["Camp bonus: Bonus only"] = "Bonus de camp : Bonus seul"
    L["Camp bonus: Rack"] = "Bonus de camp : Râtelier"
    L["Camp bonus: Hut"] = "Bonus de camp : Cabane"
    L["No bonus catch has been recorded here yet."] = "Aucune prise bonus enregistrée ici pour l'instant."
    L["No bonus catch has been recorded yet."] = "Aucune prise bonus enregistrée pour l'instant."

    -- Import and export (specs/027-import-export): UI/TransferPage.lua
    L["Import and export"] = "Importer et exporter"
    L["Import"] = "Importer"
    L["Import a string"] = "Importer un texte"
    L["Export my data"] = "Exporter mes données"
    L["Move catch data between players without both being online: export it, send the text, import it."] =
        "Échangez des données de pêche sans être connectés en même temps : exportez, envoyez le texte, importez."
    L["Imported data counts even with the shared database off."] =
        "Les données importées comptent même si la base de données partagée est désactivée."
    L["Data you imported still counts."] = "Les données importées comptent toujours."
    L["Preparing..."] = "Préparation..."
    L["Nothing to export yet: catch some fish first."] =
        "Rien à exporter pour l'instant : pêchez d'abord quelques poissons."
    L["Your own data is still being prepared: choose Export my data again in a minute."] =
        "Vos propres données sont encore en préparation : choisissez à nouveau Exporter mes données dans une minute."
    L["%d records, %d KB. Press Ctrl+C to copy, then paste it where the other player can read it."] =
        "%d enregistrements, %d Ko. Copiez avec Ctrl+C, puis collez-le là où l'autre joueur peut le lire."
    L["It holds anonymous IDs and catch counts per place, no names."] =
        "Il contient des identifiants anonymes et des prises par lieu, sans aucun nom."
    L["Importing: %d of %d records checked..."] = "Importation : %d enregistrements sur %d vérifiés..."
    L["Paste a string with Ctrl+V, then press Import."] = "Collez un texte avec Ctrl+V, puis cliquez sur Importer."
    L["Pasted %d KB. Press Import."] = "%d Ko collés. Cliquez sur Importer."
    L["No catch data found in the text."] = "Aucune donnée de pêche trouvée dans le texte."
    L["The text is incomplete: copy the whole string again."] =
        "Le texte est incomplet : copiez à nouveau le texte entier."
    L["This string comes from a newer version of the addon: update OneKeyFishing."] =
        "Ce texte vient d'une version plus récente de l'addon : mettez OneKeyFishing à jour."
    L["The text is damaged: copy the whole string again."] =
        "Le texte est endommagé : copiez à nouveau le texte entier."
    L["Imported: %d new, %d already known, %d your own, %d refused."] =
        "Importé : %d nouveaux, %d déjà connus, %d à vous, %d refusés."

    -- The Luremaster switch and its tooltip line (spec 028): Catalog.lua
    L["Luremaster: Off"] = "Maître des appâts : Non"
    L["Luremaster: Rank 1"] = "Maître des appâts : rang 1"
    L["Luremaster: Rank 2"] = "Maître des appâts : rang 2"
    L["Without Luremaster: %s, with rank %d: %s"] = "Sans Maître des appâts : %s, au rang %d : %s"

    -- The Luremaster button's menu and tooltip (spec 028): CatchHere.lua
    L["Rank %d"] = "Rang %d"
    L["Rank %d (yours)"] = "Rang %d (le vôtre)"
    L["Adds the extra fish of the Luremaster talent at the chosen rank to the chances, pieces and gold per hour."] =
        "Ajoute les poissons en plus du talent Maître des appâts, au rang choisi, aux chances, aux pièces et à l'or " ..
        "par heure."

    -- The Luremaster rows of the statistics (spec 028): StatsFrame.lua
    L["Luremaster extra fish"] = "Maître des appâts : poissons en plus"
    L["Luremaster value"] = "Maître des appâts : valeur"
    L["Extra pieces the Luremaster talent brought."] = "Pièces en plus apportées par le talent Maître des appâts."
    L["Value of the extra pieces of the Luremaster talent."] = "Valeur des pièces en plus du talent Maître des appâts."

    -- The Luremaster notice and its setting (spec 028): Fishing/Luremaster.lua, Settings.lua
    L["Luremaster works only with a lure on the pole, and there is none in your bags."] =
        "Maître des appâts ne marche qu'avec un appât sur la canne, et vous n'en avez aucun dans vos sacs."
    L["Warn when Luremaster has no lure"] = "Prévenir quand Maître des appâts n'a pas d'appât"

    -- The notifications page, the toasts' place and the warning sound (spec 034): Settings.lua, Toast.lua
    L["Notifications"] = "Notifications"
    L["Warnings"] = "Avertissements"
    L["Show a notice when nothing is caught"] = "Afficher un avis quand rien n'est pêché"
    L["Show a notice for a new trophy"] = "Afficher un avis pour un nouveau trophée"
    L["Fishing sounds: %s. Warning sound: %s."] = "Sons de pêche : %s. Son d'avertissement : %s."
    L["Position"] = "Position"
    L["Move notifications"] = "Déplacer les notifications"
    L["Drag to place the notifications."] = "Faites glisser pour placer les notifications."
    L["A notice"] = "Un avis"
    L["Good news"] = "Bonne nouvelle"
    L["A warning"] = "Un avertissement"
    L["Done"] = "Terminé"
    L["Reset"] = "Réinitialiser"
    L["Notifications cannot be moved in combat."] = "Les notifications ne peuvent pas être déplacées en combat."
    L["Play a sound with warnings"] = "Jouer un son avec les avertissements"
    L["Red warnings (skill cap, camp bonus, Luremaster) play the game's warning sound. Silent in a fight."] =
        "Un avis rouge sur le maximum de compétence, un bonus de camp ou Maître des appâts joue le son " ..
        "d'avertissement du jeu. Silencieux en combat."
    L["now"] = "maintenant"
    L["in %d d"] = "dans %d j"
    L["in %d d %d h"] = "dans %d j %d h"
    L["in %d h"] = "dans %d h"
    L["in %d h %d min"] = "dans %d h %d min"
    L["in %d min"] = "dans %d min"
    L["Extravaganza"] = "Concours de pêche"
    L["Stranglethorn Fishing Extravaganza %s"] = "Concours de pêche de Strangleronce %s"
    L["The Extravaganza has begun"] = "Le concours de pêche a commencé"
    L["The first winner is announced"] = "Le premier gagnant est annoncé"
    L["The schools are gone; Riggle Bassbait takes fish until %s"] =
        "Les bancs ont disparu ; Riggle Bassbait prend les poissons jusqu'à %s"
    L["Master Angler"] = "Maître pêcheur"
    L["Tastyfish %d/%d"] = "Poisson savoureux %d/%d"
    L["Bring them to Riggle"] = "Apportez-les à Riggle"
    L["~%s to 40"] = "~%s avant 40"
    L["%s left"] = "reste %s"
    L["Riggle Bassbait"] = "Riggle Bassbait"
    L["40 Speckled Tastyfish: bring them to Riggle Bassbait"] =
        "40 Savoureux poissons tachetés : apportez-les à Riggle Bassbait"
    L["Master Angler until %s"] = "Maître pêcheur jusqu'à %s"
    L["The realm's time is not known yet"] = "L'heure du royaume n'est pas encore connue"
    L["Next contest: %s (%s)"] = "Prochain concours : %s (%s)"
    L["Extravaganza: %s"] = "Concours de pêche : %s"
    L["The contest is on: %s left"] = "Le concours est en cours : reste %s"
    L["Extravaganza: on, %s left"] = "Concours de pêche : en cours, reste %s"
    L["Extravaganza: turn in until %s"] = "Concours de pêche : remise jusqu'à %s"
    L["Fishing %d or more keeps the fish from escaping."] = "Pêche %d ou plus empêche les poissons de s'échapper."
    L["Restart the game to finish the update."] = "Redémarrez le jeu pour terminer la mise à jour."
    L["Fishing skill %d"] = "Compétence de pêche %d"
    L["No Fishing skill"] = "Aucune compétence de pêche"
    L["A fishing pole"] = "Une canne à pêche"
    L["Buy a fishing pole from a fishing supplier"] = "Achetez une canne à pêche chez un fournisseur de pêche"
    L["Lures: %d"] = "Appâts : %d"
    L["Bring lures: they raise the catch"] = "Apportez des appâts : ils améliorent la prise"
    L["Free bag slots: %d"] = "Emplacements libres dans les sacs : %d"
    L["Free at least %d bag slots"] = "Libérez au moins %d emplacements dans vos sacs"
    L["Stranglethorn Fishing Extravaganza"] = "Concours de pêche de Strangleronce"
    L["Contest"] = "Concours"
    L["Guide"] = "Guide"
    L["Preparation"] = "Préparation"
    L["Where to fish"] = "Où pêcher"
    L["Tastyfish"] = "Savoureux poisson"
    L["No contest data yet"] = "Pas encore de données du concours"
    L["Speckled Tastyfish on the contest map: %d"] = "Savoureux poissons tachetés sur la carte du concours : %d"
    L["Rare fish in the bags: %s"] = "Poissons rares dans les sacs : %s"
    L["Winners heard on your layer: %d"] = "Gagnants entendus sur votre couche : %d"
    L["Jang"] = "Jang"
    L["Fishbot 5000"] = "Fishbot 5000"
    L["takes the 40 Speckled Tastyfish"] = "prend les 40 Savoureux poissons tachetés"
    L["trades the coins for prizes"] = "échange les pièces contre des prix"
    L["takes the rare fish"] = "prend les poissons rares"
    L["Rules"] = "Règles"
    L["Catch 40 Speckled Tastyfish and bring them to Riggle Bassbait in Booty Bay."] =
        "Pêchez 40 Savoureux poissons tachetés et apportez-les à Riggle Bassbait à Baie-du-Butin."
    L["The first 250 players of each game mode win."] = "Les 250 premiers joueurs de chaque mode de jeu gagnent."
    L["The schools show along the coast of Stranglethorn Vale on Sundays, 14:00 to 16:00 realm time."] =
        "Les bancs apparaissent sur la côte de la vallée de Strangleronce le dimanche, " ..
        "de 14:00 à 16:00 heure du royaume."
    L["Riggle takes fish one hour longer. The Tastyfish expire after 4 hours."] =
        "Riggle prend les poissons une heure de plus. Les Savoureux poissons expirent après 4 heures."
    L["Bring lures, set your Hearthstone in Booty Bay and free a few bag slots."] =
        "Apportez des appâts, liez votre pierre de foyer à Baie-du-Butin et libérez quelques emplacements de sac."
    L["The coast has monsters, and on a PvP game mode other players."] =
        "La côte a des monstres et, dans un mode de jeu JcJ, d'autres joueurs."
    L["A farther camera shows more of the water: click %s or type %s."] =
        "Une caméra plus éloignée montre plus d'eau : cliquez sur %s ou tapez %s."
    L["Water walking takes you to the schools on the water: %s."] = "Marcher sur l'eau vous mène aux bancs : %s."
    L["Farther camera"] = "Caméra plus éloignée"
    L["Default camera"] = "Caméra par défaut"
    L["Rare fish"] = "Poissons rares"
    L["A rare contest fish can bite at the schools; Fishbot 5000 trades it for a reward."] =
        "Un poisson rare du concours peut mordre aux bancs ; Fishbot 5000 l'échange contre une récompense."
    L["Rewards"] = "Récompenses"
    L["The winner gets the Arcanite Fishing Pole, an Extravagant Extravaganza Coin and a title."] =
        "Le gagnant reçoit la Canne à pêche en arcanite, une Pièce extravagante du concours et un titre."
    L["Jang trades the coins for prizes and coin bags."] =
        "Jang échange les pièces contre des prix et des sacs de pièces."
    L["Rare fish and their rewards"] = "Poissons rares et leurs récompenses"
    L["The winner's rewards, Jang's prizes and coin bags"] = "Récompenses du gagnant, prix de Jang et sacs de pièces"
    L["Where the NPCs stand"] = "Où se trouvent les PNJ"
    L["Rare fish: %s! Fishbot 5000 gives %s for it. Expires in 4 h"] =
        "Poisson rare : %s ! Fishbot 5000 vous donne %s en échange. Expire dans 4 h"
    L["Rare fish: %s! Expires in 4 h"] = "Poisson rare : %s ! Expire dans 4 h"
    L["You are this week's Master Angler!"] = "Vous êtes le Maître pêcheur de la semaine !"
    L["Extravaganza helper"] = "Assistant du concours de pêche"
    L["Notices, the Tastyfish counter, the pin on Riggle and the catch areas of the Sunday contest."] =
        "Les avis, le compteur de Savoureux poissons, la marque sur Riggle et les zones de prise " ..
        "du concours du dimanche."
    L["The window and /okf event work with the helper off too."] =
        "La fenêtre et /okf event fonctionnent aussi avec l'assistant désactivé."
    L["Notices before the start"] = "Avis avant le début"
    L["A day, an hour, 30 minutes and 5 minutes before the start."] =
        "Un jour, une heure, 30 minutes et 5 minutes avant le début."
    L["Notices during the contest"] = "Avis pendant le concours"
    L["The start, the first winner and the end."] = "Le début, le premier gagnant et la fin."
    L["Show the Tastyfish counter under the indicator"] = "Afficher le compteur de Savoureux poissons sous l'indicateur"
    L["During the contest in Stranglethorn Vale."] = "Pendant le concours dans la vallée de Strangleronce."
    L["Show the Tastyfish counter in the compact statistics"] =
        "Afficher le compteur de Savoureux poissons dans les statistiques compactes"
    L["During the contest in Stranglethorn Vale, and the title's end while it lasts."] =
        "Pendant le concours dans la vallée de Strangleronce, et la fin du titre tant qu'il dure."
    L["Pin Riggle at 40"] = "Marquer Riggle à 40"
    L["Once per contest, when the bags first hold 40 Speckled Tastyfish."] =
        "Une fois par concours, quand vos sacs contiennent pour la première fois 40 Savoureux poissons tachetés."
    L["Show catch areas on the maps"] = "Afficher les zones de prise sur les cartes"
    L["Where players of the addon caught Speckled Tastyfish, on the world map and the minimap:"] =
        "Où les joueurs de l'addon ont pêché des Savoureux poissons tachetés, " ..
        "sur la carte du monde et la minicarte :"
    L["Green: the most"] = "Vert : le plus"
    L["Yellow: many"] = "Jaune : beaucoup"
    L["Orange: some"] = "Orange : quelques-uns"
    L["Red: few"] = "Rouge : peu"
    L["Paler: from one player only"] = "Plus pâle : d'un seul joueur"
    L["On contest day"] = "Le jour du concours"
    L["Always"] = "Toujours"
    L["Sunday"] = "dimanche"
    L["Monday"] = "lundi"
    L["Tuesday"] = "mardi"
    L["Wednesday"] = "mercredi"
    L["Thursday"] = "jeudi"
    L["Friday"] = "vendredi"
    L["Saturday"] = "samedi"
    L["%d:%02d AM"] = "%d:%02d AM"
    L["%d:%02d PM"] = "%d:%02d PM"

    -- Fishing pools (spec 040)
    L["Fishing pools"] = "Bancs de poissons"
    L["Fishing pool notices"] = "Avis sur les bancs de poissons"
    L["Hover a fishing pool with the mouse before you cast: its catches are then counted apart."] =
        "Survolez un banc de poissons avec la souris avant de lancer : ses prises sont alors comptées à part."
    L["Fishing pool nearby: %s"] = "Banc de poissons à proximité : %s"
    L["This zone has fishing pools."] = "Cette zone a des bancs de poissons."
    L["This subzone has fishing pools."] = "Cette sous-zone a des bancs de poissons."
    L["This spot has fishing pools."] = "Cet endroit a des bancs de poissons."
    L["Show fishing pools on the maps"] = "Afficher les bancs de poissons sur les cartes"
    L["Fishing pools: %d spots"] = "Bancs de poissons : %d emplacements"
    L["Nearest fishing pool"] = "Banc de poissons le plus proche"
    L["Confirmed by players"] = "Confirmé par des joueurs"
    L["Possible spot"] = "Emplacement possible"
end)
