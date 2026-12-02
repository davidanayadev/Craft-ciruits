# Plan 022 — Pantalla de inventario con ficha de acción fija

| Campo | Valor |
|---|---|
| **Spec** | [spec.md](spec.md) (*Aprobado* 2026-12-02) |
| **Estado** | Planificado (2026-12-02) |

## 1. Enfoque

Solo cambia la pantalla de inventario: `inventory_screen.tscn` se rehace con la disposición de la pantalla de
contenedor (cabecera con ocupación sobre la rejilla, `EquipmentPanel` al lado y una ficha fija debajo) y
`inventory_screen.gd` adopta el mismo modelo que `ContainerScreen`: un estado (`Mode` + selección) y un único
método que pinta la ficha y las marcas de la rejilla (`_refresh_card()`, como plan 013 D9). Las acciones siguen
pidiéndose al robot (`request_use_consumable`, `equip`, `unequip`, `request_throw`) y las de "Colocar…" a
`InventoryComponent.move_to_slot` con el mismo inventario como origen y destino, que ya existe y ya admite ese
caso (`InventoryRules.move_to_slot`, R-012-29). No hay lógica de juego nueva, ni componentes, ni recursos, ni
claves de traducción nuevas.

Alternativa principal descartada: sacar la ficha a una escena común (`ActionCardView`) que usen las dos pantallas
(pregunta 5). Es la segunda repetición, no la tercera (constitución P2), y lo que se compartiría es solo la
disposición de nodos: el estado y los botones son distintos en cada pantalla. Si una tercera pantalla necesita la
ficha, se extrae entonces (§7).

## 2. Archivos

| Archivo (`game/…`) | Nuevo / Cambia | Responsabilidad |
|---|---|---|
| `scenes/ui/inventory_screen.tscn` | Cambia | Quita `%Title`, `%ThrowControls`, `%UseButton`, `%EquipButton` y `%SelectedDetail`. Añade `%Header` sobre `%Grid`, y `%ActionCard` (copia de la estructura de la ficha de `container_screen.tscn`, D1): `%SelectedIcon`, `%SelectedLabel`, `%SelectedDurability`, `%QuantitySelector`, `%Hint`, `%PrimaryButton`, `%PlaceButton`, `%ThrowButton` y `%Notice` dentro de una línea de altura fija. Asigna `controls = controls.tres` |
| `scenes/ui/inventory_screen.gd` | Cambia | Estado (`Mode`, una selección), cabecera, `_refresh_card()`, acciones, modo colocar, `handle_back()` |
| `i18n/strings.csv` | Cambia | Borra `INVENTORY_TITLE`, que deja de usarse (D7). Los `.translation` se regeneran con `--import`, nunca a mano |
| `tests/unit/test_inventory_screen.gd` | Cambia | Tests de la spec 022 y ajuste de las aserciones que la spec sustituye (§5.2) |
| `BALANCE.md` §11 (raíz del repo) | Cambia | La fila "Resaltado de la ranura destino" nombra también la pantalla de inventario. Solo el texto de uso; el valor (0.4 s) no cambia |
| `PMV.md` §10, `ACTION_PLAN.md` Tarea 4.1, `specs/README.md` §6 (raíz del repo) | Cambia | La decisión de la spec (pregunta 7) y el estado de la spec |
| `docs/systems/inventory.md`, `ui.md` | Cambia | `system-documenter` en el cierre |
| `scenes/base/build_flow.gd` | Cambia | Enmienda R-022-22 (D14): "Editar base" visible solo en la base y sin otra pantalla abierta que no sea la de colocación |
| `tests/integration/test_build_flow.gd` | Cambia | Tests de R-022-22 |
| `specs/009-base-placement-charging/spec.md` (raíz del repo) | Cambia | Nota en la pregunta 6: R-009-59 ampliado por R-022-22 |

Sin cambios: `ContainerScreen` y sus tests (spec §4), `EquipmentPanel` (D6), `InventoryGrid`, `InventorySlotView`,
`QuantitySelector`, `UIManager`, `Main`, `Robot`, `InventoryComponent`, `InventoryRules`.

