# Tareas 022 — Pantalla de inventario con ficha de acción fija

> Orden de ejecución. Cada tarea deja el proyecto compilando y los tests en verde, salvo T-022-01, que deja en
> rojo solo los tests nuevos de la spec 022 (test primero). Marcar `[x]` al terminar.

- [x] **T-022-01** Escribir en `tests/unit/test_inventory_screen.gd` los tests de §5.1 del plan
  (`test_r_022_*`) y cambiar las aserciones de §5.2 (ayudantes a `%PrimaryButton`, `%SelectedDurability`,
  `%Header`; selector visible y no editable; vacías pulsables). Con `gut-test-writer` (spec 022, R-022-01 a
  R-022-21). Cubre: R-022-01 a R-022-21. Verifica: los tests cargan (`tools/run_tests.sh` no falla al importar)
  y los nuevos fallan por la razón esperada.
- [x] **T-022-02** Rehacer `scenes/ui/inventory_screen.tscn`: `%Header` sobre `%Grid` en lugar de `%Title`,
  `%EquipmentPanel` al lado dentro del mismo panel, y `%ActionCard` debajo con la estructura de la ficha de
  `container_screen.tscn` (fila 1: `%SelectedIcon`, `%SelectedLabel`, `%SelectedDurability` de ancho fijo,
  `%QuantitySelector`; fila 2: `%Hint`, `%PrimaryButton`, `%PlaceButton`, `%ThrowButton`; línea fija con
  `%Notice`); `controls = controls.tres`. Quitar `%ThrowControls`, `%UseButton`, `%EquipButton`,
  `%SelectedDetail`. Botones de ancho fijo con `text_overrun_behavior` y `%Hint` expandido (D13). Ajustar en el script solo las referencias `@onready` para que cargue. Cubre: R-022-02,
  R-022-03, R-022-05, R-022-19 (D1, D8, D13). Verifica: `test_r_022_02_*`, `test_r_022_05_card_order`,
  `test_r_014_14_*`, `test_r_015_35_*`.
- [x] **T-022-03** En `inventory_screen.gd`: `Mode`, `_select`, `_select_equipment_slot` (vacía limpia),
  `_refresh_header`, `_refresh_card` como único pintor, `_primary_action`, vacías pulsables, getters, y las
  conexiones a `inventory_changed`, `equipment_changed` y `durability_changed` (desconectadas en `on_closed`).
  Cubre: R-022-01, R-022-03, R-022-04, R-022-06 a R-022-10 (D3, D4, D5, D9, D11). Verifica: `test_r_022_01_*`,
  `test_r_022_03_*`, `test_r_022_04_*`, `test_r_022_06_*` a `test_r_022_10_*`.
- [x] **T-022-04** Acciones de la ficha: botón principal (`request_use_consumable` / `equip` / `unequip`),
  "Tirar" (`request_throw` con el selector), rechazos de equipar y quitar en `%Notice`, y la selección tras cada
  acción. Cubre: R-022-11, R-022-12, R-022-16 (equipar, usar, tirar), R-022-17 (D10, D12). Verifica:
  `test_r_022_11_*`, `test_r_022_12_*`, `test_r_022_16_*` salvo el de colocar, `test_r_022_17_*` salvo el de
  colocar, los de R-008-39, R-012-25 y R-015-34.
- [x] **T-022-05** Modo colocar: "Colocar…" / "Cancelar", `_place_at` con `move_to_slot` sobre el mismo
  inventario, resaltado del destino con `_flash` (`controls.move_highlight_s`, protegido si `controls` es null), el equipo ignora toques, `handle_back()`.
  Cubre: R-022-13, R-022-14, R-022-15, R-022-16 (colocar), R-022-17 (colocar), R-022-18 (D2, D6, D12).
  Verifica: `test_r_022_13_*` a `test_r_022_18_*`.
- [x] **T-022-06** Borrar `INVENTORY_TITLE` de `i18n/strings.csv` y regenerar los `.translation` con
  `"$GODOT_BIN" --headless --path game --import`. Cubre: R-022-20, R-022-21 (D7). Verifica:
  `test_r_022_20_*`, `test_r_022_21_*`, `test_r_005_30_*`; búsqueda de `INVENTORY_TITLE` en `game/` vacía.
- [x] **T-022-07** En `BALANCE.md` §11, la fila "Resaltado de la ranura destino" nombra también la pantalla de
  inventario (spec 022). Cubre: R-022-16 (fuente del valor). Verifica: el valor sigue en 0.4 s y coincide con
  `controls.tres`.
- [x] **T-022-08** Suite completa con `godot-runner`. Cubre: todos. Verifica: todo en verde, también
  `test_container_screen.gd` sin tocarlo (spec §4).
- [x] **T-022-10** Enmienda tras M1 (pregunta 8): tests de R-022-22 en `tests/integration/test_build_flow.gd`, que
  fallan, y después `BuildFlow` oculta "Editar base" con otra pantalla abierta que no sea la de colocación
  (D14). Cubre: R-022-22. Verifica: `test_r_022_22_*` y `test_r_009_59_*` en verde; suite completa con
  `godot-runner`.
- [x] **T-022-09** Pasos manuales M1 (PC) y M2 (Android, APK debug) del plan §5.3. Cubre: R-022-19, R-022-21 y
  el criterio de hecho de la spec §5. Verifica: anotar el resultado en el plan.

## Cierre

- [x] `godot-runner`, `i18n-auditor` y `balance-auditor` en paralelo; después `architecture-guardian` una vez.
- [x] `system-documenter spec 022` (`docs/systems/inventory.md` y `ui.md`, que hoy dicen que el inventario no
  adopta la ficha).
- [x] Definición de hecho (constitución §4) revisada.
- [x] Estado del spec actualizado en `spec.md` y en `specs/README.md §6`.
