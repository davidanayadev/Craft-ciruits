# Spec 020 — Menús: principal, mundos, pausa, opciones y pantalla de carga

| Campo | Valor |
|---|---|
| **Estado** | Hecho (2026-12-01; pruebas manuales M1 y M2 del plan §6 correctas, 60 FPS en Alta en Android; R-020-48 añadido el 2026-11-30 tras la prueba M1: los FPS fuera del menú, que pausa) |
| **Tarea(s) ACTION_PLAN** | 4.2 |
| **Fuentes** | ACTION_PLAN.md Tarea 4.2 (y 0.3 para la sensibilidad, 4.3 para el audio) · PMV.md §2.1 ("Movimiento": umbral ajustable en opciones), §2.3, §3.2, §4.5 gancho 8, §10 ("Menú de juego", "Dónde se equipa", "Menús") · BALANCE.md §5.2, §7.2, §11 ("Controles y sensación") · SPECS.md §21.1 (lore), §23.1 (demo: un mundo; desbloqueo: todos los mundos; los mundos de la demo se conservan), §26 (partida = mundo) · architecture.md §5, §6, §9.5, §10.1, §10.2 · Spec 009 (R-009-07, pantalla de carga) · Spec 010 (R-010-15, R-010-17, R-010-18, R-010-19, R-010-34, R-010-45, R-010-49, R-010-51, R-010-55, R-010-65, preguntas 7 y 8) · Spec 018 (R-018-23, R-018-32, R-018-33) · Spec 019 (toast `FEEDBACK`) · Constitución P2, P4, P8, P10, P11, P12, P14 |
| **Depende de** | 009 (`LoadingScreen`, `ZoneLoader`), 010 (`SaveManager`, `SaveFlow`, `ISaveStore`, `IStore`), 018 (`GameMenuScreen`, `GameMenuFlow`), 019 (toasts) |
| **Rama** | `feat/020-menus-options` |

## 1. Objetivo

Dar al juego la entrada y la salida que tiene cualquier juego para móvil: un menú principal para continuar, una lista
de mundos para jugar, crear o borrar, una pausa de verdad dentro del menú "•••" con guardar y salir al menú, unas
opciones que se recuerdan (volumen, calidad gráfica y el umbral de carrera del joystick, que PMV §2.1 promete
ajustable) y una pantalla de carga que enseña progreso y consejos. Hoy el juego entra directo en la base, el "•••" no
pausa y no hay ajustes.

Los mundos se gestionan como en el juego completo (SPECS §26: partida = mundo), pero el número máximo sale de los
derechos del Perfil: la demo admite uno (SPECS §23.1) y el desbloqueo de v1.1 lo subirá sin tocar el juego (PMV §4.5
gancho 8). Así crear un mundo nuevo nunca sobrescribe otro sin que el jugador lo borre antes.

## 2. Historias

- Como jugador, quiero un menú al abrir el juego para continuar mi último mundo con un toque.
- Como jugador, quiero ver mis mundos, jugar el que elija y borrar el que ya no quiero, sabiendo que borrar no se
  deshace y que mi Perfil se queda.
- Como jugador de la demo, quiero entender por qué no puedo crear otro mundo y qué hacer para empezar de nuevo.
- Como jugador en la zona, quiero pausar sin que me maten mientras miro el menú, y salir al menú guardando.
- Como jugador, quiero bajar la música, bajar la calidad si el móvil va lento y elegir cuánto hay que empujar el
  joystick para correr, y que el juego lo recuerde.
- Como jugador que viaja, quiero ver que la carga avanza y leer un consejo mientras espero.

## 3. Requisitos (EARS)

### 3.1 Menú principal

