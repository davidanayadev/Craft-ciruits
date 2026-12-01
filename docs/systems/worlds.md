# Lista de mundos y límites

> `SaveManager` lista, crea con límite, descarta y cierra mundos; las reglas (orden, número del nombre, máximo) son
> puras. El máximo sale del derecho de `IStore` y de un recurso, no del código: la demo admite un mundo.
> Specs: [020](../../specs/020-menus-options/spec.md) · Última actualización: spec 020

## Piezas

| Pieza | Tipo | Archivo | Responsabilidad |
|---|---|---|---|
| `SaveManager` | Autoload | `game/scripts/autoload/save_manager.gd` | `list_worlds`, `get_max_worlds`, `can_create_world`, `create_new_world`, `discard_world`, `close_world`, `quit_game`, `load_game(world_id = "")` |
| `WorldListRules` | Sistema puro | `game/scripts/systems/world_list_rules.gd` | `sort_newest_first`, `latest_playable`, `next_number`, `max_worlds`, `can_create`, `format_saved_at` |
| `WorldSummary` | Dato (`RefCounted`) | `game/scripts/data/world_summary.gd` | Un mundo como lo enseña el menú: `world_id`, `number`, `saved_at_unix`, `playable` |
| `WorldLimitData` | Recurso | `game/scripts/data/world_limit_data.gd` | Máximo de la demo, del juego completo (`NO_LIMIT`) y el id del derecho |
| `world_limits.tres` | `.tres` | `game/resources/config/world_limits.tres` | Los valores; `DataCatalog.world_limits` lo expone |
| `WorldListScreen` | `UIScreen` | `game/scenes/menu/world_list_screen.gd`, `.tscn` | Una `WorldRow` por mundo, "Nuevo mundo" con su texto de límite y "Volver"; solo emite peticiones |
| `WorldRow` | `PanelContainer` | `game/scenes/menu/world_row.gd`, `.tscn` | Nombre ("Mundo N"), fecha, aviso de no jugable, "Jugar" y "Borrar" |
| `SaveDocuments` | Sistema puro | `game/scripts/systems/save_documents.gd` | Campo opcional `number` en la cabecera del mundo |
| `GameManager` | Autoload | `game/scripts/autoload/game_manager.gd` | `get_world_number`, `end_world`, `use_entitlement_store` (tests) |
| `FakeStore` | Apoyo de tests | `game/tests/support/fake_store.gd` | `IStore` con los derechos que elija el test |

## Cómo funciona

1. **Listar.** `list_worlds` recorre `list_world_ids()` y lee cada uno con `_find_world` (principal, si no copia,
   migra, valida). Documento válido: resumen jugable. Versión más nueva: resumen **no jugable** (número y fecha leídos
   sin validar) y **no bloquea** el juego. Dañado en ambas copias: se aparta, `MSG_WORLD_SET_ASIDE` una vez y queda
   fuera; si apartarlo falla, `ERR_SAVE_FAILED` una vez por sesión y mundo. Perfil bloqueado: lista vacía. Orden por
   `saved_at` descendente, empates por `world_id`.
2. **Máximo.** `get_max_worlds` pregunta a `GameManager.get_store().has_entitlement(...)` y aplica
   `WorldListRules.max_worlds` a `world_limits`. Sin recurso en el catálogo: `push_error` y 0 (falla cerrado).
   `can_create_world` cuenta **todos** los listados, jugables o no.
3. **Crear.** `create_new_world` repite la comprobación (falla cerrado: `push_error` y `MSG_WORLD_LIMIT`), toma semilla
   aleatoria, el ruleset `NORMAL` del catálogo y el número siguiente, y escribe al momento (`REASON_NEW_WORLD`). Construye
   el documento desde el árbol, así que lo llama `Main` ([main_menu.md](main_menu.md)). `create_world(semilla)` sigue
   sin límite, para los tests y para `load_game` sin mundos.
4. **Cargar por id.** `load_game(world_id)` carga ese mundo; con `""` el de `saved_at` más reciente entre todos los
   legibles, jugables o no, de modo que uno solo de versión nueva sigue bloqueando. Un id que ya no existe pasa por
   `create_new_world()` (con límite).
5. **Descartar.** `discard_world` vuelve a leer el mundo: si es de versión más nueva lo **aparta**, si no lo **borra**
   con su copia. Nunca escribe el Perfil. El fallo es `push_error` y `ERR_SAVE_FAILED`.
