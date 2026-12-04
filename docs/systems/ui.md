# Interfaz (UI)

> Capa de pantallas emergentes (`UIManager`), HUD completo (batería, nivel, piezas, sonar, consumibles, atacar, avisos),
> menú de juego, controles táctiles y pantalla de transferencia tras la muerte. Presentación pura: lee señales y pide cambios, nunca es
> dueña del estado.
> Specs: [002](../../specs/002-iso-scene-player-movement/spec.md), [003](../../specs/003-battery/spec.md),
> [005](../../specs/005-inventory/spec.md), [007](../../specs/007-melee-combat/spec.md),
> [008](../../specs/008-death-recovery/spec.md), [009](../../specs/009-base-placement-charging/spec.md), [010](../../specs/010-save-profile-world/spec.md), [011](../../specs/011-crafting-repair/spec.md), [012](../../specs/012-wind-generator-chests/spec.md), [013](../../specs/013-loot-box-sites-container-ui/spec.md), [015](../../specs/015-pieces-slots-degradation/spec.md), [017](../../specs/017-memories-core-slots/spec.md), [018](../../specs/018-full-hud/spec.md), [019](../../specs/019-notice-priority/spec.md), [020](../../specs/020-menus-options/spec.md), [022](../../specs/022-inventory-screen-action-card/spec.md) ·
> Última actualización: spec 023 (`UiSounds`, `AttackButton` en el grupo `silent_buttons`); antes, spec 022 (la pantalla de inventario adopta la ficha fija); antes, spec 020 (`unhandled_back`, menú de juego como pausa, `OptionsScreen`, `ConfirmScreen`, barra y consejos de carga); antes, spec 019 (avisos con severidad y toasts); antes, spec 018 (HUD completo, menú de juego, lista de avisos); antes, spec 017 (pestaña Recuerdos del banco); antes, spec 015 (`UIManager.close`, `Kind.DROPPED`, panel de equipo, aviso "Pieza rota", barra naranja)

## Piezas