| ID | Requisito | Fuente |
|---|---|---|
| R-020-01 | WHEN the game starts, THE game SHALL show the main menu first: no zone SHALL load, no World SHALL be applied and no robot SHALL drain battery until the player chooses to play. | ACTION_PLAN 4.2 — pregunta 1 |
| R-020-02 | WHERE at least one playable World exists, THE main menu SHALL show "Continuar" as its first button; WHEN it is pressed, THE game SHALL load the World with the latest save time in its header and start where it was saved. | ACTION_PLAN 4.2, R-010-17 (`saved_at`), R-010-34 |
| R-020-03 | WHERE no World exists, THE main menu SHALL show "Jugar" in place of "Continuar"; WHEN it is pressed, THE game SHALL create a new World as in R-020-14 and start in the base. | ACTION_PLAN 4.2, R-010-19 |
| R-020-04 | WHERE at least one World exists, THE main menu SHALL show "Mundos", which opens the world list of §3.2. | SPECS §26 — decisión 2026-11-29 (pregunta 2) |
| R-020-05 | WHEN "Opciones" is pressed in the main menu, THE game SHALL open the options screen of §3.4, and closing it SHALL return to the main menu. | ACTION_PLAN 4.2 |
| R-020-06 | WHEN "Salir" is pressed in the main menu, THE game SHALL close. | ACTION_PLAN 4.2 |
| R-020-07 | WHILE the main menu shows with nothing open over it, THE pause action and the Android back action SHALL do nothing; WHILE a screen is open over it (world list, options, confirmation), they SHALL close that screen. | architecture §9.5, `quit_on_go_back` (`test_project_settings.gd`) — pregunta 7 |
| R-020-08 | THE main menu SHALL show a background image of a robot in a post-apocalyptic setting. | ACTION_PLAN 4.2 — pregunta 6 |
| R-020-09 | IF the Profile has a `schema_version` newer than the game knows, THEN THE main menu SHALL show the notice of R-010-55 and offer only "Opciones" and "Salir". | R-010-55 |
| R-020-10 | WHEN the player starts or continues a game from the main menu or the world list, THE loading screen of §3.5 SHALL cover the screen until the robot stands in its zone. | R-009-07 |

### 3.2 Lista de mundos

| ID | Requisito | Fuente |
|---|---|---|
| R-020-11 | THE world list SHALL show every World of the save store, each with its name and the date and time of its last save, newest first. | SPECS §26, R-010-17, R-010-18 — pregunta 15 |
| R-020-12 | WHEN a playable World is chosen in the list and "Jugar" is pressed, THE game SHALL load that World and start where it was saved. | SPECS §26, R-010-34 |
| R-020-13 | THE maximum number of Worlds SHALL come from the entitlements through `IStore`: without the full-game entitlement it SHALL be the demo's (one World, SPECS §23.1), read from a data resource, never a literal in code; in the MVP `LocalStore` always answers demo. | SPECS §23.1, PMV §4.5 gancho 8, architecture §10.1 — pregunta 16 |
| R-020-14 | WHEN "Nuevo mundo" is pressed with fewer Worlds than the maximum, THE game SHALL create a World with a new `world_id`, a random seed, the `NORMAL` ruleset and an automatic name, write it at once and start in the base, leaving every other World unchanged. | R-010-19, SPECS §26 — pregunta 15 |
| R-020-15 | WHILE the number of Worlds is at the maximum or above it, THE world list SHALL disable "Nuevo mundo" and explain with a translated text that the demo holds one world and that one must be deleted to create another. | SPECS §23.1 — decisión 2026-11-29 (pregunta 2) |
| R-020-16 | IF there are more Worlds than the maximum, THEN every one SHALL stay playable and none SHALL be deleted or hidden; only creating SHALL be blocked. | SPECS §23.1 ("los mundos creados en la demo se conservan", "nunca se quita lo que ya era gratis") — pregunta 16 |
| R-020-17 | WHEN "Borrar" is pressed on a World, THE game SHALL ask for confirmation naming that World and saying that it cannot be undone and that the Profile stays; WHEN the player confirms, THE game SHALL delete the World and its backup; WHEN the player cancels, nothing SHALL change. | R-010-15, R-010-51, spec 010 pregunta 8 |
| R-020-18 | IF a World has a `schema_version` newer than the game knows, THEN THE world list SHALL show it as not playable with the notice of R-010-55, "Borrar" SHALL set it aside instead of deleting it, and once aside it SHALL no longer count toward the maximum. | R-010-55, spec 010 pregunta 7 — pregunta 12 |
| R-020-19 | IF both copies of a World are damaged, THEN THE game SHALL set it aside as in R-010-49, show its notice once and leave it out of the list. | R-010-49 |
| R-020-20 | THE Profile SHALL not change when a World is created, played or deleted. | R-010-15, PMV §4.5 gancho 1 |
| R-020-21 | WHEN the world list closes, THE game SHALL return to the main menu, which SHALL show "Jugar" if no World is left. | ACTION_PLAN 4.2 ("navegación entre menús") |

