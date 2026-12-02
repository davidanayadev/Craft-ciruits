# Spec 022 — Pantalla de inventario con ficha de acción fija

| Campo | Valor |
|---|---|
| **Estado** | Hecho (2026-12-02; pruebas manuales M1 en PC y M2 en Android del plan §5.3 correctas, M1 repetida tras la enmienda R-022-22) |
| **Tarea(s) ACTION_PLAN** | Resto de 4.1 (UI de la Fase 4): la pantalla de inventario adopta la ficha de la pantalla de contenedor. No hay tarea propia (pregunta 7) |
| **Fuentes** | PMV.md §10 ("Pantalla de contenedor", "Dividir y colocar pilas", "Dónde se equipa", "Usar baterías portátiles", "Cerrar emergentes tocando fuera") · BALANCE.md §1.3, §6.1, §11 · architecture.md §3, §9.5 · Constitución P2, P3, P8, P11, P13 · specs 005 (R-005-24 a R-005-30), 008 (R-008-38 a R-008-42), 012 (R-012-25, R-012-29, R-012-33), 013 (R-013-12 a R-013-22, pregunta 8), 015 (R-015-34, R-015-35, R-015-52, R-015-53), 018 (pregunta 10), 019 |
| **Depende de** | 005, 008, 012, 013, 015, 018, 019 |
| **Rama** | `feat/022-inventory-screen-action-card` |

## 1. Objetivo

La pantalla de contenedor (spec 013) ya tiene cabeceras con ocupación, una ficha de acción fija y "tocar solo
selecciona". La pantalla de inventario (botón de almacenamiento o Tab) sigue con la disposición anterior: el
selector de cantidad aparece al elegir una pila y empuja los botones, los controles de tirar se ocultan, no se ve
cuántas ranuras quedan y no se puede dividir ni ordenar una pila dentro del propio inventario. Las dos pantallas
que el jugador más usa se manejan distinto. Esta spec da a la pantalla de inventario la misma ficha y las mismas
reglas de toque, tal como se decidió en la spec 013 (pregunta 8) y la spec 018 (pregunta 10).

## 2. Historias

- Como jugador, quiero ver cuántas ranuras me quedan libres sin contarlas, para saber si puedo seguir cogiendo loot.
- Como jugador, quiero que la pantalla de inventario se maneje igual que la de cofres y cajas, para no aprender
  dos formas de mover cosas.
- Como jugador, quiero que la ficha no salte al elegir una pila y que los botones estén siempre en el mismo sitio,
  para no pulsar "Tirar" sin querer.
- Como jugador, quiero partir una pila o cambiarla de ranura dentro de mi inventario, para ordenarlo.

## 3. Requisitos (EARS)

Boceto (horizontal, 1920x1080). La ficha ocupa siempre el mismo sitio y tiene siempre los mismos controles:

```
┌──────────────────────────────────────────────────────────────────────┐
│  INVENTARIO  4/6                        │  EQUIPO                     │
│  ┌────┐┌────┐┌────┐┌────┐┌────┐┌────┐   │  Brazos  ▣ Brazo básico ━━━ │
│  │▣ 3 ││▣ 1 ││▣ 7 ││▣ 1 ││    ││    │   │  Piernas ▣ Pierna básica ━━ │
│  └────┘└────┘└────┘└────┘└────┘└────┘   │  Core    ▣ Core básico ━━━━ │
│                                         │  Daño 10 · Golpes/s 1.2 · … │
├──────────────────────────────────────────────────────────────────────┤
│ ▣ Batería portátil ×3   Durabilidad —   [−] ━━━━●━ [+]  3             │
│ [ Usar ]   [ Colocar… ]   [ Tirar ]                                   │
└──────────────────────────────────────────────────────────────────────┘
Sin selección: "Toca una pila para elegirla"; selector y botones desactivados, nunca ocultos.
Pieza elegida en el inventario: el botón principal es "Equipar" y la ficha enseña "Durabilidad 72/100".
Ranura de equipo elegida: el botón principal es "Quitar"; selector, "Colocar…" y "Tirar", desactivados.
```

### 3.1 Disposición