| Pieza | Tipo | Archivo | Responsabilidad |
|---|---|---|---|
| `UIManager` | Escena/`Control` (nodo bajo `UI`, **no** autoload) | `game/scenes/ui/ui_manager.gd` | Pila de pantallas por id; `pause`, atrás de Android y un toque fuera del panel van a la de arriba (`handle_back`) o la cierran; `is_open(id)`; `open()` devuelve la pantalla (spec 012); `close(pantalla)` cierra una pantalla esté donde esté de la pila (spec 015); `unhandled_back` se emite si `pause` o atrás de Android llegan sin pantalla abierta (spec 020, [pause_menu.md](pause_menu.md)) |
| `UIScreen` | Clase base | `game/scenes/ui/ui_screen.gd` | `setup(context)`, `close_requested`, `handle_back() -> bool`, `on_closed()` y, de la spec 012, `closed`, `back_requested` y `closes_on_outside_tap` |
| `UIScreenCatalog` | Recurso | `game/scripts/data/ui_screen_catalog.gd` | Diccionario id → `PackedScene` |
| `screens.tres` | `.tres` | `game/resources/ui/screens.tres` | Registra `inventory`, `container` (antes `loot`), `bench`, `placement`, `notice`, `game_menu` y `options` (spec 020); el menú principal tiene su propio catálogo, `menu_screens.tres` ([main_menu.md](main_menu.md)) |
| `Hud` | Escena | `game/scenes/ui/hud.gd` | Presentación pura enlazada con `bind(robot)`: batería (naranja si `is_low()`), nivel y progreso, un `PieceIndicator` por ranura, sonar, botones Interact, almacenamiento, atacar, consumibles, "•••" y "Editar base" (solo con la base cargada y sin otra pantalla encima, salvo la de colocación), `show_notice` (única entrada de avisos, spec 019), `clear_toasts()`, borde rojo y la lista de avisos (`get_notice_log()`) |
| `SafeArea` | `Control` | `game/scenes/ui/safe_area.gd` | Hijo de `Hud` y padre de todos sus controles menos `DamageFlash`; se ajusta a la zona segura con `fit_rect` (puro); ignora el toque |
| `PieceIndicator` | `VBoxContainer` | `game/scenes/ui/piece_indicator.gd`, `.tscn` | Icono de la pieza y su `DurabilityBar`; sin pieza, contorno de la ranura atenuado y sin barra |
| `DurabilityBar` | `ProgressBar` | `game/scenes/ui/durability_bar.gd`, `.tscn` | Única copia de la regla de colores por franja de durabilidad (`show_durability`, `get_band`); la usan `EquipmentPanel` y `PieceIndicator` |
| `SonarView` | `Control` | `game/scenes/ui/sonar_view.gd` | Dibujo y toque del sonar; ver [sonar.md](sonar.md) |
| `NoticeLog` | `RefCounted` | `game/scripts/systems/notice_log.gd` | Lista de avisos de la sesión, más nuevo primero, con contador de no leídos, `set_reading` e `is_reading` (spec 019); `NoticeEntry` (`key`, `args`, `read`) es una entrada; no se guarda |
| `NoticeCatalogData` | Recurso | `game/scripts/data/notice_catalog_data.gd` | Enum `Severity` (`FEEDBACK`, `INFO`, `SUCCESS`, `WARNING`) y clave de traducción → severidad (`get_severity`); clave sin fila: `push_error` y `FEEDBACK` |
| `notices.tres` | `.tres` | `game/resources/ui/notices.tres` | La severidad de cada clave que emite el juego |
| `NoticeRules` | Clase pura | `game/scripts/systems/notice_rules.gd` | `goes_to_list(severidad)` y `shows_toast(severidad, lista_en_pantalla)`: qué hace cada severidad |
| `ToastQueue` | `RefCounted` | `game/scripts/systems/toast_queue.gd` | Toasts visibles y en espera, prioridad de `WARNING`, fusión de repetidos y caducidad; el tiempo entra por `advance` |
| `ToastEntry` | `RefCounted` | `game/scripts/data/toast_entry.gd` | Un toast: clave, argumentos, severidad, repeticiones y tiempo |
| `ToastStack` | `VBoxContainer` | `game/scenes/ui/toast_stack.gd`, `.tscn` | Dueño de la `ToastQueue`; crea `max_visible` `ToastView` una vez y las repinta; solo procesa con toasts |
| `ToastView` | `PanelContainer` | `game/scenes/ui/toast_view.gd`, `.tscn` | Un toast: acento, icono con nombre de accesibilidad, texto y "×N"; se retraduce al cambiar el idioma |
| `ToastConfigData`, `ToastStyleData` | Recursos | `game/scripts/data/toast_config_data.gd`, `toast_style_data.gd` | Visibles, ancho, separación y letra; duración, icono, nombre de accesibilidad y acento por severidad |
| `toasts.tres`, `alert_fill.tres` | `.tres` | `game/resources/ui/` | Valores de UI de los toasts; el naranja de alerta que comparten la barra de batería y el acento `WARNING` |
| `GameMenuScreen` | `UIScreen` | `game/scenes/ui/game_menu_screen.gd`, `.tscn` | Menú de juego (`SCREEN_ID = &"game_menu"`): fondo oscuro, Continuar, Guardar, Opciones y Salir al menú sobre la lista de avisos; se cierra tocando fuera ([pause_menu.md](pause_menu.md)) |
| `GameMenuFlow` | `Node` (hijo de `Main`) | `game/scenes/ui/game_menu_flow.gd` | `bind(hud, debug_hud, settings)`: abre o cierra el menú con `Hud.menu_pressed` o `open_menu()`, avisa a `DebugHud.set_menu_open` (también la apaga mientras Opciones está encima, porque la capa 10 la taparía) y emite `menu_open_changed`, `save_requested`, `exit_to_menu_requested` |
| `OptionsScreen`, `ConfirmScreen` | `UIScreen` | `game/scenes/ui/options_screen.gd`, `confirm_screen.gd` | Opciones ([device_settings.md](device_settings.md)) y pregunta Sí/No ([main_menu.md](main_menu.md)) |
| `LoadingScreen` | `Control` | `game/scenes/ui/loading_screen.gd` | Cubre el juego durante un viaje, con barra y consejo; fuera de `UIManager` ([travel.md](travel.md), [loading_screen.md](loading_screen.md)) |
| `BenchScreen`, `PlacementScreen` | Pantallas | [crafting.md](crafting.md), [base.md](base.md) | Banco con pestañas Construir, Crear y Reparar (sustituye a `BuildScreen`) y modo colocar/editar |
| `AttackButton` | `Button` | `game/scenes/ui/attack_button.gd` | Botón grande de mantener, abajo a la derecha, visible en PC y móvil; emite `held_changed` |
| `DamageFlash` | `TextureRect` | `game/scenes/ui/damage_flash.gd` | Borde rojo radial que se desvanece; `flash(duration_s)` |
| `DebugHud` | Escena (`CanvasLayer`, capa 10) | `game/scenes/ui/debug_hud.gd` | XP, nivel, "Level up" (`add_xp`), semilla y "New world"; sin botón propio desde la spec 018: `set_menu_open(open)` enseña su lista mientras el menú de juego está abierto. `%FpsLabel` va fuera de la lista, arriba junto al sonar, y se ve siempre en depuración, también en pausa, porque el menú pausa y no dejaba medir jugando ([spec 020](../../specs/020-menus-options/spec.md), R-020-48). `apply_build(is_debug)` lo deja todo oculto e inerte en *release* |
| `NoticeScreen` | `UIScreen` | `game/scenes/ui/notice_screen.gd`, `.tscn` | Aviso a pantalla completa que ni Escape ni atrás cierran; lo abre `SaveFlow` con `MSG_SAVE_NEWER_VERSION` ([save.md](save.md)) |
| `TransferScreen` | `Control` | `game/scenes/ui/transfer_screen.gd` | "Transferencia de Consciencia" entre la muerte y la reaparición (spec 008) |
| `QuantitySelector` | `HBoxContainer` | `game/scenes/ui/quantity_selector.gd` | − / + y deslizador de 1 a la cantidad de una pila; emite `value_changed`; `set_editable(bool)` lo desactiva sin ocultarlo (spec 013) |
| `TouchControls` + `FloatingJoystick` | Escena | `game/scenes/ui/touch_controls.gd`, `floating_joystick.gd` | Joystick flotante, solo con pantalla táctil |
| `InventoryScreen` | `UIScreen` | `game/scenes/ui/inventory_screen.gd`, `.tscn` | Inventario del jugador (spec 022): `%Header` con ocupación, `EquipmentPanel` y ficha fija `%ActionCard` (`%SelectedIcon`, `%SelectedLabel`, `%SelectedDurability`, `%QuantitySelector`, `%Hint`, `%PrimaryButton`, `%PlaceButton`, `%ThrowButton`, `%Notice`); modos `BROWSING` / `PLACING`; [inventory.md](inventory.md) |
| `EquipmentPanel` | `PanelContainer` | `game/scenes/ui/equipment_panel.gd`, `.tscn` | Panel de equipo y stats dentro de `InventoryScreen` ([equipment.md](equipment.md)) |
| `ContainerScreen` | `UIScreen` | `game/scenes/ui/container_screen.gd`, `.tscn` | Cofre o caja abierta junto al inventario, cada rejilla con cabecera y ocupación, y una ficha fija `%ActionCard` (selección, selector de cantidad, `%MoveButton`, `%PlaceButton`, `%TakeAllButton`, `%Notice`); modos `BROWSING` / `PLACING` (spec 013) |

## Cómo funciona

Orden de hijos de `UI` en `main.tscn`: `UIManager`, `Hud`, `TouchControls`, `DebugHud`, `TransferScreen` y
`LoadingScreen` (ver el archivo para el orden exacto). Lo que va después se dibuja encima.
Como el HUD va encima de las pantallas, el panel de una pantalla debe dejar libre el botón de almacenamiento (abajo en
el centro), que sirve para cerrarla; `test_main_scene.gd` lo mide con el inventario en 1920×1080.

