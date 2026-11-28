# Tareas 018 — HUD completo: sonar, estado de piezas, consumibles y avisos

> Orden de ejecución. Cada tarea deja el proyecto compilando y los tests en verde. Marcar `[x]` al terminar.
> Tests primero en la lógica (P13): en cada tarea, los tests citados se escriben antes que el código.

- [x] **T-018-00** Corregir en spec.md la contradicción de R-018-01 y R-018-02 sobre el botón de almacenamiento (plan
  §7): R-018-02 añade el botón de almacenamiento a sus excepciones (decisión del usuario, 2026-11-28). Cubre: R-018-01,
  R-018-02. Verifica: revisión del diff de la spec.
- [x] **T-018-01** Comprobar en la documentación oficial de Godot 4.7 `DisplayServer.get_display_safe_area()` (qué
  devuelve en Android y en el PC), `Control.accessibility_name`, las propiedades de `Label3D` de D22 y que un `Control`
  con `mouse_filter = STOP` impide que un `InputEventScreenTouch` llegue a `_unhandled_input`; y cómo ver los FPS de un
  APK con el depurador remoto (M4). Anotar el resultado en el plan (§7) y, si algo no existe, cambiar D18-D20, D22 o M4
  antes de seguir. Cubre: — (plan §7). Verifica: nota en el plan.
- [x] **T-018-02** Crear `SonarConfigData` y `resources/config/sonar.tres`; añadir `ControlConfigData.max_notices` y su
  valor en `controls.tres`. Cubre: R-018-21 (datos), R-018-24 (máximo). Verifica: `test_sonar_resources.gd`, caso R-018-24 de
  `test_movement_resources.gd`.
- [x] **T-018-03** Escribir `SonarRules` (`is_in_range`, `to_sonar_point`) y `SonarContact`. Cubre: R-018-15, R-018-18
  (conversión). Verifica: `test_sonar_rules.gd` (incluida la ida y vuelta con `LocomotionSystem.world_direction`).
- [x] **T-018-04** Escribir `NoticeLog` y `NoticeEntry`. Cubre: R-018-24, R-018-25, R-018-32. Verifica:
  `test_notice_log.gd`.
- [x] **T-018-05** Añadir `ChassisLevelSystem.level_progress`, `ChassisLevelData.get_core_slots_opened`,
  `ConsumableRules.count_consumables` y `DroppedItemRules.seconds_left`. Cubre: R-018-10, R-018-12, R-018-30, R-018-36.
  Verifica: casos R-018 de `test_chassis_level_system.gd`, `test_chassis_level_data.gd`, `test_consumable_rules.gd`,
  `test_dropped_item_rules.gd`.
- [x] **T-018-06** Añadir la acción `sonar_pulse` (R) a `project.godot` y a `PlayerInput` `press_sonar_pulse`,
  `press_use_consumable` e `is_sonar_pulse_just_pressed` (D8). Cubre: R-018-13, R-018-16, R-018-17. Verifica:
  `test_input_map.gd`, casos R-018 de `test_player_input.gd`.
- [x] **T-018-07** Escribir `SonarTargetComponent` y añadirlo a `zombie.tscn`, `hostile_robot.tscn`, `loot_box.tscn` y
  `dropped_item.tscn`. Cubre: R-018-19. Verifica: `test_sonar_target_component.gd`; los tests de enemigos, cajas y
  objetos caídos siguen en verde.
- [x] **T-018-08** Escribir `SonarComponent` (D5). Cubre: R-018-16, R-018-17, R-018-18 (contactos), R-018-19, R-018-21.
  Verifica: `test_sonar_component.gd`.
- [x] **T-018-09** Cablear el sonar en `Robot` (nodo `Sonar` en `robot.tscn` fuera de `persistent`, `tick`,
  `request_sonar_pulse`, cobro con `consume`, `reset` en `respawn_at` y `enter_zone`, `get_camera_yaw`). Cubre:
  R-018-16, R-018-17, R-018-20, R-018-21. Verifica: `integration/test_robot_sonar.gd`; `test_robot_movement.gd` sigue
  en verde.
- [x] **T-018-10** Sacar `DurabilityBar` del `EquipmentPanel` (D10) y crear `PieceIndicator`. Cubre: R-018-08.
  Verifica: `test_durability_bar.gd`, `test_piece_indicator.gd`; `test_r_015_32_bar_color_follows_band` de
  `test_inventory_screen.gd` lee los colores de la `DurabilityBar` con las mismas aserciones;
  `test_durability_display_data.gd` sigue en verde.
- [x] **T-018-11** Dibujar los iconos SVG propios de `icons/hud/` (D19) y añadir sus filas a `CREDITS.md`. Cubre:
  R-018-06. Verifica: `test_r_018_06_icons_credited`; M1.
