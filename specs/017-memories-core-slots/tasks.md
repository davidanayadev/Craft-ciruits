# Tareas 017 — Recuerdos, huecos del Core y fuentes nuevas de XP

> Orden de ejecución. Cada tarea deja el proyecto compilando y los tests en verde. Marcar `[x]` al terminar.
> Tests primero en la lógica (P13): en cada tarea, los tests citados se escriben antes que el código.

- [x] **T-017-01** Comprobar en la documentación oficial de Godot 4.7 (y con un `.tres` de prueba que se borra) que un
  `@export` `Array[EngramData]` admite elementos `null` y los conserva al guardar y cargar, y que existe
  `String.num(value)` con el formato de D22. Anotar el resultado en el plan (§7) y, si algo no existe, cambiar D4 o D22
  antes de seguir. Cubre: — (plan §7). Verifica: nota en el plan.
- [x] **T-017-02** Crear `EngramData`, los 7 `.tres` de `resources/engrams/`, `DataCatalog.engrams` con `has_engram` /
  `get_engram`, `DataRegistry.get_engram` y las 7 claves de nombre en `strings.csv`. Cubre: R-017-01, R-017-02,
  R-017-08 (nombres), R-017-22. Verifica: `test_engram_resources.gd`, casos R-017-01 de `test_data_catalog.gd`.
- [x] **T-017-03** Añadir a `ChassisLevelData` `level_engrams`, `opens_core_slot`, `validate_rewards` y las consultas de
  D4; rellenar `chassis_levels.tres`. Cubre: R-017-03, R-017-04, R-017-05. Verifica: casos R-017-03 a R-017-05 de
  `test_chassis_level_data.gd`; los de la spec 014 siguen en verde.
- [x] **T-017-04** Añadir `PieceData.engram_slots` y poner 3 en `basic_core.tres`. Cubre: R-017-06. Verifica: casos
  R-017-06 de `test_piece_resources.gd`.
- [x] **T-017-05** Crear `XpRewardData` y `resources/progression/xp_rewards.tres`. Cubre: R-017-07. Verifica:
  `test_xp_reward_data.gd`.
- [x] **T-017-06** Escribir `EngramRules` (huecos activos, `check_install`, modificadores activos, aprendidos hasta un
  nivel) y sus claves `ERR_ENGRAM_*` en `strings.csv`. Cubre: R-017-12, R-017-15, R-017-18, R-017-21. Verifica:
  `test_engram_rules.gd`.
- [x] **T-017-07** Escribir `EngramComponent`: tabla, `learn_up_to` / `announce_learned`, `install` / `uninstall`,
  modificadores activos y guardado con su validación (D9-D11, D14). Cubre: R-017-09, R-017-10, R-017-11, R-017-15 a
  R-017-18, R-017-27, R-017-28, R-017-29, R-017-31, R-017-32. Verifica: `test_engram_component.gd`.
- [x] **T-017-08** Cablear el robot: nodo `Engrams` en `robot.tscn` con el orden persistente de D13,
  `get_active_engram_slots` (limitado a `engrams.get_slot_count()`), `_recompute_stats` en `equipment_changed` y, solo
  si cambian los modificadores activos de los recuerdos, en `engrams_changed` / `level_changed` (D12), aprendizaje en
  `level_changed` y anuncio en `level_up`, `install_engram` / `uninstall_engram`. Cubre: R-017-09, R-017-10, R-017-11,
  R-017-12, R-017-21, R-017-23, R-017-24, R-017-25, R-017-27, R-017-29, R-017-30. Verifica: `test_robot_engrams.gd`;
  los tests de las specs 014 y 015 siguen en verde **sin cambios**, `test_r_015_39_load_emits_equipment_and_stats`
  incluido.
- [x] **T-017-09** Añadir `EventBus.engram_slot_set`, `RepairBench.install_engram` / `uninstall_engram` y
  `SaveManager.REASON_ENGRAM_SLOT_SET`. Cubre: R-017-13 (solo el banco), R-017-19, R-017-20. Verifica: casos R-017-13,
  R-017-19 y R-017-20 de `test_repair_bench.gd`, `test_event_bus.gd` y `test_save_triggers.gd`.