1. **Abrir.** `main.gd` llama a `ui_manager.open(id, context)`. El manager busca la escena en el catálogo, la
   instancia, la añade como hijo, la apila, conecta su `close_requested` y llama a `setup(context)`. Id
   desconocido o ya abierto: `push_error` y nada cambia.
2. **Contexto.** Es un `Dictionary` con claves constantes de cada pantalla (`CONTEXT_CONTAINER`,
   `CONTEXT_INVENTORY`, `CONTEXT_KIND`). La pantalla convierte con `as` y avisa si falta algo; nunca busca datos en el árbol.
3. **Cerrar.** `close_top()` (el botón de almacenamiento), `close_all()` (muerte y viaje) y, con `pause` o atrás de
   Android, `_back()` (spec 009): primero pregunta a la pantalla de arriba `handle_back()`; si devuelve `true` se
   queda abierta (la gestionó ella), si no se cierra. `_remove_at` saca la pantalla de la pila al instante, para que
   `is_modal_open()` sea correcto, llama a `on_closed()` (limpieza por **cualquier** camino de cierre, antes del
   `queue_free`) y la libera con `queue_free()` porque el cierre puede llegar en mitad de una señal de la propia pantalla.
4. **Bloqueo de entrada.** `modal_state_changed(is_open)` se emite solo al pasar de ninguna pantalla a alguna y
   al revés. `main.gd` lo conecta a `PlayerInput.set_input_blocked(bloqueado, REASON_SCREEN)` (sin dirección, carrera
   ni interactuar; ver [movement.md](movement.md)). `Robot.request_interact()` también se ignora. El árbol **no se
   pausa**: la batería sigue gastando y los enemigos actúan ([enemies.md](enemies.md)).
5. **HUD.** `Hud.bind(robot)` conecta `battery_changed`, `target_changed` del interactor, `overflowed` del
   inventario y `blocked_changed` de `PlayerInput` (el botón Interact se oculta con cualquier motivo de bloqueo:
   pantalla, muerte o viaje; `set_modal_open` ya no existe), y pinta el estado inicial con los mismos manejadores.
   `show_notice(clave, args)` es la **única** entrada de avisos (spec 019, ver paso 18); la usan el inventario lleno, `use_refused`,
   el generador, `SaveManager.save_notice` (conectado por `SaveFlow`), `MSG_GAME_SAVED` (con la razón de la estación de
   carga y, desde la spec 020, la de "Guardar", [save.md](save.md)) y los hechos del robot.
   Emite `interact_pressed`, `storage_pressed` (botón o acción `open_storage`) y `edit_base_pressed`; `main.gd` y
   `BuildFlow` las enrutan. `set_edit_base_available` muestra el botón; `BuildFlow` lo pide solo con la base cargada y sin otra pantalla
   abierta que no sea la de colocación (R-022-22). No lee estado en
   `_process`.
6. **Almacenamiento.** `main.gd`: batería agotada o viaje en curso, nada; pantalla abierta, `close_top()` (con la
   colocación abierta, esto la cancela sin gastar nada; con el modo colocar del inventario, cierra la pantalla
   entera); si no, abre `inventory` con el inventario y el robot como `CONTEXT_THROWER`.
7. **Atacar** (007). `AttackButton` solo usa `button_down`/`button_up` (responde a cualquier dedo, así se golpea
   con un pulgar mientras el otro mueve el joystick) y emite `held_changed`; si se oculta pulsado, emite
   `held_changed(false)`. El `Hud` lo reemite como `attack_held_changed` y `main.gd` lo conecta a
   `PlayerInput.set_attack_button_held` ([movement.md](movement.md)). El botón se queda visible con una pantalla
   abierta: el bloqueo lo hace `PlayerInput`. "Interactuar" queda por encima. Un clic en otro botón del HUD no es un
   golpe porque el ataque no se lee del estado de la acción ([combat.md](combat.md)).
8. **Borde rojo** (007). `CombatFeedback` llama a `Hud.flash_damage(duración)` cuando el robot emite
   `hit_received`; `DamageFlash` solo procesa mientras se ve, así `Hud` sigue sin `_process`.
9. **Transferencia** (008). Al morir el robot local, `main.gd` hace `close_all()`, bloquea la entrada, suelta el
   joystick (`FloatingJoystick.cancel()`) y el botón de atacar, y llama a `TransferScreen.play()`; congela `World`.
   `TransferScreen` es un `Control` a pantalla completa con `mouse_filter` de parar (traga los toques), **fuera** de
   `UIManager`, así que Escape y atrás no la cierran, y no tiene botón: avanza con `advance(delta)` desde su
   `_process` y emite `finished` al cumplir `DeathConfigData.transfer_duration_s`, y `main.gd` reaparece al robot.
   Qué pasa en el mundo está en [death.md](death.md). No hay game over ni recarga de escena: `GameOverScreen` se
   borró en la spec 008.
10. **Inventario** (008, 012, 015, 022). `InventoryScreen` (ver [inventory.md](inventory.md)) usa la misma ficha fija que el
    contenedor. Tocar solo selecciona (una ranura del inventario o del equipo, nunca las dos). `%PrimaryButton` nombra la
    acción ("Usar", "Equipar", "Quitar") y solo pide al robot (`request_use_consumable`, `equip`, `unequip`); "Tirar" llama
    a `Robot.request_throw(ranura, cantidad)`; la pantalla nunca cambia el inventario ni el equipo. `QuantitySelector.set_maximum(n)`
    fija el rango 1..n y empieza en n sin emitir. Sin selección, con una ranura de equipo o sin `CONTEXT_THROWER` los
    botones se desactivan, nunca se ocultan.
    - `_refresh_card()` pinta todo; `inventory_changed`, `equipment_changed` y `durability_changed` (los golpes llegan con la
      pantalla abierta, no hay pausa) la refrescan y limpian la selección y el modo si lo elegido desapareció.
    - `PLACING` ("Colocar…" / "Cancelar"): `move_to_slot` dentro del mismo inventario; `handle_back()` sale del modo y
      devuelve `true`; el panel de equipo ignora toques. Equipar, quitar y colocar limpian la selección; usar y tirar la
      dejan en lo que queda. Un rechazo sale en `%Notice`; un uso rechazado, solo por `use_refused`.