Esta sección sustituye la parte de R-010-18 que decía "en el PMV el juego usa el único", y la regla de
`SaveManager.load_game()` de jugar el primero de varios. El botón "Mundo nuevo" de depuración (R-010-65) sigue igual:
borra el mundo en curso y crea otro.

### 3.3 Menú de juego y pausa

| ID | Requisito | Fuente |
|---|---|---|
| R-020-22 | THE game menu of spec 018 ("•••") SHALL show the buttons "Continuar", "Guardar", "Opciones" and "Salir al menú" above the notice list, over a dark overlay that covers the game. | ACTION_PLAN 4.2, R-018-23, PMV §10 ("Menú de juego") |
| R-020-23 | WHILE the game menu is open, THE World SHALL be frozen: the robot SHALL not drain battery, move or take hits, and enemies SHALL not move or attack, as during a travel. | ACTION_PLAN 4.2 ("Menú de pausa"), R-009-07 — pregunta 3 |
| R-020-24 | WHILE any other screen is open (inventory, bench, container, placement), THE World SHALL keep running as today. | PMV §10 ("Dónde se equipa": sin pausar el juego) — pregunta 3 |
| R-020-25 | WHILE the game menu is open, THE real-time clocks (expiry of dropped items, generator batteries) SHALL keep counting, as they do with the app closed. | BALANCE §5.2, §7.2 |
| R-020-26 | WHEN "Continuar" is pressed, or the menu is closed by any path of spec 018 (the "•••" button, back, a tap outside), THE game menu SHALL close and the World SHALL run again. | ACTION_PLAN 4.2, R-018-23 |
| R-020-27 | WHEN the pause action (Escape) or the Android back action arrives with no screen open, a live robot and no travel or transfer screen in progress, THE game SHALL open the game menu. | ACTION_PLAN 4.2, architecture §9.5 |
| R-020-28 | WHEN "Guardar" is pressed, THE game SHALL save the World at once and show "Partida guardada" as a `FEEDBACK` toast; IF the save fails, THEN THE game SHALL show the save error of R-010-45 instead. | ACTION_PLAN 4.2, spec 010 (límites: "Guardar" del menú de pausa), spec 019 — pregunta 11 |
| R-020-29 | WHEN "Salir al menú" is pressed, THE game SHALL save the World and then show the main menu, with no zone, robot, enemy, pool or dropped item of that game left in the tree. | ACTION_PLAN 4.2 — pregunta 1 |
| R-020-30 | IF the save of "Salir al menú" fails, THEN THE game SHALL stay in the game menu and show the save error of R-010-45. | Constitución §2 (errores), R-010-45 |
| R-020-31 | WHEN a game starts again from the main menu after "Salir al menú", THE notice list and the toasts SHALL start empty. | R-018-32 — pregunta 13 |
| R-020-32 | WHEN the app goes to the background during a game, with a live robot and no travel or transfer screen in progress, THE game SHALL open the game menu if it is not open, so the game is paused on return. | ACTION_PLAN 4.2 — pregunta 8 |

### 3.4 Opciones

