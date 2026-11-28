# Recuerdos (engramas) y huecos del Core

> Cada subida de nivel del chasis enseña un recuerdo (una mejora pasiva hecha de `StatModifier`s) o abre un hueco del
> Core. En el banco de la base el jugador instala los recuerdos aprendidos en los huecos; solo cuentan los instalados en
> huecos activos, y solo mientras hay un Core equipado. En el código se llaman `Engram` (en pantalla, "Recuerdo").
> Specs: [017](../../specs/017-memories-core-slots/spec.md) · Última actualización: spec 017

## Piezas

| Pieza | Tipo | Archivo | Responsabilidad |
|---|---|---|---|
| `EngramData` | Recurso | `game/scripts/data/engram_data.gd` | `id`, `name_key` y `modifiers: Array[StatModifier]`; un `.tres` por recuerdo |
| `resources/engrams/*.tres` (7) | `.tres` | `game/resources/engrams/` | Los recuerdos, listados en `data_catalog.tres` (`DataCatalog.engrams`, `has_engram`, `get_engram`, `DataRegistry.get_engram`) |
| `ChassisLevelData` | Recurso | `game/scripts/data/chassis_level_data.gd` | Recompensa de cada nivel: `level_engrams` (`null` si abre hueco) y `opens_core_slot`; `get_engram`, `get_engram_level`, `get_open_core_slots`, `get_core_slot_count`, `get_core_slot_level`, `validate_rewards(catalog)` |
| `PieceData.engram_slots` | Campo | `game/scripts/data/piece_data.gd` | Huecos que sostiene un Core; 0 en brazos y piernas |
| `EngramRules` | Sistema puro (`RefCounted`, estático) | `game/scripts/systems/engram_rules.gd` | `active_slot_count`, `check_install`, `active_modifiers`, `learned_up_to` y los `ERR_ENGRAM_*` |
| `EngramComponent` | Componente (nodo `Engrams` del robot, grupo `persistent`) | `game/scripts/components/engram_component.gd` | Aprendidos e instalados; `learn_up_to`, `announce_learned`, `install`, `uninstall`, guardado; señales `engrams_changed` (estado) y `engram_learned` (hecho local) |
| `Robot` | Escena (cableado) | `game/scenes/entities/robot.gd` | `get_active_engram_slots`, `install_engram`, `uninstall_engram`; recalcula los stats con los recuerdos activos |
| `RepairBench` | Escena | `game/scenes/base/repair_bench.gd` | `install_engram` / `uninstall_engram`: los únicos que piden instalar; emiten `EventBus.engram_slot_set` |
| `BenchEngramSection` | Escena (pestaña) | `game/scenes/ui/bench_engram_section.gd`, `bench_screen.tscn` (`%EngramSection`) | Cuarta pestaña del banco (`BenchScreen.Tab.ENGRAMS`) |

## Cómo funciona

1. **Huecos.** Los abre el nivel (`get_open_core_slots`), pero los **activos** son
   `min(abiertos, engram_slots del Core equipado)` y 0 sin Core (`Robot.get_active_engram_slots`, limitado además a los
   huecos del componente). Los activos son siempre los primeros (índices `0..n-1`).
2. **Aprender.** `Robot._on_level_changed` llama a `engrams.learn_up_to(nivel)`: aprende, sin hecho, los recuerdos de los
   niveles `1..n` que faltan (varios si una ganancia cruza niveles) y guarda esa lista como pendiente (sustituye a la
   anterior, nunca acumula). `_on_level_up` llama a `announce_learned()`, que emite `engram_learned` por cada
   pendiente. Depende de que `ExperienceComponent.add_xp` emita `level_changed` justo antes de `level_up`
   ([chassis_level.md](chassis_level.md)). Un robot nuevo parte con el recuerdo del nivel 1 y ningún hueco.