11. **Carga y colocación** (009). `LoadingScreen` es como `TransferScreen`: fuera de `UIManager`, traga los toques y
    no tiene mínimo de duración. `PlacementScreen` recibe los clics del suelo en `_gui_input` (un toque llega como
    clic de ratón emulado) y usa `handle_back`/`on_closed` ([base.md](base.md)).
12. **Contenedor** (012, 013, 015). `ContainerScreen` solo pide. Lo abren `Main` (`Kind.LOOT_BOX`), `StructureUseFlow`
    (`Kind.CHEST`, [wind_generator_chests.md](wind_generator_chests.md)) y `DroppedItemFlow` (`Kind.DROPPED`, título
    `DROPPED_TITLE`, cabecera `CONTAINER_HEADER_DROPPED`, botón "Dejar aquí"; [death.md](death.md)). `DROPPED` va al final
    del enum porque los textos se indexan por valor. `CONTEXT_KIND` elige por tabla el título, la
    cabecera y el texto de "guardar". Un `Kind` que falta o no es válido es `push_error` y no se muestra nada.
    - Cabeceras: cada rejilla lleva su nombre y `usadas/total` (`InventoryRules.count_used_slots`), repintadas con
      `inventory_changed` de ambos inventarios.
    - Ficha fija `%ActionCard` bajo las dos rejillas, siempre visible; `_refresh_card()` es el único método que la
      pinta, a partir del modo y la selección. Sin selección: pista "toca una pila", selector y botones desactivados
      (nunca ocultos, `QuantitySelector.set_editable`).
    - `BROWSING`: tocar solo selecciona (sin mover): una pila, la seleccionada la quita, otra cambia la selección;
      las celdas vacías no se pulsan. `%MoveButton` nombra el destino y llama a `origen.transfer_to`; "Coger todo"
      usa `take_from` y está desactivado con el contenedor vacío.
    - `PLACING` (botón "Colocar…", que pasa a "Cancelar"): marca las celdas de ambas rejillas
      (`InventoryGrid.set_targets_marked`, `InventorySlotView.set_target_marked`), tocar una celda llama a
      `origen.move_to_slot` y la de origen cancela; el selector, "Pasar" y "Coger todo" quedan desactivados.
    - `handle_back()` sale de `PLACING` conservando la selección y devuelve `true`; fuera del modo devuelve `false` y
      `UIManager` cierra (el toque fuera del panel llega por el mismo camino).
    - Una negativa (`ERR_SLOT_FULL`, `ERR_PARTIAL_SWAP`, `ERR_NO_ROOM`) sale en `%Notice`, dentro de la ficha, y
      mantiene selección y modo. "Coger todo" sin que quepa nada muestra `MSG_INVENTORY_FULL` ahí. Un movimiento
      hecho quita la selección y resalta las ranuras del destino que cambiaron
      (`InventorySlotView.flash_highlight(ControlConfigData.move_highlight_s)`, [BALANCE §11](../../BALANCE.md)); si la
      pila elegida desaparece por otro camino, se limpia selección y modo. No se cierra aunque quede vacío.
13. **Cerrar tocando fuera** (012). Con `closes_on_outside_tap` (banco, inventario y contenedor; no colocación ni aviso),
    el `_gui_input` de `UIScreen` solo recibe lo que ningún hijo para: el `Panel` (único por pantalla, `mouse_filter` de
    parar) lo traga y el fondo y el centrado lo dejan pasar. Atiende solo `InputEventMouseButton` izquierdo pulsado (en
    Android el toque llega como ratón emulado, así no cierra dos veces), hace `accept_event()` y emite `back_requested`;
    `UIManager` lo trata como atrás solo si esa pantalla es la de arriba. El evento aceptado no llega a `_unhandled_input`:
    ni ataque, ni joystick, ni interacción.
14. **Cerrado y guardado de cofres** (012). `_remove_at` emite `UIScreen.closed` tras `on_closed()`, por cualquier camino
    (`close_all` incluido); `StructureUseFlow` lo usa para saber cuándo se cerró la pantalla de un cofre, y
    `DroppedItemFlow` la de un objeto caído. `UIManager.close(pantalla)` (spec 015) es el `_close` interno hecho público:
    el flujo cierra la pantalla de un objeto caído que caduca; una pantalla que no está abierta no hace nada.
16. **Equipo** (015). `InventoryScreen` enseña el `EquipmentPanel` junto a la rejilla, dentro de su panel único (un toque
    entre ambos no cuenta como "fuera"). Solo pide `Robot.equip` / `unequip`; ver [equipment.md](equipment.md).
17. **HUD completo** (018). `hud.tscn` cuelga todo de `%SafeArea`. Arriba a la izquierda "•••" con su contador, `%StatusPanel`
    (batería, nivel y barra, tres `PieceIndicator`; el panel para el toque, sus hijos son decoración) y "Editar base"; arriba
    al centro la `ToastStack`; arriba a la derecha el sonar; abajo a la derecha Interactuar, atacar y consumibles; abajo
    al centro el almacenamiento. Los controles solo con icono llevan `accessibility_name` desde `ACCESSIBILITY_KEYS`.
    - **Piezas.** `bind` pinta `equipment_changed` y `durability_changed` en los indicadores (el mismo manejador para el
      estado inicial).
    - **Nivel.** `_show_level` pinta `HUD_LEVEL` y `ChassisLevelSystem.level_progress(xp, nivel, tabla)` con `level_changed`
      y `xp_changed` ([chassis_level.md](chassis_level.md)).
    - **Consumibles.** `ConsumableRules.count_consumables` en cada `inventory_changed`; con 0 el botón se atenúa con
      `modulate` pero no se desactiva, así la pulsación llega y sale la negativa. `consumable_pressed` llama a
      `PlayerInput.press_use_consumable` (mismo camino que Q, [movement.md](movement.md)).
    - **Sonar.** `sonar_pressed` llama a `PlayerInput.press_sonar_pulse`; el HUD pinta `pulsed` y `cooldown_changed` ([sonar.md](sonar.md)).
