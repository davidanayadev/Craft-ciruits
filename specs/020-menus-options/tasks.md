# Tareas 020 — Menús: principal, mundos, pausa, opciones y pantalla de carga

> Orden de ejecución. Cada tarea deja el proyecto compilando y los tests en verde. Marcar `[x]` al terminar.

- [x] **T-020-01** Verificar en Godot 4.7.2 (documentación de esa versión y una prueba desechable, sin commit) lo marcado
  **(verificar)** en el plan: `SceneTree.change_scene_to_node` y su orden (D3); `RenderingServer.directional_shadow_atlas_set_size`
  en Compatibility (D12); que `default_bus_layout.tres` se carga solo o con `audio/buses/default_bus_layout` (D13); que
  el subconjunto de la lista blanca de D11 no puede construir objetos en `core/variant/variant_parser.cpp`. Anotar el
  resultado en el plan (D3, D11, D12, D13). Si algo no existe, parar y cambiar el plan (o BALANCE §11, spec pregunta 4)
  antes de seguir. Cubre: R-020-35, R-020-37, R-020-38, R-020-39. Verifica: notas en el plan.
- [x] **T-020-02** Crear `WorldSummary`, `WorldLimitData` con `world_limits.tres` y el campo `world_limits` del
  catálogo; `WorldListRules` con sus tests primero. Cubre: R-020-02, R-020-11, R-020-13, R-020-14, R-020-15, R-020-16.
  Verifica: `test_world_list_rules.gd`, `test_world_limit_data.gd`.
- [x] **T-020-03** Campo opcional `number` en `SaveDocuments` y `GameManager` (`begin_world(…, world_number = 1)`,
  `get_world_number`, `end_world`, `use_entitlement_store`); `SaveTestSupport.reset()` vuelve a `LocalStore` (D20). Tests primero
  (ida y vuelta, cabecera sin número = 1, sin `schema_version` nuevo, solo `SaveManager` llama a `end_world`). Cubre:
  R-020-11, R-020-14. Verifica: `test_save_documents.gd`, `test_game_manager.gd`, `test_save_fixtures.gd` en verde.
- [x] **T-020-04** `SaveManager`: `list_worlds`, `get_max_worlds`, `can_create_world`, `create_new_world`,
  `discard_world`, `close_world`, `quit_game`, `load_game(world_id = "")`, el aviso único de un apartado fallido (D25) y
  `MSG_WORLD_SET_ASIDE` en `notices.tres`; `FakeStore`. Tests primero (§6 del plan). Los tests de la spec 010 siguen en
  verde sin cambiar su intención. Cubre: R-020-06, R-020-11, R-020-13 a R-020-20, R-020-29. Verifica:
  `test_save_manager.gd`.
- [x] **T-020-05** `OptionsConfigData`, `GraphicsPresetData` y `options.tres` (BALANCE §11); `SettingsRules` (lista
  blanca de D11 incluida) y `JoystickLogic.Thresholds` / `interpret_with` con sus tests primero. Cubre: R-020-37,
  R-020-38, R-020-39, R-020-40. Verifica: `test_options_config_data.gd`, `test_settings_rules.gd`,
  `test_joystick_logic.gd`.
- [x] **T-020-06** `DeviceSettings` (lista blanca antes de `ConfigFile.parse`, validación por clave, `ensure_loaded`),
  `GameManager.get_settings` / `use_settings`, el hook de GUT y `SettingsTestSupport`; tests primero. Cubre: R-020-35,
  R-020-36, R-020-37, R-020-41. Verifica: `test_device_settings.gd`.
- [x] **T-020-07** `default_bus_layout.tres` (y el ajuste de `project.godot` si T-020-01 lo pide), `%Sun` y
  `Zone.get_sun()` en las dos zonas, `FloatingJoystick.set_thresholds` y `SettingsApplier`. Cubre: R-020-34, R-020-38,
  R-020-39, R-020-40. Verifica: `test_settings_applier.gd`, `test_floating_joystick.gd`, `test_project_settings.gd`,
  `test_zone_loader.gd::test_r_020_39_every_zone_has_sun`, `test_robot_movement.gd::test_r_020_40_keyboard_run_unchanged`.
- [x] **T-020-08** `TipRules` (test primero), `LoadingTipsData` con `loading_tips.tres` y los 10 textos de D16 en
  `strings.csv`; `LoadingScreen` con barra, consejo, `rng` y `reset_last_tip`; `ZoneLoader.load_progressed` conectado
  en `Main`. Cubre: R-020-42 a R-020-45. Verifica: `test_tip_rules.gd`, `test_loading_screen.gd`,
  `test_loading_tips_data.gd`, `test_zone_loader.gd`, los de R-009-07.