## 3. Contratos

```gdscript
class_name InventoryScreen
extends UIScreen

const SCREEN_ID := &"inventory"                 # sin cambios
const CONTEXT_INVENTORY := &"inventory"         # sin cambios
## Robot that uses, equips, unequips and throws; optional (D5).
const CONTEXT_THROWER := &"thrower"             # sin cambios
const NO_SELECTION := -1                        # sin cambios

## BROWSING: a tap selects. PLACING: a tap on a slot moves the selection there.
enum Mode { BROWSING, PLACING }

## Source of move_highlight_s, the destination highlight (BALANCE §11). Null → push_error in _ready().
@export var controls: ControlConfigData

func setup(context: Dictionary) -> void          # sin cambios de firma
func on_closed() -> void                         # también desconecta durability_changed
## In PLACING: leaves the mode, keeps the selection, returns true; otherwise false (R-022-15).
func handle_back() -> bool
func get_mode() -> Mode
## The selected inventory slot, or NO_SELECTION.
func get_selected_index() -> int
## The selected equipment slot, or NO_SELECTION.
func get_selected_equipment_slot() -> int

# Privados (forma, no contrato)
enum _Primary { USE, EQUIP, UNEQUIP }
func _select(index: int) -> void                 # inventario; limpia el equipo, el aviso y el modo
func _select_equipment_slot(slot: int) -> void   # equipo; limpia el inventario, el aviso y el modo
func _set_mode(mode: Mode) -> void
func _refresh_header() -> void
func _refresh_card() -> void                     # único que pinta la ficha y las marcas
func _primary_action() -> _Primary
func _on_grid_slot_pressed(index: int) -> void
func _place_at(index: int) -> void
```

Claves usadas (todas existen en `strings.csv`, D7): `CONTAINER_HEADER_INVENTORY`, `CONTAINER_HINT_SELECT`,
`CONTAINER_HINT_PLACE`, `CONTAINER_SELECTED`, `CONTAINER_PLACE`, `CONTAINER_CANCEL`, `INVENTORY_USE`,
`INVENTORY_THROW`, `EQUIPMENT_EQUIP`, `EQUIPMENT_UNEQUIP`, `BENCH_DURABILITY`, y las de rechazo que ya devuelven
`InventoryRules` y `EquipmentComponent`.

### Decisiones

- **D1. Sin escena común para la ficha** (pregunta 5, P2). La ficha del inventario copia la estructura de nodos
  de la del contenedor (dos filas y una línea de aviso de altura fija, mismos tamaños de botón y fuente) para que
  las dos se vean y se manejen igual. Lo repetido es disposición, no lógica.
- **D2. Colocar dentro del propio inventario.** `_place_at(index)` llama
  `_inventory.move_to_slot(_selected_index, _inventory, index, selector)`. Dentro de un solo inventario la única
  ranura que *recibe* es la de destino (partir, juntar e intercambiar; el origen de un intercambio no se ilumina,
  R-022-16), así que el resaltado es `[index]` y no hace falta comparar antes y después como
  `ContainerScreen._changed_slots`. Así no se duplica esa lógica.
- **D3. Una selección.** `_selected_index` (inventario) y `_selected_slot` (equipo), nunca las dos a la vez
  (R-022-08). Cambia una cosa de la spec 015: tocar una ranura de equipo **vacía** ya no la selecciona, limpia la
  selección (R-022-08). Cualquier selección nueva, o ninguna, oculta el aviso de un rechazo anterior y sale del
  modo colocar (igual que `ContainerScreen._select`).
- **D4. Botón principal y nombre.** `%SelectedLabel` usa `CONTAINER_SELECTED` (`"%s ×%d"`) para todo, también
  para una pieza equipada ("Brazo básico ×1"), igual que una pieza en la rejilla: un solo formato.
  `_primary_action()` decide por la selección: pila consumible → `USE`, pieza → `EQUIP`,
  ranura de equipo ocupada → `UNEQUIP`; cualquier otra (material, nada, sin robot) → `USE` desactivado
  (R-022-10). Es presentación, como `ContainerScreen._move_key`; no es regla de juego.