18. **Avisos, toasts y menú de juego** (018, 019). Un solo canal. `Hud.show_notice(clave, args)`:
    1. `notice_catalog.get_severity(clave)` da la severidad (de `notices.tres`).
    2. `NoticeRules.goes_to_list` decide si entra en `NoticeLog`: `INFO`, `SUCCESS` y `WARNING` sí, `FEEDBACK` nunca.
    3. `NoticeRules.shows_toast(severidad, NoticeLog.is_reading())` decide el toast: `FEEDBACK` siempre; `SUCCESS` y `WARNING`
       salvo con el menú abierto (R-019-09); `INFO` nunca (no tiene estilo en `toasts.tres`).
    4. `ToastStack.show_toast` busca el `ToastStyleData` y empuja a la `ToastQueue`.

    Los hechos del robot enlazado (`battery_low`, `piece_broken` con el nombre ya traducido, `level_up`, `engram_learned`)
    llaman a `show_notice`; en `level_up` primero un aviso por hueco de Core abierto
    (`ChassisLevelData.get_core_slots_opened(anterior, nuevo)`) y después el del nivel. Ningún hecho se emite al cargar, así
    que cargar no da toasts ni avisos (R-019-10).
    - **Reglas de `ToastQueue`.** Hasta `max_visible` a la vez, apilados en orden de llegada. Misma clave y mismos argumentos
      que uno visible: `count += 1` y su tiempo vuelve a empezar; que uno en espera: suma sin tiempo y sale ya con su "×N".
      Sin sitio, espera; un `WARNING` se pone detrás del último `WARNING` en espera y delante del resto. Al caducar un
      visible, el primero en espera entra con su duración entera. La lista recibe una entrada por aviso aunque el toast se funda.
    - **`ToastStack`** va en `%SafeArea` donde estaba el mensaje corto. Todo el árbol de toasts tiene `mouse_filter`
      de ignorar: un toque llega al joystick y nunca es un ataque (R-019-08).
    - **Muerte y viaje.** `Main` llama a `Hud.clear_toasts()` en `_on_player_died` (solo el jugador local) y en
      `_on_travel_started` **solo si ya hay una zona cargada**: la colocación inicial no es un viaje y así no se pierden los
      avisos de partida dañada que `SaveManager` emite al cargar (interpretación de R-019-11, [plan 019 D12](../../specs/019-notice-priority/plan.md)). La lista no se toca.
    - **Menú.** `GameMenuFlow` abre `GameMenuScreen` con `CONTEXT_NOTICES`; `setup` pone `set_reading(true)` y
      `mark_all_read()`, y `on_closed` lo deshace. Un segundo toque en "•••" cierra el menú. Cualquier cierre llega a
      `GameMenuFlow._on_menu_closed`, que apaga la lista de `DebugHud`. Los toasts que ya se veían al abrir siguen hasta caducar.
19. **Cuenta atrás de lo caído** (018). La pinta `DroppedItem`, no la UI; ver [death.md](death.md).
15. **Táctil.** `TouchControls` es el único sitio que pregunta por la pantalla táctil (o `force_touch_debug`);
   oculta la capa y desactiva el joystick si no hay. Las pantallas son un fondo oscuro a pantalla completa que
   consume los toques, así que el joystick no aparece mientras hay una abierta.

## Datos

`screens.tres` no es balance. Tamaños de celda, márgenes, radio del joystick, la posición y tamaño de
cada control del HUD, `SonarView.sweep_s`, los colores y `mark_radius` del sonar, `empty_consumables_tint` y `row_font_size` son
maquetación o tiempo de UI, no de [BALANCE.md](../../BALANCE.md). El tamaño de la lista de avisos es `ControlConfigData.max_notices` ([BALANCE §11](../../BALANCE.md)); el `Hud` lo recibe por `@export control_config`.

Los toasts no son balance: sus valores están en `toasts.tres` (`ToastConfigData`) y se ajustan en la prueba manual M2 del
[plan 019 §6](../../specs/019-notice-priority/plan.md). Valores actuales:

| Campo | Valor |
|---|---|
| `max_visible`, `width`, `separation`, `font_size` | 3, 960, 12, 40 |
| `FEEDBACK` | 1,5 s, icono `notice_feedback.svg`, acento gris azulado |
| `SUCCESS` | 2,5 s, icono `notice_success.svg`, acento verde |
| `WARNING` | 4 s, icono `notice_warning.svg`, acento de `alert_fill.tres`, el mismo recurso que la barra de batería baja |

`INFO` no tiene estilo. Cada clave y su severidad: `notices.tres`. El aspecto fijo del toast (fondo, radio, icono de 48×48)
es de `toast_view.tscn`. Los valores del joystick están en
`ControlConfigData` (ver [movement.md](movement.md)).

## Decisiones

