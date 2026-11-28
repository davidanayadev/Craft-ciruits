# Plan 018 — HUD completo: sonar, estado de piezas, consumibles y avisos

| Campo | Valor |
|---|---|
| **Spec** | [spec.md](spec.md) (debe estar *Aprobado*) |
| **Estado** | Planificado (2026-11-28) |

## 1. Enfoque

El HUD sigue siendo presentación pura enlazada con `Hud.bind(robot)` (architecture §9.5). Lo nuevo se reparte así:

- **Sonar.** El estado (listo, espera) es del robot: un `SonarComponent` nuevo en `robot.tscn`, como `MeleeAttackComponent`.
  Un toque en el sonar del HUD o la acción `sonar_pulse` llegan a `PlayerInput` (el mismo camino que el ataque, R-007-15);
  `Robot` le pide el pulso al componente, que comprueba espera, bloqueo y batería, busca **una vez** los
  `SonarTargetComponent` del árbol y emite `pulsed(coste, origen, contactos)`. `Robot` cobra el coste con
  `BatteryComponent.consume` (como el golpe) y el HUD dibuja el barrido y las marcas, convertidas por la función pura
  `SonarRules.to_sonar_point`. Cada entidad marcable lleva un `SonarTargetComponent` con su categoría: el sonar no conoce
  `Enemy`, `LootBox` ni `DroppedItem` (R-018-19).
- **Avisos.** Una lista pura de la sesión, `NoticeLog` (`RefCounted`, sin guardar), que el `Hud` llena desde los hechos del
  robot enlazado (`battery_low`, `piece_broken`, `level_up`, `engram_learned`) y que una pantalla nueva de `UIManager`,
  `GameMenuScreen`, enseña. El botón "•••" del HUD la abre y muestra el contador de no leídos.
- **Herramientas de depuración.** `DebugHud` se queda como nodo persistente (sus enlaces con el robot, la base y el
  guardado no cambian), pierde su botón "•••" propio y enseña su lista solo mientras el menú de juego está abierto, y solo
  en builds de depuración. Lo cablea un `GameMenuFlow` nuevo, como `StructureUseFlow`.
- **Piezas, nivel y consumibles** en el HUD reutilizan lo que hay: la regla de colores de `DurabilityDisplayData` y sus
  colores, sacados del `EquipmentPanel` a una barra común (`DurabilityBar`); el nivel de `ExperienceComponent`; el uso de
  consumibles de `Robot.request_use_consumable` a través de `PlayerInput`.
- **Cuenta atrás de los objetos caídos.** `DroppedItemSpawner` ya mira la caducidad una vez por segundo con su reloj; en ese
  mismo paso le pasa a cada objeto los segundos que le quedan, y el objeto los pinta en un `Label3D`.

Alternativa principal descartada: que el HUD busque las entidades y lleve la espera del sonar. Rompe R-018-21 (estado por
jugador en el robot, P4), obliga al HUD a conocer el árbol del mundo y en cooperativo cada cliente llevaría su propia espera.

### 1.1 Decisiones del plan

