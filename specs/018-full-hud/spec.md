# Spec 018 — HUD completo: sonar, estado de piezas, consumibles y avisos

| Campo | Valor |
|---|---|
| **Estado** | Hecho (2026-11-28; aprobada tras reabrirla el mismo día: el minimapa radar pasa a sonar, pregunta 13; R-018-33 ajustado al cerrar: en *release* las herramientas quedan ocultas e inertes, plan D23) |
| **Tarea(s) ACTION_PLAN** | 4.1 |
| **Fuentes** | ACTION_PLAN.md Tarea 4.1 (y 1.5, 2.5, 3.2, 3.4, 4.2, 4.3, 4.4, 5.3, 5.4 para los límites) · PMV.md §2.1 ("Controles táctiles"), §2.3 (sin agacharse), §3.2, §10 ("Muerte y objetos caídos": aviso de caducidad; "Piezas, equipo y desgaste": colores de la durabilidad y barra de batería baja; "Generador y cofres": usar baterías portátiles; "HUD (spec 018)") · BALANCE.md §1.1, §4.1, §6.1, §7.2, §11 · SPECS.md §6.1 (habilidades activas, v1.1), §10 (cabeza, v1.1), §21, §30, §33 (minimapa de una línea, v1.1) · ONLINE.md (mensajes en el mundo, Fase 2+) · architecture.md §6, §7, §9.1, §9.5 · specs 002 (R-002-10), 003 (R-003-07, R-003-11), 005 (R-005-20, R-005-23), 007 (R-007-15, R-007-16, R-007-22, pregunta 11), 008 (pregunta 9), 010 (R-010-62), 012 (R-012-25), 013 (pregunta 8), 014 (R-014-07, R-014-19), 015 (R-015-24, R-015-43), 017 (R-017-03, R-017-05, R-017-10) · Constitución P2, P3, P4, P6, P8, P11, P12, P13, P14 |
| **Depende de** | 003 (`battery_low`, `BatteryComponent.consume`), 005 (HUD, botón de almacenamiento), 007 (botón de atacar, coste de batería de una acción), 008 (objetos caídos y su caducidad), 012 (`use_consumable`, `ConsumableRules`), 014 (`level_up`, `level_changed`), 015 (`EquipmentComponent`, `piece_broken`, colores de durabilidad), 016 (robot hostil), 017 (`engram_learned`, huecos del Core) |
| **Rama** | `feat/018-full-hud` |

## 1. Objetivo

Completar el HUD de juego que piden PMV §2.1 y ACTION_PLAN 4.1: un **sonar** arriba a la derecha (el minimapa) que,
al tocarlo, lanza un pulso de corto alcance que cuesta batería y marca unos segundos los enemigos y las cajas u objetos
cercanos; el estado de las tres piezas y el nivel junto a la batería; el botón de consumibles
junto al de atacar; y un **menú de juego** (el botón "•••") con la lista de avisos y un contador de no leídos, para
que los hechos que las specs 003, 014, 015 y 017 dejaron sin aviso ("Batería baja", "Nivel up", "Pieza rota",
recuerdo aprendido, hueco abierto) lleguen al jugador sin llenar la pantalla. Va ahora porque la Fase 3 deja todos
esos hechos emitidos como señales y abre la Fase 4 (UI/UX).

## 2. Historias

- Como jugador, quiero lanzar un pulso de sonar cuando lo necesite y ver un momento dónde estaban los enemigos y las
  cajas cerca de mí, para decidir por dónde ir sin que un mapa siempre encendido me quite la vista del juego.
- Como jugador, quiero ver de un vistazo el desgaste de mis brazos, piernas y Core, para volver a la base a tiempo de
  repararlos.
- Como jugador, quiero un botón para usar una batería portátil sin abrir el inventario, para recargar en mitad de una
  pelea.
- Como jugador, quiero que un contador en el menú me diga que ha pasado algo (batería baja, pieza rota, nivel nuevo)
  y poder leerlo cuando me venga bien, para que la pantalla siga limpia mientras juego.
- Como desarrollador, quiero que el HUD solo escuche señales del robot enlazado y que el sonar no conozca las
  clases de enemigos ni de cajas, para que añadir un enemigo o un objeto en v1.1 no toque el HUD y el cooperativo
  enlace cada HUD a su robot.

## 3. Requisitos (EARS)