3. **Instalar en el banco.** La pestaña Recuerdos muestra un botón por hueco (estado: recuerdo, libre, "se abre en el
   nivel N", inactivo sin Core o inactivo), un botón de quitar y una fila por recuerdo en orden de nivel (aprendido:
   efecto y hueco; no aprendido: nivel que lo enseña). Instalar/Cambiar/Quitar llaman a `RepairBench`, que llama a
   `Robot` → `EngramComponent.install` / `uninstall`. `check_install` rechaza con `ERR_ENGRAM_NOT_LEARNED`,
   `ERR_ENGRAM_ALREADY_INSTALLED` (también en el mismo hueco) o `ERR_ENGRAM_SLOT_NOT_ACTIVE`; un rechazo no cambia ni
   emite nada. Reemplazar es instalar en un hueco ocupado; quitar se puede también en un hueco inactivo. No cuesta
   materiales ni batería. Para caber en 1920×1080 las filas son `BenchEntry` con `stacked = true` (nombre, efecto y
   aviso en una columna que hace salto de línea) y los botones de hueco se reparten el ancho y también hacen salto de
   línea; lo fija `test_r_017_14_memories_fit_the_screen`.
4. **Si sale bien**, `RepairBench` emite `EventBus.engram_slot_set(slot, engram_id, player_uid)` (`&""` al quitar);
   `SaveManager` guarda el Mundo (`REASON_ENGRAM_SLOT_SET`, [save.md](save.md)).
5. **Stats.** `Robot._recompute_stats` pasa a `StatsComponent.recompute` los modificadores del equipo **más** los de los
   recuerdos instalados en huecos activos ([stats.md](stats.md)). `equipment_changed` recalcula siempre; `engrams_changed`
   y `level_changed` recalculan **solo si cambia la lista de modificadores activos** (`_applied_engram_modifiers`):
   aprender sin instalar o abrir un hueco vacío no emiten `stats_changed`. Un Core roto o desequipado desactiva los
   recuerdos sin quitarlos; otro Core los reactiva.
6. **Texto del efecto.** La sección monta una línea por modificador con `tr()`: `STAT_NAME_<ID>` más
   `ENGRAM_EFFECT_MULTIPLY` (porcentaje) o `ENGRAM_EFFECT_ADD`. Cambiar un valor solo toca el `.tres`.
7. **Guardar y cargar.** `to_save_data` = `{"learned": [ids], "installed": [id o null por hueco]}`; nada derivado.
   `from_save_data`: aprendidos = guardados válidos ∪ los del último nivel conocido; descarta con `push_error` un id fuera
   del catálogo, uno instalado no aprendido, uno repetido y un hueco fuera de la tabla; emite `engrams_changed`, nunca
   `engram_learned`. Un Mundo sin la parte no llama a `from_save_data`: lo aprendido sale del `level_changed` de la carga.
8. **Orden de carga del robot** (invariante): `Equipment`, `Experience`, `Engrams`, `BatteryComponent`,
   `InventoryComponent`, `Location`. La batería lee su carga con la máxima ya ampliada por Batería ampliada.

```
level_changed -> Robot.learn_up_to -> (recalcula si cambian modificadores) ; level_up -> announce_learned -> engram_learned
Banco -> RepairBench.install_engram -> Robot -> EngramComponent.install -> engrams_changed -> recompute -> stats_changed
                                    \-> EventBus.engram_slot_set -> SaveManager
```

## Datos

| Recurso | Clase | Valores desde |
|---|---|---|
| `resources/engrams/*.tres` | `EngramData` | [BALANCE.md §6.3](../../BALANCE.md) (porcentaje = `MULTIPLY`, absoluto = `ADD`, nunca `SET`) |
| `chassis_levels.tres` (`level_engrams`, `opens_core_slot`) | `ChassisLevelData` | [BALANCE.md §6.1](../../BALANCE.md) |
| `basic_core.tres` (`engram_slots`) | `PieceData` | [BALANCE.md §4.2 y §6.3](../../BALANCE.md) |
| `i18n/strings.csv` (`ENGRAM_*`, `STAT_NAME_*`, `ERR_ENGRAM_*`, `ENGRAMS_TITLE`) | Traducciones ES + EN | — |

## Decisiones