| Decisión | Por qué | Fuente |
|---|---|---|
| `UIManager` es un nodo bajo `UI`, no un autoload | La lista de autoloads está cerrada | [plan 005 §1](../../specs/005-inventory/plan.md), [architecture §9.5](../../specs/architecture.md) |
| Pantallas instanciadas al abrir y liberadas al cerrar | Sigue `open(screen_id, context)` de architecture §9.5 y no mantiene pantallas invisibles | plan 005 §7, Constitución P12 |
| Sin pausa del árbol | La batería sigue gastando con una pantalla abierta | R-005-27 |
| El robot no conoce a `UIManager`: `main.gd` conecta la señal | Señales entre sistemas no relacionados | plan 005 §6 (P6) |
| `UIScreen.close_requested` | La pantalla de caja se cierra sola sin conocer al manager | plan 005 §1 |
| `UIManager` va antes que `Hud` en `UI` | El HUD queda por encima de las pantallas; desvía architecture §6 | plan 005 §6 |
| `close_all()` y `UIScreen` añadidos a architecture §9.5 | Los usan el game over y las pantallas | plan 005 §6 (P14) |
| Atrás de Android sin pantalla abierta no cierra el juego | Consecuencia de R-005-28 | R-005-33 |
| Sin pantalla abierta, `pause` y atrás salen por `unhandled_back` | Un solo dueño de "atrás"; sustituye la intención de `test_r_005_28_nothing_open_does_not_consume_pause` | R-020-07, R-020-27, [plan 020 D14](../../specs/020-menus-options/plan.md) |
| Con la lista del menú de juego el HUD sigue sobre el fondo oscuro | El fondo tapa el mundo 3D, no el HUD | [plan 020 D9](../../specs/020-menus-options/plan.md) |
| Solo el robot local abre pantallas | En co-op otro robot no abre pantallas en este cliente | plan 005 §1, architecture §9.5 |
| `TransferScreen` fuera de `UIManager` | Escape y atrás la cerrarían | [plan 008 §1](../../specs/008-death-recovery/plan.md) "Alternativas descartadas" |
| `GameOverScreen` eliminada y la escena ya no se recarga al morir | Lo pide R-008-33 (sustituye a R-003-12) | R-008-33 |
| Botón de atacar visible siempre, también con una pantalla abierta | R-007-16 no pide ocultarlo; puede tapar algún botón abajo a la derecha de una pantalla | R-007-16, [plan 007 §7](../../specs/007-melee-combat/plan.md) |
| `AttackButton` sin seguir su propio toque | En 4.7.2 `BaseButton` ya responde a cualquier dedo | plan 007 §5.1 punto 2 |
| La pantalla de inventario solo pide tirar | El cambio lo hacen los componentes dueños del estado | R-008-42 |
| Bloqueo de entrada por motivos (`screen`, `death`, `travel`) | Con tres dueños ya podían pisarse; el plan 008 lo dejó previsto | [plan 009 §1](../../specs/009-base-placement-charging/plan.md) "Bloqueo de entrada con motivos", plan 008 §7 |
| `UIScreen.handle_back()` y `on_closed()` | Escape y atrás deben cancelar por pasos (mover → editar) y la limpieza debe correr cierre quien cierre | R-009-56, [plan 009 §1](../../specs/009-base-placement-charging/plan.md) |
| `LoadingScreen` fuera de `UIManager` | Escape y atrás no deben cerrarla | plan 009 §3 |
| La colocación es una pantalla de `UIManager` | Reutiliza bloqueo sin pausa, cierre al morir y Escape/atrás | plan 009 §1 |
| Texto solo por claves de traducción | i18n obligatoria | R-005-30, Constitución P11 |
| `UIManager.open()` devuelve la pantalla y `UIScreen` gana `closed` | El flujo que abre un cofre sabe cuándo se cierra sin que la pantalla conozca el bus | [plan 012 D15](../../specs/012-wind-generator-chests/plan.md) |
| Tocar fuera es "atrás", opción por pantalla, un solo tipo de evento | Mismo camino que Escape, también en PC, y el toque no llega al juego | R-012-46, R-012-47, plan 012 D16 |
| Colocación y aviso no se cierran tocando fuera | La colocación usa esos toques para elegir celda; el aviso es bloqueante | R-012-48 |
| `ContainerScreen` sustituye a `LootScreen` | Una caja abierta es un contenedor | R-012-37, plan 012 D13 |
| `Hud.show_notice` con argumentos (`tr(clave) % args`) | El aviso del generador lleva el tiempo que falta | plan 012 D18 |
| Tocar solo selecciona; mover es siempre un botón con destino; "Colocar…" es un modo explícito | El mismo toque hacía tres cosas y movía sin querer | R-013-14..16, [spec 013 pregunta 5](../../specs/013-loot-box-sites-container-ui/spec.md) |
| Ficha de acción fija pintada por un solo método | Nada aparece ni desaparece por caminos distintos | R-013-13, [plan 013 D9, D16](../../specs/013-loot-box-sites-container-ui/plan.md) |
| `CONTEXT_KIND` (enum) en vez de `CONTEXT_TITLE` | Tres textos por tipo de contenedor sin combinaciones incoherentes | [plan 013 D8](../../specs/013-loot-box-sites-container-ui/plan.md) |
| Duración del resaltado en `ControlConfigData.move_highlight_s` | El número es de BALANCE §11 | R-013-19, [plan 013 D15](../../specs/013-loot-box-sites-container-ui/plan.md) |
| La pantalla de inventario (Tab) adopta la ficha fija | Cumple lo que la spec 013 dejó para la Fase 4: dos pantallas, una forma de manejarlas | [spec 013 pregunta 8](../../specs/013-loot-box-sites-container-ui/spec.md), R-022-03 |
| Un botón principal que nombra la acción, más "Colocar…" y "Tirar" fijos | Cuatro botones fijos dejaban dos casi siempre desactivados | [spec 022 pregunta 2](../../specs/022-inventory-screen-action-card/spec.md), R-022-10 |
| Cabecera con ocupación en lugar del título "Inventario" | El título diría dos veces lo mismo | [spec 022 pregunta 1](../../specs/022-inventory-screen-action-card/spec.md), R-022-01 |
| Un "Usar" rechazado no se repite en la ficha | Ya sale como toast por `use_refused`: un solo camino | [spec 022 pregunta 4](../../specs/022-inventory-screen-action-card/spec.md), R-022-17 |
| `UIManager.close(pantalla)` público | Nadie emite señales de otro nodo: el flujo pide el cierre | [plan 015 D13](../../specs/015-pieces-slots-degradation/plan.md) |
| Panel de equipo dentro de la pantalla de inventario, sin pantalla propia | Se equipa en cualquier sitio, con los stats junto a la rejilla | R-015-35, [plan 015 D17](../../specs/015-pieces-slots-degradation/plan.md) |
| Los hechos van a una lista de avisos y el mensaje corto queda para respuestas | Sustituida por la spec 019: un solo canal con severidad | [plan 018 D13, D14](../../specs/018-full-hud/plan.md), plan 019 D1 |
| Un solo canal `show_notice`; la severidad en `notices.tres`, no junto a quien avisa | Cada emisor con su severidad duplicaría la tabla | R-019-02, [plan 019 §1, D1](../../specs/019-notice-priority/plan.md) |
| La tabla de severidades en `NoticeRules` (código) y el enum en la capa de datos | La tabla es la regla, no un valor ajustable; los recursos no dependen de los sistemas | [plan 019 D2](../../specs/019-notice-priority/plan.md) |
| Clave sin fila: `push_error` y `FEEDBACK` | Se ve, no ensucia la lista y el error delata la fila que falta | [plan 019 D3](../../specs/019-notice-priority/plan.md) |
| Repetido se funde también con uno en espera | Evita una ristra de toasts iguales | R-019-07, [spec 019 pregunta 7](../../specs/019-notice-priority/spec.md) |
| `ToastQueue` pura con `advance`, `ToastView` reutilizadas, sin `Timer` por toast | Se prueba sin esperar y sin instanciar nodos por aviso | [plan 019 D4, D5, §8](../../specs/019-notice-priority/plan.md) |
| `WARNING` comparte `alert_fill.tres` con la barra de batería | Un solo color de alerta | R-019-05, [plan 019 D8](../../specs/019-notice-priority/plan.md) |
| El menú lo sabe `NoticeLog.is_reading()`, no `GameMenuFlow` | El `Hud` no conoce el flujo; la lista ya guardaba el estado | R-019-09, [plan 019 D10](../../specs/019-notice-priority/plan.md) |
| Toasts sin filtro de toques | El toque llega a lo de debajo y no casa con `attack` | R-019-08, [plan 019 D13](../../specs/019-notice-priority/plan.md) |
| `NoticeLog` en memoria, creado por el `Hud`, sin guardar | Los avisos son de la sesión | [plan 018 D12](../../specs/018-full-hud/plan.md) |
| `DurabilityBar` común, sacada del `EquipmentPanel` | La regla de colores no se copia | [plan 018 D10](../../specs/018-full-hud/plan.md) |
| Botón de consumibles atenuado, no `disabled` | Un botón desactivado no emite `pressed` y hace falta la negativa | [plan 018 D9](../../specs/018-full-hud/plan.md) |
| `SafeArea` ignora el toque y calcula con una función pura | Si parara toques no llegarían al joystick; el recorte se prueba sin dispositivo | [plan 018 D20](../../specs/018-full-hud/plan.md) |
| `GameMenuFlow` aparte de `main.gd` | Patrón de flujos de las specs 012 y 015 | [plan 018 D16](../../specs/018-full-hud/plan.md) |
| `DebugHud` oculto e inerte en *release*, sin liberarse | `Main` y `SaveFlow` tienen referencias a él | [plan 018 D23](../../specs/018-full-hud/plan.md) |
| Iconos propios en SVG | Sin descargas ni dependencias | [plan 018 D19](../../specs/018-full-hud/plan.md) |