Los valores numéricos se citan por su fuente (`BALANCE.md §x`); el spec no los fija. Tamaños, márgenes, colores y la
duración del mensaje corto del HUD no son balance (`docs/systems/ui.md`).

Dos clases de mensaje: un **aviso** es un hecho del juego que el jugador no ha pedido (R-018-26 a R-018-30) y va a la
lista del menú; un **mensaje corto** es la respuesta a una acción del jugador o un aviso del guardado y sigue saliendo
unos segundos en pantalla, como hoy (R-018-34).

### 3.1 Disposición y enlace

| ID | Requisito | Fuente |
|---|---|---|
| R-018-01 | THE HUD SHALL place, in the 1920×1080 landscape screen: the menu button "•••" in the top-left corner with the battery, the level and the piece status next to it, the sonar at the top right, the short message at the top centre, the attack button large at the bottom right, the consumables button next to the attack button, the interact button on the right above them, and the storage button at the bottom centre; the floating joystick SHALL keep the left half (R-002-10). | ACTION_PLAN 4.1, PMV §2.1, R-002-10, R-005-23, R-007-16 — pregunta 11 |
| R-018-02 | THE HUD controls SHALL not overlap each other in the 1920×1080 screen, and none SHALL fall inside the left-half area where a touch starts the joystick, except the menu button, the battery, the level, the piece status and the "Edit base" button at the top left, and the storage button at the bottom centre, which SHALL stop the touch so it does not start the joystick. | R-002-10, R-005-23, ACTION_PLAN 4.1 — revisión del plan (2026-11-28): el botón de almacenamiento, centrado como hoy, cruza la mitad izquierda |
| R-018-03 | THE HUD SHALL have no crouch button. | ACTION_PLAN 4.1, PMV §2.3, SPECS §30 |
| R-018-04 | THE HUD SHALL take every value it shows from the player it is bound to with `bind(player)` and from signals of that player or of the `EventBus` carrying that player's `player_uid`, and SHALL not read gameplay state in `_process`; the sonar reads positions only at the moment of a pulse (R-018-18). | architecture §9.5, Constitución P4, P6 — preguntas 1, 13 |
| R-018-05 | WHERE the device reports a safe area smaller than the screen (cut-outs, rounded corners), THE HUD SHALL keep every control inside it; this SHALL live in the UI layer only, never in gameplay code. | Constitución P8, ACTION_PLAN 6.2 — pregunta 9 |
| R-018-06 | THE attack, consumables, storage and menu buttons SHALL show an icon instead of a text label; the interact button SHALL keep the translated prompt of its target (architecture §9.1) and the "Edit base" button its translated text. Every icon SHALL be a free CC0/CC asset or own work, with its licence in `game/assets/CREDITS.md`. | Spec 007 (pregunta 11: "hasta que la Tarea 4.1 ponga iconos"), CLAUDE.md (presupuesto €0) — pregunta 8 |

### 3.2 Batería, piezas y nivel

| ID | Requisito | Fuente |
|---|---|---|
| R-018-07 | THE battery bar and number, and the orange bar below the low threshold, SHALL keep the behaviour of R-003-11 and R-015-43. | R-003-11, R-015-43, BALANCE §1.1 |
| R-018-08 | THE HUD SHALL show, next to the battery, one indicator per equipment slot (Arms, Legs, Core) that says whether a piece is equipped and, if so, its durability as a fraction of its maximum with the colour bands of BALANCE §4.1, using the same colour rule as the equipment panel (spec 015), not a second copy. | PMV §2.1 ("HUD batería + estado piezas"), BALANCE §4.1, Constitución P2 |
| R-018-09 | WHEN `equipment_changed` or `durability_changed` arrives from the bound player, THE piece indicators SHALL show the new state; at bind time they SHALL show the current equipment, so they are right after a load, a death, an equip or a repair. | architecture §7 (señales de estado), spec 015 |
| R-018-10 | THE HUD SHALL show the chassis level of the bound player and its progress towards the next level's XP threshold (BALANCE §6.1), following `level_changed` and `xp_changed`; at the last level of the table the progress SHALL show as complete. | Specs 007 y 014 (fuera de alcance: "barra o número de XP y nivel en el HUD de juego"), R-014-19, BALANCE §6.1 — pregunta 5 |

### 3.3 Botón de consumibles

