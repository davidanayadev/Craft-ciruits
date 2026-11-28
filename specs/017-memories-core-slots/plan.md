# Plan 017 — Recuerdos, huecos del Core y fuentes nuevas de XP

| Campo | Valor |
|---|---|
| **Spec** | [spec.md](spec.md) (debe estar *Aprobado*) |
| **Estado** | Planificado (2026-11-27) |

## 1. Enfoque

Tres piezas, en este orden.

**Recuerdos como datos y un componente por jugador.** Un recuerdo es un recurso `EngramData` (id, clave de nombre y
`StatModifier`s), con un `.tres` por cada uno de los 7 de BALANCE §6.3, en el `DataCatalog`. La tabla de niveles
(`ChassisLevelData`) gana dos listas paralelas a las de la spec 014: el recuerdo de cada nivel (o `null`) y si abre un
hueco del Core. El estado del jugador vive en un componente nuevo del robot, `EngramComponent` (aprendidos e
instalados, en el grupo `persistent`); las reglas (huecos activos, si se puede instalar, qué modificadores cuentan)
son el sistema puro `EngramRules`. `Robot` recalcula los stats con los modificadores del equipo **más** los de los
recuerdos instalados en huecos activos, en cada `equipment_changed`, `engrams_changed` o `level_changed`: el cableado
"push" de la spec 015 no cambia, así que movimiento, ataque, batería y desgaste reciben los valores nuevos sin saber
que existen los recuerdos.

**La pestaña del banco.** `BenchScreen` gana una cuarta pestaña, Recuerdos (`BenchEngramSection`), que pide instalar
y quitar a `RepairBench`, como Crear y Reparar. El banco emite un hecho nuevo del `EventBus` (`engram_slot_set`) que
guarda el Mundo.

**XP nueva.** Craftear una pieza y reparar ya son hechos del `EventBus` con `player_uid`: el robot los escucha como
escucha `enemy_killed` y su `ExperienceComponent` suma la XP de un recurso nuevo (`XpRewardData`). Para el loot, cada
pila de una tirada (caja o enemigo) nace marcada como **loot sin reclamar** (`ItemStack.unclaimed_loot`). La marca
viaja con la pila por todos los caminos que ya la copian, se guarda con la caja y con el objeto caído, y se pierde
la primera vez que una unidad entra en un inventario que **reclama loot** (solo el del robot): ese inventario
emite `loot_claimed` una vez por pila de origen, el robot lo publica en el `EventBus` (`loot_claimed`) y lo cobra
como XP. Lo que el jugador deja en un contenedor sale de su inventario, que nunca tiene marcas, así que no da XP.

**Alternativa principal descartada** para el loot: guardar en cada contenedor qué pilas de su tirada original no han
dado XP (por índice o por id). Obliga a seguir la identidad de una pila a través de `move_to_slot`, `transfer`,
`split` y las fusiones, que hoy no la conservan, y a un formato de guardado propio por contenedor. La marca en
`ItemStack` va gratis por `copy()`, que ya usan todos esos caminos (lo mismo que la durabilidad y el `uid`, spec 011).

### 1.1 Decisiones del plan