- [x] **T-020-09** `UIManager.unhandled_back` (test primero); sustituir `test_r_005_28_nothing_open_does_not_consume_pause`
  por `test_r_020_07_unhandled_back_only_without_screen` (D14). Cubre: R-020-07, R-020-27. Verifica: `test_ui_manager.gd`.
- [x] **T-020-10** `ConfirmScreen` y `OptionsScreen` (D19, D26) con sus textos; `options` en `screens.tres`. Cubre:
  R-020-17, R-020-33, R-020-34, R-020-35, R-020-47. Verifica: `test_confirm_screen.gd`, `test_options_screen.gd`.
- [x] **T-020-11** Pausa en la partida: `GameMenuScreen` (fondo y botones), `GameMenuFlow` (`open_menu`, señales,
  Opciones que se cierran con el menú, D9), `PlayerInput.set_attack_button_held` (D9), `Main` (`class_name Main`,
  congelar por pausa soltando la entrada, `_can_open_overlay`, `unhandled_back`, segundo plano, `SettingsApplier`).
  Tests de integración primero donde se pueda. Cubre: R-020-22 a R-020-27, R-020-32, R-020-33. Verifica:
  `test_game_menu_screen.gd`, `test_game_menu_flow.gd`, `test_player_input.gd`, `test_main_scene.gd`.
- [x] **T-020-12** Arranque y guardado: `Main.start_world_id` / `start_new_world` / `change_scene` (D3),
  `SaveFlow.start` con el mundo pedido y su rama de creación negada (D23, la vuelta al menú se cablea en T-020-15),
  `save_now`, `Hud` anuncia `REASON_MANUAL`; `SceneSwitchDouble`. Cubre: R-020-03, R-020-10, R-020-12, R-020-14,
  R-020-28. Verifica: `test_main_scene.gd`, `test_game_menu_flow.gd`, `test_hud.gd`, `test_save_triggers.gd`.
- [x] **T-020-13** Capturar el fondo desde el juego (base con el robot, 1920×1080) y añadir su fila en `CREDITS.md`.
  Cubre: R-020-08. Verifica: `test_r_018_06_icons_credited` ampliado.
- [x] **T-020-14** `MainMenu` (con `ToastStack`, `start_notice`, D24, D25), `WorldListScreen`, `WorldRow`,
  `menu_screens.tres` y sus textos; `run/main_scene` al menú. Cubre: R-020-01 a R-020-09, R-020-11, R-020-12, R-020-15,
  R-020-17, R-020-18, R-020-21, R-020-36, R-020-46, R-020-47. Verifica: `test_main_menu.gd`, `test_world_list_screen.gd`,
  `test_menu_texts.gd`, `test_project_settings.gd`.
- [x] **T-020-15** Salir al menú (D4: `save_and_close_world`, `close_world`, cambio a `MainMenu`), vuelta al menú tras una
  creación negada (D23) y "Mundo nuevo" de depuración (D18), ya con `main_menu.tscn` existente. Cubre: R-020-14,
  R-020-29, R-020-30, R-020-31, R-010-65. Verifica: `test_game_menu_flow.gd::test_r_020_29_*`, `test_r_020_30_*`,
  `test_main_scene.gd::test_r_020_31_*`, `test_r_020_14_refused_creation_returns_to_menu`,
  `test_save_triggers.gd::test_r_010_65_*`.
- [x] **T-020-16** Pasos manuales M1 (PC) y M2 (Android, FPS en Baja y Alta) del plan §6; anotar resultados en el plan.
  Cubre: R-020-08, R-020-10, R-020-23, R-020-27, R-020-29, R-020-32, R-020-35, R-020-39, R-020-40, R-020-47.
- [x] **T-020-17** Los FPS fuera del menú de juego, siempre visibles en depuración (añadido tras la prueba M1; plan §9).
  Cubre: R-020-48. Verifica: `test_debug_hud.gd::test_r_020_48_*`,
  `test_game_menu_flow.gd::test_r_020_48_fps_shown_while_paused`.

## Cierre

- [x] `godot-runner`, `i18n-auditor` y `balance-auditor` en paralelo; después `architecture-guardian`.
- [x] Documentación de D22 (`architecture.md`, CLAUDE.md, ACTION_PLAN 4.2) y `system-documenter spec 020`.
- [x] Definición de hecho (constitución §4) revisada (2026-12-01: suite completa 2371/2371 y 346 scripts cargados tras los arreglos de M1;
  los auditores y `architecture-guardian` ya habían revisado la implementación; los cambios posteriores, R-020-48 y los
  arreglos de M1, no añaden textos ni números de juego).
- [x] Estado del spec actualizado en `spec.md` y en `specs/README.md §6`.