| ID | Requisito | Fuente |
|---|---|---|
| R-018-11 | WHEN the player presses the consumables button, THE robot SHALL try to use a consumable exactly as the `use_consumable` action does (`Robot.request_use_consumable` with no slot, `ConsumableRules.first_consumable_slot`), with the same refusals (`use_refused`). | ACTION_PLAN 4.1, R-012-25, Constitución P2 (sin lógica duplicada) |
| R-018-12 | THE consumables button SHALL show how many consumables the bound player's inventory holds, following `inventory_changed`, and SHALL look disabled when there are none; pressing it then SHALL show the refusal of R-018-11 and change nothing. | ACTION_PLAN 4.1 — pregunta 6 |
| R-018-13 | WHILE the player's input is blocked (screen open, death, travel), THE consumables button SHALL use nothing, as the `use_consumable` action. | R-012-25, `PlayerInput.blocked_changed`, architecture §9.5 |
| R-018-14 | A press or click on the consumables button SHALL not be an attack and SHALL not move the robot. | R-007-15 |

### 3.4 Sonar (minimapa)

El sonar es una **función del chasis** que tiene todo robot, no una habilidad activa de SPECS §6.1 (llegan en v1.1 con
las piezas): no ocupa el botón de habilidad ni depende de lo equipado (pregunta 13).

| ID | Requisito | Fuente |
|---|---|---|
| R-018-15 | THE HUD SHALL show at the top right a circular sonar of the loaded zone around the bound player, covering the range of BALANCE §11, with the player at its centre and the same orientation as the isometric camera (the top of the sonar is the top of the screen); between pulses it SHALL show only the circle and the player in green. | ACTION_PLAN 4.1, PMV §2.1, BALANCE §11 — preguntas 1, 2, 13 |
| R-018-16 | WHEN the player taps or clicks the sonar, or uses the `sonar_pulse` input action, while the pulse is ready, THE robot SHALL emit a pulse: its battery SHALL lose the pulse cost of BALANCE §11 through the same path as an attack's cost (`BatteryComponent.consume`), and the cooldown of BALANCE §11 SHALL start. | Decisión 2026-11-28 (pregunta 13), BALANCE §11, R-007-15 (acciones leídas de `PlayerInput`), Constitución P2 |
| R-018-17 | IF the cooldown has not ended, the player's input is blocked (screen open, death, travel) or the battery is depleted, THEN a tap, click or `sonar_pulse` SHALL emit no pulse and change no battery; WHILE the cooldown runs, THE sonar SHALL show how much of it is left. | Decisión 2026-11-28 (pregunta 13), R-007-07, `PlayerInput.blocked_changed` |
| R-018-18 | WHEN a pulse is emitted, THE sonar SHALL show a sweep from its centre to its edge and SHALL mark every live enemy inside the range in red and every loot box and dropped item inside it in yellow, each at the position it had at the moment of the pulse, converted by a pure function (world position, player position, camera rotation, range → sonar point); the marks SHALL not follow the entities and SHALL fade out over the fade time of BALANCE §11. | Decisión 2026-11-28 (pregunta 13), ACTION_PLAN 4.1, specs 004, 013, 016 (iconos del minimapa: Tarea 4.1), Constitución P3 — pregunta 3 |
| R-018-19 | THE entities the sonar can mark SHALL declare their category (enemy, loot) themselves as data or as a component on their scene; THE sonar SHALL not reference `Enemy`, `LootBox`, `DroppedItem` or any zone class, and SHALL find the entities once per pulse, never by following them. | Constitución P6, P14, architecture §9.1 (patrón componente) |
| R-018-20 | THE sonar SHALL mark only entities of the zone the bound player is in, in the base too, and SHALL not mark other players' robots; a touch or click on it SHALL not attack, move the robot or start the joystick. | architecture §6, §9.5 (cooperativo), R-002-10, R-007-15 — pregunta 4 |
| R-018-21 | THE pulse readiness and cooldown SHALL be per-player state on the bound player's robot, not in the HUD or an autoload, counting the robot's game time (they stop while the world is frozen); they SHALL not be saved, and the pulse SHALL be ready after every load, death or travel. The cost, cooldown, range and fade time SHALL live in a data resource with the values of BALANCE §11. | CLAUDE.md (estado por jugador en componentes), architecture §9.5, Constitución P2 — pregunta 13 |
| R-018-22 | THE sonar SHALL keep the game within the mobile budget of PMV §3.2, measured on a real Android device in the farm zone with every enemy spawned, while pulsing as soon as each cooldown ends. | PMV §3.2, Constitución P12, ACTION_PLAN 5.3 |