## Relación con otros sistemas

- Usa: [sonar.md](sonar.md) (`SonarComponent`), [chassis_level.md](chassis_level.md) (`level_progress`), [equipment.md](equipment.md) (`piece_broken`, panel de equipo), [battery.md](battery.md) (`battery_changed`, `is_low`, `battery_depleted`), [interaction.md](interaction.md)
  (`target_changed`, botón Interact), [inventory.md](inventory.md) (`overflowed`, pantallas),
  [movement.md](movement.md) (`PlayerInput`, joystick).
- Lo usa: [combat.md](combat.md) (`CombatFeedback` llama a `flash_damage`), [death.md](death.md) (transferencia),
  [loot.md](loot.md) (la caja abre `container`), [wind_generator_chests.md](wind_generator_chests.md) (cofre, `use_refused`). Estructura general en [foundation.md](foundation.md).

## Trampas y límites

- Spec 017: `BenchScreen` tiene la pestaña Recuerdos (`BenchEngramSection`, `Tab.ENGRAMS`), que se repinta con `engrams_changed`, `equipment_changed` y `level_changed` ([engrams.md](engrams.md)).
- `NoticeScreen` no se puede cerrar (`handle_back` devuelve `true`); bloquea el juego hasta que el jugador actualice
  ([plan 010 §1.1 D11](../../specs/010-save-profile-world/plan.md)).
- `open()` de un id ya abierto es un error (devuelve `null`), no una segunda pantalla. Las llamadas que ignoran el retorno siguen valiendo.
- Los botones del HUD (atacar, interactuar, almacén) se dibujan sobre las pantallas: un toque fuera que cae en ellos no cierra la pantalla (aceptado en el plan 012 §7).
- El texto y el "×N" de un toast se retraducen al cambiar el idioma, pero sus argumentos ya llegan traducidos (nombre de pieza o de recuerdo) y se quedan en el idioma en que llegaron, como en la lista.
- `INFO` (recuerdo, hueco del Core) solo va a la lista; no hay estilo para él. Un `SUCCESS` o `WARNING` con el menú abierto entra ya leído y no deja toast pendiente.
- Una clave nueva necesita su fila en `notices.tres`; sin ella sale como `FEEDBACK` y `push_error` (falla cualquier test de GUT que pase por ahí).
- El HUD se dibuja sobre las pantallas: un toast puede tapar unos segundos la cabecera del banco o del contenedor (plan 019 §8).
- Ya no existen `%MessageLabel`, `%MessageTimer` ni `Hud._on_message_timer_timeout`.
- Que un toque en Android llegue una sola vez al fondo y no al joystick está probado con `push_input`; falta confirmarlo en el móvil (M3 del plan 012).
- `UIManager` consume `pause` siempre (spec 020): con pantalla la cierra y sin ella emite `unhandled_back`; ya no queda libre para el juego. `MainMenu` ignora la señal, `Main` abre el menú de juego.
- La ficha de `InventoryScreen` copia la estructura de la del contenedor sin escena común ([plan 022 D1](../../specs/022-inventory-screen-action-card/plan.md)); una fila nueva exige subir el mínimo en las dos.
- `%ActionCard` fija ancho y alto con `custom_minimum_size` (plan 013 D16), y sus filas reservan la altura de
  los botones y de la línea de aviso: si se añade una fila, hay que subir también ese mínimo. El test compara el
  tamaño de la ficha entre estados e idiomas.