| # | Decisión | Por qué |
|---|---|---|
| D1 | **`SonarConfigData`** (`scripts/data/sonar_config_data.gd`, `resources/config/sonar.tres`): `range_m`, `pulse_cost`, `cooldown_s`, `mark_fade_s`. Lo lleva `SonarComponent` (`@export var config`); el HUD lee `range_m` y `mark_fade_s` del componente del robot enlazado, no de una copia. | R-018-21, P2, P5. Un recurso aparte de `ControlConfigData` porque lo usa la jugabilidad (coste, espera). |
| D2 | **`ControlConfigData.max_notices: int`** (20, BALANCE §11). El `Hud` recibe `control_config` por `@export` y crea su `NoticeLog` con ese máximo. | R-018-24. Es un número de UI de BALANCE §11 como `move_highlight_s`; un recurso de un solo campo no aporta nada. |
| D3 | **`SonarRules`** (`scripts/systems/sonar_rules.gd`, puro): `is_in_range(world, origin, range_m)` (distancia en el plano XZ, borde incluido) y `to_sonar_point(world, origin, camera_yaw, range_m) -> Vector2` en unidades del radio (−1..1; `y` negativo = arriba de la pantalla). Es la inversa de `LocomotionSystem.world_direction`: un test hace la ida y vuelta para que "arriba del sonar" sea siempre "arriba de la pantalla" con cualquier giro de cámara. | R-018-15, R-018-18, P3. |
| D4 | **`SonarTargetComponent`** (`scripts/components/sonar_target_component.gd`, `Node3D`): `@export var category: SonarContact.Category` (el enum `Category { ENEMY, LOOT }` vive en la capa de datos, en `SonarContact`, para que `scripts/data/` no dependa de un componente; revisión de `architecture-guardian`) y `@export var health: HealthComponent` opcional. Se añade al grupo `sonar_targets` en `_enter_tree`. `is_detectable()`: dentro del árbol, no en cola de borrado y, si tiene `health`, no muerto. Va en `zombie.tscn` y `hostile_robot.tscn` (`ENEMY`, con su `HealthComponent`), `loot_box.tscn` y `dropped_item.tscn` (`LOOT`). Las instancias del pool están fuera del árbol y no aparecen en el grupo. | R-018-18, R-018-19, architecture §9.1 (patrón componente). Los robots de jugador no lo llevan: nunca se marcan (R-018-20). |
| D5 | **`SonarComponent`** (`scripts/components/sonar_component.gd`, nodo `Sonar` de `robot.tscn`, **fuera** del grupo `persistent`). Estado: segundos de espera que quedan. `can_pulse(blocked, depleted) -> bool` (sin espera, sin bloqueo, con batería). `request_pulse(origin, candidates, blocked, depleted) -> ActionResult` (architecture §3 regla 4): si `can_pulse` es falso, `ERR_INVALID_REQUEST` y nada más (R-018-17 no enseña ningún mensaje); si no, arranca la espera, filtra los candidatos (`SonarTargetComponent` detectables dentro del alcance, `SonarRules.is_in_range`), emite `pulsed(config.pulse_cost, origin, contactos)` y devuelve éxito. `tick(delta)` baja la espera y emite `cooldown_changed(restante, total)` (estado) mientras corre y una vez al llegar a 0. `reset()`: listo, con `cooldown_changed(0, total)` si había espera. | R-018-16, R-018-17, R-018-21, P3 (recibe todo por parámetro), P4. |
| D6 | **Cableado en `Robot`.** `_physics_process` llama a `sonar.tick(delta)` (el robot está bajo `World`: congelado, la espera se para) y, si `player_input.is_sonar_pulse_just_pressed()`, a `request_sonar_pulse()`, que primero pregunta `sonar.can_pulse(bloqueo, agotada)` y solo entonces busca `get_tree().get_nodes_in_group(SonarTargetComponent.GROUP)` y llama a `request_pulse` con `global_position`: una pulsación rechazada no recorre el árbol (P12). `sonar.pulsed` → `battery.consume(coste)` (conectado en `_ready`, antes que el HUD: la batería baja antes de dibujar). `respawn_at` y `enter_zone` llaman a `sonar.reset()` (muerte y viaje). `Robot.get_camera_yaw() -> float` sale de `_move` y lo usa también el HUD. | R-018-16, R-018-17, R-018-21. Un robot nuevo (arranque y carga) empieza listo. |
| D7 | **Zona del sonar.** Solo hay una zona cargada por cliente (architecture §6) y los objetos caídos de otras zonas se guardan como datos y vuelven al pool (`DroppedItemSpawner.unbind_zone`): todo `SonarTargetComponent` del árbol es de la zona del jugador. No se compara `zone_id`. | R-018-20. Un test descarga la zona y comprueba que sus objetos caídos ya no se marcan. |
| D8 | **Entrada en `PlayerInput`.** Acción nueva `sonar_pulse` (tecla física **R**, libre hoy). `press_sonar_pulse()` y `press_use_consumable()` apuntan una pulsación pendiente **solo si no está bloqueado**; `is_sonar_pulse_just_pressed()` = acción recién pulsada o pendiente, y `is_use_consumable_just_pressed()` gana la pendiente; las dos la consumen y devuelven `false` bloqueado. El botón de consumibles acaba así en el mismo `request_use_consumable()` que Q, con sus negativas (`use_refused`). | R-018-11, R-018-13, R-018-16, R-018-17, P2, P8 (el juego lee acciones o la abstracción de input). |
| D9 | **`ConsumableRules.count_consumables(slots) -> int`**: suma de las cantidades de pilas `ConsumableData`. El HUD la usa en cada `inventory_changed`. El botón **no** usa `disabled` (un botón desactivado no emite `pressed` y R-018-12 pide la negativa): se atenúa con `modulate`. | R-018-12. |
| D10 | **Barra de durabilidad común.** `DurabilityBar` (`scenes/ui/durability_bar.gd` + `.tscn`, `extends ProgressBar`): `display: DurabilityDisplayData`, `band_colors: Array[Color]` (los que hoy están en `equipment_panel.tscn`) y `show_durability(durability, maximum)`, `get_band()`. `EquipmentPanel` cambia sus tres `ProgressBar` por instancias de `durability_bar.tscn` y borra `band_colors` y `_show_durability`. `test_inventory_screen.gd` (`test_r_015_32_bar_color_follows_band`, líneas 602 y 607) lee hoy `panel.band_colors`: pasa a leer los `band_colors` de la `DurabilityBar` de esa ranura, con las mismas aserciones. `PieceIndicator` (`scenes/ui/piece_indicator.gd` + `.tscn`) es icono + `DurabilityBar`: el icono de la pieza equipada o, sin pieza, el contorno de su ranura atenuado y sin barra. | R-018-08 ("la misma regla, no una segunda copia"), P2. Cambio pequeño fuera del HUD que pide el propio requisito (P14). |
| D11 | **Nivel.** `ChassisLevelSystem.level_progress(total_xp, level, levels) -> float`: 0..1 entre el umbral de `level` y el del siguiente, limitado a 0..1, y 1.0 en el último. Recibe el nivel de `ExperienceComponent` y no lo saca de la XP, porque el nivel nunca baja aunque baje la XP (R-014-11): la barra y el número no se contradicen. Entradas inválidas como `level_for_xp` (o `level` fuera de la tabla) → `push_error` y 0. El HUD enseña `HUD_LEVEL` ("Nv. %d") y una barra fina, repintados con `level_changed` y `xp_changed`, más el estado de `bind`. | R-018-10, P3. |
| D12 | **`NoticeLog`** (`scripts/systems/notice_log.gd`, `RefCounted`): `_init(max_entries)`, `add(key, args := [])`, `mark_all_read()`, `set_reading(reading)` (mientras es `true`, lo que llega entra leído), `get_entries() -> Array[NoticeEntry]` (más nuevo primero), `get_unread_count()`, señal `changed`. Con la lista llena sale el más antiguo; `max_entries < 1` → `push_error` y 1. `NoticeEntry` (`scripts/data/notice_entry.gd`): `key`, `args`, `read`. Los argumentos se guardan ya traducidos, como `Hud.show_notice` (D18 del plan 012). Nadie lo guarda: no está en `persistent` y nace con el `Hud`. | R-018-24, R-018-25, R-018-32, P3. |
| D13 | **Hechos que dan aviso**, todos del robot enlazado en `Hud.bind`: `battery.battery_low` → `NOTICE_BATTERY_LOW`; `equipment.piece_broken` → `MSG_PIECE_BROKEN` (el mismo texto, R-018-27) en la lista y ya no en `show_notice`; `experience.level_up(n)` → primero un `NOTICE_CORE_SLOT_OPENED` por cada hueco abierto entre el nivel anterior y `n` y después `NOTICE_LEVEL_UP` con `n`, para que en la lista (más nuevo primero) el nivel quede siempre encima de sus recompensas: los recuerdos ya llegaron antes, porque `Robot` conecta `level_up` en su `_ready`, antes que el `Hud`, y anuncia ahí `engram_learned` (revisión de `architecture-guardian`); `engrams.engram_learned(e)` → `NOTICE_ENGRAM_LEARNED` con `tr(e.name_key)`. El nivel anterior: el `Hud` guarda el último `level_changed` (en `bind` y en cada señal) y `ExperienceComponent` emite siempre `level_changed` justo antes de `level_up` (plan 014 D4), así que en `level_up` usa el penúltimo. Los huecos salen de `ChassisLevelData.get_core_slots_opened(from_level, to_level)` (nuevo, = `get_open_core_slots(to) - get_open_core_slots(from)`). Ninguno de esos hechos se emite al cargar (architecture §7), así que cargar no añade avisos. | R-018-26 a R-018-31. Sin número de nivel en código (R-018-30). Descartado: añadir el nivel anterior a `level_up` (cambia el contrato de la spec 014). |
| D14 | **Mensaje corto.** `show_notice` queda para inventario lleno, `use_refused`, el generador, "Partida guardada" y `SaveManager.save_notice`. La etiqueta baja a la fila de debajo de los indicadores (arriba en el centro, sin solaparse con ellos ni con el sonar, D17). | R-018-34, R-018-01. |
| D15 | **`GameMenuScreen`** (`scenes/ui/game_menu_screen.gd` + `.tscn`, `UIScreen`, `SCREEN_ID = &"game_menu"`, registrada en `screens.tres`, `closes_on_outside_tap = true`). Contexto `CONTEXT_NOTICES: NoticeLog`. `setup`: `set_reading(true)`, `mark_all_read()`, pinta la lista y conecta `changed`; `on_closed`: `set_reading(false)` y desconecta. Lista vacía → `GAME_MENU_NO_NOTICES`. Panel a la izquierda, bajo el botón "•••". | R-018-23 a R-018-25. Bloquea la entrada del robot sin pausar, como toda pantalla de `UIManager`. |
| D16 | **`GameMenuFlow`** (`scenes/ui/game_menu_flow.gd`, nodo de `Main`, `@export ui_manager`, `bind(hud, debug_hud)`). `Hud.menu_pressed` → si el menú está abierto, `ui_manager.close(pantalla)`; si no, `open(GameMenuScreen.SCREEN_ID, {CONTEXT_NOTICES: hud.get_notice_log()})`, `debug_hud.set_menu_open(true)` y, al `closed` de esa pantalla, `set_menu_open(false)`. Sin más condiciones, porque R-018-23 no pone ninguna: durante un viaje o una muerte `LoadingScreen` y `TransferScreen` tapan el HUD (van después en `UI`) y `close_all` cierra el menú; con otra pantalla abierta (banco, inventario, el aviso de versión nueva) el menú se apila encima y al cerrarlo se vuelve a ella. | R-018-23, R-018-33. `main.gd` ya tiene 292 líneas: el patrón de flujos de las specs 012 y 015. |
| D17 | **Disposición en 1920×1080** (posiciones de partida; se afinan en el móvil). Arriba a la izquierda: "•••" (24,24)-(120,120) con su contador en la esquina; `%StatusPanel` (144,24)-(896,120), `mouse_filter = STOP`, con batería y número, nivel y barra, y los tres `PieceIndicator`; "Editar base" (24,144)-(364,232). Mensaje corto (480,144)-(1440,204). Sonar (1616,24)-(1896,304). Interactuar (1560,580)-(1840,720); atacar (1580,760)-(1840,1020); consumibles (1380,860)-(1540,1020); almacenamiento (820,968)-(1100,1056). Todo anclado a su esquina, así que con `aspect = expand` sigue en su sitio. Son **decoración** con `mouse_filter = IGNORE`, como hoy: `MessageLabel`, `BatteryLabel`, el contador del "•••", la etiqueta y la barra de nivel, y los nodos dentro de `%StatusPanel` (el panel es el que para el toque). | R-018-01, R-018-02. El botón de almacenamiento cruza la mitad izquierda y para el toque: es una excepción de R-018-02 (enmendada el 2026-11-28, §7). |
| D18 | **Toques.** "•••", `%StatusPanel`, "Editar base", sonar y botones paran el toque (`STOP`); el joystick lee `_unhandled_input`, así que un toque que para un control no lo arranca **(verificar** con toque real, T-018-01). `SonarView` atiende en `_gui_input` solo el botón izquierdo pulsado (el toque llega como ratón emulado), hace `accept_event()` y emite `pressed`. | R-018-02, R-018-14, R-018-20. Mismo patrón que `UIScreen` (spec 012). |
| D19 | **Iconos** propios, SVG de una sola tinta en `game/assets/textures/icons/hud/` (`attack`, `consumable`, `storage`, `menu`, `slot_arms`, `slot_legs`, `slot_core`), con su fila en `CREDITS.md` (obra propia, CC0), como los de las specs 005-012. El texto de esos botones pasa a nombre de accesibilidad con la clave de siempre (`HUD_ATTACK`, `HUD_STORAGE`) o una nueva (`HUD_CONSUMABLES`, `HUD_MENU`, `HUD_SONAR`) mediante `Control.accessibility_name` **(verificar)**; si no existe en 4.7.2, `tooltip_text`. "Interactuar" y "Editar base" siguen con texto. | R-018-06, R-018-35, pregunta 8. Sin descargas ni dependencias. |
| D20 | **Zona segura.** `SafeArea` (`scenes/ui/safe_area.gd`, `Control` a pantalla completa con `mouse_filter = IGNORE`, como la raíz del `Hud`: si parara los toques no llegarían al joystick ni al ataque por clic; hijo de `Hud`, padre de todos sus controles salvo `DamageFlash`). En `_ready` y en `size_changed` del viewport se ajusta con la función estática pura `SafeArea.fit_rect(safe_rect, screen_rect, window_rect, viewport_size) -> Rect2`: si la ventana no ocupa toda la pantalla (PC en ventana) no hay recorte; si la ocupa, los márgenes de `safe_rect` respecto a la pantalla, escalados de píxeles de ventana a unidades del viewport. Lee `DisplayServer.get_display_safe_area()` **(verificar)** solo aquí, en la capa de UI. | R-018-05, P8. |
| D21 | **`SonarView`** (`scenes/ui/sonar_view.gd`, nodo `%Sonar` de `hud.tscn`, `Control` con `_draw`). `show_pulse(contacts, origin, camera_yaw, range_m, fade_s)` guarda los puntos (`SonarRules.to_sonar_point`) y arranca el barrido (duración de UI, `@export sweep_s`, no balance) y el desvanecido (`fade_s`); `show_cooldown(restante, total)` pinta un arco de espera. Entre pulsos: círculo y punto verde. `_process` solo mientras hay barrido o marcas (`set_process(false)` al acabar, como `DamageFlash`): no lee estado de juego. Rojo para `ENEMY`, amarillo para `LOOT`. | R-018-15, R-018-17, R-018-18, R-018-04. |
| D22 | **Cuenta atrás.** `DroppedItemRules.seconds_left(dropped_at_unix, now_unix, lifetime_s) -> int` (≥ 0). `DroppedItemSpawner`, tras descartar los caducados en cada comprobación y al crear o restaurar un objeto, llama a `item.show_time_left(segundos)`; `DroppedItem` pinta `tr(&"DROPPED_TIME_LEFT") % [min, seg]` (`"%d:%02d"`) en un `Label3D` `%TimeLeft` (billboard, sin prueba de profundidad, `auto_translate_mode` desactivado) **(verificar** propiedades de `Label3D` en 4.7.2). | R-018-36. El temporizador ya corre solo mientras hay objetos y se para con `World` congelado, como la caducidad. |
| D23 | **`DebugHud`.** Se borra `%MenuToggle`; `set_menu_open(open)` enseña `%Menu` (con FPS, XP, nivel, "Level up", "Fill base", semilla y "New world", sin traducir como hoy) junto al panel del menú de juego. Sigue con `visible = OS.is_debug_build()` en `_ready`, ahora a través de `apply_build(is_debug: bool)` para poder probar la rama de *release*: en *release* se oculta, para su `Refresh` y `set_menu_open` no hace nada. "No existir" (R-018-33) se lee como hoy en R-007-22: oculto e inerte, sin nada que el jugador vea ni pulse; liberarlo dejaría a `Main` y `SaveFlow` con una referencia liberada. Va en su `CanvasLayer` (capa 10), por encima de la pantalla del menú: un toque en sus botones no llega al fondo de la pantalla. | R-018-33, R-007-22, R-014-19. |
| D24 | Sin eventos nuevos en el `EventBus` (todo son señales locales del robot), sin autoload, sin `schema_version`, sin `RulesetData`. Al cerrar: `architecture.md` §6 (nodo `Sonar` del robot), §7 (los avisos se enganchan a las señales locales, ya no "hasta la Tarea 4.1"), §9.1 (`SonarTargetComponent`), §9.5 (menú de juego); CLAUDE.md; `docs/systems/` con `system-documenter spec 018`. | P14, architecture §7. |

