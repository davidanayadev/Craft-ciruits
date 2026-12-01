# Pantalla de carga

> `LoadingScreen` cubre el juego mientras `ZoneLoader` carga una zona, con una barra que no retrocede y un consejo
> elegido al azar. Es el desarrollo de spec 020 sobre la pantalla de la spec 009 ([travel.md](travel.md)).
> Specs: [009](../../specs/009-base-placement-charging/spec.md), [020](../../specs/020-menus-options/spec.md) · Última actualización: spec 020

## Piezas

| Pieza | Tipo | Archivo | Responsabilidad |
|---|---|---|---|
| `LoadingScreen` | `Control`, fuera de `UIManager` | `game/scenes/ui/loading_screen.gd`, `.tscn` | `show_loading`, `set_progress`, `get_progress`, `get_tip_key`; `rng` y `reset_last_tip` para tests |
| `ZoneLoader.load_progressed` | Señal | `game/scenes/zones/zone_loader.gd` | Progreso del hilo de carga en [0, 1] |
| `TipRules` | Sistema puro | `game/scripts/systems/tip_rules.gd` | `next_index(count, last, rng)` |
| `LoadingTipsData`, `loading_tips.tres` | Recurso y `.tres` | `game/scripts/data/loading_tips_data.gd`, `game/resources/ui/loading_tips.tres` | Lista de claves de traducción de los consejos |

## Cómo funciona

1. `Main._on_travel_started` llama a `LoadingScreen.show_loading()`: barra a 0 % y un consejo nuevo. `Main` también la
   abre en el arranque, porque `_travel_to_start` viaja desde `_ready`.
2. `ZoneLoader._process` pasa un `Array` a `load_threaded_get_status`; mientras carga emite `load_progressed(progress[0])`,
   y al quedar cargado `1.0` antes de instanciar. `Main` lo conecta a `set_progress`.
3. `set_progress` recorta a [0, 1] y **nunca baja** de lo mostrado.
4. `_pick_tip` usa `TipRules.next_index` con un `RandomNumberGenerator` propio (`randomize()` en `_ready`, nunca el global)
   y recuerda el último en un `static var`, porque `Main` y su pantalla se liberan al salir al menú. El `Label` recibe
   la clave y la traduce el motor.
5. Lo demás de la spec 009 se mantiene: dura lo que la carga, sin mínimo, Escape y atrás no la cierran, traga toques.

## Datos

`loading_tips.tres`: 10 claves `LOADING_TIP_*` (6 de juego, 4 de lore). Sin números de balance en los textos. Textos en
`strings.csv`.

## Decisiones

| Decisión | Por qué | Fuente |
|---|---|---|
| Progreso desde `load_threaded_get_status` | Barra de 0 a 100 % de la carga real | R-020-42, [plan D17](../../specs/020-menus-options/plan.md) |
| Consejos como claves en un recurso, mezcla de juego y lore sin nombrar lo indeciso | Sin texto en código; SPECS §21.1 | R-020-43, R-020-44, [plan D16](../../specs/020-menus-options/plan.md) |
| RNG propio y último consejo estático | Sin RNG global; la pantalla se libera al salir al menú | [plan D16](../../specs/020-menus-options/plan.md) |
| Sin duración mínima | Decidido en la spec 009 | [spec 020 pregunta 9](../../specs/020-menus-options/spec.md), R-020-45 |
| `TransferScreen` no cambia: sin barra ni consejos | BALANCE §11 "Muerte" | [spec 020 §4](../../specs/020-menus-options/spec.md) |

## Relación con otros sistemas

[travel.md](travel.md) (`ZoneLoader`), [main_menu.md](main_menu.md) (arranque detrás de la carga), [ui.md](ui.md).

## Trampas y límites

- Si en el móvil la carga es tan corta que el consejo no se lee, falta un mínimo (se añadiría después).
- Un `static var` persiste entre `Main`: los tests llaman a `reset_last_tip()`.

## Cómo extenderlo

Consejo nuevo: clave en `strings.csv` (ES y EN) y en `loading_tips.tres`.

## Tests

| Archivo | Verifica |
|---|---|
| `tests/unit/test_loading_screen.gd` | Empieza a 0, nunca retrocede, consejo distinto en cada vez, traga toques |
| `tests/unit/test_tip_rules.gd`, `test_loading_tips_data.gd` | Nunca repite, un solo consejo; claves traducidas |
| `tests/integration/test_zone_loader.gd` | Emite progreso hasta 1,0; toda zona tiene `%Sun` |