| Decisión | Por qué | Fuente |
|---|---|---|
| Nombre `Engram` en código | La spec pidió evitar `Memory`; el engrama es la huella física de un recuerdo | [plan 017 D1](../../specs/017-memories-core-slots/plan.md), spec pregunta 15 |
| Un componente propio, no dentro de `EquipmentComponent` | Mezclaría piezas con progresión y ataría los recuerdos al Core, que se pierde | [plan 017 §7](../../specs/017-memories-core-slots/plan.md) |
| Recompensas en dos listas paralelas de `ChassisLevelData` | Se lee como la tabla de BALANCE §6.1; sin clase nueva por nivel | plan 017 D4 |
| `validate_rewards` aparte de `validate()` | Una tabla de recompensas mal hecha no debe bajar el nivel del chasis ni romper los tests de la spec 014 | plan 017 D5 |
| Aprender en `level_changed`, anunciar en `level_up` | Al cargar no hay `level_up` y hace falta lo del nivel; no cambia el contrato de la spec 014 | plan 017 D10, R-017-10, R-017-29 |
| Recalcular solo si cambian los modificadores activos | Un `stats_changed` por cambio real y `test_r_015_39` intacto | plan 017 D12, R-017-23 |
| Se guardan ids, no huecos abiertos ni activos | Se derivan de la XP y del Core | R-017-28, plan 017 D14 |
| Los recuerdos no se pierden al morir ni al romperse el Core | Progresión permanente; sin campo nuevo en `RulesetData` | R-017-11, R-017-33, spec pregunta 13 |
| Sin aviso visible al aprender | Solo la señal local; la notificación es de ACTION_PLAN 4.1 | spec pregunta 12 |
| Sin `schema_version` nueva | Campo opcional del guardado | R-017-31, [architecture §10.2](../../specs/architecture.md) |

## Relación con otros sistemas

Usa [chassis_level.md](chassis_level.md) (nivel, tabla), [equipment.md](equipment.md) (Core equipado) y
[save.md](save.md). Lo usan [stats.md](stats.md) (modificadores), [crafting.md](crafting.md) (el banco y su pestaña) y
[ui.md](ui.md). La XP que sube el nivel viene de [xp_sources.md](xp_sources.md).

## Trampas y límites

- Instalar con el recuerdo ya puesto en otro hueco se rechaza: hay que quitarlo antes.
- Un Core con menos huecos (v1.1) apagaría los últimos; hoy solo existe el básico.
- Sin tabla de recompensas válida, el componente no tiene huecos ni aprende (`push_error`).
- `install_engram` no mira la batería agotada: un robot agotado está muerto y no llega al banco ([plan 017 D11](../../specs/017-memories-core-slots/plan.md)).
- Recuerdos aleatorios, habilidades activas y avisos en el HUD no existen (v1.1; ACTION_PLAN 4.1, 4.3).
- Discrepancias código vs spec/plan: ninguna.

## Cómo extenderlo

- Recuerdo nuevo: `.tres` en `resources/engrams/`, alta en `data_catalog.tres`, textos `ENGRAM_*`, y un nivel en
  `chassis_levels.tres` (BALANCE §6.1 y §6.3 primero).
- Stat nuevo que un recuerdo pueda tocar: ver [stats.md](stats.md) y añadir su `STAT_NAME_<ID>`.

## Tests

| Archivo | Verifica |
|---|---|
| `tests/unit/test_engram_resources.gd` | Los 7 `.tres` frente a BALANCE, ids únicos, sin `SET`, combinaciones, traducciones |
| `tests/unit/test_engram_rules.gd` | Huecos activos, rechazos de instalar, modificadores activos |
| `tests/unit/test_engram_component.gd` | Aprender y anunciar, instalar, reemplazar, quitar, guardado, entradas inválidas |
| `tests/unit/test_chassis_level_data.gd` | Recompensas, validación, huecos por nivel |
| `tests/unit/test_bench_screen.gd` | Pestaña, estados de hueco, filas, textos de efecto |
| `tests/unit/test_repair_bench.gd` | Solo el banco instala; sin coste; `engram_slot_set` |
| `tests/integration/test_robot_engrams.gd` | Nivel 1 y 2, un `stats_changed` por cambio, Core roto y reactivado, batería, orden de carga |
| `tests/integration/test_save_load.gd`, `test_save_triggers.gd`, `test_death_controller.gd` | Carga con y sin la parte, guardar al instalar, la muerte los conserva |