| ID | Requisito | Fuente |
|---|---|---|
| R-020-33 | THE options screen SHALL be the same one from the main menu and from the game menu, and SHALL offer the volume of master, music and SFX, the graphics quality (Baja, Media, Alta) and the joystick sensitivity. | ACTION_PLAN 4.2 |
| R-020-34 | WHEN a setting changes, THE game SHALL apply it at once, with no "Apply" button. | ACTION_PLAN 4.2 |
| R-020-35 | WHEN the options screen closes, THE game SHALL write the settings to `user://settings.cfg` with `ConfigFile`, apart from the Profile and the Worlds; they SHALL outlive closing the app and creating or deleting a World. | architecture §10.2, BALANCE §11 (nota) |
| R-020-36 | WHEN the game starts, THE game SHALL read `user://settings.cfg` and apply it before the main menu shows; IF the file does not exist, THEN every setting SHALL take its default from BALANCE §11. | architecture §10.2, BALANCE §11 |
| R-020-37 | IF a value of `user://settings.cfg` is missing, of the wrong type or out of its range, THEN THE game SHALL use the default of that value, report it with `push_warning` and keep the other values; it SHALL never build an object from the file. | Constitución §2 (errores), architecture §10.2 (nunca cargar recursos desde `user://`) — pregunta 10 |
| R-020-38 | THE audio bus layout SHALL have the buses Master, Music and SFX, with Music and SFX sending to Master; each volume option SHALL set its bus within the range and steps of BALANCE §11, and 0 SHALL mute it. | ACTION_PLAN 4.2, 4.3 (`AudioManager`, `set_volume(category, value)`) — preguntas 4 y 5 |
| R-020-39 | WHEN a graphics quality is chosen, THE game SHALL apply its preset (directional shadows, their size, MSAA and 3D render scale, with values from BALANCE §11 in a data resource) to the loaded zone and to every zone loaded after it. | ACTION_PLAN 4.2, PMV §3.2, Constitución P12 — pregunta 4 |
| R-020-40 | THE joystick sensitivity SHALL set the run threshold of the touch joystick within the range and steps of BALANCE §11, starting from its default (80 %); THE walk-back threshold SHALL stay below it by the margin of BALANCE §11 and never under the dead zone; running with the run action (Shift) SHALL not change. | PMV §2.1, BALANCE §11, ACTION_PLAN 0.3 — pregunta 4 |
| R-020-41 | THE settings SHALL belong to the device: they SHALL not be saved in the Profile or a World, and no autoload SHALL keep per-player state for them. | architecture §5, §10.2, Constitución P4 — pregunta 10 |

### 3.5 Pantalla de carga

| ID | Requisito | Fuente |
|---|---|---|
| R-020-42 | WHILE the loading screen shows, THE loading screen SHALL show a progress bar fed by the progress of the threaded load, from 0 to 100 %, never going back. | ACTION_PLAN 4.2, architecture §6 (`load_threaded_request`) |
| R-020-43 | WHEN the loading screen appears, THE loading screen SHALL show one tip picked at random from the tip list, different from the last tip shown when the list has more than one. | ACTION_PLAN 4.2 — pregunta 9 |
| R-020-44 | THE tips SHALL be translation keys listed in a data resource (none in code); their texts SHALL mix gameplay advice with the lore of SPECS §21.1 and SHALL not name what is still undecided there (the name of the programme, the origin of the infection). | ACTION_PLAN 4.2, SPECS §21.1, PMV §10 ("Lore") — pregunta 9 |
| R-020-45 | THE loading screen SHALL keep the rest of R-009-07: it lasts as long as the load, it is not closed by back or Escape and it swallows every touch. | R-009-07, `LoadingScreen` — pregunta 9 |

### 3.6 Textos y navegación

| ID | Requisito | Fuente |
|---|---|---|
| R-020-46 | THE text of every new button, label, confirmation, notice and tip SHALL be a translation key with ES and EN texts. | Constitución P11 |
| R-020-47 | THE menus SHALL work the same by touch and by mouse, and every screen opened from a menu (world list, options, confirmation) SHALL return to the menu that opened it when closed. | ACTION_PLAN 4.2 ("navegación entre menús funciona"), Constitución P8 |
| R-020-48 | WHERE the build is a debug build, THE frame rate SHALL show at all times in a small label at the top of the screen, outside the game menu, also while the game is paused or a screen is open; the other debug tools of R-018-33 SHALL stay inside the game menu. WHERE it is a release build, the label SHALL be hidden and inert. This revises R-018-33 for the FPS only. | R-018-33, R-007-22, Constitución P12. Prueba manual M1 (2026-11-30): el menú pausa y no deja medir jugando |