| # | Decisión | Por qué |
|---|---|---|
| D1 | **Nombre en código: `Engram`** (pregunta 15: se evita `Memory`). `EngramData`, `EngramComponent`, `EngramRules`, `BenchEngramSection`; nodo `Engrams` en `robot.tscn`; ids `snake_case` en inglés (`efficient_cell`…); claves `ENGRAM_*`. En los textos del jugador sigue siendo "Recuerdo" / "Memory". | Un engrama es la huella física de un recuerdo: nombra lo mismo sin chocar con "memoria" (RAM, `OS.get_static_memory_usage`) al buscar en el código. |
| D2 | **`EngramData`** (`scripts/data/engram_data.gd`): `id: StringName`, `name_key: StringName`, `modifiers: Array[StatModifier]`. Sin icono ni texto de efecto (pregunta 8: el efecto se genera de los modificadores, D13). Un porcentaje es `MULTIPLY` con `1 + p` (−20 % → 0.8), un valor absoluto es `ADD`; ningún recuerdo usa `SET`, que pisaría el valor de la pieza (test). | R-017-01, R-017-02. Con `SET` → `ADD` → `MULTIPLY` (spec 015) el recuerdo se aplica sobre lo que da la pieza, también con otro Core o pierna de v1.1. |
| D3 | **Los 7 `.tres`** en `resources/engrams/` (§4) y `DataCatalog.engrams: Array[EngramData]` con `has_engram`, `get_engram` (y `DataRegistry.get_engram`) indexados como los demás (`_index`, ids únicos). | R-017-01, architecture §8. |
| D4 | **Recompensa por nivel en `ChassisLevelData`**, como dos listas paralelas a `xp_required` / `inventory_slots` (estilo de la spec 014): `level_engrams: Array[EngramData]` (`null` donde el nivel abre un hueco) y `opens_core_slot: Array[bool]`. Métodos: `get_engram(level) -> EngramData`, `get_engram_level(engram_id) -> int` (0 si ninguno), `get_open_core_slots(level) -> int` (huecos abiertos por ese nivel y los de debajo), `get_core_slot_count() -> int` (total de la tabla) y `get_core_slot_level(slot) -> int` (nivel que abre ese hueco). | R-017-03, R-017-05. Descartado: una lista de subrecursos `LevelRewardData`; más clases para dos campos, y el `.tres` deja de leerse como la tabla de BALANCE §6.1. |
| D5 | **`validate_rewards(catalog)` aparte de `validate()`**. `validate()` (spec 014) no cambia: `ChassisLevelSystem` la llama en cada cálculo de nivel y las tablas hechas a mano de los tests de la spec 014 no tienen recompensas. `validate_rewards(catalog: DataCatalog) -> PackedStringArray` rechaza: listas de otro tamaño que `inventory_slots`, un nivel sin recompensa o con dos, un recuerdo en dos niveles, un recuerdo que no está en el catálogo y un catálogo `null`. `EngramComponent` la llama al recibir la tabla; si no está vacía, `push_error` y se comporta como sin tabla (nada aprendido, 0 huecos). | R-017-04 sin romper los contratos de la spec 014: una tabla de recompensas mal hecha no debe bajar el nivel del chasis. |
| D6 | **`PieceData.engram_slots: int = 0`**, los huecos que sostiene la pieza; `basic_core.tres` = 3 (BALANCE §4.2, §6.3). Un test exige 0 en toda pieza que no sea `CORE`. | R-017-06. El número de huecos de un Core es dato de la pieza (Cores de v1.1, SPECS §15). |
| D7 | **`XpRewardData`** (`scripts/data/xp_reward_data.gd`, `resources/progression/xp_rewards.tres`): `craft_piece`, `repair_piece`, `loot_stack` (`int`). `Robot` lo recibe por `@export var xp_rewards` (como `chassis_levels`) y lo pasa a `ExperienceComponent`. La XP de matar sigue en cada `EnemyData`. | R-017-07, P2, P5. |
| D8 | **`EngramRules`** (`scripts/systems/engram_rules.gd`, puro). `active_slot_count(open_slots, core)`: `core == null` → 0; si no, `mini(open_slots, core.engram_slots)`. Los huecos activos son siempre los primeros (índices `0..n-1`): se abren en orden y un Core de v1.1 con menos huecos apaga los últimos. `check_install(learned, installed, slot, engram, active_slots) -> ActionResult` con `ERR_ENGRAM_NOT_LEARNED`, `ERR_ENGRAM_ALREADY_INSTALLED` (también en el mismo hueco), `ERR_ENGRAM_SLOT_NOT_ACTIVE`; hueco fuera de rango o recuerdo `null` → `push_error`, `ERR_INVALID_REQUEST`. `active_modifiers(installed, active_slots)`: los modificadores de los instalados en los huecos activos, en orden de hueco. Las dos funciones limitan `active_slots` a `installed.size()`: con una tabla de recompensas inválida el componente tiene 0 huecos (D5) aunque la tabla diga otra cosa (revisión de `architecture-guardian`). `learned_up_to(level, levels)`: los recuerdos de los niveles `1..level`. | R-017-12, R-017-18, R-017-21, R-017-24, P3. |
| D9 | **`EngramComponent`** (`scripts/components/engram_component.gd`, nodo `Engrams` de `robot.tscn`, grupo `persistent`): aprendidos (`Array[EngramData]`, en orden de aprendizaje) e instalados (`Array[EngramData]` de tamaño `get_core_slot_count()`, `null` = libre). Recibe la tabla con `set_level_table(levels)` y el catálogo como `EquipmentComponent` (`DataRegistry` si se deja `null`). No lee el nivel ni el Core: quien lo usa le pasa `level` y `active_slots`. Señales: `engrams_changed` (estado: aprendidos o instalados cambiaron; también al cargar) y `engram_learned(engram)` (hecho local, nunca al cargar). | R-017-11, R-017-15 a R-017-19, R-017-27, P4. Mismo patrón que `ExperienceComponent` y `EquipmentComponent`: sin autoloads más que el catálogo por defecto. |
| D10 | **Aprender y anunciar.** `learn_up_to(level) -> Array[EngramData]` aprende sin hecho los recuerdos de `1..level` que faltan (un `engrams_changed` si aprendió alguno) y **sustituye** la lista pendiente por ellos, también por una vacía (nunca acumula: si no, lo aprendido en `_ready` o en la carga de un Mundo sin la parte se anunciaría en la siguiente subida; dicho en su docstring); `announce_learned()` emite `engram_learned` por cada uno de ellos y los olvida. `Robot` llama a `learn_up_to` en `level_changed` (también al cargar y en `_ready`) y a `announce_learned` en `level_up`. Funciona porque `ExperienceComponent.add_xp` emite siempre `level_changed` justo antes de `level_up` (plan 014 D4): la lista que anuncia `level_up` es la del `level_changed` de esa misma subida, y un `level_changed` de carga se sobrescribe en la siguiente. `from_save_data` también la vacía. | R-017-09, R-017-10, R-017-29 (nunca el hecho al cargar). Descartado: añadir `previous_level` a `level_up` (cambia el contrato de la spec 014 y a sus oyentes) o aprender solo en `level_up` (al cargar no hay `level_up` y R-017-31 necesita los del nivel). |
| D11 | **Instalar.** `EngramComponent.install(slot, engram_id, active_slots)` y `uninstall(slot)` → `ActionResult`; la regla es `EngramRules.check_install`; reemplazar es instalar en un hueco ocupado (el anterior sigue aprendido). `uninstall` de un hueco vacío → `ERR_ENGRAM_SLOT_EMPTY`; se puede quitar de un hueco inactivo (pregunta 6). Un rechazo no cambia nada ni emite nada. `Robot.install_engram(slot, engram_id)` / `uninstall_engram(slot)` calculan los huecos activos (`get_active_engram_slots()`) y delegan; no miran la batería (la spec no lo pide, P1: un robot agotado está muerto y no llega al banco). `RepairBench.install_engram(player, slot, engram_id)` / `uninstall_engram(player, slot)` son los únicos que los llaman (test que lo busca en los scripts) y, si sale bien, emiten `EventBus.engram_slot_set(slot, engram_id, player_uid)` (`&""` al quitar). Ningún paso toca inventario ni batería. | R-017-13, R-017-15 a R-017-20, architecture §3 regla 2 (la UI pide), §9.2. |
| D12 | **Stats.** `Robot._recompute_stats()`: `stats.recompute(equipment.get_modifiers() + engrams.get_active_modifiers(get_active_engram_slots()))`, con `get_active_engram_slots() = mini(EngramRules.active_slot_count(chassis_levels.get_open_core_slots(level), Core equipado), engrams.get_slot_count())`. `equipment_changed` recalcula siempre (como hoy). `engrams_changed` y `level_changed` recalculan **solo si cambian los modificadores activos de los recuerdos** respecto a los últimos aplicados (`Robot` guarda esa lista): aprender sin instalar o abrir un hueco vacío no cambia ningún stat, y una carga del mismo Mundo no recalcula más que en su `equipment_changed`. Así cada instalación, cambio de Core o subida que activa un recuerdo emite un solo `stats_changed`, y `test_r_015_39_load_emits_equipment_and_stats` (un `stats_changed` en la segunda carga) sigue igual. Lectura de R-017-23: "recalcula una vez" cuando el cambio afecta a los stats; si no los afecta, no recalcula (revisión de `architecture-guardian`, bloqueo 2, opción a). `StatsComponent`, `StatsCalculator` y los consumidores no cambian. | R-017-21 a R-017-24, R-017-26 (el panel ya sigue `stats_changed`), R-015-39 sin tocar. Descartado: rebajar R-015-39 a "al menos una vez" (debilita un test de otra spec, P13). |
| D13 | **Orden de carga del robot.** Los nodos persistentes de `robot.tscn` pasan a `Equipment`, `Experience`, `Engrams`, `BatteryComponent`, `InventoryComponent`, `Location` (`Experience` sube por encima de la batería; sigue antes del inventario, R-014-16). Así, cuando la batería lee su carga, la máxima ya incluye Batería ampliada; la carga pendiente de la spec 012 (D11) solo sobrevive a la **primera** `_apply_maximum`, y un recálculo intermedio sin el recuerdo la recortaría. Los stats no dependen del orden: cada carga recalcula con el estado completo de ese momento (test con las partes en orden inverso). | R-017-29, R-017-30, architecture §10.2. |
| D14 | **Guardado de recuerdos**, clave `engrams`: `{"learned": ["efficient_cell", …], "installed": ["efficient_cell", null, null]}`. Nada derivado (huecos abiertos ni activos). Carga: aprendidos = guardados válidos ∪ `learned_up_to(nivel conocido)` (el último `learn_up_to`; si `Experience` carga después, su `level_changed` añade los que falten); instalados: se descartan con `push_error` un id fuera del catálogo, uno no aprendido, uno repetido (el segundo) y un índice ≥ `get_core_slot_count()`; el resto carga. Sin la lista `learned` o con `installed` que no es lista → `push_error`, sin cambio. Un `engrams_changed` por carga válida, nunca `engram_learned`. Un Mundo sin la parte no llama a `from_save_data` (`SaveManager._apply_world`): el robot conserva lo aprendido en `_ready` y el `level_changed` de la carga de `Experience` añade lo de su nivel. Sin `schema_version` nueva. | R-017-28, R-017-29, R-017-31, R-017-32, architecture §10.2. |
| D15 | **XP de craftear y reparar** en `ExperienceComponent`, junto a `reward_kill`: `reward_craft(recipe_id, crafter_uid, owner_uid, catalog, rewards)` (receta del catálogo con `result_item` `PieceData` → `rewards.craft_piece`; estructura u otro objeto → nada; receta desconocida → `push_error`) y `reward_repair(repairer_uid, owner_uid, rewards)`. `Robot` conecta `EventBus.item_crafted` y `piece_repaired`. Otro `player_uid` → nada. Todo por `add_xp`. | R-017-34, R-017-35, R-017-40. |
| D16 | **Marca de loot.** `ItemStack.unclaimed_loot: bool = false`, copiada por `copy()`. `LootSystem.roll` y `roll_piece` devuelven todas sus pilas marcadas (sirven a cajas y enemigos, y un enemigo solo suelta al morir a manos de un jugador, R-008-35). Reglas en `InventoryRules`: (a) `split` deja la marca en la parte que sale y la quita del resto; (b) una pila marcada que entra deja su marca en **un solo** destino por llamada: la primera ranura que recibe unidades, parcial (`_merge_into`, `_fill_partial_stacks`) o vacía (`_fill_empty_slots`); `add_stack` pasa de `_fill_partial_stacks` a `_fill_empty_slots` si la marca ya se colocó; un destino ya marcado sigue marcado; (c) `_merge_into` lee la marca del origen **antes** de su `split`, cuya parte devuelta descarta. Así, partir y repartir una pila nunca multiplica la XP (revisión de `architecture-guardian`, bloqueo 1: un objeto caído restaurado por `add_stacks` repartía una pila marcada entre una parcial y una ranura vacía). Dos pilas marcadas que el jugador fusiona dentro de un contenedor dan una XP (riesgo aceptado, §7). | R-017-36, R-017-37. |
| D17 | **Inventario que reclama.** `InventoryComponent` gana `@export var claims_loot: bool = false` (`true` solo en el `InventoryComponent` de `robot.tscn`) y la señal de hecho `loot_claimed(item_id: StringName)`, una por pila de origen, después de los `inventory_changed`. `move_to_slot` y `transfer_to`: si el destino reclama, antes de aplicar la regla a las copias se quita la marca a la pila de origen (con ella, también al resto que se queda) y se apunta; si el origen reclama (un intercambio que trae la pila del contenedor), tras la regla se quita la marca de las pilas que llegaron enteras. `take_from`: quita la marca en las copias ofrecidas y apunta las que dieron alguna unidad; `remove_from_slots` del origen quita la marca al resto de una ranura que pierde unidades (la regla (a) en el componente). Una regla rechazada no apunta nada. **Guarda única**: en un inventario que reclama, `_with_catalog_item` (por donde pasan todas sus escrituras: `add`, `add_stacks`, `take_from`, `take_amount_from`, `exchange_slot` y `_normalized` de `move_to_slot`/`transfer_to`) quita la marca, y `_stack_from_save` la ignora: nunca guarda una pila marcada, aunque un camino futuro olvide reclamar (se perdería XP, nunca se ganaría de más). `take_amount_from` hoy solo lleva del robot a un objeto caído, así que no reclama. | R-017-36, R-017-37. Todo con los métodos que ya usa la pantalla de contenedor (`move_to_slot`, `transfer_to`, `take_from`), que no cambia. Sin ampliar la excepción de architecture §3 regla 3: `take_from` solo llama al `remove_from_slots` público del origen. |
| D18 | **Guardado de la marca**: campo opcional `"unclaimed_loot": true` solo en las pilas marcadas, en `InventoryComponent.to_save_data` (cajas abiertas, cofres) y en `DroppedItem.to_data` (objetos caídos); al cargar (`_stack_from_save`, `DroppedItemSpawner._stack_from_data`) falta → `false`, un valor que no es `bool` → `push_error` y `false`. Un Mundo anterior a esta spec carga sus cajas abiertas y objetos caídos sin XP y las cajas cerradas tiran pilas marcadas. Sin `schema_version` nueva. | R-017-38, R-017-39, architecture §10.2 (campo opcional). |
| D19 | **XP de loot.** `Robot` conecta `inventory.loot_claimed` y lo publica como `EventBus.loot_claimed(item_id, player_uid)`; aparte escucha `EventBus.loot_claimed` y llama a `experience.reward_loot(looter_uid, player_uid, xp_rewards)`. Todas las fuentes de XP llegan así por un hecho del bus con `player_uid` (en cooperativo el anfitrión puede emitirlo por un cliente). | R-017-36, R-017-40, architecture §7. |
| D20 | **Eventos nuevos del `EventBus`** (tabla de architecture §7): `engram_slot_set(slot: int, engram_id: StringName, player_uid: String)`, de `RepairBench`, lo escucha el guardado (`SaveManager.REASON_ENGRAM_SLOT_SET`); `loot_claimed(item_id: StringName, player_uid: String)`, de `Robot`, lo escucha la progresión. `loot_claimed` no guarda: la caja y el inventario se guardan juntos en el siguiente guardado, así que cerrar a medias no repite ni pierde XP (R-017-38). | R-017-20, R-017-36. Nombres de hecho, no `*_changed` (architecture §7). |
| D21 | **Pestaña Recuerdos** (`scenes/ui/bench_engram_section.gd`, nodo `%EngramSection` en `bench_screen.tscn`, `BenchScreen.Tab.ENGRAMS` al final, título `ENGRAMS_TITLE`). Arriba, un botón por hueco (`get_core_slot_count()`), que se selecciona al tocarlo, con "Hueco n" y su estado: el recuerdo instalado (y "Inactivo" si el hueco no está activo), "Libre", "Se abre en el nivel N" o "Inactivo sin Core"; por defecto el primer hueco activo. Un botón "Quitar" para el hueco elegido. Debajo, un `BenchEntry` por recuerdo en orden de nivel (sin icono ni coste): aprendido → nombre, líneas de efecto y "Instalado en el hueco n"; no aprendido → nombre y "Se aprende en el nivel N". Su botón "Instalar" (o "Cambiar" si el hueco elegido está ocupado) se bloquea con la razón de `EngramRules.check_install` para el hueco elegido. Sigue `engrams_changed`, `equipment_changed` y `level_changed` mientras está abierta, nunca `_process`. | R-017-13, R-017-14, pregunta 7, architecture §9.5. Reutiliza `BenchEntry` (acepta icono `null`, detalle y coste vacíos). |
| D22 | **Texto del efecto** (pregunta 8): una línea por modificador, montada en la sección con `tr()`: nombre del stat (`STAT_NAME_<ID>`, una clave por cada id de `StatIds.ALL`) y `ENGRAM_EFFECT_MULTIPLY` (`"%s %s%%"`, el porcentaje `roundi((value - 1) * 100)` con signo) o `ENGRAM_EFFECT_ADD` (`"%s %s"`, el valor con signo y sin ceros de más: entero → `str(roundi(value))`, si no `String.num(value)`; verificado en T-017-01, §7). Cambiar un valor solo toca el `.tres`. | R-017-08, P11. |
| D23 | Sin `RulesetData` nuevo (pregunta 13), sin `schema_version`, sin autoload nuevo, sin HUD nuevo (la XP ya se ve en el HUD de depuración). Al cerrar: `architecture.md` (§6, §7, §8, §9.3, §9.4, §10.2), CLAUDE.md y `docs/systems/` (`system-documenter spec 017`). | P14. |

