# Fuentes de XP y loot sin reclamar

> Además de matar, el robot gana XP al craftear una pieza, al repararla y al coger por primera vez cada pila de botín de
> una caja o del drop de un enemigo. El loot se marca en la pila (`unclaimed_loot`) y el inventario del robot la
> "reclama" al recibirla.
> Specs: [017](../../specs/017-memories-core-slots/spec.md) (sobre [007](../../specs/007-melee-combat/spec.md) y [014](../../specs/014-chassis-level/spec.md)) · Última actualización: spec 017

## Piezas

| Pieza | Tipo | Archivo | Responsabilidad |
|---|---|---|---|
| `XpRewardData` | Recurso | `game/scripts/data/xp_reward_data.gd` | `craft_piece`, `repair_piece`, `loot_stack` |
| `xp_rewards.tres` | `.tres` | `game/resources/progression/xp_rewards.tres` | Valores reales; `Robot.xp_rewards` los recibe por `@export` |
| `ExperienceComponent` | Componente | `game/scripts/components/experience_component.gd` | `reward_craft`, `reward_repair`, `reward_loot` (junto a `reward_kill`); todo por `add_xp` |
| `ItemStack.unclaimed_loot` | Campo | `game/scripts/data/item_stack.gd` | Marca de "pila de botín sin XP dada"; `copy()` la copia |
| `LootSystem` | Sistema puro | `game/scripts/systems/loot_system.gd` | `roll` y `roll_piece` devuelven pilas marcadas |
| `InventoryRules` | Sistema puro | `game/scripts/systems/inventory_rules.gd` | La marca nunca se multiplica: `split`, `add_stack`, `_merge_into` |
| `InventoryComponent` | Componente | `game/scripts/components/inventory_component.gd` | `claims_loot`, señal `loot_claimed(item_id)`, `stack_to_save` / `unclaimed_loot_from_save` |
| `EventBus` | Autoload | `game/scripts/autoload/event_bus.gd` | Hecho nuevo `loot_claimed(item_id, player_uid)` |
| `Robot` | Escena | `game/scenes/entities/robot.gd` | Conecta `item_crafted`, `piece_repaired` y `loot_claimed` a su `Experience`; republica `inventory.loot_claimed` en el bus |

## Cómo funciona

1. **Craftear.** `RepairBench.craft` emite `EventBus.item_crafted(recipe_id, crafter_uid)`; `Robot._on_item_crafted` →
   `reward_craft`: solo si el `result_item` de la receta es `PieceData`. Construir estructuras no da XP; una receta
   desconocida es `push_error`.
2. **Reparar.** `piece_repaired(piece_uid, repairer_uid)` → `reward_repair`, equipada o en el inventario.
3. **Marcar.** `LootSystem.roll` (cajas y drop de enemigo) y `roll_piece` marcan cada pila con `unclaimed_loot`.
4. **Reclamar.** Un inventario con `claims_loot` (solo el de `robot.tscn`) quita la marca la primera vez que una unidad de
   la pila entra por `move_to_slot`, `transfer_to` o `take_from`, también si entra solo parte, y emite `loot_claimed`
   una vez por pila de origen, después de `inventory_changed`. Un movimiento rechazado no reclama nada.
5. **Cobrar.** `Robot._on_inventory_loot_claimed` emite `EventBus.loot_claimed(item_id, player_uid)`;
   `Robot._on_loot_claimed` → `reward_loot`. Otro `player_uid` no da XP (en todas las fuentes).
6. **Sin granja.** Un inventario que reclama **nunca guarda una pila marcada** (`_with_catalog_item`,
   `_stack_from_save`): lo que el jugador deja en un contenedor sale sin marca y no vuelve a dar XP. Un objeto caído por
   muerte o tirado también sale de ese inventario, sin marca.
7. **Una marca por pila.** `split` deja la marca en la parte que sale y la quita del resto; una pila marcada que entra
   la deja en un solo destino por llamada; `remove_from_slots` quita la marca al resto de una ranura que pierde unidades.