- `ContainerScreen` sin `controls` asignado no resalta (`push_error` en `_ready`); la escena lo asigna.
- `TransferScreen` y `LoadingScreen` heredan de `Control`, no de `UIScreen`: no pasan por `UIManager`.
- `close_top()` (botón de almacenamiento, botón "Editar base" pulsado otra vez) no pasa por `handle_back`: cierra la
  pantalla entera aunque la colocación esté en `MOVE`.
- Un `UIScreen` que necesite limpiar algo (vista previa, estado de otros nodos) lo hace en `on_closed()`, no en
  `close_requested`.
- `DebugHud` no se traduce a propósito (solo depuración). Sigue siendo el único sitio donde se ve la XP total; el nivel ya está en el HUD.
- `NoticeLog` no se guarda: una sesión nueva empieza vacía. Una fila se traduce al pintarla y sus argumentos ya vienen traducidos.
- El botón de almacenamiento cruza la mitad izquierda y para el toque: excepción de R-018-02 recogida en [plan 018 D17](../../specs/018-full-hud/plan.md). Que un toque en un control del HUD no arranque el joystick se verifica con toque real (T-018-01 del plan).
- Un dedo que estaba pulsado al morir no llega a soltar (la transferencia traga la suelta): por eso `main.gd`
  cancela el joystick y el botón de atacar. Se comprueba a mano en el móvil.
- Atrás en Android y Tab dependen del motor y se verifican a mano en el móvil.
- Sin vibración con los avisos (spec 019 §4). El sonido llegó con la spec 023: `UiSounds` suena `ui_click` y `ui_open` ([audio.md](audio.md)); los avisos suenan por el hecho del robot, no por el toast. El menú de juego ya pausa y tiene Opciones desde la spec 020.

## Cómo extenderlo

1. Escena nueva con script que extienda `UIScreen`, con constante `SCREEN_ID` y sus claves de contexto.
2. Añadirla a `screens.tres`.
3. Abrirla con `ui_manager.open(Pantalla.SCREEN_ID, contexto)` desde quien conecte el disparador.
4. Texto con claves en `game/i18n/strings.csv` (ES y EN).

## Tests

| Archivo | Verifica |
|---|---|
| `tests/unit/test_ui_manager.gd` | Pila, ids desconocidos/repetidos, `modal_state_changed`, `close_top`/`close_all`/`close(pantalla)`, `pause` y atrás, `handle_back` que mantiene la pantalla, `on_closed` en cada cierre, `is_open`; tocar fuera (solo la de arriba, vía `handle_back`, evento aceptado) |
| `tests/unit/test_container_screen.gd` | Cabeceras por tipo, ficha fija (tamaño y sin selección), tocar solo selecciona, botón con destino, modo colocar, atrás y toque fuera salen del modo, coger todo, rechazos, resaltado, sin comprobaciones de plataforma, no se cierra vacía |
| `tests/unit/test_inventory_screen.gd` | Ficha fija, selección, botón principal, tirar, modo colocar, rechazos y encaje en 1920x1080 ([inventory.md](inventory.md)) |
| `tests/unit/test_hud.gd` | Barra y número de batería, barra naranja por debajo del umbral, aviso "Pieza rota", botón Interact con/sin bloqueo, mensaje de inventario lleno, `use_refused`, avisos con argumentos, severidad por catálogo, lista y toasts, `clear_toasts`, botón de atacar, borde rojo, botón "Editar base" solo en la base |
| `tests/unit/test_loading_screen.gd` | Oculta hasta `show_loading()`, textos como claves, traga toques, barra que no retrocede, consejo ([loading_screen.md](loading_screen.md)) |
| `tests/unit/test_transfer_screen.gd` | Título traducido, oculta hasta `play()`, traga toques, duración desde la config, `finished` una vez |
| `tests/unit/test_quantity_selector.gd` | Rango 1..máximo, empieza en el máximo, − / + y deslizador, `set_editable` |
| `tests/unit/test_debug_hud.gd` | Muestra la XP, la semilla y `new_world_requested`; lista cerrada, `set_menu_open` y `apply_build` en *release* |
| `tests/unit/test_notice_log.gd`, `test_game_menu_screen.gd`, `test_durability_bar.gd`, `test_piece_indicator.gd`, `test_safe_area.gd`, `test_sonar_view.gd` | Lista de avisos (orden, tope, leídos), pantalla del menú, barra y franjas, indicador con y sin pieza, `fit_rect`, vista del sonar |
| `tests/integration/test_hud_notices.gd`, `test_game_menu_flow.gd` | Qué hechos dan aviso y en qué orden; abrir y cerrar el menú, su efecto en `DebugHud` y que con él abierto no salen toasts de hechos; cargar no saca toasts |
| `tests/unit/test_notice_rules.gd`, `test_notice_catalog_data.gd`, `test_toast_config_data.gd` | Tabla de severidades, una fila por cada clave que emite el juego, un estilo por severidad con toast |
| `tests/unit/test_toast_queue.gd`, `test_toast_stack.gd`, `test_toast_view.gd` | Tope, espera, prioridad de `WARNING`, fusión, tiempos; vistas según la config y sin entrada; icono, acento, contador y retraducción |
| `tests/support/toast_test_support.gd` | Ayuda para leer los toasts visibles de un `Hud` y dejar correr su reloj |
| `tests/unit/test_notice_screen.gd` | Texto como clave y que no se cierra |
| `tests/unit/test_options_screen.gd`, `test_confirm_screen.gd`, `integration/test_world_list_screen.gd` | Ver [device_settings.md](device_settings.md), [main_menu.md](main_menu.md), [worlds.md](worlds.md) |
| `tests/integration/test_hud_attack_input.gd` | Un clic en un botón del HUD no es un golpe |
| `tests/unit/test_floating_joystick.gd` | Joystick táctil y modo ratón de depuración |
| `tests/unit/test_player_input.gd` | Entrada bloqueada mientras hay pantalla |
| `tests/integration/test_main_scene.gd` | Cableado de `main.tscn`; la caja abre `ContainerScreen`; un toque fuera no ataca ni llega al joystick |