## 2. Archivos

| Archivo (`game/…`) | Nuevo / Cambia | Responsabilidad |
|---|---|---|
| `scripts/data/engram_data.gd` | Nuevo | `EngramData` (D2) |
| `scripts/data/xp_reward_data.gd` | Nuevo | `XpRewardData` (D7) |
| `scripts/data/chassis_level_data.gd` | Cambia | `level_engrams`, `opens_core_slot`, `validate_rewards` y consultas (D4, D5) |
| `scripts/data/piece_data.gd` | Cambia | `engram_slots` (D6) |
| `scripts/data/item_stack.gd` | Cambia | `unclaimed_loot` y su copia (D16) |
| `scripts/data/data_catalog.gd` | Cambia | `engrams`, `has_engram`, `get_engram` (D3) |
| `scripts/autoload/data_registry.gd` | Cambia | `get_engram` (D3) |
| `scripts/autoload/event_bus.gd` | Cambia | `engram_slot_set`, `loot_claimed` (D20) |
| `scripts/autoload/save_manager.gd` | Cambia | `REASON_ENGRAM_SLOT_SET` y su conexión (D20) |
| `scripts/systems/engram_rules.gd` | Nuevo | Reglas puras de huecos e instalación (D8) |
| `scripts/systems/inventory_rules.gd` | Cambia | Marca en `split`, fusiones y ranuras nuevas (D16) |
| `scripts/systems/loot_system.gd` | Cambia | Pilas de `roll` y `roll_piece` marcadas (D16) |
| `scripts/components/engram_component.gd` | Nuevo | Aprendidos e instalados, guardado (D9-D11, D14) |
| `scripts/components/experience_component.gd` | Cambia | `reward_craft`, `reward_repair`, `reward_loot` (D15, D19) |
| `scripts/components/inventory_component.gd` | Cambia | `claims_loot`, `loot_claimed`, marca al mover, quitar y guardar (D17, D18) |
| `scenes/entities/robot.gd` | Cambia | Recuerdos, recálculo, instalar, fuentes de XP (D10-D12, D15, D19) |
| `scenes/entities/robot.tscn` | Cambia | Nodo `Engrams`, orden persistente, `claims_loot`, `xp_rewards` (D13, D17) |
| `scenes/entities/dropped_item.gd` | Cambia | `unclaimed_loot` en `to_data` (D18) |
| `scenes/entities/dropped_item_spawner.gd` | Cambia | `unclaimed_loot` en `_stack_from_data` (D18) |
| `scenes/base/repair_bench.gd` | Cambia | `install_engram`, `uninstall_engram` (D11) |
| `scenes/ui/bench_screen.gd`, `bench_screen.tscn` | Cambia | Cuarta pestaña (D21) |
| `scenes/ui/bench_engram_section.gd` | Nuevo | Pestaña Recuerdos (D21, D22) |
| `resources/engrams/*.tres` (7) | Nuevo | Recuerdos de BALANCE §6.3 (§4) |
| `resources/progression/chassis_levels.tres` | Cambia | Recompensas de BALANCE §6.1 (§4) |
| `resources/progression/xp_rewards.tres` | Nuevo | XP de BALANCE §6.2 (§4) |
| `resources/pieces/basic_core.tres` | Cambia | `engram_slots = 3` |
| `resources/data_catalog.tres` | Cambia | `engrams` |
| `i18n/strings.csv` | Cambia | Claves nuevas ES + EN (§4) |
| `tests/unit/test_engram_resources.gd`, `test_engram_rules.gd`, `test_engram_component.gd`, `test_xp_reward_data.gd` | Nuevo | §5 |
| `tests/integration/test_robot_engrams.gd`, `test_robot_xp_sources.gd` | Nuevo | §5 |
| `tests/unit/test_chassis_level_data.gd`, `test_piece_resources.gd`, `test_data_catalog.gd`, `test_item_stack.gd`, `test_inventory_rules.gd`, `test_inventory_component.gd`, `test_loot_system.gd`, `test_experience_component.gd`, `test_event_bus.gd`, `test_bench_screen.gd`, `test_repair_bench.gd`, `test_inventory_screen.gd`, `test_dropped_item.gd` | Cambian | §5 |
| `tests/integration/test_save_load.gd`, `test_save_triggers.gd`, `test_death_controller.gd`, `test_dropped_item_spawner.gd` | Cambian | §5 |