- [x] **T-018-12** Escribir `SafeArea` con `fit_rect` (D20). Cubre: R-018-05. Verifica: `test_safe_area.gd`.
- [x] **T-018-13** Escribir `SonarView` (D21). Cubre: R-018-04, R-018-15, R-018-17 (espera visible), R-018-18
  (barrido, marcas fijas, desvanecido). Verifica: `test_sonar_view.gd`.
- [x] **T-018-14** Rehacer `hud.tscn` con la disposición de D17 bajo `SafeArea`: botón "•••" con contador,
  `%StatusPanel` (batería, nivel y barra, tres `PieceIndicator`), mensaje corto, `SonarView`, botón de consumibles con
  número, iconos y nombres de accesibilidad; en `hud.gd`, `bind` de equipo, nivel, inventario y sonar, y las señales
  `menu_pressed`, `sonar_pressed`, `consumable_pressed`. Ajustar a la nueva disposición los tests de posición de
  `test_hud.gd` (R-003-11, R-004-13, R-005-23, R-007-16, R-009-59). Cubre: R-018-01, R-018-03, R-018-04, R-018-06 a
  R-018-10, R-018-12, R-018-15, R-018-35. Verifica: casos R-018 de `test_hud.gd`.
- [x] **T-018-15** Avisos en el `Hud` (D13, D14): `NoticeLog` con `control_config.max_notices`, los cuatro hechos del
  robot enlazado, huecos del Core desde la tabla, contador del "•••", y `piece_broken` fuera de `show_notice`. Sustituir
  `test_r_015_24_*` por los de R-018-27. Claves nuevas en `strings.csv`. Cubre: R-018-25 a R-018-30, R-018-34,
  R-018-35. Verifica: casos R-018-25 a R-018-30 y R-018-34 de `test_hud.gd`.
- [x] **T-018-16** Escribir `GameMenuScreen` (D15) y registrarla en `screens.tres`. Cubre: R-018-23, R-018-24, R-018-25.
  Verifica: `test_game_menu_screen.gd`; `test_ui_manager.gd` sigue en verde.
- [x] **T-018-17** Cambiar `DebugHud` (D23: sin `%MenuToggle`, `set_menu_open`, `apply_build`) y escribir
  `GameMenuFlow` (D16); cablear en `main.gd` / `main.tscn` `GameMenuFlow`, `sonar_pressed` y `consumable_pressed`
  hacia `PlayerInput`. Sustituir `test_r_007_22_data_closed_behind_menu_button` y `test_r_007_22_menu_button_toggles_data` de
  `test_debug_hud.gd` por los de R-018-33, conservando que los datos estén en `%Menu` y sin traducir. Cubre:
  R-018-11, R-018-13, R-018-23, R-018-33. Verifica: `test_debug_hud.gd`, `integration/test_game_menu_flow.gd`, casos
  R-018-11 y R-018-13 de `test_robot_consumable.gd`.
- [x] **T-018-18** Cuenta atrás de los objetos caídos (D22): `Label3D` y `show_time_left` en `DroppedItem`, llamada en
  cada comprobación de `DroppedItemSpawner`; clave `DROPPED_TIME_LEFT`. Cubre: R-018-36. Verifica: casos R-018-36 de
  `test_dropped_item.gd` y `test_dropped_item_spawner.gd`.
- [x] **T-018-19** Tests de integración de la escena completa: disposición y solapes en 1920×1080, toque en la esquina
  superior izquierda sin joystick, toques en sonar, consumibles y "•••" que no atacan ni mueven, cargar sin avisos y
  avisos no guardados. Cubre: R-018-01, R-018-02, R-018-14, R-018-20, R-018-23, R-018-31, R-018-32. Verifica: casos
  R-018 de `test_main_scene.gd`, `test_hud_attack_input.gd`, `test_hud_notices.gd`.
- [x] **T-018-20** Pruebas manuales M1 a M6 del plan (§5.1) en el PC y en un APK de depuración en Android, con la
  medida de FPS de M4 anotada en el plan. Cubre: R-018-01, R-018-02, R-018-05, R-018-22, R-018-33 (release), R-018-36.
  Verifica: notas de M1-M6 en el plan.
- [x] **T-018-21** Actualizar `architecture.md` (§6, §7, §9.1, §9.5) y CLAUDE.md (D24). Cubre: — (P14, architecture
  §7). Verifica: revisión del diff.

## Cierre

- [x] Definición de hecho (constitución §4) revisada: `godot-runner`, `i18n-auditor` y `balance-auditor` en paralelo,
  después `architecture-guardian`.
- [x] `system-documenter spec 018` (`docs/systems/ui.md` y los que toque: sonar, equipo, muerte).
- [x] Estado del spec actualizado en `spec.md` y en `specs/README.md §6`.