- [x] **T-017-10** Añadir la pestaña Recuerdos (`BenchEngramSection`, `%EngramSection`, `Tab.ENGRAMS`) con sus textos y
  las líneas de efecto (D21, D22); claves de UI y `STAT_NAME_*` en `strings.csv`. Cubre: R-017-08, R-017-13, R-017-14,
  R-017-26. Verifica: casos R-017-08, R-017-13, R-017-14 de `test_bench_screen.gd` y R-017-26 de
  `test_inventory_screen.gd`. En `test_bench_screen.gd`, la aserción de R-011-21 de 3 pestañas y su `TAB_TITLE_KEYS`
  pasan a 4, porque R-017-13 añade una (cambio de requisito, no de comportamiento probado).
- [x] **T-017-11** Añadir `reward_craft` y `reward_repair` a `ExperienceComponent`, `Robot.xp_rewards` y las conexiones a
  `EventBus.item_crafted` / `piece_repaired`. Cubre: R-017-34, R-017-35, R-017-40. Verifica: casos R-017-34, R-017-35 y
  R-017-40 de `test_experience_component.gd` y `test_robot_xp_sources.gd`.
- [x] **T-017-12** Añadir `ItemStack.unclaimed_loot`, las reglas de marca de `InventoryRules` (D16: una sola marca por
  pila que entra, leída antes del `split` en `_merge_into`) y las pilas marcadas de `LootSystem`. Cubre: R-017-36. Verifica: casos R-017-36 de `test_item_stack.gd`, `test_inventory_rules.gd` y
  `test_loot_system.gd`; los demás tests de inventario y loot siguen en verde.
- [x] **T-017-13** Añadir `claims_loot`, `loot_claimed` y la guarda única de `_with_catalog_item` / `_stack_from_save` a
  `InventoryComponent` (D17), el campo guardado de la marca en
  `InventoryComponent`, `DroppedItem` y `DroppedItemSpawner` (D18), `claims_loot = true` en `robot.tscn`,
  `EventBus.loot_claimed`, el relevo de `Robot` y `reward_loot` (D19). Cubre: R-017-36 a R-017-40. Verifica: casos
  R-017-36 a R-017-39 de `test_inventory_component.gd`, `test_dropped_item.gd`, `test_dropped_item_spawner.gd`,
  `test_event_bus.gd` y `test_robot_xp_sources.gd`.
- [x] **T-017-14** Tests de guardado de extremo a extremo y de muerte. Cubre: R-017-29, R-017-30, R-017-31, R-017-33,
  R-017-38, R-017-39. Verifica: casos R-017 de `test_save_load.gd` y `test_death_controller.gd`.
- [x] **T-017-15** Actualizar `specs/architecture.md`: árbol del robot (§6), eventos `engram_slot_set` y `loot_claimed` y
  la señal local `engram_learned` (§7), `engrams` en el catálogo (§8), marca de loot e inventario que reclama (§9.3),
  recuerdos en los stats (§9.4) y orden persistente del robot (§10.2). Cubre: D20, D23. Verifica: revisión del diff.
- [x] **T-017-16** Pasos manuales 1, 2 y 4 del plan (PC y APK debug de Android) y revisión de balance (paso 3:
  `balance-auditor` y prueba en el juego); anotar el resultado en BALANCE §6.1, §6.2, §8.2 y PMV §10. Cubre: R-017-14,
  criterio de hecho. Verifica: notas de la prueba.

## Cierre

- [x] Definición de hecho (constitución §4): `godot-runner`, `i18n-auditor` y `balance-auditor` en paralelo, después
  `architecture-guardian`.
- [x] `system-documenter spec 017` y CLAUDE.md ("Repository state", spec siguiente).
- [x] Estado del spec actualizado en `spec.md` y en `specs/README.md §6`.