- **D5. El robot sigue siendo opcional en el contexto.** `Main` siempre lo pasa; muchos tests abren la pantalla
  sin él. Sin robot, el `EquipmentPanel` sigue oculto (R-015-31) y "Usar" y "Tirar" quedan desactivados, nunca
  ocultos (R-022-03). "Colocar…" funciona sin robot: es una petición al `InventoryComponent` (R-022-18).
- **D6. El panel de equipo ignora toques en el modo colocar** (R-022-14) desde la pantalla:
  `_select_equipment_slot` no hace nada en `PLACING`. `EquipmentPanel._on_slot_button_pressed` ya repone el
  estado pulsado de su botón antes de emitir, así que no hace falta API nueva en el panel.
- **D7. Claves reutilizadas.** Los textos de la ficha son los mismos que los del contenedor, así que se reutilizan
  sus claves (una sola fuente por texto). La cabecera usa `CONTAINER_HEADER_INVENTORY` ("Inventario %d/%d"), la
  misma que el lado del jugador de la pantalla de contenedor (R-022-01). `INVENTORY_TITLE` deja de usarse
  (pregunta 1) y se borra para que `i18n-auditor` no la marque como sobrante.
- **D8. La línea de durabilidad nunca se oculta.** `%SelectedDurability` tiene ancho mínimo fijo y su texto es
  `tr(BENCH_DURABILITY) % [actual, máximo]` para una pieza y vacío para todo lo demás, así nada se mueve al
  cambiar la selección (R-022-03). El boceto enseña "Durabilidad —" para un no-pieza; se deja vacío: los requisitos
  EARS no piden el guion y una clave nueva no aporta información (§7).
- **D13. Controles de ancho fijo.** `%PrimaryButton`, `%PlaceButton` y `%ThrowButton` llevan `custom_minimum_size`
  y `text_overrun_behavior` como `%MoveButton` del contenedor, y `%Hint` se expande (`size_flags_horizontal = 3`),
  así que "Usar" / "Equipar" / "Quitar" y "Colocar…" / "Cancelar" en `es` y `en` no desplazan nada (R-022-03).
- **D9. Las ranuras vacías se pueden tocar en los dos modos.** R-022-06 pide que tocar una ranura vacía limpie
  la selección; un botón desactivado no emite `pressed`, así que `setup()` llama
  `_grid.set_empty_cells_pressable(true)` una vez. En `BROWSING` tocar una vacía limpia; en `PLACING` es un
  destino (partir). Difiere del contenedor, donde las vacías solo se pueden tocar en el modo colocar
  (R-013-14 no lo pide); se sigue la spec aprobada.
- **D10. Rechazos en la ficha.** `%Notice` es una `Label` con traducción automática dentro de una línea de altura
  fija, como en el contenedor; recibe `String(result.error_key)`, que equivale a `tr(error_key)` (R-022-17). Un
  "Usar" rechazado no se pinta: `request_use_consumable` no devuelve resultado y el aviso sale por
  `use_refused` (spec 019).
- **D11. Qué refresca la ficha.** `inventory_changed` (después de la conexión de la rejilla, como hoy) refresca
  cabecera y ficha y limpia la selección si su pila desapareció; `set_slot_count` emite `inventory_changed`, así
  que una subida de nivel con la pantalla abierta también actualiza la cabecera (R-022-01). `equipment_changed`
  limpia la selección de equipo si su ranura se vació. **Nuevo:** `durability_changed` del equipo refresca la
  ficha, porque el robot puede recibir golpes con la pantalla abierta (no pausa) y la durabilidad mostrada de la
  pieza equipada elegida debe seguirla (R-022-09).