## 4. Fuera de alcance

- Música de fondo del menú principal, SFX de los botones y de abrir menús, y `AudioManager`: ACTION_PLAN 4.3. Aquí solo
  se crean los buses y sus volúmenes (pregunta 5).
- Animaciones y transiciones de los menús: ACTION_PLAN 4.4.
- Más de un mundo en la demo, compra del desbloqueo y su SKU: v1.1 (SPECS §23.1). Aquí el límite ya sale del derecho,
  y `LocalStore` siempre responde demo.
- Elegir la semilla, compartirla o elegir el modo (Hardcore) al crear un mundo, y escribir o cambiar su nombre: v1.1
  (SPECS §26, §27). Aquí la semilla es aleatoria y el nombre, automático (pregunta 15).
- Mapa global con varias zonas por mundo: v1.1 (PMV §2.3, SPECS §26). Cada mundo del PMV tiene la base y la zona verde.
- Cómic de introducción y páginas desbloqueables: v1.1+ (SPECS §21.2).
- Pausa en el cooperativo: v2.0 (ONLINE.md). Con varios jugadores el menú no podrá congelar el mundo; aquí se congela
  porque el PMV es de un jugador.
- Selector de idioma: no lo pide ACTION_PLAN 4.2; el idioma sigue al del dispositivo (pregunta 14).
- Reasignar controles, escala del HUD, vibración: no los pide ningún documento (spec 018, fuera de alcance).
- Pantalla de créditos: hoy todos los assets son CC0 o propios; si entra uno CC-BY, se añade con la exportación
  (Fase 6).
- Borrar el Perfil desde la UI: ningún documento lo pide; el Perfil sobrevive a los mundos (PMV §4.5 gancho 1).
- Recuperar desde la UI un mundo apartado (dañado o de una versión más nueva): se queda en `user://saves/` sin pantalla.
- Guía básica: ACTION_PLAN 5.4.
- La pantalla de "Transferencia de Consciencia" no cambia: sin consejos ni barra (BALANCE §11, "Muerte").
- Las herramientas de depuración del menú de juego (R-018-33), "Mundo nuevo" incluido, siguen igual y solo en builds
  de depuración, salvo los FPS (R-020-48).

## 5. Criterio de hecho

ACTION_PLAN 4.2: "menús funcionales con opciones" y "navegación entre menús funciona". En el PC y en un APK de
depuración en Android: al abrir el juego sale el menú principal con su fondo; sin mundos dice "Jugar"; con mundos,
"Continuar" (entra en el último jugado) y "Mundos". La lista enseña cada mundo con su nombre y fecha; "Jugar" entra en el
elegido; con el mundo de la demo ya creado, "Nuevo mundo" está desactivado y explica que hay que borrar uno; "Borrar"
pide confirmación y, aceptada, el mundo desaparece y el menú vuelve a decir "Jugar"; crear otro empieza en la base con
otra semilla. Un test con un `IStore` que da el derecho completo crea un segundo mundo sin tocar el primero. La carga
enseña una barra que avanza y un consejo. En la zona, el "•••", Escape o atrás pausan: la batería no baja y los zombies
no se mueven ni pegan; "Continuar" sigue; "Guardar" saca "Partida guardada"; "Salir al menú" vuelve al menú y
"Continuar" devuelve al robot donde estaba. Mandar la app a segundo plano y volver la encuentra en pausa. En Opciones,
bajar "Música" a 0 deja el bus mudo, cambiar la calidad cambia sombras y nitidez en el momento, y subir la sensibilidad
hace que haya que empujar más el joystick para correr; todo sigue igual tras cerrar y abrir la app. Los FPS en Baja y
Alta se miden en Android (PMV §3.2). Todo texto nuevo existe en ES y EN.