### 3.5 Menú de juego y avisos

| ID | Requisito | Fuente |
|---|---|---|
| R-018-23 | THE HUD SHALL show the menu button "•••" in every build, not only in debug builds; WHEN it is pressed, THE game SHALL open the game menu screen through `UIManager`, which blocks the robot's input like the other screens and does not pause the game. A press on it SHALL not be an attack. | Decisión 2026-11-28 (pregunta 7), architecture §9.5, R-007-15 |
| R-018-24 | THE game menu SHALL list the notices of the session with their translated text, the newest first, keeping at most the count of BALANCE §11; WHEN a notice arrives with the list full, the oldest SHALL leave. | Decisión 2026-11-28 — preguntas 2, 7 |
| R-018-25 | WHILE there are unread notices and the game menu is closed, THE menu button SHALL show a badge with their number; WHEN the game menu opens, every notice SHALL become read and the badge SHALL hide; a notice that arrives while the menu is open SHALL appear in the list already read. | Decisión 2026-11-28 — pregunta 7 |
| R-018-26 | WHEN the bound player's battery emits `battery_low`, THE HUD SHALL add the "Batería baja" notice. | ACTION_PLAN 4.1, R-003-07, BALANCE §1.1 |
| R-018-27 | WHEN the bound player emits `piece_broken`, THE HUD SHALL add the "Pieza rota" notice with the piece's translated name, and SHALL no longer show it as a short message. Sustituye a R-015-24 (el texto no cambia). | ACTION_PLAN 4.1, R-015-24 |
| R-018-28 | WHEN the bound player emits `level_up(new_level)`, THE HUD SHALL add one "Nivel up" notice with the new level, also when several levels are crossed at once (R-014-07). | ACTION_PLAN 4.1, R-014-07 |
| R-018-29 | WHEN the bound player emits `engram_learned(engram)`, THE HUD SHALL add one notice with the memory's translated name per memory learned. | R-017-10, architecture §7, ACTION_PLAN 3.4 |
| R-018-30 | WHEN a `level_up` crosses a level whose reward is a Core slot (BALANCE §6.1), THE HUD SHALL add one "Hueco del Core abierto" notice per slot opened, read from the level table, never from a level number in code. | PMV §6.3, BALANCE §6.1, R-017-03, R-017-05 — pregunta 5 |
| R-018-31 | WHEN a world loads, THE HUD SHALL add none of the notices of R-018-26 to R-018-30, because loading emits only state signals. | architecture §7, §10.2, R-014-07 |
| R-018-32 | THE notice list and its unread count SHALL live only in memory for the session: they SHALL not be saved, and every start of the game SHALL begin with an empty list. | Decisión 2026-11-28 — pregunta 7 |
| R-018-33 | WHERE the build is a debug build, THE game menu SHALL also hold the debug tools of today's debug HUD (FPS, XP, level, "Level up", fill base, seed, new world), untranslated as today; WHERE it is a release build, they SHALL be hidden and inert (nothing the player sees or presses), as the debug HUD already is for R-007-22. | R-007-22, R-014-19, `docs/systems/ui.md` (`DebugHud`) — pregunta 11 |
| R-018-34 | THE short on-screen message of the HUD SHALL remain only for answers to the player's own actions and for save notices: inventory full (R-005-20), `use_refused`, the generator notice, "Partida guardada" (R-010-62) and `SaveManager.save_notice`; none of them SHALL go to the notice list. | R-005-20, R-010-62, spec 012 — pregunta 7 |
| R-018-35 | THE text of every new notice, label and accessibility name SHALL be a translation key with ES and EN texts. | Constitución P11 |

### 3.6 Caducidad de los objetos caídos

| ID | Requisito | Fuente |
|---|---|---|
| R-018-36 | WHILE a dropped item exists in the loaded zone, THE game SHALL show above it the time left before it expires (minutes and seconds), computed with `DroppedItemRules` and the time of `ITimeService`, updated once per second like the expiry check. | PMV §10 ("Aviso de caducidad": se decide con el HUD), spec 008 (pregunta 9), BALANCE §7.2 — pregunta 3 |

## 4. Fuera de alcance