## 2. Archivos

| Archivo (`game/…`) | Nuevo / Cambia | Responsabilidad |
|---|---|---|
| `scripts/data/sonar_config_data.gd`, `resources/config/sonar.tres` | Nuevo | Alcance, coste, espera y desvanecido del sonar (D1) |
| `scripts/data/control_config_data.gd`, `resources/config/controls.tres` | Cambia | `max_notices` (D2) |
| `scripts/data/notice_entry.gd` | Nuevo | Un aviso: clave, argumentos, leído (D12) |
| `scripts/data/sonar_contact.gd` | Nuevo | Una marca de un pulso: categoría y posición (D5) |
| `scripts/systems/sonar_rules.gd` | Nuevo | Alcance y punto del sonar, puro (D3) |
| `scripts/systems/notice_log.gd` | Nuevo | Lista de avisos de la sesión (D12) |
| `scripts/systems/chassis_level_system.gd` | Cambia | `level_progress` (D11) |
| `scripts/data/chassis_level_data.gd` | Cambia | `get_core_slots_opened` (D13) |
| `scripts/systems/consumable_rules.gd` | Cambia | `count_consumables` (D9) |
| `scripts/systems/dropped_item_rules.gd` | Cambia | `seconds_left` (D22) |
| `scripts/components/sonar_component.gd` | Nuevo | Pulso y espera del robot (D5) |
| `scripts/components/sonar_target_component.gd` | Nuevo | Categoría de una entidad marcable (D4) |
| `scripts/components/player_input.gd` | Cambia | `sonar_pulse`, pulsaciones del HUD (D8) |
| `project.godot` | Cambia | Acción `sonar_pulse` (R) |
| `scenes/entities/robot.gd`, `robot.tscn` | Cambia | Nodo `Sonar`, pulso, `get_camera_yaw`, reset en muerte y viaje (D6) |
| `scenes/entities/zombie.tscn`, `hostile_robot.tscn`, `loot_box.tscn`, `dropped_item.tscn` | Cambia | `SonarTargetComponent` (D4) |
| `scenes/entities/dropped_item.gd`, `dropped_item.tscn` | Cambia | `Label3D` y `show_time_left` (D22) |
| `scenes/entities/dropped_item_spawner.gd` | Cambia | Pasa el tiempo que queda en cada comprobación (D22) |
| `scenes/ui/durability_bar.gd`, `.tscn` | Nuevo | Barra con la regla y los colores de durabilidad (D10) |
| `scenes/ui/equipment_panel.gd`, `.tscn` | Cambia | Usa `DurabilityBar` (D10) |
| `scenes/ui/piece_indicator.gd`, `.tscn` | Nuevo | Icono y barra de una ranura en el HUD (D10) |
| `scenes/ui/sonar_view.gd` | Nuevo | Dibujo y toque del sonar (D21) |
| `scenes/ui/safe_area.gd` | Nuevo | Ajuste a la zona segura (D20) |
| `scenes/ui/hud.gd`, `hud.tscn` | Cambia | Disposición, nivel, piezas, sonar, consumibles, "•••" y contador, avisos (D13-D21) |
| `scenes/ui/game_menu_screen.gd`, `.tscn` | Nuevo | Menú de juego con la lista de avisos (D15) |
| `scenes/ui/game_menu_flow.gd` | Nuevo | Abre y cierra el menú y la lista de depuración (D16) |
| `scenes/ui/debug_hud.gd`, `debug_hud.tscn` | Cambia | Sin botón propio; `set_menu_open`, `apply_build` (D23) |
| `resources/ui/screens.tres` | Cambia | Registra `game_menu` |
| `scenes/main.gd`, `main.tscn` | Cambia | Nodo `GameMenuFlow`; conecta `sonar_pressed`, `consumable_pressed` (D8, D16) |
| `assets/textures/icons/hud/*.svg`, `assets/CREDITS.md` | Nuevo / Cambia | Iconos propios (D19) |
| `i18n/strings.csv` | Cambia | Claves nuevas (§4) |
| `tests/unit/test_sonar_rules.gd`, `test_notice_log.gd`, `test_sonar_component.gd`, `test_sonar_target_component.gd`, `test_sonar_view.gd`, `test_game_menu_screen.gd`, `test_durability_bar.gd`, `test_piece_indicator.gd`, `test_safe_area.gd`, `test_sonar_resources.gd` | Nuevo | §5 |
| `tests/integration/test_robot_sonar.gd`, `test_hud_notices.gd`, `test_game_menu_flow.gd` | Nuevo | §5 |
| `tests/unit/test_inventory_screen.gd` (colores desde la `DurabilityBar`, D10), `test_movement_resources.gd` (`max_notices`), `tests/integration/test_robot_consumable.gd`, `tests/unit/test_hud.gd`, `test_debug_hud.gd`, `test_player_input.gd`, `test_input_map.gd`, `test_consumable_rules.gd`, `test_chassis_level_system.gd`, `test_chassis_level_data.gd`, `test_dropped_item_rules.gd`, `test_dropped_item.gd`, `tests/integration/test_main_scene.gd`, `test_hud_attack_input.gd`, `test_dropped_item_spawner.gd` | Cambia | §5. `test_r_015_24_*` pasa a probar R-018-27 (la spec lo sustituye); los de posición del HUD siguen la disposición de R-018-01 |