- **D12. La selección tras cada acción** (R-022-16). Colocar con éxito: `_select(NO_SELECTION)` y
  `_flash([index])`, que como `ContainerScreen._flash` no hace nada si `controls` es null (ya avisado en `_ready()`)
  y si no llama `_grid.flash_slots(indices, controls.move_highlight_s)`. Equipar o quitar con éxito: `_select(NO_SELECTION)`.
  Usar y tirar no tocan la selección: el cambio llega por `inventory_changed` y D11 la deja en lo que queda,
  con el máximo del selector al nuevo total.
- **D14. "Editar base" con una pantalla abierta** (R-022-22, enmienda tras M1). `BuildFlow` ya decide cuándo se
  ve el botón y ya lo ignora con otra pantalla abierta, así que es quien lo oculta: escucha
  `ui_manager.modal_state_changed` y, igual que en `zone_loaded`, llama
  `_hud.set_edit_base_available(_base != null and (not ui_manager.is_modal_open() or ui_manager.is_open(PlacementScreen.SCREEN_ID)))`.
  `UIManager` emite la señal con la pantalla ya en la pila, así que `is_open` es correcto al abrir la de
  colocación. El HUD y `UIManager` no cambian. Una pantalla abierta encima de la de colocación no emite la señal y
  deja el botón: hoy ningún flujo lo hace (`BuildFlow` no abre nada sobre otra pantalla).

## 4. Datos

| Recurso / `.tres` | Campos | Valores desde |
|---|---|---|
| `resources/config/controls.tres` (`ControlConfigData`, existe) | `move_highlight_s` (0.4) | BALANCE §11 ("Resaltado de la ranura destino") |
| `resources/progression/chassis_levels.tres` (existe) | `inventory_slots` (máximo 8) | BALANCE §6.1; solo lo leen los tests de R-022-19 |

No hay valores nuevos.

## 5. Verificación

### 5.1 Requisitos

Tests en `game/tests/unit/test_inventory_screen.gd` salvo que se diga otra cosa. "Robot" = la pantalla abierta
con el inventario del propio robot, como la abre `Main`.

