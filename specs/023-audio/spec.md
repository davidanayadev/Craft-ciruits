# Spec 023 — Audio: SFX, música y `AudioManager`

| Campo | Valor |
|---|---|
| **Estado** | Hecho (2026-12-04; pruebas manuales M1 en PC y M2 en Android del plan §5.3 dadas por buenas por el usuario, con dos pendientes anotados en `tasks.md`: `zombie_death` casi inaudible en altavoces pequeños y `level_up` mudo desde el botón de depuración). Planificado el 2026-12-02 (aprobado el mismo día, preguntas cerradas como se proponían; R-023-33 enmendado el mismo día al revisar el plan: admite la señal local de estado `Robot.gait_changed`, plan D5). R-023-14 enmendado el 2026-12-03 tras M1: el golpe que mata no suena como impacto, porque tapaba el sonido de muerte |
| **Tarea(s) ACTION_PLAN** | 4.3 (y los puntos de audio que otras tareas le pasaron: SFX de golpe y de daño de 1.4, SFX de nivel de 2.7, música del menú principal de 4.2) |
| **Fuentes** | ACTION_PLAN.md Tareas 1.4, 2.7, 4.2, 4.3 · PMV.md §4.2, §7.1, §10 ("Audio", "SFX de combate"), §11 ("Audio") · BALANCE.md §3, §11 ("Audio", "Opciones") · architecture.md §5, §6, §7 · Constitución P2, P3, P6, P8, P10, P12, P13 · specs 007 (feedback de combate), 008 (muerte), 009 (viaje), 014 (`level_up`), 015 (`piece_broken`), 018 (sonar), 020 (buses, Opciones, pausa, menú) |
| **Depende de** | 003, 006, 007, 008, 009, 011, 012, 014, 015, 016, 018, 020 |
| **Rama** | `feat/023-audio` |

## 1. Objetivo

El juego está mudo. PMV §11 pone el audio como imprescindible y la Fase 4 lo cierra: varias specs dejaron sus
sonidos para esta tarea (golpe y daño, spec 007; subida de nivel, spec 014; música del menú, spec 020) y los buses
y los volúmenes de Opciones ya existen sin nada que sonar (spec 020). Esta spec crea el autoload `AudioManager`, un
catálogo de sonidos y pistas como datos, y engancha los SFX y la música a los hechos que el juego ya emite, sin que
ninguna regla de juego dependa del audio.

## 2. Historias

- Como jugador, quiero oír mis golpes, los impactos y el daño que recibo, para notar el combate sin mirar la barra.
- Como jugador, quiero oír un aviso cuando la batería baja, una pieza se rompe o subo de nivel, aunque no mire el
  toast.
- Como jugador, quiero oír zombies cerca antes de verlos, más fuerte cuanto más cerca están.
- Como jugador, quiero una música distinta en el menú, en la base y en la zona, que cambie sin cortes bruscos.
- Como jugador, quiero que los volúmenes de Opciones (general, música, SFX) se apliquen a todo lo que suena.

## 3. Requisitos (EARS)

Catálogo de sonidos que propone esta spec (pregunta 4); los ids son contrato, los archivos los elige el plan:

| Grupo | Id | Disparador | Posicional |
|---|---|---|---|
| Combate | `attack_swing` | El robot lanza un golpe (`swing_started`) | No |
| Combate | `hit_impact` | El golpe del robot alcanza a un enemigo que sobrevive (`hit_dealt`); el golpe que mata suena solo como muerte | Sí, en el enemigo |
| Combate | `player_hurt` | El robot recibe un golpe (`hit_received`) | No |
| Combate | `zombie_death` | Muere un zombie | Sí |
| Combate | `machine_death` | Muere un robot hostil | Sí |
| Combate | `player_death` | El robot muere (`EventBus.player_died`) | No |
| UI | `ui_click` | Se pulsa un botón activo de una pantalla, menú o HUD | No |
| UI | `ui_open` | Se abre una pantalla emergente o el menú de juego | No |
| UI | `craft_success` | Craftear, reparar o construir (`item_crafted`, `piece_repaired`, `structure_built`) | No |
| Movimiento | `footstep` | Cada paso del robot al andar o correr | No |
| Movimiento | `travel` | Empieza un viaje entre zonas | No |
| Ambiente | `ambient_wind` | Bucle de la zona cargada (base y zona verde) | No |
| Ambiente | `generator_hum` | Bucle en cada generador eólico colocado | Sí |
| Ambiente | `zombie_groan` | Cada zombie vivo, a intervalos al azar | Sí |
| Feedback | `battery_low` | `battery_low` del robot | No |
| Feedback | `piece_broken` | `piece_broken` del robot | No |
| Feedback | `level_up` | `level_up` del robot | No |
| Feedback | `sonar_pulse` | El sonar lanza un pulso (`pulsed`) — pregunta 5 | No |