## 3. Contratos

```gdscript
# scripts/data/sonar_config_data.gd
class_name SonarConfigData
extends Resource
@export var range_m: float = 0.0       # BALANCE §11
@export var pulse_cost: float = 0.0    # BALANCE §11, battery points
@export var cooldown_s: float = 0.0    # BALANCE §11
@export var mark_fade_s: float = 0.0   # BALANCE §11

# scripts/data/control_config_data.gd (añade)
## Notices kept in the game menu list (R-018-24).
@export var max_notices: int = 0

# scripts/data/sonar_contact.gd
class_name SonarContact
extends RefCounted
enum Category { ENEMY, LOOT }
var category: Category
var world_position: Vector3

# scripts/data/notice_entry.gd
class_name NoticeEntry
extends RefCounted
var key: StringName
var args: Array          # already translated (plan 012 D18)
var read: bool

# scripts/systems/sonar_rules.gd
class_name SonarRules
extends RefCounted
## Horizontal (XZ) distance <= range_m.
static func is_in_range(world_position: Vector3, origin: Vector3, range_m: float) -> bool
## Point in sonar radii (-1..1, -y = top of the screen); inverse of LocomotionSystem.world_direction.
## range_m <= 0 → push_error and Vector2.ZERO.
static func to_sonar_point(world_position: Vector3, origin: Vector3, camera_yaw: float, range_m: float) -> Vector2

# scripts/systems/notice_log.gd
class_name NoticeLog
extends RefCounted
signal changed
func _init(max_entries: int) -> void
func add(key: StringName, args: Array = []) -> void
func mark_all_read() -> void
func set_reading(reading: bool) -> void
func get_entries() -> Array[NoticeEntry]     # newest first
func get_unread_count() -> int

# scripts/systems/chassis_level_system.gd (añade)
## 0..1 from level's threshold to the next, clamped; 1.0 at the last level.
static func level_progress(total_xp: int, level: int, levels: ChassisLevelData) -> float

# scripts/data/chassis_level_data.gd (añade)
## Core slots opened by the levels above from_level up to to_level; 0 if to_level <= from_level.
func get_core_slots_opened(from_level: int, to_level: int) -> int

# scripts/systems/consumable_rules.gd (añade)
static func count_consumables(slots: Array[ItemStack]) -> int

# scripts/systems/dropped_item_rules.gd (añade)
static func seconds_left(dropped_at_unix: int, now_unix: int, lifetime_s: int) -> int

# scripts/components/sonar_target_component.gd
class_name SonarTargetComponent
extends Node3D
const GROUP := &"sonar_targets"
@export var category: SonarContact.Category
@export var health: HealthComponent      # optional: a dead owner is not detectable
func is_detectable() -> bool

# scripts/components/sonar_component.gd
class_name SonarComponent
extends Node
## Fact: a pulse left; battery_cost is charged by the owner (D6).
signal pulsed(battery_cost: float, origin: Vector3, contacts: Array[SonarContact])
## State: cooldown left; while it runs and once when it reaches 0.
signal cooldown_changed(remaining_s: float, total_s: float)
@export var config: SonarConfigData
func can_pulse(blocked: bool, depleted: bool) -> bool
func request_pulse(origin: Vector3, candidates: Array[Node], blocked: bool, depleted: bool) -> ActionResult
func tick(delta: float) -> void
func reset() -> void
func is_ready() -> bool
func get_cooldown_left() -> float

# scripts/components/player_input.gd (añade)
func press_sonar_pulse() -> void          # ignored while blocked
func press_use_consumable() -> void       # ignored while blocked
func is_sonar_pulse_just_pressed() -> bool

# scenes/entities/robot.gd (añade)
@onready var sonar: SonarComponent = %Sonar
func request_sonar_pulse() -> void
func get_camera_yaw() -> float

# scenes/entities/dropped_item.gd (añade)
func show_time_left(seconds: int) -> void

# scenes/ui/durability_bar.gd
class_name DurabilityBar
extends ProgressBar
@export var display: DurabilityDisplayData
@export var band_colors: Array[Color] = []
func show_durability(durability: int, maximum: int) -> void
func get_band() -> DurabilityDisplayData.Band

# scenes/ui/piece_indicator.gd
class_name PieceIndicator
extends VBoxContainer                     # icon over its bar
@export var empty_icon: Texture2D
func show_piece(piece: ItemStack) -> void   # null = empty slot
func show_durability(durability: int) -> void

# scenes/ui/sonar_view.gd
class_name SonarView
extends Control
signal pressed
@export var sweep_s: float = 0.6            # UI time, not balance
func show_pulse(contacts: Array[SonarContact], origin: Vector3, camera_yaw: float, range_m: float, fade_s: float) -> void
func show_cooldown(remaining_s: float, total_s: float) -> void
func get_marks() -> Array[Vector2]          # for tests

# scenes/ui/safe_area.gd
class_name SafeArea
extends Control
static func fit_rect(safe_rect: Rect2, screen_rect: Rect2, window_rect: Rect2, viewport_size: Vector2) -> Rect2

# scenes/ui/hud.gd (añade)
signal menu_pressed
signal sonar_pressed
signal consumable_pressed
@export var control_config: ControlConfigData
func get_notice_log() -> NoticeLog

# scenes/ui/game_menu_screen.gd
class_name GameMenuScreen
extends UIScreen
const SCREEN_ID := &"game_menu"
const CONTEXT_NOTICES := &"notices"

# scenes/ui/game_menu_flow.gd
class_name GameMenuFlow
extends Node
@export var ui_manager: UIManager
func bind(hud: Hud, debug_hud: DebugHud) -> void

# scenes/ui/debug_hud.gd (cambia: sin MenuToggle)
func set_menu_open(open: bool) -> void
func apply_build(is_debug: bool) -> void
```