6. **Cerrar.** `close_world` deja `SaveManager` sin mundo, sin retenciones ni guardados pendientes y llama a
   `GameManager.end_world()`; un cierre o segundo plano posteriores no escriben. `quit_game` es el camino de cierre
   de la ventana para el botón Salir.
7. **Nombre y fecha.** El nombre se calcula al mostrarlo: `tr("WORLD_NAME_NUMBER") % number`; `name` sigue vacío. La
   fecha es `format_saved_at(saved_at, GameManager.get_time_service().utc_offset_minutes())`, con aritmética pura y el
   mismo formato en ES y EN.

## Datos

`world_limits.tres` (`WorldLimitData`): máximo de la demo, del juego completo y el derecho `full_game`. No es balance
sino modelo de negocio ([SPECS §23.1](../../SPECS.md)), por eso no está en BALANCE.md. `LocalStore` siempre responde
demo. Textos: `WORLDS_*`, `MSG_WORLD_LIMIT`, `MSG_WORLD_SET_ASIDE`, `CONFIRM_*`, `WORLD_NAME_NUMBER` en `strings.csv`.

## Decisiones

| Decisión | Por qué | Fuente |
|---|---|---|
| Varios mundos gestionados, máximo por derecho | Crear nunca sobrescribe; el desbloqueo de v1.1 sube el máximo sin tocar el juego | [spec 020 pregunta 2, 16](../../specs/020-menus-options/spec.md), R-020-13 |
| Máximo en un recurso, no un literal | Es del modelo de negocio, no del balance | [plan §4](../../specs/020-menus-options/plan.md), R-020-13 |
| Más mundos que el máximo: todos jugables, solo se bloquea crear | "Nunca se quita lo que ya era gratis" | R-020-16, [plan D6](../../specs/020-menus-options/plan.md) |
| Mundo de versión más nueva: listado, no jugable, "Borrar" lo aparta | No perder una partida si se instaló una versión vieja | R-020-18, [plan D5, D7](../../specs/020-menus-options/plan.md) |
| `number` opcional en la cabecera, sin subir `schema_version` | Los mundos anteriores eran el único, "Mundo 1" | [plan D8](../../specs/020-menus-options/plan.md), [architecture §10.2](../../specs/architecture.md) |
| `ITimeService.utc_offset_minutes` y fecha por aritmética | La guarda de R-012-19 prohíbe `Time.get_datetime*` fuera de `LocalTimeService` | [plan D8, §9](../../specs/020-menus-options/plan.md) |
| `MSG_WORLD_SET_ASIDE` en vez de `MSG_WORLD_DAMAGED` en la lista | El segundo dice "empieza un mundo nuevo", falso aquí | [plan D25](../../specs/020-menus-options/plan.md) |
| `use_entitlement_store`, no `use_store` | `test_r_010_02` prohíbe `use_store(` fuera de `SaveManager` | [plan §3, §9](../../specs/020-menus-options/plan.md) |

## Relación con otros sistemas

Es parte de [save.md](save.md) (mismo `SaveManager`, `ISaveStore`, `IStore`). Lo usa [main_menu.md](main_menu.md);
`GameManager` en [data_catalog.md](data_catalog.md).

## Trampas y límites

- Leer la lista descifra cada mundo; con la demo es uno. Con muchos habría que cachear cabeceras ([plan §8](../../specs/020-menus-options/plan.md)).
- La lista no enseña nivel ni semilla, para no leer partes del jugador desde el menú.
- Un mundo apartado no se recupera desde la UI: queda en `user://saves/`.
- Sin elegir semilla, modo ni nombre al crear: v1.1 ([SPECS §26](../../SPECS.md)).
- `_aside_failures_reported` es estado de sesión del manager y está en la lista de `test_r_010_03_variable_whitelist`.

## Cómo extenderlo

Subir el máximo con una compra: añadir el derecho en `LocalStore`/tienda real y no tocar código; el valor del juego
completo está en `world_limits.tres`. Otro dato en la lista: ampliar `WorldSummary` y `_summary_of`.

## Tests

| Archivo | Verifica |
|---|---|
| `tests/unit/test_world_list_rules.gd`, `test_world_limit_data.gd` | Orden, último jugable, número siguiente, máximo por derecho, fecha; valores del recurso |
| `tests/unit/test_save_manager.gd` | Lista (no jugables, dañados una vez), límite, crear con `FakeStore`, descartar o apartar, Perfil intacto, `close_world`, `load_game` por id |
| `tests/unit/test_save_documents.gd` | Campo `number` opcional |
| `tests/integration/test_world_list_screen.gd` | Filas, "Nuevo mundo" desactivado con su texto, peticiones, "Volver" |