Pistas de música: `menu`, `base`, `farm` (ACTION_PLAN 4.3, tres pistas).

### 3.1 `AudioManager` y catálogo

| ID | Requisito | Fuente |
|---|---|---|
| R-023-01 | THE game SHALL have an autoload `AudioManager` that plays sound effects with `play_sfx(sound_id)` and, for positional sounds, `play_sfx_at(sound_id, world_position)`, and music with `play_music(track_id)`; it SHALL only play what it is asked to and never decide when something sounds. | ACTION_PLAN 4.3, architecture §5 — preguntas 3 y 6 |
| R-023-02 | THE sounds and music tracks SHALL be data resources indexed by a stable `StringName` id (stream, bus and mix level each); code SHALL refer to them by id, never by file path. | Constitución P2, P5, architecture §8 |
| R-023-03 | IF `play_sfx`, `play_sfx_at` or `play_music` gets an id that is not in the catalogue, THEN `AudioManager` SHALL `push_error` with the id and play nothing. | Constitución §2 ("Errores") |
| R-023-04 | THE catalogue SHALL hold every sound id and track id of the tables above, each with a stream assigned; a test SHALL guard it. | ACTION_PLAN 4.3 (15-20 SFX, 3 pistas) — pregunta 4 |
| R-023-05 | THE sound effects SHALL play on the `SFX` bus and the music on the `Music` bus of `default_bus_layout.tres`, so the Options volumes of spec 020 (general, music, SFX) apply to them. `AudioManager` SHALL NOT have its own volume setting. | R-020-38, BALANCE §11 ("Opciones") — pregunta 6 |
| R-023-06 | THE sound effects SHALL play from a fixed pool of players created once, of the size of BALANCE §11 ("Audio"), so several can sound at once; IF every player of the pool is busy, THEN the new sound SHALL reuse the player that started first. | ACTION_PLAN 4.3, Constitución P12 — pregunta 1 |
| R-023-07 | WHEN `play_music` asks for the track already playing, THE music SHALL go on without restarting; WHEN it asks for another track, the current one SHALL fade out and the new one fade in over the time of BALANCE §11 ("Audio"); `play_music(&"")` SHALL fade the music out to silence. | ACTION_PLAN 4.3 ("Fade in/out para música") — pregunta 1 |
| R-023-08 | THE music tracks SHALL loop with no gap until another track or silence is asked for. | ACTION_PLAN 4.3 |

### 3.2 Música por estado

| ID | Requisito | Fuente |
|---|---|---|
| R-023-09 | WHEN the main menu is shown (at start-up or after "Exit to menu"), THE track `menu` SHALL play. | ACTION_PLAN 4.2, 4.3 |
| R-023-10 | WHEN `EventBus.zone_changed` arrives, THE track SHALL be `base` for a zone of kind `BASE` and `farm` for a zone of kind `FARM`; the track of the previous zone SHALL go on during the loading screen until then. | ACTION_PLAN 4.3, architecture §7 (`zone_changed` → audio) — pregunta 7 |
| R-023-11 | WHEN `EventBus.player_died` arrives, THE music SHALL fade out; the base track comes back with the respawn travel's `zone_changed` (R-023-10). | spec 008, architecture §7 (`player_died` → audio) |
| R-023-12 | WHILE the game menu "•••" freezes the world, THE music SHALL keep playing. | spec 020 (pausa) — pregunta 8 |

### 3.3 Efectos del robot y del combate