## 4. Datos

| Recurso / `.tres` | Campos | Valores desde |
|---|---|---|
| `SonarConfigData` (`resources/config/sonar.tres`) | `range_m` 20.0, `pulse_cost` 1.0, `cooldown_s` 8.0, `mark_fade_s` 3.0 | BALANCE §11 "HUD" |
| `ControlConfigData` (`controls.tres`) | `max_notices` 20 | BALANCE §11 "HUD" |
| `chassis_levels.tres` | Sin cambios: huecos y recuerdos por nivel | BALANCE §6.1 |
| `durability_display.tres` | Sin cambios | BALANCE §4.1 |
| `dropped_items.tres` | Sin cambios: `lifetime_s` | BALANCE §7.2 |
| `hud.tscn`, `sonar_view`, `durability_bar.tscn` | Posiciones, tamaños, colores, `sweep_s` | Presentación (`docs/systems/ui.md`), no balance |

Claves nuevas en `strings.csv` (ES + EN; texto final al implementar): `HUD_LEVEL` ("Nv. %d"), `HUD_CONSUMABLES`,
`HUD_MENU`, `HUD_SONAR`, `NOTICE_BATTERY_LOW`, `NOTICE_LEVEL_UP` (con `%d`), `NOTICE_ENGRAM_LEARNED` (con `%s`),
`NOTICE_CORE_SLOT_OPENED`, `GAME_MENU_TITLE`, `GAME_MENU_NOTICES`, `GAME_MENU_NO_NOTICES`, `DROPPED_TIME_LEFT` (`"%d:%02d"`).
Se reutilizan `MSG_PIECE_BROKEN`, `HUD_ATTACK`, `HUD_STORAGE` y `EQUIPMENT_SLOT_*` (nombres de accesibilidad de los
indicadores).