## 3. Contratos

```gdscript
# scripts/data/engram_data.gd
class_name EngramData
extends Resource
## A memory (spec 017): a passive upgrade made of stat modifiers, learned at a
## chassis level and active only while installed in an active Core slot.
## A percentage is a MULTIPLY (1 + p), an absolute change an ADD; never SET (D2).
@export var id: StringName
@export var name_key: StringName
@export var modifiers: Array[StatModifier] = []


# scripts/data/xp_reward_data.gd
class_name XpRewardData
extends Resource
## XP of the sources that are not kills (BALANCE §6.2, spec 017).
@export var craft_piece: int = 0
@export var repair_piece: int = 0
## Once per looted stack (R-017-36).
@export var loot_stack: int = 0


# scripts/data/chassis_level_data.gd (añade)
## Memory taught at each level, level 1 first; null where the level opens a Core slot (BALANCE §6.1).
@export var level_engrams: Array[EngramData] = []
## Whether each level opens a Core slot, level 1 first (BALANCE §6.1).
@export var opens_core_slot: Array[bool] = []
## Empty when valid (R-017-04): same size as inventory_slots, one reward per
## level, no memory twice, every memory in catalog, catalog not null.
func validate_rewards(catalog: DataCatalog) -> PackedStringArray
## Outside 1..get_level_count() → push_error and null / 0, like get_inventory_slots().
func get_engram(level: int) -> EngramData
## 0 when no level teaches it.
func get_engram_level(engram_id: StringName) -> int
func get_open_core_slots(level: int) -> int
func get_core_slot_count() -> int
## Outside 0..get_core_slot_count() - 1 → push_error and 0.
func get_core_slot_level(slot: int) -> int


# scripts/data/piece_data.gd (añade)
## Memory slots it supports (BALANCE §4.2, §6.3); 0 for arms and legs.
@export var engram_slots: int = 0


# scripts/data/item_stack.gd (añade; copy() la copia)
## A stack of a box roll or an enemy drop whose loot XP was not given yet (spec 017, D16).
var unclaimed_loot: bool = false


# scripts/data/data_catalog.gd (añade) · scripts/autoload/data_registry.gd (añade get_engram)
@export var engrams: Array[EngramData] = []
func has_engram(id: StringName) -> bool
func get_engram(id: StringName) -> EngramData   # unknown → push_error, null


# scripts/systems/engram_rules.gd
class_name EngramRules
extends RefCounted
const ERR_ENGRAM_NOT_LEARNED := &"ERR_ENGRAM_NOT_LEARNED"
const ERR_ENGRAM_ALREADY_INSTALLED := &"ERR_ENGRAM_ALREADY_INSTALLED"
const ERR_ENGRAM_SLOT_NOT_ACTIVE := &"ERR_ENGRAM_SLOT_NOT_ACTIVE"
const ERR_ENGRAM_SLOT_EMPTY := &"ERR_ENGRAM_SLOT_EMPTY"
## No Core → 0; else mini(open_slots, its engram_slots). Active slots are 0..n-1.
static func active_slot_count(open_slots: int, core: ItemStack) -> int
static func check_install(
	learned: Array[EngramData], installed: Array[EngramData], slot: int, engram: EngramData,
	active_slots: int
) -> ActionResult
## Modifiers of the engrams installed in slots 0..active_slots - 1, slot order.
static func active_modifiers(installed: Array[EngramData], active_slots: int) -> Array[StatModifier]
## Memories of levels 1..level, level order; invalid table → push_error, empty.
static func learned_up_to(level: int, levels: ChassisLevelData, catalog: DataCatalog) -> Array[EngramData]


# scripts/components/engram_component.gd
class_name EngramComponent
extends Node
## State: learned or installed memories changed; once per change and per valid load.
signal engrams_changed
## Fact: a memory was learned by a level-up (R-017-10). Never on load.
signal engram_learned(engram: EngramData)
const SAVE_KEY := &"engrams"
var catalog: DataCatalog = null        # DataRegistry's when null at _ready()
func set_level_table(levels: ChassisLevelData) -> void   # sizes the slots; invalid rewards → push_error, none
## New ones, no fact; engrams_changed if any. Replaces the pending list, also with an empty one (D10).
func learn_up_to(level: int) -> Array[EngramData]
## engram_learned per entry of the pending list, then empties it. Robot calls it on level_up, which
## ExperienceComponent emits right after level_changed (plan 014 D4).
func announce_learned() -> void
func install(slot: int, engram_id: StringName, active_slots: int) -> ActionResult
func uninstall(slot: int) -> ActionResult
func get_learned() -> Array[EngramData]                  # copy, learning order
func get_installed() -> Array[EngramData]                # copy, one entry per slot, null = free
func get_slot_count() -> int
func get_active_modifiers(active_slots: int) -> Array[StatModifier]
func get_save_key() -> StringName
func to_save_data() -> Dictionary                        # {"learned": [id], "installed": [id or null]}
func from_save_data(data: Dictionary) -> void


# scripts/components/experience_component.gd (añade)
func reward_craft(
	recipe_id: StringName, crafter_uid: String, owner_uid: String, catalog: DataCatalog,
	rewards: XpRewardData
) -> void
func reward_repair(repairer_uid: String, owner_uid: String, rewards: XpRewardData) -> void
func reward_loot(looter_uid: String, owner_uid: String, rewards: XpRewardData) -> void


# scripts/components/inventory_component.gd (añade)
## Fact: a looted stack gave its first unit to this inventory (R-017-36); once per
## origin stack, after inventory_changed. Only when claims_loot.
signal loot_claimed(item_id: StringName)
## True only for a player's inventory (robot.tscn): it never holds unclaimed loot (D17).
@export var claims_loot: bool = false


# scripts/autoload/event_bus.gd (añade)
## A player installed (engram_id) or freed (&"") a Core slot at the bench. Emitted by RepairBench; the save listens.
signal engram_slot_set(slot: int, engram_id: StringName, player_uid: String)
## A looted stack reached a player's inventory for the first time. Emitted by Robot; progression listens.
signal loot_claimed(item_id: StringName, player_uid: String)


# scenes/entities/robot.gd (añade)
@export var xp_rewards: XpRewardData
@onready var engrams: EngramComponent = %Engrams
func get_active_engram_slots() -> int
func install_engram(slot: int, engram_id: StringName) -> ActionResult
func uninstall_engram(slot: int) -> ActionResult


# scenes/base/repair_bench.gd (añade)
func install_engram(player: Robot, slot: int, engram_id: StringName) -> ActionResult
func uninstall_engram(player: Robot, slot: int) -> ActionResult


# scenes/ui/bench_screen.gd (cambia)
enum Tab { BUILD, CRAFT, REPAIR, ENGRAMS }
const TAB_TITLE_KEYS: Array[StringName] = [&"BUILD_TITLE", &"CRAFT_TITLE", &"REPAIR_TITLE", &"ENGRAMS_TITLE"]

# scenes/ui/bench_engram_section.gd
class_name BenchEngramSection
extends VBoxContainer
func setup(player: Robot, bench: RepairBench) -> void
func refresh() -> void
func select_slot(slot: int) -> void
func get_selected_slot() -> int
```