8. **Guardar.** Campo opcional `"unclaimed_loot": true` solo en pilas marcadas, en `InventoryComponent.to_save_data`
   (cajas abiertas, cofres) y en `DroppedItem.to_data`; al cargar falta → `false` (`unclaimed_loot_from_save`,
   `DroppedItemSpawner._stack_from_data`). Un Mundo anterior carga sus cajas abiertas y objetos caídos sin XP; las cajas
   cerradas tiran pilas marcadas. Sin `schema_version` nueva ([save.md](save.md)).

## Datos

| Recurso | Clase | Valores desde |
|---|---|---|
| `xp_rewards.tres` | `XpRewardData` | [BALANCE.md §6.2](../../BALANCE.md) |
| XP por muerte | `EnemyData` | [BALANCE.md §6.2](../../BALANCE.md) (no cambia, ver [combat.md](combat.md)) |

## Decisiones

| Decisión | Por qué | Fuente |
|---|---|---|
| Marca en `ItemStack`, no un registro por contenedor | `copy()` ya la lleva por todos los caminos que mueven pilas, como la durabilidad y el `uid` | [plan 017 §1 y D16](../../specs/017-memories-core-slots/plan.md) |
| Solo el inventario del robot reclama (`claims_loot`) | Lo que se deja en un contenedor no debe dar XP otra vez | R-017-37, plan 017 D17 |
| Cada fuente llega por un hecho del bus con `player_uid` | En cooperativo el anfitrión podrá emitirlo por un cliente | plan 017 D19, R-017-40 |
| XP de loot por pila, no por unidad ni por caja | Por unidad obligaba a cambiar los umbrales; por caja no premia coger más | [spec 017, pregunta 10](../../specs/017-memories-core-slots/spec.md) |
| `loot_claimed` no guarda por sí mismo | Caja e inventario se guardan juntos en el siguiente guardado, sin repetir ni perder XP | plan 017 D20, R-017-38 |

## Relación con otros sistemas

Usa [inventory.md](inventory.md), [loot.md](loot.md), [crafting.md](crafting.md) y [chassis_level.md](chassis_level.md)
(la XP sube el nivel y por tanto aprende recuerdos, [engrams.md](engrams.md)). Las muertes por jugador siguen en
[combat.md](combat.md).

## Trampas y límites

- Un camino nuevo que mueva pilas de un contenedor al inventario sin pasar por `move_to_slot`, `transfer_to` o
  `take_from` no reclamaría: se perdería XP, nunca se ganaría de más.
- Dos pilas marcadas que el jugador fusiona dentro de un contenedor dan una sola XP (riesgo aceptado, docstring de `InventoryRules`).
- Subir de nivel con una pantalla de contenedor o de banco abierta hace crecer el inventario; la pantalla lo admite.
- Construir, baterías del generador y vaciar un sitio de cajas no dan XP.
- Discrepancias código vs spec/plan: ninguna.

## Cómo extenderlo

- Otro valor de XP: `xp_rewards.tres` (BALANCE §6.2 primero). Otra fuente: campo en `XpRewardData`, método `reward_*` y
  un hecho del bus con `player_uid` que `Robot` conecte.

## Tests

| Archivo | Verifica |
|---|---|
| `tests/unit/test_xp_reward_data.gd` | Valores frente a BALANCE |
| `tests/unit/test_experience_component.gd` | Craft, reparar y loot dan XP; estructura no; otro jugador no |
| `tests/unit/test_loot_system.gd`, `test_item_stack.gd` | Pilas marcadas; `copy()` |
| `tests/unit/test_inventory_rules.gd`, `test_inventory_component.gd` | Una marca por pila, reclamar una vez, rechazo no reclama, guardado y carga de la marca |
| `tests/unit/test_dropped_item.gd`, `tests/integration/test_dropped_item_spawner.gd` | La marca en objetos caídos |
| `tests/integration/test_robot_xp_sources.gd` | Banco, reparación, cajas, drop de enemigo; devolver y coger no da; muerte y tirar no dan |
| `tests/integration/test_save_load.gd` | Marca en cajas y objetos caídos; Mundo antiguo |