- Pausa, opciones (volumen, gráficos, sensibilidad del joystick), "Guardar" y "Salir al menú" dentro del menú de
  juego, menú principal y pantalla de carga con tips: ACTION_PLAN 4.2. Esta spec crea el menú solo con los avisos (y
  las herramientas de depuración en builds de depuración); la 4.2 le añade lo suyo.
- SFX de los avisos, del contador, de los botones, del pulso del sonar y de subir de nivel: ACTION_PLAN 4.3 (enganchan las mismas señales).
- Animaciones del robot y los enemigos, partículas, hit stop y animación del contador: ACTION_PLAN 4.4.
- **Minimapa de una línea** abajo en el centro, con puntos por dirección (rojo para un enemigo a cierta distancia), al
  estilo de una brújula: idea para v1.1 (SPECS §33), por decidir si complementa al sonar.
- Radar siempre encendido, mapa completo o sonar ampliable; marcador propio del lugar de la muerte distinto del punto
  amarillo; flecha en el borde del sonar hacia el objeto caído propio, si encontrarlo con poco alcance molesta en la
  prueba (preguntas 3, 13).
- Habilidades activas que dan las piezas y su botón: v1.1 (SPECS §6.1). Cabezas que amplían el alcance del sonar o
  marcan cajas raras: v1.1 (SPECS §10, §15).
- Robots de otros jugadores en el sonar: cooperativo v2.0 (R-018-20 lo deja preparado).
- Botón de agacharse y sigilo: v1.1 (PMV §2.3, SPECS §30).
- Texto de ambiente al entrar en una zona y logros narrados: v1.1+ (SPECS §21). Mensajes de otros jugadores en el
  mundo: ONLINE.md, fases online.
- Aviso "crítico" en rojo de la batería: no lo pide ningún documento (spec 015, pregunta 14 solo deja el rojo libre).
- Pantalla de inventario con la ficha de acción fija de la pantalla de contenedor (spec 013, pregunta 8): su propia
  spec de UI (pregunta 10).
- Escala del HUD o disposición configurable por el jugador: no lo piden ni PMV §2.1 ni ACTION_PLAN 4.2.
- Notificaciones push del sistema operativo.
- Guía básica de 5 pasos: ACTION_PLAN 5.4.
- La `ContainerScreen` conserva su `%Notice` dentro de la ficha (spec 013).

## 5. Criterio de hecho

ACTION_PLAN 4.1: "HUD completo con minimapa y notificaciones" y "HUD muestra toda la información necesaria". En el PC
y en un APK de depuración en Android: con la partida en la zona verde se ven el botón "•••", la batería con su número,
el nivel y su progreso, las tres piezas con sus colores de desgaste, el sonar con el jugador en verde (al tocarlo baja
la batería, la onda recorre el círculo y marca un momento los enemigos en rojo y las cajas y objetos caídos en amarillo;
durante la espera otro toque no hace nada), el botón de consumibles con su número junto al de atacar, el de
interactuar y el de almacenamiento, sin solaparse y sin que un toque en ellos mueva o haga atacar al robot. Bajar del
umbral de batería, romper una pieza y subir de nivel (con recuerdo o con hueco) suben el contador del "•••"; al abrir
el menú se leen en la lista y el contador desaparece; cargar la partida no añade ninguno. "Inventario lleno" sigue
saliendo unos segundos en pantalla. Un objeto caído enseña su cuenta atrás. Los FPS lanzando pulsos se miden en
Android (PMV §3.2). Todo texto nuevo existe en ES y EN.

## 6. Preguntas abiertas