| Requisito | Test o paso manual |
|---|---|
| R-022-01 | `test_r_022_01_header_shows_occupancy` (texto `tr(CONTAINER_HEADER_INVENTORY) % [usadas, total]`, sin `%Title`) · `test_r_022_01_header_follows_changes` (coger, tirar y `set_slot_count` con la pantalla abierta) |
| R-022-02 | `test_r_022_02_equipment_panel_inside_panel` · siguen los de R-015-31 a R-015-33 y R-015-53 |
| R-022-03 | `test_r_022_03_card_keeps_its_size` (tamaño de ficha y panel, y `get_global_rect()` de cada control de la ficha, iguales sin selección, con consumible, con pieza, con ranura de equipo, en modo colocar y en `es`/`en`: nada aparece, desaparece ni se mueve) · `test_r_022_03_controls_never_hide` (visibilidad de todos los controles igual en cada caso) · `test_r_022_03_without_robot_actions_disabled` (sustituye `test_r_008_38_throw_controls_hidden_without_thrower`) |
| R-022-04 | `test_r_022_04_card_without_selection` (pista `CONTAINER_HINT_SELECT`, selector no editable, los tres botones desactivados y visibles) |
| R-022-05 | `test_r_022_05_card_order` (orden de los nodos de la ficha) · `test_r_022_05_card_shows_icon_name_quantity` |
| R-022-06 | `test_r_022_06_tap_selects_whole_stack` · `test_r_022_06_tap_again_clears` · `test_r_022_06_tap_empty_clears` · `test_r_022_06_tap_other_switches` · `test_r_022_06_tap_never_changes_anything` (inventario y equipo iguales, ninguna señal del robot) |
| R-022-07 | `test_r_015_52_card_shows_durability` (pasa a `%SelectedDurability`) · `test_r_015_52_grid_has_no_bars` |
| R-022-08 | `test_r_022_08_equipment_slot_selects_piece` (icono, nombre "×1", durabilidad; selector, "Colocar…" y "Tirar" desactivados, como el boceto) · `test_r_022_08_empty_equipment_slot_clears` · `test_r_015_34_one_selection_at_a_time` |
| R-022-09 | `test_r_022_09_card_follows_stack` (encoge: cantidad y máximo; desaparece: limpia y sale del modo colocar) · `test_r_022_09_equipped_piece_gone_clears` (rota o quitada fuera de la pantalla) · `test_r_022_09_equipped_durability_follows` (golpe con la ranura elegida, D11) |
| R-022-10 | `test_r_022_10_primary_names_action` (consumible "Usar", pieza "Equipar", ranura ocupada "Quitar", material y nada "Usar" desactivado) |
| R-022-11 | `test_r_022_11_primary_only_asks_the_robot` (robot con la batería agotada, que rechaza todo: "Usar", "Equipar" y "Quitar" no cambian ni el inventario ni el equipo, así que la pantalla no los cambia por su cuenta) · siguen `test_r_012_25_use_button_asks_the_robot` y `test_r_015_34_piece_offers_equip` / `slot_offers_unequip` |
| R-022-12 | `test_r_008_39_throw_requests_slot_and_quantity` · `test_r_022_12_drop_disabled_for_equipment_and_none` |
| R-022-13 | `test_r_022_13_place_mode` (marcas, pista `CONTAINER_HINT_PLACE`, botón "Cancelar") · `test_r_022_13_place_splits_into_empty` · `test_r_022_13_place_merges_same_item` · `test_r_022_13_place_swaps_whole_stacks` · `test_r_022_13_cancel_keeps_selection` · `test_r_022_13_tap_origin_cancels` |
| R-022-14 | `test_r_022_14_other_controls_disabled_while_placing` · `test_r_022_14_equipment_ignores_taps_while_placing` |
| R-022-15 | `test_r_022_15_back_leaves_place_mode` (`handle_back`) · `test_r_022_15_outside_tap_leaves_place_mode` (con `UIManager`, como `test_r_013_17_outside_tap_leaves_place_mode`) · `test_r_022_15_close_top_closes_while_placing` (el camino del botón de almacenamiento, `UIManager.close_top`) |
| R-022-16 | `test_r_022_16_place_clears_and_highlights_destination` (el origen de un intercambio no se ilumina) · `test_r_022_16_equip_clears_selection` · `test_r_022_16_use_keeps_selection_on_rest` · `test_r_022_16_drop_keeps_selection_on_rest` (un doble conectado a `throw_requested` quita la cantidad, como hace el spawner) |
| R-022-17 | `test_r_022_17_place_refusal_in_card` (intercambio parcial → `ERR_PARTIAL_SWAP`; selección y modo se mantienen) · `test_r_015_34_refusal_shows_reason` · `test_r_022_17_use_refusal_not_in_card` (batería llena: `use_refused` sale y `%Notice` sigue oculto) · `test_r_022_17_new_selection_hides_reason` |
| R-022-18 | `test_r_022_18_place_keeps_piece_uid_and_durability` · las reglas ya probadas en `test_inventory_rules.gd` y `test_inventory_component.gd` (R-012-29, R-012-33, R-012-34) |
| R-022-19 | `test_r_014_14_last_level_slots_fit_screen` y `test_r_015_35_panel_fits_screen` amplían sus aserciones: la ficha cabe en el panel y el panel en 1920x1080 con las ranuras del último nivel · siguen `test_r_012_46_*` (tocar fuera cierra) · M1, M2 |
| R-022-20 | `test_r_022_20_keys_translated_es_en` (todas las claves de §3 con texto en `es` y `en`; la cabecera, la pista y el nombre no se dejan como clave) · `i18n-auditor` en el cierre |
| R-022-22 | `integration/test_build_flow.gd`: `test_r_022_22_edit_button_hidden_under_screen` (inventario y banco abiertos en la base: oculto; al cerrar: visible) · `test_r_022_22_edit_button_stays_in_edit_mode` (con la pantalla de colocación sigue visible y vuelve a cerrar el modo) · `test_r_022_22_closing_outside_base_keeps_hidden` (pantalla cerrada en una zona de granja: oculto) · siguen `test_r_009_59_*` · M1 |
| R-022-21 | `test_r_022_21_no_platform_checks` (como `test_r_013_22_no_platform_checks`, sobre `inventory_screen.gd`) · M1 con ratón, M2 con el dedo |