## 4. Datos

| Recurso / `.tres` | Campos | Valores desde |
|---|---|---|
| `resources/engrams/efficient_cell.tres` | `ENGRAM_EFFICIENT_CELL`; `passive_drain` ×0.8 | BALANCE §6.3 |
| `resources/engrams/agile_servos.tres` | `ENGRAM_AGILE_SERVOS`; `walk_speed`, `run_speed`, `walk_drain`, `run_drain` ×1.1 | BALANCE §6.3 |
| `resources/engrams/reinforced_fist.tres` | `ENGRAM_REINFORCED_FIST`; `attack_damage` ×1.5, `battery_per_swing` ×1.2 | BALANCE §6.3 |
| `resources/engrams/economic_strike.tres` | `ENGRAM_ECONOMIC_STRIKE`; `battery_per_swing` ×0.5 | BALANCE §6.3 |
| `resources/engrams/extended_battery.tres` | `ENGRAM_EXTENDED_BATTERY`; `max_battery` +15 | BALANCE §6.3 |
| `resources/engrams/efficient_stride.tres` | `ENGRAM_EFFICIENT_STRIDE`; `walk_drain`, `run_drain` ×0.7 | BALANCE §6.3 |
| `resources/engrams/reinforced_chassis.tres` | `ENGRAM_REINFORCED_CHASSIS`; `durability_per_hit` +(−1) | BALANCE §6.3, §4.1 |
| `chassis_levels.tres` | `level_engrams` = [efficient_cell, null, agile_servos, reinforced_fist, economic_strike, null, extended_battery, efficient_stride, reinforced_chassis, null]; `opens_core_slot` = [no, sí, no, no, no, sí, no, no, no, sí] | BALANCE §6.1 |
| `basic_core.tres` | `engram_slots` = 3 | BALANCE §4.2, §6.3 |
| `xp_rewards.tres` | `craft_piece` 5, `repair_piece` 3, `loot_stack` 1 | BALANCE §6.2 |
| `data_catalog.tres` | `engrams` = los 7 | — |
| `i18n/strings.csv` | `ENGRAMS_TITLE`; 7 `ENGRAM_<ID>`; 10 `STAT_NAME_<ID>`; `ENGRAM_EFFECT_MULTIPLY`, `ENGRAM_EFFECT_ADD`; `ENGRAM_SLOT` ("Hueco %d"), `ENGRAM_SLOT_FREE`, `ENGRAM_SLOT_CLOSED` (nivel %d), `ENGRAM_SLOT_NO_CORE`, `ENGRAM_SLOT_INACTIVE`; `ENGRAM_INSTALL`, `ENGRAM_REPLACE`, `ENGRAM_UNINSTALL`; `ENGRAM_INSTALLED_IN` (hueco %d), `ENGRAM_LOCKED` (nivel %d); los 4 `ERR_ENGRAM_*` de D8 | Textos ES de BALANCE §6.3 (nombres) y PMV §6.3 |