| # | Pregunta | Propuesta | ¿Bloquea? |
|---|---|---|---|
| 1 | ~~Cómo se dibuja el minimapa~~ | **Cerrada (2026-11-28)**: en 2D, con puntos colocados por una función pura (R-018-18), sin segundo render de la escena. Descartado: `SubViewport` con cámara cenital (renderiza la escena dos veces en el móvil, P12). El radar refrescado 10 veces por segundo que se cerró aquí primero lo sustituye el sonar (pregunta 13), que lee posiciones solo al pulsar y no necesita excepción a R-018-04. ACTION_PLAN 4.1 actualizado. | — |
| 2 | ~~Números que faltan en BALANCE.md~~ | **Cerrada (2026-11-28)**: BALANCE §11 "HUD" con alcance del sonar 20 m, coste del pulso 1 punto de batería, espera 8 s, desvanecido de las marcas 3 s y lista de avisos de 20 (estimaciones a ajustar en el móvil; sustituyen al radio de 25 m y al refresco de 10 por segundo del radar). Los 3 s de ACTION_PLAN 4.1 quedan como duración del mensaje corto, que ya existe y no es balance (`docs/systems/ui.md`); el máximo de avisos visibles a la vez ya no hace falta (pregunta 7). | — |
| 3 | ~~Cajas y objetos en amarillo; aviso de caducidad~~ | **Cerrada (2026-11-28)**, como se proponía: amarillo para todas las cajas de la visita (abiertas o no) y todo objeto caído, sin marcador propio de la muerte; cuenta atrás sobre el objeto (R-018-36), no en el HUD. | — |
| 4 | ~~Minimapa en la base~~ | **Cerrada (2026-11-28)**, como se proponía: el sonar también funciona en la base con las mismas reglas, sin marcas de estructuras. | — |
| 5 | ~~Nivel y XP en el HUD de juego~~ | **Cerrada (2026-11-28)**, como se proponía: número de nivel y barra fina de progreso junto a la batería (R-018-10), y aviso de hueco abierto (R-018-30). | — |
| 6 | ~~Botón de consumibles sin consumibles~~ | **Cerrada (2026-11-28)**, como se proponía: siempre visible, con el número y aspecto desactivado a 0 (R-018-12). | — |
| 7 | ~~Forma de los avisos~~ | **Reabierta (2026-11-28) por la spec 019**: alertas, subida de nivel y mensajes cortos salen como toast; recuerdo y hueco del Core, solo en la lista. Decisión original, **cerrada (2026-11-28)**, petición del usuario: los hechos del juego no salen en pantalla, van a la lista del menú de juego ("•••") con un contador de no leídos que se pone a 0 al abrirlo (R-018-23 a R-018-32), para limpiar la interfaz. Las respuestas a una acción del jugador y los avisos del guardado siguen como mensaje corto en pantalla (R-018-34), porque sin ellos pulsar y que no pase nada no tiene explicación. La lista guarda los últimos 20 (BALANCE §11) y no se guarda en la partida. **Si en la prueba en el juego queda mal**, se afina con la propuesta inicial del usuario: todo a la lista, también los mensajes cortos. Descartado: pila de avisos temporales en pantalla. | — |
| 8 | ~~Iconos en los botones~~ | **Cerrada (2026-11-28)**, como se proponía: pack CC0 (por ejemplo, de Kenney) o iconos propios, elegidos en el plan y anotados en `CREDITS.md`; atacar, consumibles, almacenamiento y menú con icono; interactuar y "Editar base" con texto. | — |
| 9 | ~~Zona segura de Android~~ | **Cerrada (2026-11-28)**, como se proponía: entra (R-018-05), en la capa de UI; el plan verifica la API en la documentación de Godot 4.7. | — |
| 10 | ~~Pantalla de inventario con la ficha fija~~ | **Cerrada (2026-11-28)**, como se proponía: spec propia después de la 018 (P14). | — |
| 11 | ~~Botón "•••" donde va el minimapa~~ | **Cerrada (2026-11-28)**, petición del usuario: pasa a la esquina superior izquierda y deja de ser solo de depuración: es el menú de juego (R-018-23), con las herramientas de depuración dentro solo en builds de depuración (R-018-33). La Tarea 4.2 le añade pausa y opciones. | — |
| 12 | ~~Spec 017 abierta~~ | **Cerrada (2026-11-28)**: la 017 está hecha; R-018-29 y R-018-30 ya tienen sus señales y su tabla. | — |
| 13 | ~~Radar o sonar~~ | **Cerrada (2026-11-28)**, petición del usuario: para que sea realista y se mire el juego más que el mapa, el minimapa es un **sonar** circular de corto alcance. Se lanza tocándolo (o con `sonar_pulse` en el PC), cuesta batería y tiene espera (R-018-16, R-018-17); las marcas quedan donde estaba cada cosa al pulsar y se apagan en unos segundos (R-018-18). Es una función del chasis que todo robot tiene desde el principio, no una habilidad activa, para no romper la regla de SPECS §6.1 (las habilidades activas las dan las piezas, v1.1); una cabeza mejorable podrá ampliar su alcance (SPECS §10). Riesgo anotado: con poco alcance cuesta más encontrar el objeto caído propio; si molesta en la prueba, una flecha en el borde del sonar (fuera de alcance aquí). Sustituye al radar siempre encendido de las preguntas 1 y 2. | — |
