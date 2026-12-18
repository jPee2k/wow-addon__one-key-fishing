-- European Spanish translation. Keys are the English texts of Locales/enUS.lua.
local _, ns = ...

ns.AddTranslation("esES", "Español (EU)", function(L)
    -- Core.lua
    L["Fishing action (cast / hook)"] = "Acción de pesca (lanzar / recoger)"
    L["Toggle fishing mode"] = "Activar/desactivar el modo pesca"
    L["Your saved data comes from a newer version of OneKeyFishing. Update the addon to avoid problems."] =
        "Tus datos guardados son de una versión más reciente de OneKeyFishing. Actualiza el addon para evitar fallos."
    L["Your game client has no translation, so the addon is in English. Others, such as %s, are in /okf config."] =
        "No hay traducción para tu cliente del juego, así que el addon está en inglés. " ..
        "Hay otros idiomas, como %s, en /okf config."

    -- Gear.lua
    L["Fishing pole set."] = "Caña de pescar elegida."
    L["This item cannot be used as fishing gear."] = "Este objeto no se puede usar como equipo de pesca."
    L["Already in the list."] = "Ya está en la lista."
    L["Added."] = "Añadido."
    L["Fishing pole: automatic (best in bags)."] = "Caña de pescar: automática (la mejor de las bolsas)."
    L["Removed from fishing gear."] = "Quitado del equipo de pesca."
    L["No fishing pole found in your bags."] = "No hay ninguna caña de pescar en tus bolsas."
    L["Not in your bags: %s"] = "No están en tus bolsas: %s"
    L["Not in your bags."] = "No está en tus bolsas."
    L["No free bag space to take off %s."] = "No hay espacio libre en las bolsas para quitarte %s."
    L["Fishing mode needs a free bag slot for %s."] = "El modo pesca necesita un espacio libre en las bolsas para %s."
    L["an item"] = "un objeto"

    -- Bags.lua
    L["Cannot apply %s, skipping it until fishing mode is turned on again."] =
        "No se puede aplicar %s; se omitirá hasta que vuelvas a activar el modo pesca."
    L["Not enough bag space to loot %s. It will be opened again when you free a bag slot."] =
        "No hay espacio en las bolsas para despojar %s. Se volverá a abrir cuando liberes un hueco."
    L["Cannot open %s, skipping it for this session."] = "No se puede abrir %s; se omitirá durante esta sesión."

    -- Action.lua
    L["You have not learned Fishing."] = "No has aprendido Pesca."
    L["No key is bound to 'Fishing action'. Bind one in Options -> Keybindings -> OneKeyFishing."] =
        "No hay ninguna tecla asignada a 'Acción de pesca'. Asigna una en " ..
        "Opciones -> Asignación de teclas -> OneKeyFishing."

    -- Mode.lua
    L["Cannot enter fishing mode in combat."] = "No puedes entrar en el modo pesca en combate."
    L["Cannot enter fishing mode while dead."] = "No puedes entrar en el modo pesca estando muerto."
    L["Fishing mode %s."] = "Modo pesca %s."
    L["ON"] = "ACTIVADO"
    L["OFF"] = "DESACTIVADO"
    L["Restored game settings from an unfinished fishing session."] =
        "Se ha restaurado la configuración del juego de una sesión de pesca sin terminar."
    L["Fishing mode is off. Press your 'Toggle fishing mode' key first."] =
        "El modo pesca está desactivado. Pulsa primero tu tecla de 'Activar/desactivar el modo pesca'."
    L["The fishing key is paused in combat."] = "La tecla de pesca está en pausa durante el combate."
    L["Leaving fishing mode after combat."] = "Saldrás del modo pesca al terminar el combate."
    L["Press %s to take your weapons back."] = "Pulsa %s para recuperar tus armas."

    -- Auction.lua
    L["Scanning %d/%d"] = "Escaneando %d/%d"
    L["Scan fish prices"] = "Escanear precios"
    L["Auction scan finished: %d of %d price(s) found."] =
        "Escaneo de subastas terminado: %d de %d precio(s) encontrados."
    L["Open the auction house first."] = "Abre primero la casa de subastas."
    L["Nothing to scan yet: catch some fish first."] = "Aún no hay nada que escanear: pesca algo primero."
    L["Scanning auction prices of %d item(s)..."] = "Escaneando los precios de subasta de %d objeto(s)..."
    L["Auction scan stopped: %d of %d price(s) found."] =
        "Escaneo de subastas detenido: %d de %d precio(s) encontrados."
    L["Auction scan stopped: the auction house does not answer (%d of %d price(s) found). Log out and back in."] =
        "Escaneo de subastas detenido: la casa de subastas no responde (%d de %d precio(s) encontrados). " ..
        "Cierra sesión y vuelve a entrar."
    L["The auction house does not answer. Log out and back in to bring it back."] =
        "La casa de subastas no responde. Cierra sesión y vuelve a entrar para recuperarla."
    L["Auction house not answering"] = "La casa de subastas no responde"

    -- Skill.lua
    L["Apprentice"] = "Aprendiz"
    L["Journeyman"] = "Oficial"
    L["Expert"] = "Experto"
    L["Artisan"] = "Artesano"
    L["Any fishing trainer teaches it (capitals and towns; the minimap can track trainers)."] =
        "Cualquier instructor de pesca lo enseña (capitales y pueblos; el minimapa puede rastrear instructores)."
    L["Buy the book \"%s\" from %s in %s, %s."] = "Compra el libro «%s» a %s (%s, %s)."
    L["Do the quest \"%s\" from %s at %s, %s."] = "Completa la misión «%s» de %s (%s, %s)."
    L["%s Fishing needs character level %d."] = "El rango %s de Pesca requiere nivel de personaje %d."
    L["Map pin"] = "Marcador de mapa"
    L["Fishing skill capped (%d/%d): learn %s Fishing to go on."] =
        "Pesca al máximo (%d/%d): aprende el rango %s de Pesca para seguir."
    L["You can learn %s Fishing now."] = "Ya puedes aprender el rango %s de Pesca."
    L["Next rank: %s Fishing, from skill %d."] = "Siguiente rango: %s de Pesca, desde habilidad %d."
    L["Next rank: %s Fishing, from skill %d and character level %d."] =
        "Siguiente rango: %s de Pesca, desde habilidad %d y nivel de personaje %d."
    L["Next rank: %s Fishing, from character level %d."] = "Siguiente rango: %s de Pesca, desde nivel de personaje %d."
    L["Next rank: %s Fishing, ready to learn."] = "Siguiente rango: %s de Pesca, ya puedes aprenderlo."

    -- UI/CopyWindow.lua
    L["Click the text, then Ctrl+A and Ctrl+C to copy."] = "Haz clic en el texto y pulsa Ctrl+A y Ctrl+C para copiarlo."

    -- UI/Indicator.lua
    L["Cast"] = "Lanzar"
    L["Hook!"] = "¡Recoge!"
    L["Apply lure"] = "Poner cebo"
    L["Open"] = "Abrir"
    L["No bobber"] = "Sin corcho"
    L["Paused in combat"] = "En pausa en combate"
    L["Drag to move. Lock it in the settings."] = "Arrastra para moverlo. Puedes bloquearlo en la configuración."

    -- UI/Toast.lua
    L["Caught: %s"] = "Capturado: %s"
    L["Nothing caught"] = "Nada capturado"

    -- Core/MapPin.lua and its toasts in UI/Toast.lua
    L["The game did not accept the map pin."] = "El juego no aceptó el marcador de mapa."
    L["Map pin: %s. Open the world map to see it."] = "Marcador de mapa: %s. Abre el mapa del mundo para verlo."
    L["Replace your map pin with this place?"] = "¿Reemplazar tu marcador de mapa por este lugar?"
    L["Replace"] = "Reemplazar"

    -- UI/StatsFrame.lua
    L["Pin"] = "Marcar"
    L["Time fishing"] = "Tiempo pescando"
    L["Time casting"] = "Tiempo con el corcho"
    L["Casts"] = "Lanzamientos"
    L["Cut short"] = "Interrumpidos"
    L["Catches"] = "Capturas"
    L["Catches per hour"] = "Capturas por hora"
    L["Value"] = "Valor"
    L["Gold per hour"] = "Oro por hora"
    L["OneKeyFishing - Statistics"] = "OneKeyFishing - Estadísticas"
    L["Session"] = "Sesión"
    L["This zone"] = "Esta zona"
    L["All time"] = "Total"
    L["Best catches (all time)"] = "Mejores capturas (total)"
    L["Best catches (this session)"] = "Mejores capturas (esta sesión)"
    L["Quality"] = "Calidad"
    L["Rarity"] = "Rareza"
    L["Nothing caught this session yet."] = "Aún no has pescado nada en esta sesión."
    L["Pieces caught: %d"] = "Piezas capturadas: %d"
    L["Value when caught: %s"] = "Valor al capturar: %s"
    L["Per piece: %s"] = "Por pieza: %s"
    L["Fold to the session"] = "Plegar a la sesión"
    L["Unfold the window"] = "Desplegar la ventana"
    L["%dk"] = "%dk"
    L["Zones (all time)"] = "Zonas (total)"
    L["Reset session"] = "Reiniciar sesión"
    L["Reset the fishing statistics of this session?"] = "¿Reiniciar las estadísticas de pesca de esta sesión?"
    L["Reset all"] = "Reiniciar todo"
    L["Delete ALL fishing statistics of this character?"] =
        "¿Borrar TODAS las estadísticas de pesca de este personaje?"
    L["Scan auction prices"] = "Escanear subastas"
    L["Fishing skill: %d/%d %s%s"] = "Habilidad de Pesca: %d/%d %s%s"
    L["(+%d this session)"] = "(+%d en esta sesión)"
    L["Fishing is not learned."] = "No has aprendido Pesca."
    L["Values: higher of vendor and auction price (scanned %s)"] =
        "Valores: el mayor entre precio de vendedor y de subasta (escaneado el %s)"
    L["%dm"] = "%d min"
    L["%dh %02dm"] = "%d h %02d min"
    L["Values: vendor price (scan the auction house for market prices)"] =
        "Valores: precio de vendedor (escanea la casa de subastas para obtener precios de mercado)"
    L["%d catches, %s"] = "%d capturas, %s"
    L["1 catch, %s"] = "1 captura, %s"
    L["No catches yet."] = "Aún no hay capturas."
    L["Time"] = "Tiempo"
    L["Results"] = "Resultados"
    L["Money"] = "Dinero"
    L["Refresh"] = "Actualizar"
    L["Time in fishing mode. Paused while AFK if that option is on."] =
        "Tiempo en modo pesca. Se pausa mientras estás ausente si esa opción está activada."
    L["Time with the bobber in the water."] = "Tiempo con el corcho en el agua."
    L["Fishing casts made in fishing mode."] = "Lanzamientos de pesca hechos en modo pesca."
    L["Casts that brought loot."] = "Lanzamientos que dieron botín."
    L["Casts the game ended without loot: no fish hooked, or the line ran out. Not those you cut short."] =
        "Lanzamientos que el juego terminó sin botín: ningún pez enganchado, o el sedal se dejó hasta que se agotó. " ..
        "Los que terminaste tú cuentan en Interrumpidos."
    L["Casts you ended before the game did: a recast, a step, another spell."] =
        "Lanzamientos que terminaste antes que el juego: un nuevo lanzamiento, un paso, otro hechizo."
    L["Catches per hour of fishing time. Updated with every cast and with Refresh."] =
        "Capturas por hora de tiempo de pesca. Se actualiza con cada lanzamiento y con Actualizar."
    L["Items caught, at the higher of vendor and auction price; with few lots listed, the vendor price."] =
        "Objetos capturados, al mayor entre el precio de vendedor y el de subasta; con pocos lotes, el precio de " ..
        "vendedor."
    L["Each catch keeps the price of the moment it was caught."] =
        "Cada captura conserva el precio del momento en que se pescó."
    L["Waiting for a fresh auction price (up to 7 days): %d"] =
        "A la espera de un precio de subasta reciente (hasta 7 días): %d"
    L["Value per hour of fishing time. Updated with every cast and with Refresh."] =
        "Valor por hora de tiempo de pesca. Se actualiza con cada lanzamiento y con Actualizar."

    -- UI/CatchHere.lua and the tabs of UI/StatsFrame.lua
    L["Statistics"] = "Estadísticas"
    L["What can be caught here"] = "Qué se pesca aquí"
    L["Skill: Up to %d"] = "Habilidad: Hasta %d"
    L["Skill: All"] = "Habilidad: Todas"
    L["Up to %d"] = "Hasta %d"
    L["Up to %d (yours)"] = "Hasta %d (la tuya)"
    L["All (%d+)"] = "Todas (%d+)"
    L["All (%d+) (yours)"] = "Todas (%d+) (la tuya)"
    L["Catches with skill up to %d."] = "Capturas con habilidad hasta %d."
    L["Catches with any skill."] = "Capturas con cualquier habilidad."
    L["Misses only with skill %s."] = "Lances sin captura solo con habilidad %s."
    L["Nothing caught: little data"] = "Nada capturado: pocos datos"
    L["Source: %s"] = "Fuente: %s"
    L["All"] = "Todo"
    L["Only mine"] = "Solo las mías"
    L["%d catches"] = "%d capturas"
    L["1 catch"] = "1 captura"
    L["Nothing caught: %s"] = "Nada capturado: %s"
    L["Numbers for the whole map: few catches at this spot."] = "Datos de todo el mapa: pocas capturas en este punto."
    L["Little data"] = "Pocos datos"
    L["Nothing has been caught here yet."] = "Aquí aún no se ha pescado nada."
    L["and %d more"] = "y %d más"
    L["No bundled data in this version: only your own catches are shown."] =
        "Esta versión no incluye datos: solo se muestran tus propias capturas."
    L["No bundled data in this version."] = "Esta versión no incluye datos."
    L["The game does not show this place on the map."] = "El juego no muestra este lugar en el mapa."
    L["Item"] = "Objeto"
    L["Chance"] = "Probabilidad"
    L["Per catch"] = "Por captura"
    L["Price"] = "Precio"


    -- Prices (the few-lots mark in both tabs)
    L["few lots"] = "pocos lotes"
    L["Auction price (OneKeyFishing): %s (few lots)"] = "Precio de subasta (OneKeyFishing): %s (pocos lotes)"
    L["Auction price (OneKeyFishing): %s"] = "Precio de subasta (OneKeyFishing): %s"

    -- Debug.lua
    L["OneKeyFishing - debug report"] = "OneKeyFishing - informe de depuración"

    -- UI/Settings.lua
    L["Auto loot while fishing"] = "Despojo automático al pescar"
    L["Show the interact icon over the bobber"] = "Mostrar el icono de interacción sobre el corcho"
    L["Leave fishing mode when attacked"] = "Salir del modo pesca al ser atacado"
    L["Equip fishing pole and fishing gear"] = "Equipar la caña de pescar y el equipo de pesca"
    L["Apply lures automatically"] = "Aplicar cebos automáticamente"
    L["Open clams and fished containers"] = "Abrir almejas y contenedores pescados"
    L["Show the action indicator and cast timer"] = "Mostrar el indicador de acción y el temporizador del lanzamiento"
    L["Lock the indicator position"] = "Bloquear la posición del indicador"
    L["Show catch notifications"] = "Mostrar avisos de capturas"
    L["Show session fishing time under the indicator"] = "Mostrar el tiempo de pesca de la sesión bajo el indicador"
    L["Open the compact statistics with fishing mode"] = "Abrir las estadísticas compactas con el modo pesca"
    L["Pause the fishing timer while AFK"] = "Pausar el temporizador de pesca mientras estás ausente"
    L["Remind me about the next Fishing rank"] = "Recordarme el siguiente rango de Pesca"
    L["Use auction prices for catch value"] = "Usar los precios de subasta para el valor de las capturas"
    L["Zoom the camera while fishing"] = "Acercar la cámara al pescar"
    L["Show the minimap button"] = "Mostrar el botón del minimapa"
    L["not bound"] = "sin asignar"
    L["Keys"] = "Teclas"
    L["Change them in Options -> Keybindings -> OneKeyFishing."] =
        "Cámbialas en Opciones -> Asignación de teclas -> OneKeyFishing."
    L["WoW names punctuation keys (' ; [ , .) by keyboard language: bind them in both slots, once per language."] =
        "WoW nombra las teclas de puntuación (' ; [ , .) según el idioma del teclado: " ..
        "asígnalas en ambas casillas, una vez por idioma."
    L["Features"] = "Funciones"
    L["Auto loot, bobber icon and gear changes apply the next time you enter fishing mode."] =
        "El despojo automático, el icono del corcho y los cambios de equipo se aplican " ..
        "la próxima vez que entres en el modo pesca."
    L["Camera distance while fishing:"] = "Distancia de la cámara al pescar:"
    L["Actions"] = "Acciones"
    L["Debug report"] = "Informe de depuración"
    L["Open statistics"] = "Abrir estadísticas"
    L["Reset indicator position"] = "Restablecer posición del indicador"
    L["Fishing action: %s      Toggle fishing mode: %s"] = "Acción de pesca: %s      Activar/desactivar modo pesca: %s"
    L["Remove"] = "Quitar"
    L["Fishing gear"] = "Equipo de pesca"
    L["Fishing pole"] = "Caña de pescar"
    L["Use the best pole automatically"] = "Usar automáticamente la mejor caña"
    L["Add an item"] = "Añadir un objeto"
    L["Your items"] = "Tus objetos"
    L["Add all"] = "Añadir todos"
    L["Lure hat"] = "Sombrero de cebo"
    L["Slot taken by %s"] = "Ranura ocupada por %s"
    L["No fishing gear in your bags."] = "No hay equipo de pesca en tus bolsas."
    L["Add an item from Your items above, or Alt+Click it in your bags when this window is closed."] =
        "Añade un objeto desde «Tus objetos», arriba, o haz Alt+clic en él en tus bolsas con esta ventana cerrada."
    L["Alt+Click it again to remove it. You can also type an item's name."] =
        "Haz Alt+clic de nuevo para quitarlo. También puedes escribir el nombre de un objeto."
    L["Add an item from Your items above, or type its name. Remove it with Remove in the list."] =
        "Añade un objeto desde «Tus objetos», arriba, o escribe su nombre. Quítalo con «Quitar» en la lista."
    L["Alt+Click items to add or remove fishing gear"] = "Alt+clic en objetos para añadir o quitar equipo de pesca"
    L["Item not found. Check the name, or Alt+Click the item in your bags."] =
        "Objeto no encontrado. Revisa el nombre o haz Alt+clic en el objeto en tus bolsas."
    L["Item not found. Check the name."] = "Objeto no encontrado. Revisa el nombre."
    L["Add"] = "Añadir"
    L["Added %d item(s)."] = "Añadido(s) %d objeto(s)."
    L["No new items with a fishing bonus found."] = "No se han encontrado objetos nuevos con bonificación de pesca."
    L["Extra fishing gear"] = "Equipo de pesca adicional"
    L["No items yet."] = "Aún no hay objetos."
    L["Chosen: %s (+%d)"] = "Elegida: %s (+%d)"
    L["Automatic, best in your bags: %s (+%d)"] = "Automática, la mejor de tus bolsas: %s (+%d)"
    L["Automatic: no fishing pole in your bags."] = "Automática: no hay ninguna caña de pescar en tus bolsas."
    L["Settings cannot be opened in combat."] = "La configuración no se puede abrir en combate."
    L["Settings panel is not available in this client."] =
        "El panel de configuración no está disponible en este cliente."
    L["Language:"] = "Idioma:"
    L["Interface language"] = "Idioma de la interfaz"
    L["Game client language"] = "Idioma del cliente del juego"
    L["Korean and Chinese may show as squares on a game client in another language."] =
        "El coreano y el chino pueden verse como cuadrados en un cliente del juego en otro idioma."
    L["Pick English to get a readable interface back."] = "Elige English para recuperar una interfaz legible."
    L["The language changes after reloading the interface."] = "El idioma cambia después de recargar la interfaz."
    L["Reload now"] = "Recargar ahora"
    L["Later"] = "Más tarde"
    L["Yes"] = "Sí"
    L["No"] = "No"
    L["Cancel"] = "Cancelar"

    -- UI/ItemHooks.lua
    L["OneKeyFishing: fishing gear (Alt+Click to remove)"] = "OneKeyFishing: equipo de pesca (Alt+clic para quitar)"
    L["OneKeyFishing: fishing gear"] = "OneKeyFishing: equipo de pesca"
    L["OneKeyFishing: Alt+Click to add to fishing gear"] = "OneKeyFishing: Alt+clic para añadir al equipo de pesca"

    -- UI/Minimap.lua
    L["Pin: next Fishing rank"] = "Marcar: siguiente rango de Pesca"
    L["Leave fishing mode"] = "Salir del modo pesca"
    L["Enter fishing mode"] = "Entrar en el modo pesca"
    L["Settings"] = "Configuración"
    L["Fishing mode: %s"] = "Modo pesca: %s"
    L["Fishing skill: %d/%d %s"] = "Habilidad de Pesca: %d/%d %s"
    L["Session: %d catches, %s"] = "Sesión: %d capturas, %s"
    L["Session: 1 catch, %s"] = "Sesión: 1 captura, %s"
    L["Fishing key:"] = "Tecla de pesca:"
    L["Toggle mode key:"] = "Tecla de modo:"
    L["How to use: press the toggle key, then the fishing key to cast,"] =
        "Uso: pulsa la tecla de modo y luego la tecla de pesca para lanzar,"
    L["and the same key again when the bobber splashes."] = "y la misma tecla otra vez cuando el corcho salpique."
    L["Alt+Click items in your bags to add fishing gear."] =
        "Haz Alt+clic en objetos de tus bolsas para añadirlos al equipo de pesca."
    L["Left-click: toggle fishing mode"] = "Clic izquierdo: activar/desactivar el modo pesca"
    L["Shift+Left-click: statistics"] = "Mayús+clic izquierdo: estadísticas"
    L["Right-click: menu"] = "Clic derecho: menú"
    L["Drag: move this button"] = "Arrastrar: mover este botón"

    -- Share.lua
    L["OneKeyFishing now shares your catches under a random ID with your guild, group and friends who use it."] =
        "OneKeyFishing ahora comparte tus capturas bajo un ID aleatorio con tu hermandad, tu grupo y tus amigos que " ..
        "lo usan."
    L["No character names are sent, but the players you exchange with can tell which ID is yours."] =
        "No se envían nombres de personajes, pero quienes intercambian datos contigo pueden saber qué ID es el tuyo."
    L["Turn it off in Options -> AddOns -> OneKeyFishing -> Shared database."] =
        "Desactívalo en Opciones -> Accesorios -> OneKeyFishing -> Base de datos compartida."
    L["Got it"] = "Entendido"
    L["Shared database"] = "Base de datos compartida"
    L["Shared catch database is off"] = "La base de datos de capturas compartida está desactivada"
    L["Waiting for you to read the notice"] = "Esperando a que leas el aviso"
    L["Exchange unavailable: the game refuses addon messages"] =
        "Intercambio no disponible: el juego rechaza los mensajes de addons"
    L["Exchange paused: in combat"] = "Intercambio en pausa: en combate"
    L["Exchange paused: in an instance"] = "Intercambio en pausa: en una instancia"
    L["Exchange paused: loading screen"] = "Intercambio en pausa: pantalla de carga"
    L["Exchange paused: the game restricts addon messages here"] =
        "Intercambio en pausa: el juego restringe aquí los mensajes de addons"
    L["Exchange paused: the game asked to slow down"] = "Intercambio en pausa: el juego pidió ir más despacio"
    L["Nobody to exchange with right now"] = "Ahora no hay nadie con quien intercambiar"
    L["Exchange: %d players, %s ago"] = "Intercambio: %d jugadores, hace %s"
    L["Exchange: 1 player, %s ago"] = "Intercambio: 1 jugador, hace %s"
    L["Exchange: waiting for the first exchange"] = "Intercambio: esperando el primer intercambio"
    L["Bundled data: version %d, %d places"] = "Datos incluidos: versión %d, %d lugares"
    L["Records held: %d, %d places"] = "Aportaciones guardadas: %d, %d lugares"
    L["Players heard in the last hour: guild %d, group %d, friends %d, Battle.net %d"] =
        "Jugadores oídos en la última hora: hermandad %d, grupo %d, amigos %d, Battle.net %d"
    L["Players exchanged with in the last hour: %d"] = "Jugadores con intercambio en la última hora: %d"
    L["Last exchange: %s ago"] = "Último intercambio: hace %s"
    L["Last exchange: none yet"] = "Último intercambio: ninguno todavía"
    L["Traffic in the last hour: %d KB"] = "Tráfico en la última hora: %d KB"

    -- UI/Settings.lua: the Shared database page
    L["Use the shared catch database"] = "Usar la base de datos de capturas compartida"
    L["Your catches (items, counts, map cells, the average spot you fish from) are shared under a random ID."] =
        "Tus capturas (objetos, cantidades, casillas del mapa, el punto medio desde el que pescas) se comparten " ..
        "bajo un ID aleatorio."
    L["They go to addon users in your guild, group and friends list. No names or gear."] =
        "Llegan a quienes usan el addon en tu hermandad, grupo y lista de amigos. Sin nombres ni equipo."
    L["The players you exchange with can tell which ID is yours."] =
        "Quienes intercambian datos contigo pueden saber qué ID es el tuyo."
    L["Turned off: nothing is sent or received, and other players' data is not counted."] =
        "Desactivada: no se envía ni se recibe nada, y los datos de otros jugadores no se cuentan."

    -- UI/CatchHere.lua: other players' catches
    L["%d catches from %d players"] = "%d capturas de %d jugadores"

    -- UI/CatchHere.lua: items the game client does not know yet (part 3)
    L["Unknown item"] = "Objeto desconocido"
    L["The game has not shown this item yet."] = "El juego todavía no ha mostrado este objeto."
    L["Reported by %d players on this map"] = "Notificado por %d jugadores en este mapa"
    L["In the bundled data"] = "En los datos incluidos"
    L["Item ID: %d"] = "ID del objeto: %d"

    -- Channel.lua: the hidden public channel (part 3)
    L["OneKeyFishing left its hidden channel to free a chat channel slot. Try joining again."] =
        "OneKeyFishing ha salido de su canal oculto para liberar un hueco de canal de chat. Vuelve a intentarlo."

    -- UI/Settings.lua: the public channel (part 3)
    L["Use the public channel"] = "Usar el canal público"
    L["With the public channel on, they also go to every other addon user, through a hidden chat channel."] =
        "Con el canal público activado, también llegan a todos los demás usuarios del addon a través de un canal de " ..
        "chat oculto."
    L["Anyone who joins that channel by its name can see which characters in it use the addon."] =
        "Quien se una a ese canal por su nombre puede ver qué personajes del canal usan el addon."

    -- Share.lua: the public channel (part 3)
    L["OneKeyFishing now shares your catches under a random ID with other players who use it."] =
        "OneKeyFishing ahora comparte tus capturas bajo un ID aleatorio con otros jugadores que lo usan."
    L["It reaches your guild, group and friends, and anyone else through a hidden chat channel."] =
        "Llega a tu hermandad, tu grupo y tus amigos, y a cualquier otro a través de un canal de chat oculto."
    L["Public channel: in use"] = "Canal público: en uso"
    L["Public channel: in use (fallback channel %d)"] = "Canal público: en uso (canal de reserva %d)"
    L["Public channel: off"] = "Canal público: desactivado"
    L["Public channel: no free chat channel slot"] = "Canal público: no hay un hueco libre de canal de chat"
    L["Public channel: locked or refused by the game"] = "Canal público: bloqueado o rechazado por el juego"
    L["Public channel: you left it, back at the next login"] =
        "Canal público: lo has abandonado; vuelve en el próximo inicio de sesión"
    L["Public channel: waiting"] = "Canal público: en espera"
    L["Players heard in the last hour: guild %d, group %d, friends %d, Battle.net %d, channel %d"] =
        "Jugadores oídos en la última hora: hermandad %d, grupo %d, amigos %d, Battle.net %d, canal %d"

    -- Catalog.lua: the catch catalog (part 4)
    L["Unknown zone (%d)"] = "Zona desconocida (%d)"

    -- Catalog.lua: spots
    L["%s (%s)"] = "%s (%s)"
    L["No exact spot"] = "Sin lugar exacto"

    -- UI/CatalogTab.lua, UI/StatsFrame.lua, UI/CatchHere.lua: the catch catalog (part 4)
    L["Catch catalog"] = "Catálogo de capturas"
    L["Search by item name"] = "Buscar por nombre de objeto"
    L["Zones: %d"] = "Zonas: %d"
    L["Back"] = "Atrás"
    L["Place"] = "Lugar"
    L["Skill"] = "Habilidad"
    L["Counting the catch..."] = "Contando las capturas..."
    L["Nothing has been caught yet."] = "Aún no se ha pescado nada."
    L["The catalog fills with your catches, the bundled data and, with sharing on, other players' catches."] =
        "El catálogo se llena con tus capturas, los datos incluidos y, con el intercambio activado, las capturas de "
        .. "otros jugadores."
    L["You have not caught anything yet."] = "Aún no has pescado nada."
    L["No item matches the search."] = "Ningún objeto coincide con la búsqueda."
    L["No data for this item under these filters."] = "No hay datos de este objeto con estos filtros."
    L["Click an item to see where else it is caught."] = "Haz clic en un objeto para ver dónde más se pesca."

    -- UI/CatalogTab.lua: the map pin (part 4)
    L["Set a map pin here"] = "Poner una marca en el mapa aquí"

    -- Catalog.lua, UI/ItemHooks.lua, UI/Minimap.lua, UI/Settings.lua: catch chances in tooltips (part 4)
    L["%s (%d players)"] = "%s (%d jugadores)"
    L["Caught in:"] = "Se pesca en:"
    L["Likely catch here:"] = "Captura probable aquí:"
    L["Show catch chances in tooltips"] = "Mostrar probabilidades de captura en las descripciones"

    -- UI/CatchHere.lua, UI/CatalogTab.lua: the Water filter (part 4)
    L["Water: %s"] = "Agua: %s"
    L["Everywhere"] = "En todas partes"
    L["Open water"] = "Aguas abiertas"
    L["Pools"] = "Bancos"
    -- Fishing/Sound.lua, UI/Settings.lua, UI/Minimap.lua: the fishing sounds (spec 013)
    L["Sound effects"] = "Efectos de sonido"
    L["Play fishing sounds"] = "Reproducir sonidos de pesca"
    L["A bell rings when you cast, and a sound plays when you hook."] =
        "Suena una campana al lanzar y un sonido cuando enganchas."
    L["A notification follows when the loot holds an Uncommon or better item."] =
        "Sigue una notificación cuando el botín tiene un objeto poco común o mejor."
    L["Only while fishing mode is on; silent in a fight."] = "Solo con el modo de pesca activo; en silencio en combate."
    L["Turn fishing sounds on"] = "Activar sonidos de pesca"
    L["Turn fishing sounds off"] = "Desactivar sonidos de pesca"
    -- UI/Settings.lua: the volume of the fishing sounds (spec 013)
    L["Volume"] = "Volumen"
    L["%d%%"] = "%d%%"
    -- UI/Settings.lua: game sound in the background while fishing (spec 013)
    L["Fishing sound in the background"] = "Sonido de pesca en segundo plano"
    L["All game sound keeps playing while the game window is in the background."] =
        "Todo el sonido del juego sigue sonando con la ventana del juego en segundo plano."
    L["Only while fishing mode is on; your own game setting comes back when the mode ends."] =
        "Solo con el modo de pesca activo; tu propio ajuste del juego vuelve al terminar el modo."
    -- UI/Settings.lua: the splash focus (spec 013)
    L["Splash focus while fishing"] = "Destacar el chapoteo al pescar"
    L["Music, ambience and dialog are silenced and sound effects raised, so the bobber's splash stands out."] =
        "La música, el ambiente y los diálogos se silencian y los efectos suben, para que destaque el chapoteo del " ..
        "corcho."
    L["Lifted in a fight; everything comes back when fishing mode ends."] =
        "Se quita en combate; todo vuelve al terminar el modo de pesca."
    -- Item kinds (spec 014)
    L["Fish"] = "Peces"
    L["Containers"] = "Contenedores"
    L["Potions & drinks"] = "Pociones y bebidas"
    L["Reagents & herbs"] = "Componentes y hierbas"
    L["Other"] = "Otros"
    L["Trophies"] = "Trofeos"
    L["Quest"] = "Objetos de misión"
    L["%s (%d/%d)"] = "%s (%d/%d)"
    L["New trophy: %s (%d/%d)"] = "Nuevo trofeo: %s (%d/%d)"
    L["Best places"] = "Mejores lugares"
    L["Catalog"] = "Catálogo"
    L["Level"] = "Nivel"
    L["No subzone"] = "Sin subzona"
    L["Safe for me: %s"] = "Seguro para mí: %s"
    L["A town of the Alliance"] = "Una ciudad de la Alianza"
    L["A town of the Horde"] = "Una ciudad de la Horda"
    L["Every spot here is in a town of the other faction."] =
        "Todos los puntos de aquí están en una ciudad de la otra facción."
    L["On"] = "Sí"
    L["Off"] = "No"
    L["Continent: %s"] = "Continente: %s"
    L["Nothing matches the filters."] = "Nada coincide con los filtros."
    L["%d%% of the catch here has no price: the gold may be higher."] =
        "El %d%% de la captura aquí no tiene precio: el oro puede ser mayor."
    L["%s: %s chance, %s each, %d%% of the gold"] = "%s: %s de probabilidad, %s cada uno, %d%% del oro"
    L["Kinds: All"] = "Tipos: Todos"
    L["Kinds: %d of %d"] = "Tipos: %d de %d"
    L["The kind filter hides every item."] = "El filtro de tipos oculta todos los objetos."
    L["The kind filter hides the matches."] = "El filtro de tipos oculta las coincidencias."
    L["Sort: %s"] = "Orden: %s"
    L["Name"] = "Nombre"
    L["No price"] = "Sin precio"

    -- Auctionator as a price source (specs/019-auctionator-prices): Auction.lua, Settings.lua, StatsFrame.lua
    L["Prices come from Auctionator."] = "Los precios vienen de Auctionator."
    L["Auction prices"] = "Precios de subasta"
    L["Take prices from Auctionator"] = "Tomar los precios de Auctionator"
    L["Show the Fish tab on the auction house"] = "Mostrar la pestaña «Peces» en la casa de subastas"
    L["The scan stays in the statistics window, the minimap menu and /okf scan."] =
        "El escaneo sigue en la ventana de estadísticas, el menú del minimapa y /okf scan."
    L["Auctionator is not installed."] = "Auctionator no está instalado."
    L["This version of Auctionator is not supported."] = "Esta versión de Auctionator no es compatible."
    L["Auctionator failed this session: the addon's own scan is in use."] =
        "Auctionator ha fallado en esta sesión: se usa el escaneo propio del addon."
    L["Prices come from the addon's own scan (last scan %s)."] =
        "Los precios vienen del escaneo propio del addon (último escaneo: %s)."
    L["Prices come from the addon's own scan (no scan yet)."] =
        "Los precios vienen del escaneo propio del addon (aún sin escaneo)."
    L["Auction prices are off: catch values use vendor prices."] =
        "Los precios de subasta están desactivados: el valor de las capturas usa precios de vendedor."
    L["Your catches: %d priced by Auctionator, %d by the addon's scan, %d at vendor price, %d without a price."] =
        "Tus capturas: %d con precio de Auctionator, %d con precio del escaneo del addon, %d solo con precio " ..
        "de vendedor, %d sin precio."
    L["Values: higher of vendor and Auctionator price."] =
        "Valores: el mayor entre precio de vendedor y de Auctionator."
    L["%d of your catches have no Auctionator price: run its scan."] =
        "%d de tus capturas no tienen precio en Auctionator: ejecuta su escaneo."

    -- Camp bonus tag and filter values (specs/020-camp-buffs): Catalog.lua
    L["Fishing Rack bonus"] = "Bonificación del soporte de pesca"
    L["Fishing Hut bonus"] = "Bonificación de la cabaña de pesca"
    L["Bonus catch: comes only with the buff of a Fishing Rack (Uncommon Fishing)."] =
        "Captura de bonificación: solo sale con el beneficio de un soporte de pesca (Pesca poco común)."
    L["Bonus catch: comes only with the buff of a Fishing Hut (Rare Fishing)."] =
        "Captura de bonificación: solo sale con el beneficio de una cabaña de pesca (Pesca rara)."
    L["Bonus catch: comes only with the buff of a Fishing Rack or a Fishing Hut."] =
        "Captura de bonificación: solo sale con el beneficio de un soporte de pesca o de una cabaña de pesca."
    L["%s with the bonus"] = "%s con bonificación"
    L["All catches"] = "Todas las capturas"
    L["No camp bonus"] = "Sin bonificación de campamento"
    L["Fishing Rack"] = "Soporte de pesca"
    L["Fishing Hut"] = "Cabaña de pesca"

    -- The Camp bonus filter button (specs/020-camp-buffs): CatchHere.lua, CatalogTab.lua
    L["Camp bonus"] = "Bonif. de campamento"
    L["Show the catches made with a camp bonus: the fishing buff of a Fishing Rack or a Fishing Hut by a campfire."] =
        "Muestra las capturas hechas con una bonificación de campamento: el beneficio de pesca de un soporte de " ..
        "pesca o una cabaña de pesca colocados junto a una hoguera."
    L["\"No camp bonus\" also holds older catches for which the bonus is not known."] =
        "«Sin bonificación de campamento» también incluye capturas antiguas cuya bonificación no se conoce."

    -- The camp bonus notices and their setting (specs/020-camp-buffs): Camp.lua, Settings.lua
    L["The Fishing Rack bonus ends in 5 minutes."] = "La bonificación del soporte de pesca termina en 5 minutos."
    L["The Fishing Rack bonus has ended."] = "La bonificación del soporte de pesca ha terminado."
    L["The Fishing Hut bonus ends in 5 minutes."] = "La bonificación de la cabaña de pesca termina en 5 minutos."
    L["The Fishing Hut bonus has ended."] = "La bonificación de la cabaña de pesca ha terminado."
    L["Warn when a camp bonus is ending"] = "Avisar cuando termine una bonificación de campamento"

    -- The camp bonus rows of the statistics (specs/020-camp-buffs): StatsFrame.lua
    L["Casts with a camp bonus"] = "Lanzamientos con bonificación de campamento"
    L["Bonus catches"] = "Capturas de bonificación"

    -- The Camp bonus button and Bonus catches only (spec 020 follow-up): Catalog.lua, CatchHere.lua
    L["Bonus catches only"] = "Solo capturas de bonificación"
    L["Camp bonus: All"] = "Campamento: Todo"
    L["Camp bonus: No bonus"] = "Campamento: Sin bonif."
    L["Camp bonus: Bonus only"] = "Campamento: Solo bonif."
    L["Camp bonus: Rack"] = "Campamento: Soporte"
    L["Camp bonus: Hut"] = "Campamento: Cabaña"
    L["No bonus catch has been recorded here yet."] = "Aún no hay capturas de bonificación aquí."
    L["No bonus catch has been recorded yet."] = "Aún no hay capturas de bonificación."

    -- Import and export (specs/027-import-export): UI/TransferPage.lua
    L["Import and export"] = "Importar y exportar"
    L["Import"] = "Importar"
    L["Import a string"] = "Importar un texto"
    L["Export my data"] = "Exportar mis datos"
    L["Move catch data between players without both being online: export it, send the text, import it."] =
        "Pasa datos de pesca entre jugadores sin que ambos estén conectados: expórtalos, envía el texto e impórtalo."
    L["Imported data counts even with the shared database off."] =
        "Los datos importados cuentan aunque la base de datos compartida esté desactivada."
    L["Data you imported still counts."] = "Los datos que importaste siguen contando."
    L["Preparing..."] = "Preparando..."
    L["Nothing to export yet: catch some fish first."] = "Aún no hay nada que exportar: pesca algo primero."
    L["Your own data is still being prepared: choose Export my data again in a minute."] =
        "Tus propios datos aún se están preparando: vuelve a elegir Exportar mis datos dentro de un minuto."
    L["%d records, %d KB. Press Ctrl+C to copy, then paste it where the other player can read it."] =
        "%d registros, %d KB. Pulsa Ctrl+C para copiar y pégalo donde el otro jugador pueda leerlo."
    L["It holds anonymous IDs and catch counts per place, no names."] =
        "Contiene identificadores anónimos y capturas por lugar, sin nombres."
    L["Importing: %d of %d records checked..."] = "Importando: %d de %d registros comprobados..."
    L["Paste a string with Ctrl+V, then press Import."] = "Pega un texto con Ctrl+V y pulsa Importar."
    L["Pasted %d KB. Press Import."] = "Pegados %d KB. Pulsa Importar."
    L["No catch data found in the text."] = "No se han encontrado datos de pesca en el texto."
    L["The text is incomplete: copy the whole string again."] =
        "El texto está incompleto: vuelve a copiar el texto entero."
    L["This string comes from a newer version of the addon: update OneKeyFishing."] =
        "Este texto viene de una versión más reciente del addon: actualiza OneKeyFishing."
    L["The text is damaged: copy the whole string again."] = "El texto está dañado: vuelve a copiar el texto entero."
    L["Imported: %d new, %d already known, %d your own, %d refused."] =
        "Importado: %d nuevos, %d ya conocidos, %d propios, %d rechazados."

    -- The Luremaster switch and its tooltip line (spec 028): Catalog.lua
    L["Luremaster: Off"] = "Maestro de los cebos: No"
    L["Luremaster: Rank 1"] = "Maestro de los cebos: rango 1"
    L["Luremaster: Rank 2"] = "Maestro de los cebos: rango 2"
    L["Without Luremaster: %s, with rank %d: %s"] = "Sin Maestro de los cebos: %s, con rango %d: %s"

    -- The Luremaster button's menu and tooltip (spec 028): CatchHere.lua
    L["Rank %d"] = "Rango %d"
    L["Rank %d (yours)"] = "Rango %d (el tuyo)"
    L["Adds the extra fish of the Luremaster talent at the chosen rank to the chances, pieces and gold per hour."] =
        "Suma los peces extra del talento Maestro de los cebos, en el rango elegido, a las probabilidades, las " ..
        "piezas y el oro por hora."

    -- The Luremaster rows of the statistics (spec 028): StatsFrame.lua
    L["Luremaster extra fish"] = "Maestro de los cebos: peces extra"
    L["Luremaster value"] = "Maestro de los cebos: valor"
    L["Extra pieces the Luremaster talent brought."] = "Piezas extra que trajo el talento Maestro de los cebos."
    L["Value of the extra pieces of the Luremaster talent."] =
        "Valor de las piezas extra del talento Maestro de los cebos."

    -- The Luremaster notice and its setting (spec 028): Fishing/Luremaster.lua, Settings.lua
    L["Luremaster works only with a lure on the pole, and there is none in your bags."] =
        "Maestro de los cebos solo funciona con un cebo en la caña, y no tienes ninguno en las bolsas."
    L["Warn when Luremaster has no lure"] = "Avisar cuando Maestro de los cebos no tenga cebo"

    -- The notifications page, the toasts' place and the warning sound (spec 034): Settings.lua, Toast.lua
    L["Notifications"] = "Notificaciones"
    L["Warnings"] = "Advertencias"
    L["Show a notice when nothing is caught"] = "Mostrar un aviso cuando no se capture nada"
    L["Show a notice for a new trophy"] = "Mostrar un aviso de trofeo nuevo"
    L["Fishing sounds: %s. Warning sound: %s."] = "Sonidos de pesca: %s. Sonido de advertencia: %s."
    L["Position"] = "Posición"
    L["Move notifications"] = "Mover notificaciones"
    L["Drag to place the notifications."] = "Arrastra para colocar las notificaciones."
    L["A notice"] = "Un aviso"
    L["Good news"] = "Buenas noticias"
    L["A warning"] = "Una advertencia"
    L["Done"] = "Hecho"
    L["Reset"] = "Restablecer"
    L["Notifications cannot be moved in combat."] = "Las notificaciones no se pueden mover en combate."
    L["Play a sound with warnings"] = "Reproducir un sonido con las advertencias"
    L["Red warnings (skill cap, camp bonus, Luremaster) play the game's warning sound. Silent in a fight."] =
        "Un aviso rojo sobre el máximo de habilidad, una bonificación de campamento o Maestro de los cebos " ..
        "reproduce el sonido de advertencia del juego. Sin sonido en combate."
    L["now"] = "ahora"
    L["in %d d"] = "en %d d"
    L["in %d d %d h"] = "en %d d %d h"
    L["in %d h"] = "en %d h"
    L["in %d h %d min"] = "en %d h %d min"
    L["in %d min"] = "en %d min"
    L["Extravaganza"] = "Concurso de pesca"
    L["Stranglethorn Fishing Extravaganza %s"] = "Concurso de pesca de Tuercespina %s"
    L["The Extravaganza has begun"] = "El concurso de pesca ha comenzado"
    L["The first winner is announced"] = "Se ha anunciado el primer ganador"
    L["The schools are gone; Riggle Bassbait takes fish until %s"] =
        "Los bancos se han ido; Riggle Bassbait acepta peces hasta las %s"
    L["Master Angler"] = "Maestro pescador"
    L["Tastyfish %d/%d"] = "Pez sabroso %d/%d"
    L["Bring them to Riggle"] = "Llévaselos a Riggle"
    L["~%s to 40"] = "~%s para 40"
    L["%s left"] = "quedan %s"
    L["Riggle Bassbait"] = "Riggle Bassbait"
    L["40 Speckled Tastyfish: bring them to Riggle Bassbait"] =
        "40 Peces sabrosos moteados: llévaselos a Riggle Bassbait"
    L["Master Angler until %s"] = "Maestro pescador hasta %s"
    L["The realm's time is not known yet"] = "La hora del reino aún no se conoce"
    L["Next contest: %s (%s)"] = "Próximo concurso: %s (%s)"
    L["Extravaganza: %s"] = "Concurso de pesca: %s"
    L["The contest is on: %s left"] = "El concurso está en marcha: quedan %s"
    L["Extravaganza: on, %s left"] = "Concurso de pesca: en marcha, quedan %s"
    L["Extravaganza: turn in until %s"] = "Concurso de pesca: entrega hasta las %s"
    L["Fishing %d or more keeps the fish from escaping."] = "Pesca %d o más evita que los peces se escapen."
    L["Restart the game to finish the update."] = "Reinicia el juego para terminar la actualización."
    L["Fishing skill %d"] = "Habilidad de pesca %d"
    L["No Fishing skill"] = "Sin habilidad de pesca"
    L["A fishing pole"] = "Una caña de pescar"
    L["Buy a fishing pole from a fishing supplier"] = "Compra una caña de pescar a un proveedor de pesca"
    L["Lures: %d"] = "Cebos: %d"
    L["Bring lures: they raise the catch"] = "Lleva cebos: mejoran la captura"
    L["Free bag slots: %d"] = "Huecos libres en las bolsas: %d"
    L["Free at least %d bag slots"] = "Libera al menos %d huecos en las bolsas"
    L["Stranglethorn Fishing Extravaganza"] = "Concurso de pesca de Tuercespina"
    L["Contest"] = "Concurso"
    L["Guide"] = "Guía"
    L["Preparation"] = "Preparación"
    L["Where to fish"] = "Dónde pescar"
    L["Tastyfish"] = "Pez sabroso"
    L["No contest data yet"] = "Aún no hay datos del concurso"
    L["Speckled Tastyfish on the contest map: %d"] = "Peces sabrosos moteados en el mapa del concurso: %d"
    L["Rare fish in the bags: %s"] = "Peces raros en las bolsas: %s"
    L["Winners heard on your layer: %d"] = "Ganadores oídos en tu capa: %d"
    L["Jang"] = "Jang"
    L["Fishbot 5000"] = "Fishbot 5000"
    L["takes the 40 Speckled Tastyfish"] = "acepta los 40 Peces sabrosos moteados"
    L["trades the coins for prizes"] = "cambia las monedas por premios"
    L["takes the rare fish"] = "acepta los peces raros"
    L["Rules"] = "Reglas"
    L["Catch 40 Speckled Tastyfish and bring them to Riggle Bassbait in Booty Bay."] =
        "Pesca 40 Peces sabrosos moteados y llévaselos a Riggle Bassbait en Bahía del Botín."
    L["The first 250 players of each game mode win."] = "Ganan los primeros 250 jugadores de cada modo de juego."
    L["The schools show along the coast of Stranglethorn Vale on Sundays, 14:00 to 16:00 realm time."] =
        "Los bancos aparecen en la costa de la Vega de Tuercespina los domingos, de 14:00 a 16:00 hora del reino."
    L["Riggle takes fish one hour longer. The Tastyfish expire after 4 hours."] =
        "Riggle acepta peces una hora más. Los Peces sabrosos caducan a las 4 horas."
    L["Bring lures, set your Hearthstone in Booty Bay and free a few bag slots."] =
        "Lleva cebos, vincula tu piedra de hogar en Bahía del Botín y libera algunos huecos en las bolsas."
    L["The coast has monsters, and on a PvP game mode other players."] =
        "En la costa hay monstruos y, en un modo de juego JcJ, otros jugadores."
    L["A farther camera shows more of the water: click %s or type %s."] =
        "Una cámara más lejana muestra más agua: pulsa %s o escribe %s."
    L["Water walking takes you to the schools on the water: %s."] = "Caminar sobre el agua te lleva a los bancos: %s."
    L["Farther camera"] = "Cámara más lejana"
    L["Default camera"] = "Cámara predeterminada"
    L["Rare fish"] = "Peces raros"
    L["A rare contest fish can bite at the schools; Fishbot 5000 trades it for a reward."] =
        "En los bancos puede picar un pez raro del concurso; Fishbot 5000 lo cambia por una recompensa."
    L["Rewards"] = "Recompensas"
    L["The winner gets the Arcanite Fishing Pole, an Extravagant Extravaganza Coin and a title."] =
        "El ganador recibe la Caña de pescar de arcanita, una Moneda extravagante del concurso y un título."
    L["Jang trades the coins for prizes and coin bags."] = "Jang cambia las monedas por premios y bolsas de monedas."
    L["Rare fish and their rewards"] = "Peces raros y sus recompensas"
    L["The winner's rewards, Jang's prizes and coin bags"] =
        "Recompensas del ganador, premios de Jang y bolsas de monedas"
    L["Where the NPCs stand"] = "Dónde están los PNJ"
    L["Rare fish: %s! Fishbot 5000 gives %s for it. Expires in 4 h"] =
        "¡Pez raro: %s! Fishbot 5000 te da %s por él. Caduca en 4 h"
    L["Rare fish: %s! Expires in 4 h"] = "¡Pez raro: %s! Caduca en 4 h"
    L["You are this week's Master Angler!"] = "¡Eres el Maestro pescador de esta semana!"
    L["Extravaganza helper"] = "Ayudante del concurso de pesca"
    L["Notices, the Tastyfish counter, the pin on Riggle and the catch areas of the Sunday contest."] =
        "Avisos, el contador de Peces sabrosos, la marca en Riggle y las zonas de captura del concurso del domingo."
    L["The window and /okf event work with the helper off too."] =
        "La ventana y /okf event funcionan también con el ayudante desactivado."
    L["Notices before the start"] = "Avisos antes del inicio"
    L["A day, an hour, 30 minutes and 5 minutes before the start."] =
        "Un día, una hora, 30 minutos y 5 minutos antes del inicio."
    L["Notices during the contest"] = "Avisos durante el concurso"
    L["The start, the first winner and the end."] = "El inicio, el primer ganador y el final."
    L["Show the Tastyfish counter under the indicator"] = "Mostrar el contador de Peces sabrosos bajo el indicador"
    L["During the contest in Stranglethorn Vale."] = "Durante el concurso en la Vega de Tuercespina."
    L["Show the Tastyfish counter in the compact statistics"] =
        "Mostrar el contador de Peces sabrosos en las estadísticas compactas"
    L["During the contest in Stranglethorn Vale, and the title's end while it lasts."] =
        "Durante el concurso en la Vega de Tuercespina, y el fin del título mientras dure."
    L["Pin Riggle at 40"] = "Marcar a Riggle a los 40"
    L["Once per contest, when the bags first hold 40 Speckled Tastyfish."] =
        "Una vez por concurso, cuando las bolsas tienen por primera vez 40 Peces sabrosos moteados."
    L["Show catch areas on the maps"] = "Mostrar las zonas de captura en los mapas"
    L["Where players of the addon caught Speckled Tastyfish, on the world map and the minimap:"] =
        "Dónde pescaron Peces sabrosos moteados los jugadores del addon, en el mapa del mundo y el minimapa:"
    L["Green: the most"] = "Verde: la mayoría"
    L["Yellow: many"] = "Amarillo: muchos"
    L["Orange: some"] = "Naranja: algunos"
    L["Red: few"] = "Rojo: pocos"
    L["Paler: from one player only"] = "Más pálido: de un solo jugador"
    L["On contest day"] = "El día del concurso"
    L["Always"] = "Siempre"
    L["Sunday"] = "domingo"
    L["Monday"] = "lunes"
    L["Tuesday"] = "martes"
    L["Wednesday"] = "miércoles"
    L["Thursday"] = "jueves"
    L["Friday"] = "viernes"
    L["Saturday"] = "sábado"
    L["%d:%02d AM"] = "%d:%02d a. m."
    L["%d:%02d PM"] = "%d:%02d p. m."

    -- Fishing pools (spec 040)
    L["Fishing pools"] = "Bancos de peces"
    L["Fishing pool notices"] = "Avisos de bancos de peces"
    L["Hover a fishing pool with the mouse before you cast: its catches are then counted apart."] =
        "Pasa el ratón sobre un banco de peces antes de lanzar: sus capturas se cuentan aparte."
    L["Fishing pool nearby: %s"] = "Banco de peces cerca: %s"
    L["This zone has fishing pools."] = "En esta zona hay bancos de peces."
    L["This subzone has fishing pools."] = "En esta subzona hay bancos de peces."
    L["This spot has fishing pools."] = "En este lugar hay bancos de peces."
    L["Show fishing pools on the maps"] = "Mostrar los bancos de peces en los mapas"
    L["Fishing pools: %d spots"] = "Bancos de peces: %d puntos"
    L["Nearest fishing pool"] = "Banco de peces más cercano"
    L["Confirmed by players"] = "Confirmado por jugadores"
    L["Possible spot"] = "Punto posible"
end)