Resultados que fijan los tests (BALANCE §6.3, con las piezas de §4.2): Célula eficiente con Core básico, consumo
pasivo 0.08; Puño reforzado + Golpe económico, 0.6 por golpe; Servos ágiles + Zancada eficiente con Piernas básicas,
andar 0.0385/s y velocidad 3.3 m/s; Puño reforzado con un brazo, daño 8 (7.5 redondeado); Batería ampliada con Core
básico, máxima 115; Chasis reforzado, desgaste 4 por golpe.

## 5. Verificación

| Requisito | Test (`game/tests/…`) o paso manual |
|---|---|
| R-017-01 | `unit/test_engram_resources.gd::test_r_017_01_seven_engrams_in_catalog`, `::test_r_017_01_every_engram_file_in_catalog`, `::test_r_017_01_unique_ids`; `unit/test_data_catalog.gd::test_r_017_01_get_engram_by_id`, `::test_r_017_01_unknown_engram_reports_error` |
| R-017-02 | `unit/test_engram_resources.gd::test_r_017_02_modifiers_match_balance`, `::test_r_017_02_every_modifier_names_a_base_stat`, `::test_r_017_02_no_set_modifiers` |
| R-017-03 | `unit/test_chassis_level_data.gd::test_r_017_03_rewards_match_balance`, `::test_r_017_03_table_rewards_valid` |
| R-017-04 | `unit/test_chassis_level_data.gd::test_r_017_04_rejects_level_without_reward`, `::test_r_017_04_rejects_level_with_two_rewards`, `::test_r_017_04_rejects_repeated_engram`, `::test_r_017_04_rejects_engram_not_in_catalog`, `::test_r_017_04_rejects_size_mismatch` |
| R-017-05 | `unit/test_chassis_level_data.gd::test_r_017_05_open_core_slots_per_level`, `::test_r_017_05_core_slot_levels` |
| R-017-06 | `unit/test_piece_resources.gd::test_r_017_06_basic_core_engram_slots_match_balance`, `::test_r_017_06_only_cores_have_engram_slots` |
| R-017-07 | `unit/test_xp_reward_data.gd::test_r_017_07_values_match_balance` |
| R-017-08 | `unit/test_engram_resources.gd::test_r_017_08_engram_names_translated_es_en`, `::test_r_017_08_every_stat_has_a_name_key`; `unit/test_bench_screen.gd::test_r_017_08_engram_texts_translated_es_en`, `::test_r_017_08_effect_lines_from_modifiers`; `i18n-auditor` en el cierre |
| R-017-09 | `unit/test_engram_component.gd::test_r_017_09_learns_every_level_up_to`; `integration/test_robot_engrams.gd::test_r_017_09_new_robot_knows_level_1_and_no_slot`, `::test_r_017_09_level_2_opens_one_slot` |
| R-017-10 | `unit/test_engram_component.gd::test_r_017_10_announce_emits_one_fact_per_learned`, `::test_r_017_10_learn_up_to_emits_no_fact`; `integration/test_robot_engrams.gd::test_r_017_10_gain_across_levels_learns_each`, `::test_r_017_10_fact_after_level_and_slots`, `::test_r_017_10_new_robot_level_2_announces_nothing`; `integration/test_save_load.gd::test_r_017_10_load_then_level_up_announces_only_new` |
| R-017-11 | `unit/test_engram_component.gd::test_r_017_11_uninstall_keeps_learned`; `integration/test_robot_engrams.gd::test_r_017_11_core_break_and_xp_reset_keep_learned` |
| R-017-12 | `unit/test_engram_rules.gd::test_r_017_12_active_is_min_of_open_and_core`, `::test_r_017_12_no_core_no_active_slots`, `::test_r_017_12_active_limited_to_component_slots`; `integration/test_robot_engrams.gd::test_r_017_12_invalid_rewards_no_active_slots` |
| R-017-13 | `unit/test_bench_screen.gd::test_r_017_13_engrams_tab_after_repair` (y la aserción de R-011-21 pasa de 3 a 4 pestañas, porque R-017-13 añade una); `unit/test_repair_bench.gd::test_r_017_13_only_the_bench_installs` (busca en `scenes/` y `scripts/` las líneas con `player.install_engram(`, `player.uninstall_engram(`, `robot.install_engram(` o `robot.uninstall_engram(`, y las de `engrams.install(` / `engrams.uninstall(`: solo `repair_bench.gd` y `robot.gd`; `bench.install_engram(player, …)` de la sección no cuenta) |
| R-017-14 | `unit/test_bench_screen.gd::test_r_017_14_slot_states`, `::test_r_017_14_learned_and_locked_rows`, `::test_r_017_14_installed_marked`; paso manual 1 |
| R-017-15 | `unit/test_engram_rules.gd::test_r_017_15_install_in_free_active_slot`; `unit/test_engram_component.gd::test_r_017_15_install_emits_changed_once` |
| R-017-16 | `unit/test_engram_component.gd::test_r_017_16_replace_keeps_old_learned` |
| R-017-17 | `unit/test_engram_component.gd::test_r_017_17_uninstall_frees_slot`, `::test_r_017_17_uninstall_from_inactive_slot` |
| R-017-18 | `unit/test_engram_rules.gd::test_r_017_18_refuses_not_learned`, `::test_r_017_18_refuses_already_installed`, `::test_r_017_18_refuses_inactive_slot`; `unit/test_engram_component.gd::test_r_017_18_refusal_changes_and_emits_nothing` |
| R-017-19 | `unit/test_repair_bench.gd::test_r_017_19_install_costs_no_items_nor_battery` |
| R-017-20 | `unit/test_repair_bench.gd::test_r_017_20_install_and_uninstall_emit_slot_set`; `unit/test_event_bus.gd::test_r_017_20_engram_slot_set_signature`; `integration/test_save_triggers.gd::test_r_017_20_engram_slot_set_saves` |
| R-017-21 | `unit/test_engram_rules.gd::test_r_017_21_only_active_slots_count`; `integration/test_robot_engrams.gd::test_r_017_21_learned_not_installed_changes_nothing`, `::test_r_017_21_installed_changes_passive_drain` |
| R-017-22 | `unit/test_engram_resources.gd::test_r_017_22_fist_and_strike_give_0_6`, `::test_r_017_22_servos_and_stride_give_0_77`, `::test_r_017_22_one_arm_fist_damage_8` |
| R-017-23 | `integration/test_robot_engrams.gd::test_r_017_23_one_stats_changed_per_install`, `::test_r_017_23_one_stats_changed_per_core_change`, `::test_r_017_23_level_up_activating_installed_recomputes_once` (cargado con un recuerdo en el hueco 2 al nivel 5, sube al 6), `::test_r_017_23_learning_without_install_recomputes_nothing`, `::test_r_017_23_consumers_get_new_values` (velocidad, golpe, batería, desgaste); `integration/test_save_load.gd::test_r_015_39_load_emits_equipment_and_stats` sin cambios |
| R-017-24 | `integration/test_robot_engrams.gd::test_r_017_24_core_break_deactivates_keeps_installed`, `::test_r_017_24_new_core_reactivates` |
| R-017-25 | `integration/test_robot_engrams.gd::test_r_017_25_raising_max_keeps_charge`, `::test_r_017_25_lowering_max_caps_charge` |
| R-017-26 | `unit/test_inventory_screen.gd::test_r_017_26_panel_shows_engram_effect` |
| R-017-27 | `unit/test_engram_component.gd::test_r_017_27_in_persistent_group_with_contract`; `integration/test_robot_engrams.gd::test_r_017_27_engrams_node_on_robot` |
| R-017-28 | `unit/test_engram_component.gd::test_r_017_28_save_holds_ids_only`, `::test_r_017_28_round_trip` |
| R-017-29 | `unit/test_engram_component.gd::test_r_017_29_load_emits_state_only`; `integration/test_robot_engrams.gd::test_r_017_29_stats_any_load_order`; `integration/test_save_load.gd::test_r_017_29_installed_active_after_load` |
| R-017-30 | `integration/test_save_load.gd::test_r_017_30_charge_above_base_max_kept`; `integration/test_robot_engrams.gd::test_r_017_30_persistent_order` |
| R-017-31 | `unit/test_engram_component.gd::test_r_017_31_saved_union_level`; `integration/test_save_load.gd::test_r_017_31_world_without_engrams_part` |
| R-017-32 | `unit/test_engram_component.gd::test_r_017_32_drops_unknown_id`, `::test_r_017_32_drops_installed_not_learned`, `::test_r_017_32_drops_duplicate`, `::test_r_017_32_drops_slot_beyond_table`, `::test_r_017_32_malformed_changes_nothing` |
| R-017-33 | `integration/test_death_controller.gd::test_r_017_33_death_keeps_engrams_active` |
| R-017-34 | `unit/test_experience_component.gd::test_r_017_34_craft_piece_gives_xp`, `::test_r_017_34_structure_gives_none`, `::test_r_017_34_unknown_recipe_reports`; `integration/test_robot_xp_sources.gd::test_r_017_34_bench_craft_gives_xp` |
| R-017-35 | `unit/test_experience_component.gd::test_r_017_35_repair_gives_xp`; `integration/test_robot_xp_sources.gd::test_r_017_35_repair_equipped_and_inventory` |
| R-017-36 | `unit/test_loot_system.gd::test_r_017_36_rolls_are_unclaimed`; `unit/test_inventory_rules.gd::test_r_017_36_split_moves_the_mark`, `::test_r_017_36_merge_keeps_mark`, `::test_r_017_36_partial_merge_keeps_mark`, `::test_r_017_36_partial_and_empty_get_one_mark`, `::test_r_017_36_two_partials_get_one_mark`; `unit/test_inventory_component.gd::test_r_017_36_move_claims_once`, `::test_r_017_36_partial_transfer_claims_once`, `::test_r_017_36_swap_claims_incoming`, `::test_r_017_36_take_from_claims_each_stack`, `::test_r_017_36_refused_move_claims_nothing`; `integration/test_robot_xp_sources.gd::test_r_017_36_box_stacks_give_one_xp_each`, `::test_r_017_36_enemy_drop_gives_xp`; `unit/test_event_bus.gd::test_r_017_36_loot_claimed_signature` |
| R-017-37 | `unit/test_inventory_component.gd::test_r_017_37_claiming_inventory_never_holds_mark` (también por `take_amount_from`, `add_stacks` y carga), `::test_r_017_37_split_in_container_gives_one`; `integration/test_dropped_item_spawner.gd::test_r_017_37_restore_keeps_one_mark` (objeto caído con una parcial propia y una pila marcada); `integration/test_robot_xp_sources.gd::test_r_017_37_put_back_and_take_gives_nothing`, `::test_r_017_37_own_death_drop_gives_nothing`, `::test_r_017_37_thrown_stack_gives_nothing` |
| R-017-38 | `unit/test_inventory_component.gd::test_r_017_38_mark_saved_and_loaded`; `unit/test_dropped_item.gd::test_r_017_38_mark_in_data`; `integration/test_dropped_item_spawner.gd::test_r_017_38_mark_survives_restore`; `integration/test_save_load.gd::test_r_017_38_box_and_dropped_item_keep_mark` |
| R-017-39 | `unit/test_inventory_component.gd::test_r_017_39_missing_mark_is_claimed`; `integration/test_save_load.gd::test_r_017_39_old_world_open_boxes_give_nothing`, `::test_r_017_39_old_world_closed_boxes_roll_marked` |
| R-017-40 | `unit/test_experience_component.gd::test_r_017_40_other_player_gets_nothing` (craft, repair, loot); `integration/test_robot_xp_sources.gd::test_r_017_40_sources_use_add_xp` (`xp_changed`, `level_changed`, `level_up` y aprendizaje) |