## 5. Verificación

Tests en `game/tests/`; `M` = paso manual (§5.1).

| Requisito | Test o paso manual |
|---|---|
| R-018-01 | `integration/test_main_scene.gd::test_r_018_01_hud_layout_in_landscape` (rectángulos globales de cada control en 1920×1080: esquina y orden), M1 |
| R-018-02 | `integration/test_main_scene.gd::test_r_018_02_controls_do_not_overlap`, `::test_r_018_02_only_top_left_in_joystick_half` (los dos sobre los `Control` visibles del HUD con `mouse_filter != IGNORE` que no están dentro de otro de ellos: la decoración de D17 no cuenta), `::test_r_018_02_touch_on_status_panel_does_not_start_joystick` y `::test_r_018_02_touch_outside_controls_starts_joystick` (`push_input` de un toque; el segundo prueba que `SafeArea` no para nada), M1 |
| R-018-03 | `unit/test_hud.gd::test_r_018_03_no_crouch_button` (ningún botón ni acción `crouch`) |
| R-018-04 | `unit/test_hud.gd::test_r_018_04_hud_does_not_poll`, `unit/test_sonar_view.gd::test_r_018_04_processes_only_while_animating` |
| R-018-05 | `unit/test_safe_area.gd::test_r_018_05_*` (sin recorte en ventana, márgenes escalados a pantalla completa, rectángulo vacío, `mouse_filter = IGNORE`), M5 |
| R-018-06 | `unit/test_hud.gd::test_r_018_06_icon_buttons_have_icon_and_no_text`, `::test_r_018_06_interact_and_edit_keep_text`, `::test_r_018_06_icons_credited` (cada SVG de `icons/hud/` tiene fila en `CREDITS.md`) |
| R-018-07 | Tests R-003-11 y R-015-43 de `test_hud.gd` siguen en verde con la barra en su nueva posición |
| R-018-08 | `unit/test_durability_bar.gd::test_r_018_08_*` (bandas y colores), `unit/test_piece_indicator.gd::test_r_018_08_*` (con y sin pieza), `unit/test_hud.gd::test_r_018_08_three_indicators_same_rule_as_panel`; los de R-015-32 (`test_durability_display_data.gd`) y los del panel de equipo de `test_inventory_screen.gd` siguen en verde |
| R-018-09 | `unit/test_hud.gd::test_r_018_09_indicators_follow_equipment_and_durability`, `::test_r_018_09_current_equipment_at_bind` |
| R-018-10 | `unit/test_chassis_level_system.gd::test_r_018_10_level_progress_*` (incluido un total por debajo del umbral del nivel guardado → 0), `unit/test_hud.gd::test_r_018_10_level_and_progress_follow_signals`, `::test_r_018_10_last_level_full` |
| R-018-11 | `integration/test_robot_consumable.gd::test_r_018_11_hud_button_uses_first_consumable`, `::test_r_018_11_hud_button_refusal_same_as_action` |
| R-018-12 | `unit/test_consumable_rules.gd::test_r_018_12_count_consumables`, `unit/test_hud.gd::test_r_018_12_count_follows_inventory`, `::test_r_018_12_dimmed_at_zero_and_still_emits` |
| R-018-13 | `unit/test_player_input.gd::test_r_018_13_press_ignored_while_blocked`, `integration/test_robot_consumable.gd::test_r_018_13_hud_button_blocked_uses_nothing` |
| R-018-14 | `integration/test_hud_attack_input.gd::test_r_018_14_consumable_button_not_an_attack_nor_move` |
| R-018-15 | `unit/test_sonar_rules.gd::test_r_018_15_*` (alcance, borde, giro de cámara, ida y vuelta con `LocomotionSystem`), `unit/test_sonar_view.gd::test_r_018_15_idle_shows_player_only` |
| R-018-16 | `unit/test_sonar_component.gd::test_r_018_16_pulse_starts_cooldown_and_reports_cost`, `integration/test_robot_sonar.gd::test_r_018_16_tap_and_action_charge_battery`, `unit/test_player_input.gd::test_r_018_16_sonar_action_and_press` |
| R-018-17 | `unit/test_sonar_component.gd::test_r_018_17_no_pulse_on_cooldown_blocked_or_depleted`, `::test_r_018_17_cooldown_changed_while_running`, `integration/test_robot_sonar.gd::test_r_018_17_refused_pulse_keeps_battery`, `unit/test_sonar_view.gd::test_r_018_17_shows_cooldown_left` |
| R-018-18 | `unit/test_sonar_component.gd::test_r_018_18_contacts_in_range_by_category`, `unit/test_sonar_view.gd::test_r_018_18_marks_fixed_and_fade`, `integration/test_robot_sonar.gd::test_r_018_18_marks_zone_enemies_boxes_and_dropped_items` |
| R-018-19 | `unit/test_sonar_target_component.gd::test_r_018_19_*` (grupo, muerto, fuera del árbol), `unit/test_sonar_component.gd::test_r_018_19_sources_do_not_name_entity_classes` (busca `Enemy`, `LootBox`, `DroppedItem`, `Zone` en los scripts del sonar), `integration/test_robot_sonar.gd::test_r_018_19_one_query_per_pulse` (una búsqueda por pulso y ninguna en una pulsación rechazada) |
| R-018-20 | `integration/test_robot_sonar.gd::test_r_018_20_other_robot_not_marked`, `::test_r_018_20_unloaded_zone_items_not_marked`, `::test_r_018_20_works_in_base`, `integration/test_hud_attack_input.gd::test_r_018_20_sonar_tap_not_attack_move_nor_joystick` |
| R-018-21 | `unit/test_sonar_resources.gd::test_r_018_21_values_from_balance`, `integration/test_robot_sonar.gd::test_r_018_21_ready_after_respawn_and_travel`, `::test_r_018_21_cooldown_stops_while_world_frozen`, `::test_r_018_21_sonar_not_persistent` |
| R-018-22 | M4 (Android, zona verde, pulsando al acabar cada espera, FPS con el depurador remoto) |
| R-018-23 | `integration/test_game_menu_flow.gd::test_r_018_23_menu_opens_through_ui_manager_and_blocks`, `::test_r_018_23_menu_button_in_release_too`, `::test_r_018_23_second_press_closes`, `integration/test_hud_attack_input.gd::test_r_018_23_menu_press_not_an_attack` |
| R-018-24 | `unit/test_notice_log.gd::test_r_018_24_newest_first_and_cap`, `unit/test_game_menu_screen.gd::test_r_018_24_lists_translated_notices`, `unit/test_movement_resources.gd::test_r_018_24_max_notices_from_balance` (donde ya se prueba `controls.tres`) |
| R-018-25 | `unit/test_notice_log.gd::test_r_018_25_*` (no leídos, leer todo, llegar mientras se lee), `unit/test_hud.gd::test_r_018_25_badge_count_and_hidden_at_zero`, `unit/test_game_menu_screen.gd::test_r_018_25_open_marks_read_and_arrivals_read` |
| R-018-26 | `unit/test_hud.gd::test_r_018_26_battery_low_adds_notice` |
| R-018-27 | `unit/test_hud.gd::test_r_018_27_piece_broken_to_list_not_short_message` (sustituye a `test_r_015_24_*`) |
| R-018-28 | `unit/test_hud.gd::test_r_018_28_one_level_notice_per_gain` (también al cruzar varios), `::test_r_018_28_level_above_its_rewards` (lista: nivel, luego hueco o recuerdo) |
| R-018-29 | `unit/test_hud.gd::test_r_018_29_one_notice_per_engram` |
| R-018-30 | `unit/test_chassis_level_data.gd::test_r_018_30_core_slots_opened`, `unit/test_hud.gd::test_r_018_30_core_slot_notice_from_table` (tabla hecha a mano con el hueco en otro nivel) |
| R-018-31 | `integration/test_hud_notices.gd::test_r_018_31_loading_adds_no_notice` (Mundo con batería baja, nivel alto y recuerdos) |
| R-018-32 | `integration/test_hud_notices.gd::test_r_018_32_notices_not_saved_and_empty_at_start` |
| R-018-33 | `unit/test_debug_hud.gd::test_r_018_33_list_only_with_menu_open` y `::test_r_018_33_set_menu_open_toggles_data` (sustituyen a `test_r_007_22_data_closed_behind_menu_button` y `test_r_007_22_menu_button_toggles_data`, conservando que los datos estén dentro de `%Menu` y sin traducir), `::test_r_018_33_release_build_has_no_tools` (`apply_build(false)`), `integration/test_game_menu_flow.gd::test_r_018_33_debug_list_follows_menu`; M3 |
| R-018-34 | `unit/test_hud.gd::test_r_018_34_short_message_sources_unchanged` (inventario lleno, `use_refused`, generador, guardado: mensaje y lista vacía) |
| R-018-35 | `unit/test_hud.gd::test_r_018_35_new_keys_have_es_and_en`, `i18n-auditor` en la definición de hecho |
| R-018-36 | `unit/test_dropped_item_rules.gd::test_r_018_36_seconds_left`, `unit/test_dropped_item.gd::test_r_018_36_shows_time_left`, `integration/test_dropped_item_spawner.gd::test_r_018_36_countdown_each_check` |