## 6. Preguntas abiertas

Todas cerradas el 2026-11-29 como se proponían (decisión del usuario), salvo la 2, que eligió el usuario entre tres
opciones.

| # | Pregunta | Propuesta | ¿Bloquea? |
|---|---|---|---|
| 1 | ~~Cómo encaja el menú principal en el flujo de escenas~~ | **Cerrada (2026-11-29)**, como se proponía: escena propia `MainMenu` como `run/main_scene`. "Jugar" o "Continuar" instancian `Main` (que carga Perfil y Mundo en su `_ready` a través de `SaveFlow`) detrás de la pantalla de carga, con el `world_id` elegido; "Salir al menú" guarda, libera `Main` entero y vuelve a `MainMenu`, así que no queda estado de la partida vivo en el menú (R-020-29). El Perfil y las cabeceras de los mundos se leen en el menú. El plan concreta la carga y actualiza architecture §6. Descartado: el menú como pantalla dentro de `Main` (obligaría a vaciar zona, robot y pools a mano al salir). | — |
| 2 | ~~Un mundo que se sobrescribe o varios mundos~~ | **Cerrada (2026-11-29)**, decisión del usuario: el código gestiona varios mundos (lista, jugar, crear, borrar con confirmación) y el máximo sale del derecho del Perfil por `IStore`: la demo admite uno (SPECS §23.1) y el desbloqueo de v1.1 lo sube sin tocar el juego. Crear nunca sobrescribe: con el hueco ocupado hay que borrar antes. Descartados: un solo mundo que "Nuevo mundo" sustituye tras confirmar (borraba sin elegir) y mundos ilimitados en la demo (cambiaba SPECS §23.1 para siempre por la regla "nunca se quita lo que ya era gratis"). PMV §2.3 y §10 y SPECS §23.1 actualizados. | — |
| 3 | ~~¿El menú "•••" pausa de verdad?~~ | **Cerrada (2026-11-29)**, como se proponía: mientras está abierto se congela `World`, como en un viaje (R-020-23). Solo él: inventario, banco y contenedor siguen sin pausar (PMV §10). Riesgo asumido: el "•••" sirve para parar el combate y pensar; es lo que pide un "Menú de pausa" y en un juego de un jugador no da ventaja injusta. En el cooperativo (v2.0) no podrá congelar. Descartado: que no pause y "Continuar" solo cierre. PMV §10 actualizado. | — |
| 4 | ~~Números de Opciones que faltan en BALANCE §11~~ | **Cerrada (2026-11-29)**, como se proponía: BALANCE §11 "Opciones" con sensibilidad de 50 % a 95 % en pasos de 5 (por defecto 80 %) y el umbral para volver a andar 10 puntos por debajo; volumen de 0 a 100 % en pasos de 10 (por defecto 100 % los tres); calidad por defecto Media, con Baja = sin sombras, sin MSAA, escala 3D 0,75; Media = sombras 2048, sin MSAA, escala 1,0; Alta = sombras 4096, MSAA 2x, escala 1,0. Estimaciones a medir en Android. El plan verifica en la documentación de Godot 4.7 qué admite el renderer Compatibility (escala 3D y MSAA); si algo no lo admite, se cambia BALANCE §11 antes del código. | — |
| 5 | ~~Volumen sin sonidos~~ | **Cerrada (2026-11-29)**, como se proponía: los buses Master, Music y SFX y sus volúmenes entran aquí y se verifican leyendo el volumen del bus; no se oye nada hasta la 4.3, que manda cada sonido a su bus. La música del menú principal pasa a la 4.3 (necesita `AudioManager` y la pista). ACTION_PLAN 4.2 actualizado. | — |
| 6 | ~~Fondo del menú principal~~ | **Cerrada (2026-11-29)**, como se proponía: captura de la base renderizada desde el propio juego, con el robot de primitivas, provisional hasta la identidad visual (PMV §10, pendiente). Si aparece una imagen CC0 que encaje, se usa y se anota su licencia. | — |
| 7 | ~~Atrás y Escape en el menú principal~~ | **Cerrada (2026-11-29)**, como se proponía: no hacen nada (solo cierran lo que haya encima); se sale solo con "Salir", para no cerrar el juego por un toque sin querer; `quit_on_go_back` sigue en `false`. Descartado: que atrás pida confirmación para salir. | — |
| 8 | ~~Pausar al ir a segundo plano~~ | **Cerrada (2026-11-29)**, como se proponía: sí (R-020-32), para que al volver de una llamada en la zona el robot no esté ya rodeado. El guardado al ir a segundo plano (spec 010) sigue igual. | — |
| 9 | ~~Consejos de la pantalla de carga~~ | **Cerrada (2026-11-29)**, como se proponía: unos 10 (6 de juego, como "La base no recarga: construye una estación de carga", y 4 de lore de SPECS §21.1), con los textos propuestos en el plan para revisarlos. Sin duración mínima, como decidió la spec 009; si en el móvil la carga es tan corta que el consejo no se lee, se añade un mínimo después. | — |
| 10 | ~~Dónde viven los ajustes~~ | **Cerrada (2026-11-29)**, como se proponía: sin autoload nuevo (la lista de architecture §5 es cerrada); una clase que lee y escribe `settings.cfg` y valida cada clave, accesible desde `GameManager` como el reloj o la tienda. Sin contrato `I…`, porque nunca irá a un servidor. El plan verifica en la documentación de Godot si `ConfigFile` puede crear objetos al leer y cómo evitarlo (R-020-37). | — |
| 11 | ~~¿Hace falta "Guardar" con el autoguardado?~~ | **Cerrada (2026-11-29)**, como se proponía: se mantiene porque lo pide ACTION_PLAN 4.2; guarda donde está el robot, como cerrar la app. "Partida guardada" sale como toast `FEEDBACK` (hasta ahora solo en la estación, R-010-62). | — |
| 12 | ~~Mundo de una versión más nueva~~ | **Cerrada (2026-11-29)**, como se proponía: se ve en la lista sin poder jugarlo, y "Borrar" lo aparta (como un mundo dañado, R-010-49) en vez de borrarlo, para no perder una partida si se instaló una versión más vieja del juego; apartado, deja de contar para el máximo (R-020-18). | — |
| 13 | ~~Lista de avisos al volver del menú~~ | **Cerrada (2026-11-29)**, como se proponía: se vacía, porque "Continuar" es un arranque nuevo de la partida (R-018-32, R-020-31). | — |
| 14 | ~~Selector de idioma~~ | **Cerrada (2026-11-29)**, como se proponía: fuera de esta spec; no lo pide ACTION_PLAN 4.2 y el idioma sigue al del dispositivo. Si hace falta para probar ES y EN en el móvil, se añade como cuarta opción con su propio cambio de spec. | — |
| 15 | ~~Nombre automático y datos de cada mundo en la lista~~ | **Cerrada (2026-11-29)**, como se proponía: "Mundo N", con N uno más que el mayor número de los mundos que quedan (vuelve a 1 si no queda ninguno). El número se guarda en la cabecera (campo opcional, no sube `schema_version`, architecture §10.2) y el texto se traduce al enseñarlo; el campo `name` sigue vacío hasta que v1.1 deje escribirlo. La lista enseña nombre y fecha del último guardado (`saved_at`); el nivel de chasis y la semilla se dejan fuera para no leer partes del jugador desde el menú. | — |
| 16 | ~~Derecho que sube el máximo y caso "más mundos que el máximo"~~ | **Cerrada (2026-11-29)**, como se proponía: el plan nombra el derecho del juego completo (por ejemplo `full_game`) y guarda en un recurso de datos el máximo de la demo (1, SPECS §23.1) y el del juego completo (sin límite). Con más mundos que el máximo (copiados a mano, o un derecho que se pierde) todos se siguen jugando y solo se bloquea crear (R-020-16). | — |