**Pasos manuales** (criterio de hecho de la spec):

1. PC: "Level up" del HUD de depuración hasta el nivel 2; en el banco, pestaña Recuerdos con Célula eficiente aprendida,
   un hueco activo y los otros dos cerrados con su nivel; instalarla baja el consumo pasivo del panel de equipo de 0.10
   a 0.08; quitar el Core lo deja en el valor sin Core y el hueco "Inactivo sin Core" con el recuerdo dentro; cerrar y
   abrir el juego deja todo igual.
2. PC: coger cada pila de una caja y del drop de un zombie sube la XP del HUD de depuración en 1 por pila (también
   cogiendo solo parte); devolverla a la caja y cogerla otra vez no la sube.
3. Revisión de balance: `balance-auditor` sobre los valores nuevos (§4) y una sesión de juego con la curva 6-10 y las
   fuentes nuevas; se cierra o se pone fecha al punto de PMV §10 y a la nota de BALANCE §8.2.
4. Android (APK debug): la pestaña Recuerdos se lee y se usa con el dedo (botones de hueco, "Instalar", "Quitar").

Resultado (2026-11-28, usuario): **pasos 1 a 4 correctos** en PC y en el APK de Android; la revisión de balance deja
los valores de §4 como están (BALANCE §6.1-§6.3 y §8.2, PMV §10). En la primera prueba en PC la pestaña Recuerdos se
salía de la pantalla: el efecto de un recuerdo iba en una sola línea (una fila de 3353 px en 1920 de ancho). Arreglo,
no previsto al planificar: `BenchEntry.stacked` (solo lo usa esta pestaña) pone nombre, detalle y aviso en una columna
que hace salto de línea; los botones de hueco se reparten el ancho y también hacen salto de línea; las pestañas del
banco pasan de 560 a 760 px de alto (las cuatro). Lo fija
`unit/test_bench_screen.gd::test_r_017_14_memories_fit_the_screen` (el panel cabe en 1920×1080 en ES y EN con el caso
más largo).