| ID | Requisito | Fuente |
|---|---|---|
| R-022-01 | WHEN the inventory screen opens, THE screen SHALL show the player's grid under a header with the translated name "Inventory" and its occupancy as used/total slots, the same header as the container screen's player side; THE header SHALL update on `inventory_changed` and when the slot count changes while the screen is open (a level-up, BALANCE §6.1). | R-013-12, R-005-26, BALANCE §1.3, §6.1 — pregunta 1 |
| R-022-02 | THE screen SHALL keep the `EquipmentPanel` of spec 015 beside the grid, inside the same panel, with its slots, durability bars and stats updating while open. Mantiene R-015-33, R-015-53. | R-015-31 a R-015-35, R-015-53 |
| R-022-03 | THE screen SHALL have an action card below the grid and the equipment panel that is always visible with the same size and the same controls whether nothing, an inventory stack or an equipment slot is selected; no control of the card SHALL appear, disappear or move when the selection changes. Sustituye el selector que aparece de R-008-38 y los controles ocultos sin `CONTEXT_THROWER` (plan 008). | R-013-13, PMV §10 ("Pantalla de contenedor") |
| R-022-04 | WHILE no stack and no occupied equipment slot is selected, THE card SHALL show the translated hint to tap a stack, and its quantity selector and every action button SHALL be disabled, never hidden. | R-013-13, R-008-41 |
| R-022-05 | THE card SHALL hold, in this order, the selected item's icon, translated name and quantity, its durability line, the quantity selector of spec 008, a primary action button, a "Place…" button, a "Drop" button and a line for refusals, laid out like the container screen's card. | R-013-13, R-013-14, R-015-52 — preguntas 2 y 5 |

### 3.2 Selección

| ID | Requisito | Fuente |
|---|---|---|
| R-022-06 | WHEN the player taps a stack in the grid, THE screen SHALL select it, highlight its slot and show in the card its icon, translated name and quantity, with the quantity selector set to the whole stack; tapping the selected slot again or an empty slot SHALL clear the selection, and tapping another stack SHALL select that one instead. A tap never drops, uses, equips or moves items. Amplía R-008-38. | R-013-14, R-008-38 |
| R-022-07 | WHEN the selected stack is a piece, THE card SHALL show its durability as current/maximum. Mantiene R-015-52; las rejillas siguen sin barras. | R-015-52 |
| R-022-08 | WHEN the player taps an occupied equipment slot, THE screen SHALL select it, clear any inventory selection and show the equipped piece in the card (icon, translated name, durability); tapping it again or tapping an empty equipment slot SHALL clear the selection. One selection at a time: an inventory slot or an equipment slot, never both. | R-015-34, plan 015 D17 |
| R-022-09 | WHEN the selected stack or equipped piece changes or disappears while the screen is open (used, dropped, broken, unequipped, a level-up), THE screen SHALL update the card and the selector maximum, and SHALL clear the selection and leave the placing mode if the selected stack or piece is gone. | R-005-26, R-015-53, R-013-20 (R-012-35) |

### 3.3 Acciones