### 5.1 Pasos manuales

- **M1** PC y APK de depuración, zona verde: se ven "•••", batería con número, nivel y barra, las tres piezas, el sonar,
  consumibles junto a atacar, interactuar y almacenamiento, sin solaparse; tocar cada uno no mueve ni hace atacar al robot
  y un toque en la esquina superior izquierda no saca el joystick.
- **M2** Sonar: tocarlo (y R en el PC) baja la batería, la onda recorre el círculo y marca enemigos en rojo y cajas y
  objetos caídos en amarillo, que se quedan quietos y se apagan; durante la espera otro toque no hace nada y se ve cuánto
  falta; en la base también funciona; tras morir o viajar está listo.
- **M3** Avisos: bajar del umbral de batería, romper una pieza y subir de nivel (con "Level up", con recuerdo y con hueco)
  suben el contador; abrir el menú los enseña y lo pone a 0; cargar la partida no añade ninguno; "Inventario lleno" sigue
  saliendo en pantalla. En el APK de depuración la lista de depuración sale con el menú; en un APK de *release* no sale.
- **M4** Rendimiento (R-018-22): APK en un Android real, zona verde con todos los enemigos, pulsando en cuanto acaba cada
  espera durante 2 minutos; FPS en el monitor del depurador remoto de Godot **(verificar** que se ve con el APK de
  depuración desplegado por USB). Objetivo PMV §3.2.
- **M5** Zona segura: Android con muesca o esquinas redondeadas, en apaisado a los dos lados: ningún control queda bajo la
  muesca.
- **M6** Un objeto caído enseña su cuenta atrás, que baja cada segundo.

Resultado (2026-11-28, usuario): **M1 a M6 correctos** en el PC y en el APK de Android. La cifra de FPS de M4 no se
anotó.

## 6. Check de constitución