| ID | Requisito | Fuente |
|---|---|---|
| R-023-13 | WHEN the local robot starts a swing, THE `attack_swing` sound SHALL play, also when the swing hits nothing. | ACTION_PLAN 1.4, 4.3, BALANCE §1.1 (golpe lanzado) |
| R-023-14 | WHEN a swing of the local robot hits an enemy that survives the hit, THE `hit_impact` sound SHALL play at that enemy's position, once per enemy hit; IF the hit kills the enemy, THEN `hit_impact` SHALL NOT play and only its death sound (R-023-16) is heard. | ACTION_PLAN 1.4, 4.3, PMV §10 ("SFX de combate") |
| R-023-15 | WHEN the local robot receives a hit, THE `player_hurt` sound SHALL play. | ACTION_PLAN 1.4, 4.3 |
| R-023-16 | WHEN an enemy dies, THE death sound of its `EnemyData` (`zombie_death` for both zombies, `machine_death` for the hostile robot) SHALL play at its position. | ACTION_PLAN 4.3, BALANCE §3 |
| R-023-17 | WHEN `EventBus.player_died` arrives for the local player, THE `player_death` sound SHALL play once. | ACTION_PLAN 4.3, spec 008 |
| R-023-18 | WHEN the local robot emits `battery_low`, `piece_broken` or `level_up`, THE `battery_low`, `piece_broken` or `level_up` sound SHALL play, once per fact. | ACTION_PLAN 2.7, 4.3, specs 003, 014, 015 |
| R-023-19 | WHEN the local robot's sonar pulses, THE `sonar_pulse` sound SHALL play. | spec 018 — pregunta 5 |
| R-023-20 | WHEN a craft, a repair or a structure placement is done (`EventBus.item_crafted`, `piece_repaired`, `structure_built`), THE `craft_success` sound SHALL play once. | ACTION_PLAN 4.3 ("crafteo exitoso"), specs 009, 011 |
| R-023-21 | THE sounds of facts SHALL come only from fact signals, so loading a world, which emits only state signals, SHALL play none of them. | architecture §7 (estado y hecho), §10.2 (carga) |

### 3.4 Movimiento, viaje e interfaz

| ID | Requisito | Fuente |
|---|---|---|
| R-023-22 | WHILE the local robot walks or runs, THE `footstep` sound SHALL play once per step at the step interval of its gait in BALANCE §11 ("Audio"); WHILE it stands still or the world is frozen, no step SHALL sound. | ACTION_PLAN 4.3, spec 003 (paso andar/correr) — pregunta 1 |
| R-023-23 | WHEN a travel between zones starts, THE `travel` sound SHALL play once. | ACTION_PLAN 4.3, spec 009 |
| R-023-24 | WHEN the player presses an enabled button of a menu, a screen or the HUD, THE `ui_click` sound SHALL play, except the attack and sonar buttons, which sound through their action (R-023-13, R-023-19); a disabled button SHALL sound nothing. | ACTION_PLAN 4.3 ("click botón") — pregunta 9 |
| R-023-25 | WHEN a screen opens through `UIManager` or the game menu opens, THE `ui_open` sound SHALL play once. | ACTION_PLAN 4.3 ("abrir menú") |

### 3.5 Ambiente y sonido posicional

| ID | Requisito | Fuente |
|---|---|---|
| R-023-26 | WHILE a zone is loaded, THE `ambient_wind` loop SHALL play; it SHALL stop when the zone unloads. | ACTION_PLAN 4.3 ("viento") — pregunta 10 |
| R-023-27 | WHILE a wind generator is placed in the loaded base, THE `generator_hum` loop SHALL play at its position. | ACTION_PLAN 4.3 ("máquinas en base"), spec 012 — pregunta 10 |
| R-023-28 | WHILE a zombie is alive and its zone is loaded, IT SHALL play `zombie_groan` at its position at random intervals inside the range of BALANCE §11 ("Audio"), drawn from an RNG it is given, never from the global `randf()`. | ACTION_PLAN 4.3 ("zombies lejanos"), Constitución P9, P13 — pregunta 1 |
| R-023-29 | THE positional sounds SHALL be heard from the local robot's position, louder the closer they are, and SHALL be silent beyond the maximum distance of BALANCE §11 ("Audio"); the other sounds SHALL not depend on position. | ACTION_PLAN 4.3 — preguntas 1 y 11 |
| R-023-30 | WHILE the world is frozen (game menu, death, travel), THE ambient loops, groans and other world sounds SHALL stop or pause, and SHALL go on when it thaws; the interface sounds SHALL keep playing. | spec 020 (pausa), spec 009 (viaje) — pregunta 8 |
| R-023-31 | WHEN a travel or "Exit to menu" unloads a zone, THE positional sounds and loops of that zone SHALL stop at once; no sound of an unloaded zone SHALL keep playing. | spec 009, spec 020 (salir al menú) |
| R-023-32 | WHEN the application goes to the background, THE game SHALL be silent, and WHEN it comes back the music SHALL go on. | spec 020 (segundo plano), Constitución P8 — pregunta 8 |