| ID | Requisito | Fuente |
|---|---|---|
| R-022-10 | WHILE an inventory stack is selected, THE primary button SHALL name the action that applies: "Use" for a consumable and "Equip" for a piece; WHILE an occupied equipment slot is selected, it SHALL be "Unequip"; for any other selection it SHALL show "Use" and be disabled. | R-012-25, R-015-34 — pregunta 2 |
| R-022-11 | WHEN the player presses the primary button, THE screen SHALL only ask the robot (`request_use_consumable`, `equip` or `unequip`), never change the inventory or the equipment itself. Mantiene R-012-25 y R-015-34. | R-008-42, R-012-25, R-015-34, architecture §3 |
| R-022-12 | WHEN the player presses "Drop" with an inventory stack selected, THE screen SHALL ask the robot to drop the quantity of the selector (`request_throw`); WHILE an equipment slot is selected or nothing is selected, "Drop" SHALL be disabled. Mantiene R-008-39, R-008-41, R-008-42. | R-008-39, R-008-41, R-008-42 |
| R-022-13 | WHEN an inventory stack is selected and the player presses "Place…", THE screen SHALL enter a placing mode that outlines the inventory slots, shows the translated hint to tap the destination slot and turns the button into "Cancel"; tapping another inventory slot SHALL move the chosen quantity there inside the same inventory (adds to the same item, swaps whole stacks with another item, splits into an empty slot) and leave the mode; tapping the origin slot or pressing "Cancel" SHALL leave the mode keeping the selection. | R-013-16, R-012-29, R-012-33, PMV §10 ("Dividir y colocar pilas") — pregunta 3 |
| R-022-14 | WHILE the placing mode is active, THE quantity selector, the primary button and "Drop" SHALL be disabled and the equipment panel SHALL ignore taps. | R-013-16 (plan 013 D10) |
| R-022-15 | WHILE the placing mode is active, the back action (Escape, Android back or a tap outside the panel) SHALL leave the placing mode instead of closing the screen; the storage button and `open_storage` SHALL keep closing the screen as in R-005-24. | R-013-17, R-005-24, R-015-35 |
| R-022-16 | WHEN a placing move is done, THE screen SHALL clear the selection and highlight the slot or slots that received it for the duration of BALANCE §11, but not the origin of a swap; WHEN an equip or unequip is done, THE screen SHALL clear the selection; WHEN a use or a drop leaves part of the stack, THE selection SHALL stay on it. | R-013-19, BALANCE §11 ("Resaltado de la ranura destino") — pregunta 6 |
| R-022-17 | IF a placing move, an equip or an unequip is refused, THEN THE card SHALL show `tr(error_key)` and keep the selection and the mode; a refused use SHALL be shown only by the notice of spec 019 (`use_refused`), not repeated in the card. | R-013-19, R-015-34, R-012-24, spec 019 — pregunta 4 |
| R-022-18 | THE moves of the placing mode SHALL go through `InventoryComponent` and the pure rules of `InventoryRules` (all or nothing with an `ActionResult`), and a piece SHALL keep its durability and `uid`. Mantiene R-013-20. | R-013-20, R-012-31 a R-012-35, Constitución P3 |

### 3.4 Transversales

| ID | Requisito | Fuente |
|---|---|---|
| R-022-19 | THE screen SHALL fit inside the 1920x1080 landscape screen with the maximum inventory slots of BALANCE §6.1, the equipment panel and the card, without scrolling, and keep closing with a tap outside its panel. | R-015-35, BALANCE §6.1, PMV §10 ("Cerrar emergentes tocando fuera"), ADR 0001 |
| R-022-20 | EVERY text of the screen (header, hint, buttons, durability, refusals) SHALL go through translation keys in Spanish and English. | Constitución P11, R-005-30 |
| R-022-21 | THE screen SHALL behave the same with touch and with the mouse, with no platform checks. | Constitución P8, R-013-22 |
| R-022-22 | WHILE a screen other than the placement screen is open, THE HUD "Edit base" button SHALL be hidden, and WHEN that screen closes with the base still loaded it SHALL show again; in edit mode it stays visible, because pressing it leaves the mode. Amplía R-009-59. | M1 (2026-12-02), R-009-59 — pregunta 8 |

Los valores numéricos (ranuras por nivel, duración del resaltado) se citan por su fuente (`BALANCE.md`); el spec
no los fija.

## 4. Fuera de alcance

- La pantalla de contenedor no cambia de comportamiento; si el plan saca a una escena común la parte visual de la
  ficha (pregunta 5), sus tests siguen en verde sin tocarlos.
- Arrastrar y soltar pilas y un botón "dividir a la mitad": descartados en PMV §10 ("Dividir y colocar pilas").
- Botón de ordenar automáticamente el inventario: no lo pide ningún documento.
- Equipar colocando una pieza sobre una celda del equipo, o tirar una pieza equipada sin quitarla: el equipo sigue
  con "Equipar" / "Quitar" (PMV §10, "Dónde se equipa").
- Descripción de los items (`description_key`, spec 005 pregunta 5): queda para la spec que la muestre.
- El botón de consumibles del HUD y la acción `use_consumable` (Q): no cambian (R-012-25, spec 018).
- Sonido al pulsar botones o al mover pilas: ACTION_PLAN 4.3. Animaciones de la pantalla: ACTION_PLAN 4.4.

## 5. Criterio de hecho

- En PC y en Android, abrir el inventario: la cabecera dice "Inventario N/M" y cambia al coger, tirar o subir de
  nivel con la pantalla abierta; la ficha tiene el mismo tamaño y los mismos botones con o sin selección; tocar una
  pila nunca la mueve ni la tira; el botón principal dice "Usar", "Equipar" o "Quitar" según lo elegido.