## 6. Check de constitución

| Principio | Cumple | Nota |
|---|---|---|
| P2 Una fuente de verdad | ✅ | Recuerdos, recompensas por nivel, huecos del Core y XP en `.tres` con los valores de BALANCE §4.2, §6.1-§6.3; el texto del efecto sale de los modificadores (D22). Ningún número de juego en scripts |
| P3 Lógica separada | ✅ | Reglas en `EngramRules`, `InventoryRules`, `LootSystem` (puros); los componentes escriben; la sección solo pide al banco |
| P4 Estado por jugador | ✅ | `EngramComponent` en el robot; el `EventBus` no guarda estado; la XP en `ExperienceComponent` |
| P5 Datos como recursos | ✅ | `EngramData`, `XpRewardData`, campos nuevos en `ChassisLevelData` y `PieceData` |
| P6 Señales | ✅ | `engrams_changed` (estado), `engram_learned`, `loot_claimed` (hechos locales); dos eventos nuevos del bus con `player_uid`, añadidos a architecture §7 (D20) |
| P7 Tipado | ✅ | Todo tipado; los valores leídos de un guardado pasan a variables tipadas antes de usarse |
| P8 Plataforma | ✅ | La pestaña usa botones y `pressed`, igual en táctil y ratón; sin `OS` |
| P11 i18n | ✅ | Todas las cadenas nuevas son claves ES + EN (§4); las líneas de efecto se montan con formatos traducidos |
| P12 Presupuesto móvil | ✅ | Sin escenas 3D ni efectos nuevos; la UI se repinta por señales |
| P13 Test primero | ✅ | Reglas puras y componentes con sus tests antes (tareas T-017-02 a T-017-13); cada requisito tiene test o paso manual (§5) |
| P14 Alcance | ✅ | Nada de v1.1 (recuerdos aleatorios, habilidades, Cores con otros huecos, avisos en el HUD). El cambio de orden de `robot.tscn` (D13) es necesario para R-017-30, no un refactor |

## 7. Riesgos y alternativas descartadas

- **Orden de las señales al subir de nivel** (D10): el anuncio depende de que `level_changed` vaya justo antes de
  `level_up`. → Test que sube varios niveles y otro que carga y después sube; el contrato está en plan 014 D4 y en el
  docstring de `announce_learned`.
- **Orden de carga del robot** (D13): mover `Experience` por encima de la batería. → Test del orden de los nodos
  persistentes (como R-014-16 y R-015-38) y test de la carga por encima de la máxima base.
- **Recalcular solo si cambian los modificadores activos** (D12): un camino que cambie un stat sin cambiar el equipo
  ni esos modificadores no recalcularía. → Hoy no existe (los stats salen solo del equipo y los recuerdos); el test
  `test_r_017_23_consumers_get_new_values` lo fija.
- **Subir de nivel con una pantalla abierta**: la XP de loot o de craftear puede subir el nivel con el contenedor o el
  banco abiertos y el inventario crece. `ContainerScreen._changed_slots` usa `mini(before, after)` y `InventoryGrid`
  redimensiona, así que no se ve fallo; `test_robot_xp_sources.gd` añade un caso que coge loot hasta subir con la
  pantalla de contenedor abierta.
- **Dos pilas marcadas fusionadas dentro de una caja dan una XP** (D16 b): solo lo provoca el jugador reordenando una
  caja y nunca da XP de más. → Aceptado y escrito en el docstring de `InventoryRules`.
- **La marca se escapa a otro camino**: un camino nuevo que mueva pilas de un contenedor al inventario sin pasar por
  `move_to_slot`, `transfer_to` o `take_from` no reclamaría. → Un inventario que reclama nunca guarda una pila marcada
  (D17, test R-017-37), así que el fallo sería perder XP, no ganarla de más; la regla está en architecture §9.3.
- **Reparar en bucle como granja** (pregunta 11): riesgo aceptado; lo mira `balance-auditor` y la prueba en el juego.
- **Descartado**: los recuerdos dentro de `EquipmentComponent` (mezcla piezas con progresión y ata los recuerdos al Core
  que se pierde); un `HUD` de aviso al aprender (Tarea 4.1); guardar los huecos abiertos (se derivan, R-017-28);
  XP de loot por unidad o por caja (pregunta 10).
- **Verificado (T-017-01, 2026-11-27, Godot 4.7.2)**: un `@export` de `Array[<Recurso>]` admite elementos `null` y
  `ResourceSaver` los escribe como `Array[ExtResource(…)]([ExtResource(…), null, …])` y los vuelve a cargar como `null`,
  así que D4 no cambia. `String.num(value)` existe pero deja `.0` en los enteros (`String.num(15.0)` → `"15.0"`, también
  con `decimals`), así que D22 escribe un entero con `str(roundi(value))` y el resto con `String.num(value)`.

## 8. Revisión de `architecture-guardian` (2026-11-27)

Veredicto: cambios necesarios. Incorporado:

- **Bloqueo 1** (marca duplicada al repartir una pila marcada entre una parcial y una ranura vacía, p. ej. al
  restaurar un objeto caído): D16 (b) y (c) reescritas, una sola marca por pila que entra; tests nuevos.
- **Bloqueo 2** (`test_r_015_39_load_emits_equipment_and_stats` exige un `stats_changed` por carga): D12 recalcula en
  `engrams_changed` / `level_changed` solo si cambian los modificadores activos (opción a). El test de la spec 015 no
  se toca.
- `take_amount_from` sin cubrir: guarda única en `_with_catalog_item` / `_stack_from_save` de un inventario que reclama
  (D17).
- D10 depende de que `learn_up_to` sustituya la lista pendiente: escrito en el contrato y dos tests nuevos.
- Huecos activos con una tabla inválida: limitados a los huecos del componente (D8, D12), con tests.
- Menores: marca leída antes del `split` de `_merge_into` (D16 c); la aserción de 3 pestañas de R-011-21 pasa a 4
  (T-017-10); caso de cajas cerradas en un Mundo antiguo (R-017-39); patrón exacto del test de R-017-13; quitado el
  rechazo con batería agotada de D11, que la spec no pide (P1).
- Observación sin cambio de diseño: subir de nivel con una pantalla abierta, con un caso de test (§7).

No incorporado: añadir `engrams` a `PLAYER_KEYS` de `test_save_contract.gd`, que el revisor marcó como opcional
(tampoco está `equipment`). Esa lista sigue igual.