### 3.6 Transversales

| ID | Requisito | Fuente |
|---|---|---|
| R-023-33 | NO game rule SHALL depend on audio: the sounds SHALL be driven by listening to signals (local signals of the robot and its entities, `EventBus`) in presentation code, and no component, system or `EventBus` event SHALL be added only to call `AudioManager`. The signals SHALL be existing ones, except a new local state signal of an entity that publishes a value the entity already computes (the robot's gait for R-023-22). | architecture §3, §5, §7, Constitución P3, P6 — pregunta 3; enmienda 2026-12-02 (plan D5) |
| R-023-34 | THE sounds of a robot SHALL be those of the local player only, as with the combat feedback of spec 007. | Constitución P4, spec 007 |
| R-023-35 | EVERY sound and track SHALL be a free asset with the licence of pregunta 2, and its source, author and licence SHALL be recorded in the repository. | PMV §7.1, §10 ("Audio"), §11 — pregunta 2 |
| R-023-36 | THE gameplay SHALL behave the same with no audio device (the headless tests, a muted device): `AudioManager` SHALL never block, fail or change game state when a sound cannot play. | Constitución P8, P13 |
| R-023-37 | THE audio SHALL sound the same on Android and PC with no platform checks. | Constitución P8, ADR 0001 |

Los valores numéricos (tamaño del pool, fundido, intervalo de pasos, intervalo de gemidos, distancia máxima) se
citan por su fuente (`BALANCE.md §11`, "Audio", pregunta 1); el spec no los fija.

## 4. Fuera de alcance

- Música de combate o capas que cambian con la tensión: ACTION_PLAN 4.3 pide tres pistas (pregunta 7).
- Sonidos de los enemigos al atacar o andar, más allá del gemido y la muerte: no los pide la lista de ACTION_PLAN.
- Voces, diálogos y sonido de la guía básica (ACTION_PLAN 5.4).
- Animaciones, hit stop y partículas nuevas: ACTION_PLAN 4.4.
- Selector de pista, pantalla de créditos y opciones de audio nuevas (las de la spec 020 no cambian; pregunta 2).
- Audio de vehículos, facciones humanas y otras zonas: v1.1+ (SPECS.md).
- Comprimir o recortar el tamaño del APK por el audio: lo mide la Tarea 5.3 (optimización móvil).

## 5. Criterio de hecho

- En PC y en Android: el menú tiene música; al entrar en la base y en la zona verde la pista cambia con un fundido;
  al morir se apaga y vuelve la de la base al reaparecer.
- En la zona: se oyen el golpe (también al fallar), el impacto, el daño recibido, la muerte de zombies y del robot
  hostil, los pasos al andar y más rápidos al correr, el viento y gemidos de zombies que suenan más fuerte cerca.
- Batería baja, pieza rota, subida de nivel, sonar, crafteo, botones y apertura de pantallas suenan una vez cada uno.
- Los tres deslizadores de volumen de Opciones cambian lo que suena; 0 % lo silencia.
- Abrir el menú "•••" para el viento y los pasos pero no la música; pasar a segundo plano silencia el juego.
- Los tests prueban: catálogo completo y sin ids repetidos, id desconocido sin sonido y con error, bus de cada
  sonido, pool lleno, misma pista sin reinicio, cambio de pista con fundido, pista por tipo de zona, sonido de cada
  hecho y ninguno al cargar, pasos según el paso y parados con el mundo congelado, intervalos de gemido con RNG
  sembrado.
- Cada archivo de audio tiene su fuente, autor y licencia anotados.

## 6. Preguntas abiertas

| # | Pregunta | Propuesta | ¿Bloquea? |
|---|---|---|---|
| 1 | ~~BALANCE.md no tiene ningún número de audio~~ | **Cerrada (2026-12-02)**, como se proponía: nueva tabla "Audio" en BALANCE §11 (8 SFX a la vez, fundido de 1,5 s, pasos cada 0,5 s andando y 0,33 s corriendo, gemido cada 6 a 12 s, distancia máxima de 20 m). El nivel de mezcla de cada sonido vive solo en su `.tres`. | — |
| 2 | ~~¿Qué licencias se aceptan?~~ | **Cerrada (2026-12-02)**, como se proponía: solo CC0 en el PMV, con fuente, autor y licencia de cada archivo en un `CREDITS.md` junto al audio (ruta en el plan). Si un sonido imprescindible solo existe en CC-BY, se para y se decide (pantalla de créditos en su propia spec). Anotado en PMV §10 ("Audio"). | — |
| 3 | ~~¿`AudioManager` escucha el `EventBus` o lo llaman otros?~~ | **Cerrada (2026-12-02)**, como se proponía: `AudioManager` solo reproduce. Un nodo de presentación en `Main` (como `CombatFeedback`) traduce los hechos del robot local y del `EventBus` a ids; `MainMenu` pide su pista; las entidades con sonido propio (gemido, zumbido del generador) lo piden desde su escena. Ninguna regla ni sistema llama a `AudioManager` (R-023-33). El plan aclara la fila de architecture §5. | — |
| 4 | ~~ACTION_PLAN 4.3 no da una lista cerrada de SFX~~ | **Cerrada (2026-12-02)**, como se proponía: la lista de §3 (18 sonidos, 3 pistas); "muerte robot" son la del jugador (`player_death`) y la del robot hostil (`machine_death`); los zombies comparten `zombie_death` y todos los golpes recibidos `player_hurt`. | — |
| 5 | ~~El sonar no está en la lista de ACTION_PLAN 4.3~~ | **Cerrada (2026-12-02)**, como se proponía: se añade `sonar_pulse` (R-023-19). | — |
| 6 | ~~`set_volume` en `AudioManager` duplica los volúmenes de la spec 020~~ | **Cerrada (2026-12-02)**, como se proponía: sin `set_volume`; `AudioManager` solo elige el bus de cada sonido (R-023-05). Corregido en ACTION_PLAN 4.3. | — |
| 7 | ~~¿Música de combate? ¿Qué suena en el viaje?~~ | **Cerrada (2026-12-02)**, como se proponía: sin música de combate en el PMV; la pista sigue durante la pantalla de carga y cambia con `zone_changed` (R-023-10). Anotado en ACTION_PLAN 4.3. | — |
| 8 | ~~¿Qué suena con el mundo congelado y en segundo plano?~~ | **Cerrada (2026-12-02)**, como se proponía: la música sigue con el menú "•••"; ambiente, gemidos y pasos se paran con el mundo; la interfaz sigue sonando; en segundo plano no suena nada y la música sigue al volver. El plan verifica en la documentación de Godot 4.7 cómo se para en segundo plano. | — |
| 9 | ~~¿Atacar, sonar y joystick hacen "click"?~~ | **Cerrada (2026-12-02)**, como se proponía: no; cada acción suena una vez, por su hecho, y los botones desactivados no suenan (R-023-24). | — |
| 10 | ~~¿Dónde suenan "viento" y "máquinas en base"?~~ | **Cerrada (2026-12-02)**, como se proponía: `ambient_wind` en las dos zonas, sin posición; zumbido posicional en cada generador eólico colocado. Banco y estación no suenan en bucle. | — |
| 11 | ~~¿Desde dónde se oyen los sonidos posicionales?~~ | **Cerrada (2026-12-02)**, como se proponía: desde el robot local (R-023-29); el cómo lo decide el plan. | — |