- "Colocar…" parte una pila en una ranura vacía, la junta con otra del mismo item o la intercambia con otra
  distinta, ilumina el destino, y atrás o tocar fuera sale del modo sin cerrar la pantalla.
- Los tests prueban: cabecera y su actualización, ficha fija sin selección, tocar solo selecciona, botón principal
  por tipo de selección, tirar con la cantidad del selector, modo colocar (mover, partir, intercambiar, cancelar,
  atrás), rechazos en la ficha, la selección tras cada acción y que cabe en 1920x1080 con el máximo de ranuras.
- En la base, con el inventario (o cualquier pantalla salvo la de colocación) abierto, el botón "Editar base" no
  se ve ni tapa el panel; al cerrar la pantalla vuelve, y en modo edición sigue para salir del modo.

## 6. Preguntas abiertas

| # | Pregunta | Propuesta | ¿Bloquea? |
|---|---|---|---|
| 1 | ~~¿Se mantiene el título grande "Inventario" encima de la cabecera?~~ | **Cerrada (2026-12-02)**, como se proponía: la cabecera con ocupación sustituye al título (diría dos veces lo mismo) y el panel de equipo lleva su cabecera "Equipo". La pantalla de contenedor mantiene su título porque nombra el contenedor. | — |
| 2 | ~~¿Un botón por acción o un botón principal que cambia de verbo?~~ | **Cerrada (2026-12-02)**, como se proponía: tres botones fijos, uno principal que nombra la acción que aplica a lo elegido ("Usar", "Equipar" o "Quitar"; "Usar" desactivado para un material), "Colocar…" y "Tirar" (R-022-05, R-022-10). Es la misma idea que el botón de la spec 013 que nombra el destino. Descartado: cuatro botones fijos, con dos casi siempre desactivados. | — |
| 3 | ~~¿El inventario gana "Colocar…" para partir y reordenar pilas dentro de sí mismo?~~ | **Cerrada (2026-12-02)**, como se proponía: sí (R-022-13). PMV §10 decidió que una pila se puede dividir "para colocar sus unidades donde quieras", y `InventoryComponent.move_to_slot` ya admite el mismo inventario como origen y destino. Sin esto, partir una pila obliga a abrir un cofre. | — |
| 4 | ~~¿Un "Usar" rechazado se repite en la ficha?~~ | **Cerrada (2026-12-02)**, como se proponía: no. Ya sale como toast por `use_refused` (spec 019), que se dibuja encima de las pantallas: un solo camino para ese aviso (spec 019). La ficha enseña solo los rechazos que devuelve la acción a la pantalla (colocar, equipar, quitar). | — |
| 5 | ~~¿La ficha se saca a una escena común con la de contenedor?~~ | **Cerrada (2026-12-02)**, como se proponía: lo decide el plan, porque la constitución (P2) abstrae a la tercera repetición. Si la comparte, solo la parte visual (icono, nombre, selector, aviso); el estado y los botones siguen en cada pantalla, que tienen acciones distintas. | — |
| 6 | ~~¿Qué pasa con la selección tras cada acción?~~ | **Cerrada (2026-12-02)**, como se proponía: como hoy, más la regla de la spec 013: colocar y equipar/quitar la limpian; usar y tirar la dejan en lo que quede de la pila, para usar otra batería sin volver a elegirla (R-022-16). | — |
| 7 | ~~No hay tarea en ACTION_PLAN para esto~~ | **Cerrada (2026-12-02)**, como se proponía: se anota en la Tarea 4.1 (como la spec 013 hizo en 1.1 y 2.6) y se marca en PMV §10 ("Pantalla de contenedor") que la pantalla de inventario ya adopta la ficha. | — |
| 8 | ~~El botón "Editar base" tapa el panel del inventario~~ | **Cerrada (2026-12-02)**, decisión del usuario tras M1: con la ficha y el panel de equipo, el panel mide 1488x773 a 1920x1080 y empieza en y=153; el HUD se dibuja encima de las pantallas y "Editar base" ocupa (24,144)-(364,232). Con otra pantalla abierta el botón no hace nada (R-009-59, `BuildFlow`), así que se oculta mientras haya una pantalla abierta que no sea la de colocación (R-022-22). Descartado: encoger o bajar el panel; entre el botón y el de almacenamiento caben 736 px y el panel mide 773, y el control muerto seguiría ahí. | — |