### 5.2 Tests existentes que cambian

La spec sustituye explícitamente estas conductas; se cambian las aserciones afectadas, no se borra ninguna
comprobación de un requisito vigente:

| Test | Cambio | Por |
|---|---|---|
| `test_r_008_38_tap_selects_and_shows_selector` | "no selector before a selection" pasa a "visible pero no editable" | R-022-03, R-022-04 |
| `test_r_008_41_selection_cleared_when_slot_empties` | "the selector hides" pasa a "no editable" | R-022-04 |
| `test_r_008_38_throw_controls_hidden_without_thrower` | Se sustituye por `test_r_022_03_without_robot_actions_disabled` (`%ThrowControls` desaparece) | R-022-03 (plan 008 dejaba ocultos los controles) |
| `test_r_008_38_cells_pressable_without_focus` | Las vacías también se pueden pulsar; sigue sin foco y sigue informando del índice | R-022-06 (D9) |
| `test_r_005_30_title_key_translated` | Pasa a la cabecera (`CONTAINER_HEADER_INVENTORY`); `TITLE_KEY` se va | R-022-01, pregunta 1 |
| Los de R-012-25 y R-015-34 que usan `%UseButton` / `%EquipButton` | Los ayudantes apuntan a `%PrimaryButton` | R-022-10 |
| `test_r_015_52_card_shows_durability` | `%SelectedDetail` pasa a `%SelectedDurability` | R-022-07 |
| `test_r_015_34_slot_offers_unequip` | "an empty slot offers nothing" se mantiene; además la ranura vacía no queda marcada | R-022-08 (D3) |
| `test_r_015_31_panel_hidden_without_robot` | "no Equip button" (`visible` false) pasa a "visible y desactivado sin robot"; el panel de equipo sigue oculto | R-022-03 (D5) |
| `test_r_015_52_card_shows_durability` (visibilidad) | `detail.visible` true/false pasa a texto con la durabilidad / texto vacío y sigue visible para un material | R-022-03 (D8) |

### 5.3 Pasos manuales

- **M1 (PC, ratón y teclado).** Con 3 baterías portátiles, chatarra y una pieza en el inventario, abrir con Tab:
  la cabecera dice "Inventario N/M"; sin selección la ficha enseña "Toca una pila para elegirla" y todo
  desactivado. Elegir cada cosa y comprobar el botón principal ("Usar", "Equipar", "Quitar"), que la ficha no
  cambia de tamaño y que nada se mueve al tocar. Usar una batería: la selección sigue en las 2 que quedan. Tirar 2
  de chatarra: la selección sigue en el resto. "Colocar…": partir en una vacía, juntar con la misma, intercambiar
  con otra; se ilumina el destino. En modo colocar, Escape y un clic fuera salen del modo sin cerrar; Tab cierra.
  Subir de nivel desde el menú de depuración con la pantalla abierta: la cabecera cambia el total. En la base,
  con el inventario abierto, "Editar base" no se ve; al cerrar vuelve (R-022-22). (No hay
  selector de idioma en el juego, spec 020 pregunta 14: los dos idiomas los cubre `test_r_022_03_card_keeps_its_size`.)
- **M2 (Android, APK debug, 1920x1080 horizontal).** Lo mismo con el dedo y el botón de almacenamiento; atrás de
  Android sale del modo colocar; con 8 ranuras todo cabe sin desplazar; tocar fuera del panel cierra fuera del
  modo colocar. Repetir la parte de la ficha con el dispositivo en inglés: los textos cambian y nada se mueve.