| Principio | Cumple | Nota |
|---|---|---|
| P1 Spec primero | ✅ | Todo sale de la spec 018. La contradicción de R-018-01 y R-018-02 sobre el botón de almacenamiento se corrigió en la spec (§7). |
| P2 Una fuente de verdad | ✅ | Números en `sonar.tres` y `controls.tres` (BALANCE §11). Colores de durabilidad en una sola barra (D10). Consumibles por el camino de Q (D8). |
| P3 Lógica separada | ✅ | `SonarRules`, `NoticeLog`, `level_progress`, `count_consumables`, `seconds_left`, `get_core_slots_opened`, `SafeArea.fit_rect` puros; `SonarComponent` recibe todo por parámetro. |
| P4 Estado por jugador | ✅ | Espera del sonar en el robot (D5). La lista de avisos es estado de UI del HUD de cada jugador, no del juego, y no se guarda. |
| P5 Datos como recursos | ✅ | `SonarConfigData`. |
| P6 Señales | ✅ | Todo por señales locales del robot; sin llamadas entre sistemas sin relación; `%UniqueName`. Sin eventos nuevos del bus. |
| P7 Tipado | ✅ | `Array[SonarContact]`, `Array[NoticeEntry]`. |
| P8 Plataforma | ✅ | La zona segura y `OS.is_debug_build()` solo en la capa de UI; el juego lee `sonar_pulse` y `PlayerInput`. |
| P11 i18n | ✅ | Claves nuevas en ES y EN; botones con icono con nombre de accesibilidad traducido. La lista de depuración sigue sin traducir (no la ve el jugador). |
| P12 Presupuesto móvil | ✅ | Sin segundo render; una búsqueda de grupo por pulso; `_draw` solo animando; un `Label3D` por objeto caído; medido en Android (M4). |
| P13 Test primero | ✅ | Cada tarea de lógica escribe antes sus tests (tasks.md). |
| P14 Alcance | ⚠️ | `DurabilityBar` toca `EquipmentPanel` (lo pide R-018-08, sin cambiar su comportamiento). `get_camera_yaw` sale de `Robot._move` sin cambiarlo. Nada de la 4.2 (pausa, opciones) entra en el menú. |

## 7. Riesgos y alternativas descartadas

- **Botón de almacenamiento en la mitad izquierda (resuelto, 2026-11-28).** R-018-01 lo pone abajo en el centro (como
  hoy, x 820-1100) y R-018-02 solo admitía en la mitad del joystick los controles de arriba a la izquierda; lo encontró
  `architecture-guardian` como bloqueo. Decisión del usuario: R-018-02 añade el botón de almacenamiento a sus
  excepciones; se queda en el centro y, como para el toque, el joystick no aparece al pulsarlo. Descartado: moverlo a la
  derecha del centro (x ≥ 960). `test_r_018_02_only_top_left_in_joystick_half` admite esa excepción y
  `test_r_018_02_touch_on_status_panel_does_not_start_joystick` prueba también un toque sobre el botón.
- **Toques que paran un control y el joystick** (D18): hoy está probado con `push_input` y falta confirmarlo en el móvil
  (M3 del plan 012). Mitigación: test de integración y M1.
- **`DebugHud` en otra `CanvasLayer`** por encima del menú: un toque en sus botones no cierra el menú (lo para su panel); un
  toque fuera de los dos lo cierra. Si estorba en el móvil, se mueve a un lado.
- **Orden de los avisos de una subida**: los recuerdos llegan antes del `level_up` del `Hud` (D13) y el `Hud` añade los
  huecos antes del nivel, así que "Nivel up" queda siempre encima de sus recompensas. Depende del orden de conexión de
  `level_up` (`Robot` en `_ready`, `Hud` en `Main._ready`); lo fija `test_r_018_28_level_above_its_rewards`.
- **Marcas fijas respecto al origen del pulso** (D21): si el jugador anda durante el desvanecido, se desplazan respecto
  a su posición real. Es lo que piden R-018-04 y R-018-18; se mira en M2.
- **Argumentos traducidos al llegar** (D12): un cambio de idioma no retraduce los avisos ya listados (igual que
  `show_notice` hoy).
- **El barrido y el desvanecido** son de la UI y siguen con `World` congelado; la espera no (es del robot). Una muerte o
  un viaje la reinician y `cooldown_changed` repinta.
- **`hud.gd` crece.** Se reparte en `SonarView`, `PieceIndicator`, `DurabilityBar` y `NoticeLog`; el `Hud` solo cablea.
- **El sonar ve a través de paredes**: es lo pedido (marca lo que hay en el alcance).
- **Descartado**: un `SubViewport` con cámara cenital (pregunta 1, P12); seguir a las entidades entre pulsos (R-018-18);
  guardar la lista de avisos (R-018-32); el botón de consumibles con `disabled = true` (D9); una pantalla de depuración
  propia en `UIManager` (perdería el estado enlazado de `DebugHud`).
- **(verificar)** en T-018-01: `DisplayServer.get_display_safe_area()`, `Control.accessibility_name`, propiedades de
  `Label3D` (billboard, `no_depth_test`, `fixed_size`), que un control con `STOP` impide que el toque llegue a
  `_unhandled_input`, y el monitor de FPS del depurador remoto con un APK.
  **Resultado (T-018-01, 2026-11-28)**, con la referencia de clases del propio binario 4.7.2 (`--doctool`):
  - `DisplayServer.get_display_safe_area() -> Rect2i` existe (const). En Android es el área sin muesca en coordenadas de
    pantalla; en el PC devuelve el área útil de la pantalla (sin barra de tareas), por eso D20 no recorta cuando la
    ventana no ocupa toda la pantalla. D20 no cambia.
  - `Control.accessibility_name: String` existe (con `accessibility_live`, etc.): D19 lo usa, sin `tooltip_text`.
  - `Label3D.billboard` (`BaseMaterial3D.BillboardMode`), `no_depth_test`, `fixed_size`, `pixel_size`, `font_size` y
    `outline_size` existen. D22 no cambia.
  - Toques y `STOP`: el `Viewport` entrega un `InputEventScreenTouch` pulsado al `Control` que encuentra bajo el dedo
    (los `IGNORE` no cuentan) y lo marca como atendido, así que no llega a `_unhandled_input` del joystick. Se confirma
    con `push_input` en T-018-19 y con toque real en M1.
  - FPS de un APK: despliegue de un clic a Android con "Depurar → Desplegar con depuración remota" y la pestaña
    Depurador → Monitores → Time → FPS del editor. M4 no cambia.