- **Resultado (2026-12-02).** M2: correcto. M1: correcto salvo que, en la base, el botón "Editar base" del HUD
  tapaba la esquina del panel del inventario (spec pregunta 8). Enmienda R-022-22 (D14) hecha y en verde
  (2437/2437). M1 repetida en la base: correcta ("Editar base" oculto con el inventario abierto, vuelve al
  cerrarlo y sigue en modo edición).

## 6. Check de constitución

| Principio | Cumple | Nota |
|---|---|---|
| P1 Spec primero | ✅ | Spec 022 *Aprobado* |
| P2 Una fuente de verdad | ✅ | Claves reutilizadas (D7), duración del resaltado de `controls.tres`, ranuras de `chassis_levels.tres`. La disposición de la ficha se repite una segunda vez sin escena común (D1): P2 abstrae a la tercera. El resaltado no duplica `_changed_slots` (D2) |
| P3 Lógica separada | ✅ | Las reglas de mover siguen en `InventoryRules`; la pantalla solo pide (R-022-11, R-022-18). `_primary_action()` es presentación (D4) |
| P4 Estado por jugador | ✅ | La pantalla no guarda estado del jugador; selección y modo son de la vista y no se guardan |
| P6 Señales | ✅ | `inventory_changed`, `equipment_changed`, `durability_changed`, `slot_pressed`; `%UniqueName` para los nodos |
| P7 Tipado | ✅ | Todo tipado; los tests asignan los `Variant` a variables tipadas antes de los asserts |
| P8 Plataforma | ✅ | Sin comprobaciones de plataforma (R-022-21); atrás por `UIManager` / `handle_back` |
| P11 i18n | ✅ | Todo texto por clave (R-022-20); una clave que sobra se borra (D7) |
| P12 Presupuesto móvil | ✅ | Solo UI; sin `_process`, se repinta por señales |
| P13 Test primero | ✅ | T-022-01 escribe los tests antes de la escena y el script |
| P14 Alcance | ✅ | `ContainerScreen` y `EquipmentPanel` no cambian; nada de arrastrar, ordenar ni descripciones (spec §4) |

## 7. Riesgos y alternativas descartadas

- **Las dos fichas se desalinean con el tiempo** (D1) → los tests de las dos comprueban lo mismo (tamaño fijo,
  controles siempre visibles, mismas claves). Si una tercera pantalla necesita la ficha, se extrae entonces una
  escena con la parte visual (icono, nombre, selector, pista y aviso), como dice la pregunta 5.
- **Tocar una vacía limpia en el inventario pero no en el contenedor** (D9) → la spec 022 lo pide; si se quiere
  igual en las dos, es un cambio de la spec 013 (R-013-14), fuera de este alcance.
- **"Durabilidad —" del boceto** (D8) → se deja vacío. Si se prefiriese el guion, sería una clave nueva
  (`INVENTORY_NO_DURABILITY`) y una línea en `_refresh_card()`.
- **Golpes con la pantalla abierta** → el juego no se pausa con el inventario (spec 005), así que la ficha puede
  cambiar sola: D11 lo cubre con señales y `test_r_022_09_*`.
- **Cambio del contrato de la escena** (`%UseButton`, `%EquipButton`, `%ThrowControls`, `%SelectedDetail` y
  `%Title` desaparecen) → solo los usa `test_inventory_screen.gd` (búsqueda en todo `game/`); `Main` solo usa
  `SCREEN_ID` y las constantes de contexto, que no cambian.
- **API del motor**: no hace falta ninguna nueva; todo lo que se usa (`set_pressed_no_signal`, `flash_slots`,
  `set_empty_cells_pressable`, `set_targets_marked`, `QuantitySelector.set_editable`) ya está en el repo con
  Godot 4.7.2. No hay nada **(verificar)**.
- Descartado: cuatro botones fijos (pregunta 2), escena común de la ficha (D1), mover el resaltado a
  `InventoryRules` para compartirlo con el contenedor (refactor fuera de alcance que D2 hace innecesario).
