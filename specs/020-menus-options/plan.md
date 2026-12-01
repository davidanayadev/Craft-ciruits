# Plan 020 — Menús: principal, mundos, pausa, opciones y pantalla de carga

| Campo | Valor |
|---|---|
| **Spec** | [spec.md](spec.md) (*Aprobado* 2026-11-29) |
| **Estado** | Planificado (2026-11-29; revisado por `architecture-guardian`, hallazgos aplicados; interpretaciones D7, D9, D24, D25, escena principal D1-D3, consejos D16 y el cambio de `PlayerInput` de D9 aprobados por el usuario) |

## 1. Enfoque

Cuatro piezas que se tocan poco entre sí:

1. **Entrada y salida de la partida** (spec pregunta 1). `MainMenu` pasa a ser `run/main_scene`. "Continuar", "Jugar" o
   "Jugar" en la lista instancian `Main` (ya cargado con el menú, sin ciclo de recursos), le dicen qué mundo arrancar
   (`start_world_id` o `start_new_world`) **antes** de que entre en el árbol y cambian de escena con
   `SceneTree.change_scene_to_node`. `Main` sigue cargando Perfil y Mundo en su `_ready` por `SaveFlow`, ahora con ese
   mundo. "Salir al menú" guarda, hace que `SaveManager` olvide el mundo y cambia a un `MainMenu` nuevo: el árbol libera
   `Main` entero (zona, robot, pools, objetos caídos, HUD). El menú solo lee el Perfil y las cabeceras de los mundos.
2. **Mundos.** `SaveManager` ya sabe leer, validar, apartar y borrar un mundo por id; gana la lista
   (`list_worlds() -> Array[WorldSummary]`), el máximo y la creación con límite (`can_create_world`,
   `create_new_world`), y "Borrar" (`discard_world`, que aparta en vez de borrar si el mundo es de una versión más
   nueva). Las reglas (orden, último jugable, número del nombre, máximo por derecho) son puras en `WorldListRules`; el
   máximo sale de `WorldLimitData` en el catálogo y del derecho `full_game` de `IStore`.
3. **Pausa.** El menú "•••" (`GameMenuScreen`) gana "Continuar", "Guardar", "Opciones" y "Salir al menú" sobre un fondo
   oscuro. `GameMenuFlow` avisa de que el menú se abre o se cierra y `Main` congela `World` con un motivo propio, el
   mismo mecanismo que el viaje y la muerte (`_set_world_frozen`). Escape, atrás de Android y pasar a segundo plano
   abren el menú cuando no hay pantalla, el robot vive y no hay viaje: `UIManager` emite `unhandled_back` cuando atrás
   llega sin pantalla abierta, para que un solo dueño reparta "atrás".
4. **Opciones y carga.** `DeviceSettings` (sin autoload, accesible desde `GameManager` como el reloj y la tienda) lee,
   valida y escribe `user://settings.cfg`; los límites salen de `options.tres` y `controls.tres` (BALANCE §11). Un nodo
   `SettingsApplier`, en `MainMenu` y en `Main`, aplica cada ajuste al momento: buses de audio, MSAA y escala 3D del
   viewport, tamaño del atlas de sombras, sombra del sol de la zona cargada y umbral de carrera del joystick. La
   `LoadingScreen` gana una barra alimentada por `ZoneLoader.load_progressed` y un consejo de `loading_tips.tres`.

Descartados: el menú como pantalla dentro de `Main` (spec pregunta 1); una escena raíz `App` que contenga menú y partida
(más testeable, pero contradice la pregunta 1 cerrada, que fija `MainMenu` como escena principal; el coste de testear
`change_scene_to_node` se resuelve con un `Callable` inyectable, D3); un autoload `SettingsManager` (la lista de
architecture §5 es cerrada, spec pregunta 10).

## 2. Archivos

| Archivo (`game/…`) | Nuevo / Cambia | Responsabilidad |
|---|---|---|
| `scenes/menu/main_menu.gd`, `.tscn` | Nuevo | `MainMenu`: escena principal; botones, modo bloqueado (R-020-09), fondo, toasts; abre lista, opciones y confirmación por su `UIManager`; arranca la partida |
| `scenes/menu/world_list_screen.gd`, `.tscn` | Nuevo | `WorldListScreen`: filas de mundos, "Jugar", "Borrar", "Nuevo mundo" y el texto del límite; solo emite peticiones |
| `scenes/menu/world_row.gd`, `.tscn` | Nuevo | `WorldRow`: nombre, fecha, aviso de no jugable y sus dos botones |
| `scenes/ui/confirm_screen.gd`, `.tscn` | Nuevo | `ConfirmScreen`: texto con argumentos, "Sí"/"No"; atrás = "No" |
| `scenes/ui/options_screen.gd`, `.tscn` | Nuevo | `OptionsScreen`: tres volúmenes, calidad y sensibilidad; aplica al cambiar, guarda al cerrar |
| `scenes/settings/settings_applier.gd` | Nuevo | `SettingsApplier`: aplica `DeviceSettings` al motor, a la zona cargada y al joystick |
| `scripts/services/device_settings.gd` | Nuevo | `DeviceSettings`: valores, `load`/`save` de `settings.cfg` con `ConfigFile`, validación por clave |
| `scripts/systems/settings_rules.gd` | Nuevo | `SettingsRules`: validar un porcentaje con rango y paso, id de calidad, volumen en dB, umbrales del joystick |
| `scripts/systems/world_list_rules.gd` | Nuevo | `WorldListRules`: orden, último jugable, número siguiente, máximo y si se puede crear, fecha |
| `scripts/systems/tip_rules.gd` | Nuevo | `TipRules.next_index`: consejo al azar distinto del anterior |
| `scripts/data/world_summary.gd` | Nuevo | `WorldSummary`: id, número, `saved_at`, jugable |
| `scripts/data/world_limit_data.gd`, `resources/config/world_limits.tres` | Nuevo | Máximo de la demo, del juego completo y el id del derecho (§4) |
| `scripts/data/options_config_data.gd`, `graphics_preset_data.gd`, `resources/config/options.tres` | Nuevo | Rangos, pasos, valores por defecto y los tres presets de calidad (§4) |
| `scripts/data/loading_tips_data.gd`, `resources/ui/loading_tips.tres` | Nuevo | Lista de claves de consejos (§4) |
| `resources/ui/menu_screens.tres` | Nuevo | Catálogo del `UIManager` del menú: `world_list`, `options`, `confirm` |
| `default_bus_layout.tres` | Nuevo | Buses Master, Music y SFX (Music y SFX envían a Master) |
| `assets/textures/ui/main_menu_background.png` | Nuevo | Captura de la base desde el juego (spec pregunta 6), con su fila en `CREDITS.md` |
| `project.godot` | Cambia | `run/main_scene` → `main_menu.tscn`; `audio/buses/default_bus_layout` (verificar, D13) |
| `scenes/main.gd`, `main.tscn` | Cambia | `class_name Main`; `start_world_id`, `start_new_world`, `change_scene`; pausa, atrás, segundo plano, salir al menú y reinicio de depuración; nodo `SettingsApplier` |
| `scenes/save/save_flow.gd` | Cambia | `start` con el mundo pedido; `save_now()`, `save_and_close_world()`; "Mundo nuevo" de depuración sin `reload_current_scene` |
| `scenes/ui/game_menu_screen.gd`, `.tscn` | Cambia | Fondo oscuro, cuatro botones y sus señales |
| `scenes/ui/game_menu_flow.gd` | Cambia | `open_menu()`, señales `menu_open_changed`, `save_requested`, `exit_to_menu_requested`; abre Opciones |
| `scenes/ui/ui_manager.gd` | Cambia | Señal `unhandled_back` (pausa o atrás sin pantalla abierta) |
| `scenes/ui/loading_screen.gd`, `.tscn` | Cambia | Barra de progreso que no retrocede y consejo |
| `scenes/zones/zone_loader.gd` | Cambia | Señal `load_progressed(ratio)` desde `load_threaded_get_status` |
| `scenes/zones/zone.gd`, `scenes/base/base.tscn`, `scenes/farm_zone/farm_zone_green.tscn` | Cambia | `%Sun` y `get_sun()` |
| `scenes/ui/hud.gd` | Cambia | `_on_game_saved` también anuncia `REASON_MANUAL` (R-020-28) |
| `scenes/ui/floating_joystick.gd`, `scripts/systems/joystick_logic.gd` | Cambia | `JoystickLogic.Thresholds` y `interpret_with`; el joystick recibe sus umbrales (`set_thresholds`) |
| `scripts/components/player_input.gd` | Cambia | `set_attack_button_held(true)` no guarda la pulsación con la entrada bloqueada (D9) |
| `scripts/autoload/save_manager.gd` | Cambia | Lista, límite, crear, descartar, cerrar mundo, salir; `load_game(world_id = "")` |
| `scripts/autoload/game_manager.gd` | Cambia | Número del mundo, `end_world()`, `get_settings()`, `use_settings()` y `use_entitlement_store()` (tests) |
| `scripts/systems/save_documents.gd` | Cambia | Campo opcional `number` en la cabecera |
| `scripts/data/data_catalog.gd`, `resources/data_catalog.tres` | Cambia | `world_limits: WorldLimitData` |
| `resources/ui/screens.tres` | Cambia | `options` |
| `resources/ui/notices.tres` | Cambia | `MSG_WORLD_SET_ASIDE` (`FEEDBACK`) |
| `i18n/strings.csv` | Cambia | Claves de §3.6 de la spec (lista en D17) |
| `tests/support/save_test_hook.gd`, `tests/support/settings_test_support.gd` | Cambia / Nuevo | El hook instala `DeviceSettings` sobre `user://tests/settings.cfg`; `SettingsTestSupport.reset()` lo borra |
| `tests/support/fake_store.gd` | Nuevo | `FakeStore extends IStore` con derechos elegidos por el test |
| `tests/support/scene_switch_double.gd` | Nuevo | `SceneSwitchDouble`: el `change_scene` de los tests (D3) |
| `tests/unit/test_ui_manager.gd` | Cambia | `test_r_005_28_nothing_open_does_not_consume_pause` pasa a `test_r_020_07_unhandled_back_only_without_screen` (D14) |
| `tests/unit/…`, `tests/integration/…` | Nuevo / Cambia | §6 |

## 3. Contratos

```gdscript
class_name WorldSummary
extends RefCounted
## One World of the save store as the menu shows it (R-020-11). Never a part of a player.

var world_id: String = ""
## The N of "World N" (spec question 15); 1 when the header has none.
var number: int = 1
var saved_at_unix: int = 0
## False for a World of a newer schema (R-020-18).
var playable: bool = true
```

```gdscript
class_name WorldLimitData
extends Resource

const NO_LIMIT := -1

@export var demo_max_worlds: int = 0
## NO_LIMIT: as many as the player wants.
@export var full_game_max_worlds: int = NO_LIMIT
@export var full_game_entitlement: StringName = &""
```

```gdscript
class_name WorldListRules
extends RefCounted
## Pure rules of the world list (spec 020 §3.2).

## Newest saved_at first; ties by world_id, so the order is stable (R-020-11).
static func sort_newest_first(worlds: Array[WorldSummary]) -> Array[WorldSummary]
## The playable World with the latest saved_at; null when none (R-020-02).
static func latest_playable(worlds: Array[WorldSummary]) -> WorldSummary
## 1 + the largest number left; 1 when none (spec question 15).
static func next_number(worlds: Array[WorldSummary]) -> int
## demo_max_worlds without the entitlement, full_game_max_worlds with it (R-020-13).
static func max_worlds(has_full_game: bool, limits: WorldLimitData) -> int
## count < max, or max is NO_LIMIT (R-020-15, R-020-16).
static func can_create(count: int, max_worlds: int) -> bool
## "YYYY-MM-DD HH:MM" in local time; bias in minutes, as Time gives it (R-020-11).
static func format_saved_at(saved_at_unix: int, bias_minutes: int) -> String
```

```gdscript
# SaveManager (changes)
const REASON_MANUAL := &"manual"
const REASON_EXIT_TO_MENU := &"exit_to_menu"
const MSG_WORLD_SET_ASIDE := &"MSG_WORLD_SET_ASIDE"
## Text of R-020-15 and the error key of a refused creation.
const MSG_WORLD_LIMIT := &"MSG_WORLD_LIMIT"

## Every World of the store, newest first (R-020-11). A damaged one (both
## copies) is set aside, reported once with MSG_WORLD_SET_ASIDE and left out
## (R-020-19); a newer one is listed as not playable and blocks nothing
## (R-020-18). Blocked by a newer Profile → empty, nothing set aside.
func list_worlds() -> Array[WorldSummary]
func get_max_worlds() -> int
## Counts every listed World, playable or not (R-020-18).
func can_create_world() -> bool
## The limit is checked here too (fail closed): refused → push_error and
## failure MSG_WORLD_LIMIT. Random seed, NORMAL, next number, written at once
## (R-020-14). Builds the document from the tree, so Main calls it from its start.
func create_new_world() -> ActionResult
## A playable World and its backup are deleted (R-020-17); a newer one is set
## aside (R-020-18). The Profile is never written (R-020-20).
func discard_world(world_id: String) -> ActionResult
## After "Exit to menu" (R-020-29): no World, no holds, no pending saves;
## GameManager.end_world(). A later close or background saves nothing.
func close_world() -> void
## The close path of R-010-40, for the menu's "Quit" (R-020-06).
func quit_game() -> void
## "" → the World with the latest saved_at among every listed one, playable
## or not, so a newer only World still blocks as in R-010-55 (tests start Main without a menu);
## otherwise as today for that id (R-010-48, R-010-49, R-010-55). No World and
## "" → a new one (R-010-19).
func load_game(world_id: String = "") -> ActionResult
```

`create_world(world_seed)` sigue igual (sin límite; la usan los tests y `load_game` sin mundos), pero ahora pone el
número siguiente.

```gdscript
# GameManager (changes)
## world_number defaults to 1: Worlds from before spec 020 have none (D8).
func begin_world(world_id: String, world_name: String, world_seed: int, ruleset: RulesetData, world_number: int = 1) -> void
func get_world_number() -> int
## Only SaveManager.close_world calls it (a test guards it): the state of begin_world back to empty.
func end_world() -> void
## The settings of this device (R-020-41). Never per-player.
func get_settings() -> DeviceSettings
## Tests only.
func use_settings(settings: DeviceSettings) -> void
## Named use_entitlement_store, not use_store: test_r_010_02 forbids "use_store(" (a save
## store) outside SaveManager (implementation, 2026-11-29).
func use_entitlement_store(store: IStore) -> void
```

```gdscript
class_name DeviceSettings
extends RefCounted
## Options of this device (spec 020 §3.4, architecture §10.2), apart from the
## Profile and the Worlds. Validated key by key; never builds an object (D11).

## A value changed (state, emitted also when it changes back).
signal changed(key: StringName)

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"

func _init(path: String, options: OptionsConfigData, controls: ControlConfigData) -> void
## Once per run: a second call does nothing (MainMenu calls it every time it shows).
func ensure_loaded() -> void
## Missing file → defaults (R-020-36); a bad value → its default and push_warning,
## the others kept (R-020-37).
func load() -> void
func save() -> ActionResult
func get_volume_percent(bus: StringName) -> int
## Snapped to the step and clamped; unknown bus → push_error, no change.
func set_volume_percent(bus: StringName, percent: int) -> void
func get_quality() -> OptionsConfigData.Quality
func set_quality(quality: OptionsConfigData.Quality) -> void
func get_run_percent() -> int
func set_run_percent(percent: int) -> void
func get_joystick_thresholds() -> JoystickLogic.Thresholds
```

```gdscript
class_name SettingsRules
extends RefCounted

## Every line empty, a comment, a known section or key=int / key="lowercase"
## (D11). False → the whole file is refused before ConfigFile sees it.
static func is_safe_settings_text(text: String) -> bool
## An int in [min, max] that lands on the step from min (R-020-37).
static func is_valid_percent(value: Variant, minimum: int, maximum: int, step: int) -> bool
static func snap_percent(percent: int, minimum: int, maximum: int, step: int) -> int
## "low", "medium", "high" → Quality; anything else → -1.
static func quality_from_id(value: Variant) -> int
static func quality_id(quality: OptionsConfigData.Quality) -> String
## 0 → muted (R-020-38); else linear_to_db(percent / 100).
static func is_muted(percent: int) -> bool
static func volume_db(percent: int) -> float
## run = percent / 100; walk back = run - margin, never under the dead zone;
## margin and dead zone from controls.tres (R-020-40, D10).
static func joystick_thresholds(run_percent: int, controls: ControlConfigData) -> JoystickLogic.Thresholds
```

```gdscript
# JoystickLogic (changes)
class Thresholds:
	extends RefCounted
	var dead_zone: float
	var run: float
	var walk_back: float
	static func from_config(config: ControlConfigData) -> Thresholds

## The old interpret(…, config) stays and calls this one with from_config(config).
static func interpret_with(offset: Vector2, radius: float, was_running: bool, thresholds: Thresholds) -> Sample

# FloatingJoystick (change)
## Until called, the thresholds of config (BALANCE §11 defaults).
func set_thresholds(thresholds: JoystickLogic.Thresholds) -> void
```

```gdscript
class_name SettingsApplier
extends Node
## Applies DeviceSettings at once (R-020-34): bus volumes (R-020-38), the
## quality preset to the viewport, the shadow atlas and the sun of the loaded
## zone (R-020-39), the joystick thresholds (R-020-40). In MainMenu and in Main;
## both optional exports are set only in Main.

@export var zone_loader: ZoneLoader
@export var joystick: FloatingJoystick

## Applies everything once and follows settings.changed.
func bind(settings: DeviceSettings) -> void
## The last atlas size given to RenderingServer (it has no getter); for tests.
func get_applied_shadow_atlas_size() -> int
```

```gdscript
class_name MainMenu
extends Control

## main.tscn, loaded with the menu (D2).
@export var game_scene: PackedScene
## get_tree().change_scene_to_node unless set before _ready (D3).
var change_scene: Callable
## A notice key to show once the menu is up (D23); empty for none.
var start_notice: StringName = &""

## Continue / Play / Worlds / Options / Quit as R-020-02 to R-020-06; for tests.
func get_visible_buttons() -> Array[StringName]
func is_blocked() -> bool
```

```gdscript
class_name WorldListScreen
extends UIScreen

const SCREEN_ID := &"world_list"
signal play_requested(world_id: String)
signal discard_requested(world: WorldSummary)
signal new_world_requested

## Lists again from SaveManager (after a discard).
func refresh() -> void
```

```gdscript
class_name ConfirmScreen
extends UIScreen

const SCREEN_ID := &"confirm"
const CONTEXT_MESSAGE := &"message"   # translation key
const CONTEXT_ARGS := &"args"         # already translated
## Once, then the screen asks to close. Back or a tap outside → false.
signal answered(confirmed: bool)
```

```gdscript
class_name OptionsScreen
extends UIScreen

const SCREEN_ID := &"options"
const CONTEXT_SETTINGS := &"settings"   # a DeviceSettings
## on_closed() → settings.save() (R-020-35).
```

```gdscript
# GameMenuScreen (changes)
signal continue_pressed
signal save_pressed
signal options_pressed
signal exit_to_menu_pressed

# GameMenuFlow (changes)
## State: emitted on open and on close by any path.
signal menu_open_changed(open: bool)
signal save_requested
signal exit_to_menu_requested

## Opens it when closed (pause, back, background); no-op when open.
func open_menu() -> void
## The options screen opens on top of the menu with this DeviceSettings.
func bind(hud: Hud, debug_hud: DebugHud, settings: DeviceSettings) -> void

# UIManager (change)
## Pause or Android back with no screen open (R-020-07, R-020-27).
signal unhandled_back

# SaveFlow (changes)
func start(robot: Robot, hud: Hud, debug_hud: DebugHud, zone_loader: ZoneLoader, world_id: String, new_world: bool) -> bool
## "Save" (R-020-28): SaveManager.save_game(REASON_MANUAL).
func save_now() -> ActionResult
## "Exit to menu" (R-020-29, R-020-30): saves; only when it worked, SaveManager.close_world().
func save_and_close_world() -> ActionResult
## The debug "New world" deleted the World: Main restarts in a new one (R-010-65).
signal new_world_restart_requested

# Main (changes)
class_name Main
## Set before Main enters the tree (D2). Empty: the latest World.
var start_world_id: String = ""
var start_new_world: bool = false
var change_scene: Callable

# LoadingScreen (changes)
@export var tips: LoadingTipsData
## Shows at 0 % with a new tip (R-020-42, R-020-43).
func show_loading() -> void
## Clamped to [0, 1]; never below what is shown (R-020-42).
func set_progress(ratio: float) -> void
func get_progress() -> float
func get_tip_key() -> StringName
## randomize()d in _ready; tests replace it with a seeded one.
var rng: RandomNumberGenerator
## Tests only: forgets the last tip (a static var, D16).
static func reset_last_tip() -> void

# ZoneLoader (change)
## While a travel loads: progress[0] of load_threaded_get_status; 1.0 once loaded.
signal load_progressed(ratio: float)

# Zone (change)
## %Sun: the zone's DirectionalLight3D (R-020-39).
func get_sun() -> DirectionalLight3D

class_name TipRules
extends RefCounted
## A random index in [0, count), different from last when count > 1; -1 when count is 0.
static func next_index(count: int, last: int, rng: RandomNumberGenerator) -> int
```

Sin eventos nuevos en el `EventBus` (`game_saved` gana los motivos `manual` y `exit_to_menu`), sin autoload nuevo, sin
`schema_version` nuevo.

## 4. Datos

| Recurso / `.tres` | Campos | Valores desde |
|---|---|---|
| `world_limits.tres` (`WorldLimitData`) | `demo_max_worlds = 1`, `full_game_max_worlds = NO_LIMIT`, `full_game_entitlement = &"full_game"` | SPECS §23.1 (demo: un mundo; desbloqueo: todos), spec pregunta 16 |
| `options.tres` (`OptionsConfigData`) | `volume_min = 0`, `volume_max = 100`, `volume_step = 10`, `volume_default = 100` | BALANCE §11 "Opciones" |
| | `run_percent_min = 50`, `run_percent_max = 95`, `run_percent_step = 5` | BALANCE §11 "Opciones" |
| | `default_quality = MEDIUM` | BALANCE §11 "Opciones" |
| | `presets`: `LOW` = sin sombras, `shadow_atlas_size = 0` ("no aplica": sin sombras `SettingsApplier` no toca el atlas), `MSAA_DISABLED`, escala 0,75; `MEDIUM` = sombras, 2048, `MSAA_DISABLED`, 1,0; `HIGH` = sombras, 4096, `MSAA_2X`, 1,0 | BALANCE §11 "Calidad Baja/Media/Alta" |
| `controls.tres` (sin cambios) | Sensibilidad por defecto = `joystick_run_ratio` (80 %); margen = `joystick_run_ratio - joystick_walk_back_ratio` (10 puntos); zona muerta | BALANCE §11; derivados, no copiados (D10, P2) |
| `loading_tips.tres` (`LoadingTipsData`) | `tips: Array[StringName]`, las 10 claves de D16 | Spec pregunta 9 |
| `menu_screens.tres` (`UIScreenCatalog`) | `world_list`, `options`, `confirm` | — |
| `notices.tres` | `MSG_WORLD_SET_ASIDE: FEEDBACK` | Spec 019 §3 (un aviso del guardado es `FEEDBACK`) |

El número de mundos de la demo no está en BALANCE.md porque no es de balance sino del modelo de negocio (SPECS §23.1);
vive en un recurso, nunca como literal (R-020-13).

## 5. Decisiones

| # | Decisión | Requisitos y motivo |
|---|---|---|
| D1 | **Escena principal.** `run/main_scene = res://scenes/menu/main_menu.tscn`. `MainMenu` no carga zona, no aplica mundo y no instancia robot: solo lee el Perfil (`SaveManager.load_profile`, conectado antes a sus toasts) y la lista. Un test fija el ajuste. | R-020-01. Spec pregunta 1. |
| D2 | **Arrancar una partida.** `MainMenu.game_scene` es `main.tscn` (export: se carga con el menú, así "Jugar" no espera a leer la escena). `_start(world_id, new_world)`: `var main: Main = game_scene.instantiate()`; `main.start_world_id = world_id`; `main.start_new_world = new_world`; `change_scene.call(main)`. En `Main._ready`, `SaveFlow.start(…, start_world_id, start_new_world)` llama a `create_new_world()` o a `load_game(start_world_id)`, y `_travel_to_start()` abre la `LoadingScreen` de `Main` en el mismo `_ready`, antes de dibujar. Crear el mundo dentro de `Main` (y no en el menú) hace que el documento escrito al momento tenga al robot nuevo, como R-010-19 hoy. `Main` carga `MainMenu` por ruta (`load(MENU_SCENE_PATH)`) y no por export: dos escenas que se referencian entre sí no cargan. | R-020-02, R-020-03, R-020-10, R-020-12, R-020-14. |
| D3 | **Cambiar de escena** con `SceneTree.change_scene_to_node` (existe en la documentación actual; **(verificar)** en 4.7.2, T-020-01). `MainMenu.change_scene` y `Main.change_scene` son un `Callable`; `_ready` le pone `get_tree().change_scene_to_node` **solo si no es válido**, así un doble asignado antes de entrar al árbol no se machaca. Quien instancia la escena siguiente (el menú a `Main`, `Main` al menú o a otro `Main` en D18) le pasa su propio `change_scene` antes de meterla en el árbol, así un test nunca llega al cambio real. El doble de los tests (`SceneSwitchDouble` en `tests/support/`) imita lo que dice la documentación: saca la escena saliente del árbol al momento, la libera y añade la nueva al final del fotograma (`call_deferred`) bajo el nodo del test. Los tests de salida comprueban que no queda nada de la partida: grupos `players` y `sonar_targets` vacíos, `persistent` = solo `GameManager`, `GameManager.get_world_id() == ""`, `SaveManager.has_world()` falso. **Verificado (T-020-01, 4.7.2, prueba desechable):** el método existe; dentro de la llamada la escena saliente sale del árbol (`tree_exiting`, `current_scene` = null), la nueva entra y hace `_ready` al final del fotograma (después de `process_frame`) y la vieja se libera después. Llamarla dentro del `_ready` de la escena principal mientras entra en el árbol falla ("Parent node is busy adding/removing children"), así que la vuelta al menú de D23, que nace en `Main._ready`, se hace con `call_deferred`. | Testeable sin tocar la escena de GUT; revisión de `architecture-guardian`. |
| D4 | **Salir al menú.** `GameMenuFlow.exit_to_menu_requested` → `Main`: `SaveFlow.save_and_close_world()`; si falla, el menú sigue abierto y `save_game` ya ha mostrado `ERR_SAVE_FAILED` por `save_notice` (R-020-30). Si funciona, `SaveManager.close_world()` (sin mundo, sin retenciones ni pendientes, `GameManager.end_world()`) y `change_scene.call(menu)`. **Por qué `close_world`:** sin él, cerrar la app desde el menú (`_on_close_requested`) guardaría el mundo con un árbol sin robot ni estructuras y lo dejaría vacío. Un test lo fija: tras salir, un cierre o un paso a segundo plano no escriben. | R-020-29, R-020-30, R-020-31 (el `Hud`, su lista y sus toasts se liberan con `Main`). |
| D5 | **Lista de mundos.** `list_worlds` recorre `list_world_ids()` y usa el `_find_world` de hoy (MAIN, si no BACKUP, migrar, validar). `DOCUMENT` → resumen jugable con la cabecera; `TOO_NEW` → resumen no jugable con `number` y `saved_at` leídos sin validar del documento (0 si faltan; `_Search` pasa a llevar el documento también en `TOO_NEW`), **sin** `_block()`: un mundo nuevo ya no para el juego entero; `DAMAGED` → `set_aside_world`, `MSG_WORLD_SET_ASIDE` y fuera de la lista (apartado, la siguiente lista ya no lo ve: "una vez"). Si apartarlo falla, se queda fuera de la lista con `ERR_SAVE_FAILED` y no cuenta para el máximo. El Perfil bloqueado devuelve lista vacía sin tocar nada. | R-020-11, R-020-18, R-020-19. |
| D6 | **Máximo y crear.** `get_max_worlds() = WorldListRules.max_worlds(GameManager.get_store().has_entitlement(limits.full_game_entitlement), limits)` con `limits = DataRegistry.get_catalog().world_limits`. `can_create_world()` cuenta todos los listados (jugables y no jugables, R-020-18). La lista desactiva "Nuevo mundo" y muestra `MSG_WORLD_LIMIT`; `create_new_world()` vuelve a comprobarlo y falla cerrado. Con más mundos que el máximo, todos se listan y se juegan (R-020-16). Un `FakeStore` con `full_game` prueba un segundo mundo sin tocar el primero (criterio de hecho). | R-020-13, R-020-15, R-020-16. |
| D7 | **Borrar.** `WorldListScreen.discard_requested(world)` → `MainMenu` abre `ConfirmScreen` con `CONFIRM_DELETE_WORLD` (jugable: nombre, "no se puede deshacer", "tu perfil se conserva") o `CONFIRM_SET_ASIDE_WORLD` (no jugable: nombre, "se guarda aparte por si actualizas el juego", perfil); `answered(true)` → `SaveManager.discard_world(id)` y `refresh()`; `false` → nada. `discard_world` decide borrar o apartar leyendo de nuevo el mundo (`_find_world`), no por lo que diga la UI. **Interpretación** de R-020-17 para el mundo no jugable: su texto no dice "no se puede deshacer", porque no es verdad (spec pregunta 12). | R-020-17, R-020-18, R-020-20. |
| D8 | **Nombre y número.** Cabecera con campo opcional `number` (entero ≥ 1): `build_world` lo escribe, `validate_world` solo lo comprueba si está, `read_header` da 1 si falta (los mundos de antes de esta spec eran el único: "Mundo 1"). No sube `schema_version` (architecture §10.2). `create_world` usa `WorldListRules.next_number(list_worlds())`. Se enseña `tr("WORLD_NAME_NUMBER") % number`; `name` sigue vacío. La fecha, `format_saved_at` con el desfase de `GameManager.get_time_service().utc_offset_minutes()`, en el mismo formato en ES y EN. **Cambio en implementación (2026-11-29, decisión del usuario):** `test_r_012_19_only_local_time_service_reads_the_clock` prohíbe `Time.get_datetime*` y `Time.get_time*` fuera de `LocalTimeService`, así que `ITimeService` gana `utc_offset_minutes()` (`LocalTimeService` lee `Time.get_time_zone_from_system().bias`, `FakeTimeService` un valor fijable) y `format_saved_at` pasa el unix a fecha con aritmética pura (`civil_from_days`), sin `Time.*`. | R-020-11, R-020-14, spec pregunta 15. |
| D9 | **Pausa = congelar.** `GameMenuFlow.menu_open_changed(open)` → `Main._set_world_frozen(open, _FREEZE_PAUSE)`; el motivo propio deja que viaje, muerte y pausa se sumen. La entrada del robot ya la bloquea `UIManager` (`REASON_SCREEN`). Al abrir, `Main` suelta el joystick y el botón de ataque (`_release_touch_input()`) y `_combat_feedback.release_all()`, como el viaje y la muerte. **Ataque en pausa:** con el `World` congelado `poll_attack` no corre, así que una pulsación de Atacar sobre el fondo quedaba pendiente y golpeaba al reanudar; `PlayerInput.set_attack_button_held(true)` deja de guardar la pulsación mientras la entrada está bloqueada, igual que `press_sonar_pulse` y `press_use_consumable` (R-018-13, R-018-17). Con otras pantallas no cambia nada visible: allí `poll_attack` ya descartaba la pulsación en el paso siguiente. **Opciones encima del menú:** `GameMenuFlow` guarda la `OptionsScreen` que abrió y, cuando el menú se cierra por cualquier camino ("•••" incluido, que hoy cierra solo el menú de debajo), la cierra antes; `menu_open_changed(false)` sale después de las dos, así el mundo nunca corre con Opciones abierta. Los relojes reales siguen solos: la caducidad y el generador leen `ITimeService`, así que al descongelar el siguiente chequeo descarta lo caducado y el generador cobra lo producido (R-020-25 sin código). Las demás pantallas no congelan (sin cambios). El HUD se dibuja encima del fondo oscuro (va después de `UIManager`), así que "•••" y los toasts siguen visibles: **interpretación** de "un fondo que tapa el juego" = tapa el mundo 3D. | R-020-22 a R-020-26. |
| D10 | **Umbrales del joystick.** La sensibilidad por defecto es `round(controls.joystick_run_ratio * 100)` y el margen `controls.joystick_run_ratio - controls.joystick_walk_back_ratio`: ni el 80 ni el 10 se copian (P2). `walk_back = maxf(run - margin, dead_zone)`. Solo el joystick (`FloatingJoystick.set_thresholds`); `run` de teclado sigue en `PlayerInput` sin cambios. | R-020-40. |
| D11 | **`settings.cfg` sin objetos: lista blanca antes de parsear.** La documentación de `ConfigFile` no dice si crea objetos al leer (consultada 2026-11-29); su formato es el de `var_to_str`, que admite constructores como `Object(...)`. Una lista negra de subcadenas no basta (el tokenizador puede aceptar espacios o comentarios entre el nombre y el paréntesis; revisión de `architecture-guardian`). Por eso `load()` lee el texto con `FileAccess.get_file_as_string` y lo pasa por `SettingsRules.is_safe_settings_text(text)`: cada línea, sin espacios a los lados, debe ser vacía, un comentario `;` (no `#`: para `ConfigFile` una línea con `#` es el principio de una clave; corregido tras la revisión de `architecture-guardian` de la implementación), una de las secciones `[audio]`, `[graphics]`, `[controls]`, o `clave=valor` con `clave` en `[a-z_]+` y `valor` un entero (`-?[0-9]+`) o un texto `"[a-z]+"`. Si una sola línea no encaja, **se rechaza el archivo entero** (todos los valores por defecto y `push_warning`) y `ConfigFile.parse` nunca lo ve. Solo un texto que pasa la lista blanca llega a `ConfigFile.parse`, y después cada clave pasa por `SettingsRules` (tipo, rango, paso). Escribir sigue siendo `ConfigFile.save`, que con enteros y textos produce exactamente ese subconjunto (un test lo fija: lo que escribe `save()` pasa la lista blanca). T-020-01 lee `core/variant/variant_parser.cpp` de 4.7.2 para confirmar que el subconjunto no puede construir nada. Claves: `[audio] master, music, sfx` (int), `[graphics] quality` ("low" / "medium" / "high"), `[controls] joystick_run_percent` (int). **Verificado (T-020-01, 4.7.2):** `ConfigFile.parse` sí construye objetos: `x=Resource("res://…")`, y también `x=Resource ("res://…")` con un espacio, devuelve el recurso cargado; la lista blanca hace falta. En `core/variant/variant_parser.cpp` de `4.7.2-stable`, `ConfigFile::_parse` lee cada valor con `parse_tag_assign_eof` (un solo token tras `=`), y en `parse_value` solo un `TK_IDENTIFIER` (`Object`, `Resource`, `SubResource`, `ExtResource`, constructores) llega a `ClassDB::instantiate` o `ResourceLoader::load`; `-?[0-9]+` es un `TK_NUMBER` y `"[a-z]+"` un `TK_STRING`, que devuelven su valor sin más. El subconjunto no puede construir nada. | R-020-35, R-020-36, R-020-37. Constitución §2. |
| D12 | **Calidad.** `SettingsApplier` pone `msaa_3d` y `scaling_3d_scale` (modo `SCALING_3D_MODE_BILINEAR`) al viewport raíz y `RenderingServer.directional_shadow_atlas_set_size(size, true)`, y en cada `zone_loaded` y cada cambio, `zone.get_sun().shadow_enabled`. Documentación consultada (2026-11-29): MSAA 3D y el escalado bilineal están en todos los renderers, Compatibility incluido; `shadow_enabled` se cambia en tiempo de ejecución. El atlas en Compatibility no lo dice la documentación: **(verificar)** en T-020-01 y en M2 (medir). **Verificado (T-020-01, 4.7.2):** con `gl_compatibility` (`opengl3`) `RenderingServer.directional_shadow_atlas_set_size(4096 / 2048, true)` existe y corre sin error, y el viewport acepta `MSAA_2X`, `SCALING_3D_MODE_BILINEAR` y escala 0,75; si el atlas cambia algo medible queda para M2. BALANCE §11 no cambia. | R-020-39, P12. |
| D13 | **Audio.** `default_bus_layout.tres` con Master, Music → Master y SFX → Master. `SettingsApplier` hace `set_bus_mute(idx, SettingsRules.is_muted(p))` y `set_bus_volume_db(idx, SettingsRules.volume_db(p))`; un bus que no existe → `push_error`. Que el proyecto cargue ese archivo sin más (`audio/buses/default_bus_layout`) **(verificar)** en T-020-01; si no, se fija el ajuste en `project.godot` y su guarda en `test_project_settings.gd`. **Verificado (T-020-01, 4.7.2):** `audio/buses/default_bus_layout` vale `res://default_bus_layout.tres` por defecto y ese archivo se carga solo al arrancar (tres buses, Music y SFX con envío a Master); `project.godot` no cambia. Sin `AudioManager` (Tarea 4.3). | R-020-38. Spec pregunta 5. |
| D14 | **Atrás tiene un dueño.** `UIManager` emite `unhandled_back` cuando la acción `pause` o `NOTIFICATION_WM_GO_BACK_REQUEST` llegan sin pantalla abierta (y marca la pausa como atendida). Esto cambia la intención de `test_ui_manager.gd::test_r_005_28_nothing_open_does_not_consume_pause` ("sin pantalla, la pausa llega al juego"): se sustituye por `test_r_020_07_unhandled_back_only_without_screen`, que conserva lo que pedía R-005-28 (el juego recibe la pausa, ahora por la señal, y nada se cierra). Pasar a segundo plano abre el menú también con otra pantalla abierta (R-020-32 no pide "sin pantalla"): queda encima de ella. Así un solo nodo decide y una misma pulsación nunca cierra el menú y lo vuelve a abrir. En `MainMenu` se ignora (R-020-07; sigue `quit_on_go_back = false`). En `Main`, `_on_unhandled_back` → `_open_pause_menu()` si `_can_open_overlay()`: robot con batería, sin viaje, juego no bloqueado (la misma guarda que hoy tiene el botón de almacenamiento, ahora en una función; la transferencia está cubierta porque el robot muerto está sin batería hasta reaparecer). `Main._notification(NOTIFICATION_APPLICATION_PAUSED)` hace lo mismo (Android e iOS; en el PC no llega, como el guardado al ir a segundo plano de la spec 010). | R-020-07, R-020-27, R-020-32, R-020-45. |
| D15 | **Guardar.** `GameMenuFlow.save_requested` → `SaveFlow.save_now()` → `SaveManager.save_game(REASON_MANUAL)`. `Hud._on_game_saved` anuncia `REASON_RECHARGED` y `REASON_MANUAL` con `MSG_GAME_SAVED` (`FEEDBACK`: se ve también con la lista en pantalla, R-019-09). Si falla, `save_game` ya emite `ERR_SAVE_FAILED` y `game_saved` no llega. | R-020-28. |
| D16 | **Consejos** (spec pregunta 9; textos para revisar). Juego: `LOADING_TIP_CHARGING` "La base no recarga: construye una estación de carga en el banco." / "The base does not recharge: build a charging station at the bench."; `LOADING_TIP_RUN` "Correr gasta más batería que andar." / "Running drains more battery than walking."; `LOADING_TIP_DROPPED` "Al morir, lo que llevabas se queda donde caíste, pero no para siempre." / "When you die, what you carried stays where you fell, but not forever."; `LOADING_TIP_SONAR` "El sonar marca enemigos y botín cercanos, pero cuesta batería." / "The sonar marks nearby enemies and loot, but it costs battery."; `LOADING_TIP_REPAIR` "Cada golpe desgasta una pieza. Repárala en el banco antes de que se rompa." / "Every hit wears a piece. Repair it at the bench before it breaks."; `LOADING_TIP_CORE` "Al morir conservas el Core; brazos y piernas caen con el inventario." / "When you die you keep your Core; arms and legs fall with the inventory." Lore (SPECS §21.1, sin nombre del programa ni origen de la infección): `LOADING_TIP_LORE_EXPERIMENT` "Eres el fruto fallido de un experimento para pasar consciencias humanas a máquinas." / "You are the failed result of an experiment to move human minds into machines."; `LOADING_TIP_LORE_HIVE` "Los infectados no son torpes: piensan como una sola mente." / "The infected are not mindless: they think as one mind."; `LOADING_TIP_LORE_REBEL_AI` "La IA rebelde nació del mismo programa que tú y se volvió contra sus creadores." / "The rebel AI was born from the same programme as you and turned on its makers."; `LOADING_TIP_LORE_TRANSFER` "Cada vez que caes, tu consciencia vuelve a la base." / "Each time you fall, your mind travels back to the base." Ningún texto lleva números de BALANCE (se quedarían viejos al ajustar). `TipRules.next_index` con el `RandomNumberGenerator` propio de la pantalla (`randomize()`, nunca `randi()` global; los tests lo siembran). El último consejo es `static var` de `LoadingScreen`, porque `Main` (y su pantalla) se libera al salir al menú; es memoria de presentación, no estado de juego. | R-020-43, R-020-44. P9 no aplica (no es generación). |
| D17 | **Progreso.** `ZoneLoader._process` pasa un `Array` a `load_threaded_get_status` (firma y rango 0..1 confirmados en la documentación, 2026-11-29) y emite `load_progressed(progress[0])`; al quedar cargado emite 1.0 antes de instanciar. `Main` lo conecta a `LoadingScreen.set_progress`, que nunca baja. Sin duración mínima (spec 009). | R-020-42, R-020-45. |
| D18 | **"Mundo nuevo" de depuración** (R-010-65, sin cambio de comportamiento). `get_tree().reload_current_scene()` recargaría el menú. Ahora `SaveFlow`: `delete_save()` y, si funciona, `new_world_restart_requested`; `Main` instancia su propia escena (`load(scene_file_path)`, ya en caché) con `start_new_world = true`, le pasa su `change_scene` (D3) y cambia a ella. El mundo nuevo se crea dentro del `Main` nuevo (D2). Sigue ignorado durante un viaje. Test nuevo: `test_r_010_65_new_world_restarts_in_a_new_world`. | R-010-65. |
| D23 | **Crear se niega dentro de `Main`** (carrera, un bug, o D18 con más mundos que el máximo, R-020-16). `SaveFlow.start` devuelve `false` ante cualquier fallo de `create_new_world()` (no solo ante `MSG_SAVE_NEWER_VERSION`), antes de cablear la muerte (sin mundo, `GameManager` no tiene ruleset). `Main` entonces vuelve al menú (`change_scene` con un `MainMenu` nuevo cuyo `start_notice` es la clave del error) y el menú la enseña como toast al mostrarse. Test: `test_r_020_14_refused_creation_returns_to_menu`. | R-020-14, R-020-15. Constitución §2. Revisión de `architecture-guardian`. |
| D24 | **Solo mundos no jugables** (todos de una versión más nueva). R-020-02 pide un jugable para "Continuar" y R-020-03 ningún mundo para "Jugar": el menú enseña "Mundos", "Opciones" y "Salir". **Interpretación.** Desde la lista, el jugador aparta el mundo y, si ya no queda ninguno, vuelve "Jugar" (R-020-21). Test: `test_r_020_02_only_newer_world_shows_worlds_only`. | R-020-02, R-020-03, R-020-18. |
| D25 | **Avisos en el menú.** El menú no tiene `Hud`; tiene su propio `ToastStack` (`toast_stack.tscn` con `toasts.tres`) y enseña un aviso con `notices.tres` y `NoticeRules.shows_toast(severity, false)`, sin lista (todo aviso del menú es `FEEDBACK`). Conecta `SaveManager.save_notice` antes de `load_profile` y de la lista. `MSG_WORLD_SET_ASIDE` es nuevo porque el texto de R-010-49 (`MSG_WORLD_DAMAGED`) dice "empieza un mundo nuevo", que en la lista no es verdad: **interpretación** de "su aviso" en R-020-19. Si apartar un mundo dañado falla, `ERR_SAVE_FAILED` se avisa una vez por sesión y mundo (`SaveManager` recuerda los ids ya avisados en `_aside_failures_reported`, que entra en la lista de `test_r_010_03_variable_whitelist`: no es estado de un jugador), no en cada lista. | R-020-19, spec 019. |
| D26 | **Cerrar cada pantalla.** La lista de mundos y Opciones tienen un botón "Volver" (`MENU_BACK`) además de atrás, Escape y tocar fuera (`closes_on_outside_tap`), porque con el ratón un panel grande deja poco "fuera". `ConfirmScreen` se cierra con "No". | R-020-47, P8. |
| D19 | **Opciones compartidas.** La misma `options_screen.tscn` está en `menu_screens.tres` y en `screens.tres` y recibe `DeviceSettings` por contexto. Cada control llama a un `set_*` (aplica al momento por `changed` → `SettingsApplier`); `on_closed()` llama a `save()` y, si falla, `push_error` (los valores siguen aplicados en esta sesión). Volver con atrás, Escape o tocando fuera devuelve al menú que la abrió (la pila de `UIManager`). Sliders de 0-100 en pasos de 10 y de 50-95 en pasos de 5 desde `options.tres`; calidad en un `OptionButton`. | R-020-33, R-020-34, R-020-35, R-020-47. |
| D20 | **Ajustes y tienda en los tests.** El hook de GUT instala `DeviceSettings` sobre `user://tests/settings.cfg`; `SettingsTestSupport.reset()` borra ese archivo y vuelve a instalarlo. Ningún test toca `user://settings.cfg`. `DeviceSettings` no toca el disco hasta `ensure_loaded`, `load` o `save`. `SaveTestSupport.reset()` también devuelve `GameManager` a un `LocalStore`, para que un `FakeStore` con `full_game` no pase a otro test. | P13 (deterministas). |
| D21 | **Textos** (P11, R-020-46): `MENU_CONTINUE`, `MENU_PLAY`, `MENU_WORLDS`, `MENU_OPTIONS`, `MENU_QUIT`, `WORLDS_TITLE`, `WORLDS_PLAY`, `WORLDS_DELETE`, `WORLDS_NEW`, `MSG_WORLD_LIMIT`, `WORLD_NAME_NUMBER`, `CONFIRM_DELETE_WORLD`, `CONFIRM_SET_ASIDE_WORLD`, `CONFIRM_YES`, `CONFIRM_NO`, `MSG_WORLD_SET_ASIDE`, `GAME_MENU_CONTINUE`, `GAME_MENU_SAVE`, `GAME_MENU_OPTIONS`, `GAME_MENU_EXIT`, `OPTIONS_TITLE`, `OPTIONS_VOLUME_MASTER`, `OPTIONS_VOLUME_MUSIC`, `OPTIONS_VOLUME_SFX`, `OPTIONS_QUALITY`, `OPTIONS_QUALITY_LOW`, `OPTIONS_QUALITY_MEDIUM`, `OPTIONS_QUALITY_HIGH`, `OPTIONS_SENSITIVITY`, `OPTIONS_PERCENT`, `MENU_BACK`, `MENU_BACKGROUND` (nombre de accesibilidad del fondo) y los 10 `LOADING_TIP_*`. El mundo no jugable reutiliza `MSG_SAVE_NEWER_VERSION` (R-020-18 pide "el aviso de R-010-55"). | R-020-46. |
| D22 | **Al cerrar la spec**: `architecture.md` §4 (`scripts/services/` también guarda un servicio local sin contrato, `DeviceSettings`, spec pregunta 10: lee y escribe un archivo como `LocalSaveStore`), §5 (`GameManager` da acceso a `DeviceSettings`), §6 (flujo `MainMenu` ↔ `Main`, `SettingsApplier`), §9.5 (pausa del menú de juego, `unhandled_back`), §10.2 (campo `number`, `settings.cfg` sin objetos); `PMV.md §10` si algo queda abierto; CLAUDE.md (estado); ACTION_PLAN 4.2 (casillas); `docs/systems/` con `system-documenter spec 020`. | P14. |

## 6. Verificación

| Requisito | Test (`game/tests/…`) o paso manual |
|---|---|
| R-020-01 | `unit/test_project_settings.gd::test_r_020_01_main_scene_is_main_menu`; `integration/test_main_menu.gd::test_r_020_01_no_world_until_play` (sin nodos en `players` ni `sonar_targets`, `GameManager.get_world_id() == ""`, `SaveManager.has_world()` falso) |
| R-020-02 | `unit/test_world_list_rules.gd::test_r_020_02_latest_playable`; `integration/test_main_menu.gd::test_r_020_02_continue_first_and_starts_latest` (dos mundos con `FakeStore`, el `Main` pedido lleva el id del último), `test_r_020_02_only_newer_world_shows_worlds_only` (D24) |
| R-020-03 | `integration/test_main_menu.gd::test_r_020_03_play_without_worlds_creates`; `integration/test_main_scene.gd::test_r_020_03_new_world_starts_in_base` (`start_new_world`) |
| R-020-04 | `integration/test_main_menu.gd::test_r_020_04_worlds_button_only_with_worlds` |
| R-020-05 | `integration/test_main_menu.gd::test_r_020_05_options_opens_and_returns` |
| R-020-06 | `integration/test_main_menu.gd::test_r_020_06_quit_runs_quit_action`; `unit/test_save_manager.gd::test_r_020_06_quit_game_without_world_quits` |
| R-020-07 | `unit/test_ui_manager.gd::test_r_020_07_unhandled_back_only_without_screen` (sustituye a `test_r_005_28_nothing_open_does_not_consume_pause`, D14); `integration/test_main_menu.gd::test_r_020_07_back_does_nothing_on_menu`, `test_r_020_07_back_closes_screen_on_top` |
| R-020-08 | `integration/test_main_menu.gd::test_r_020_08_background_has_texture`; `unit/test_hud.gd::test_r_018_06_icons_credited` ampliado al fondo; M1 |
| R-020-09 | `integration/test_main_menu.gd::test_r_020_09_newer_profile_only_options_and_quit` |
| R-020-10 | `integration/test_main_scene.gd::test_r_020_10_loading_covers_until_in_zone` (con `start_world_id`); M1 |
| R-020-11 | `unit/test_world_list_rules.gd::test_r_020_11_newest_first`, `test_r_020_11_format_saved_at`; `unit/test_save_manager.gd::test_r_020_11_lists_every_world`; `integration/test_world_list_screen.gd::test_r_020_11_rows_show_name_and_date` |
| R-020-12 | `integration/test_world_list_screen.gd::test_r_020_12_play_requests_that_world`; `integration/test_main_scene.gd::test_r_020_12_starts_requested_world` (dos mundos; arranca el pedido, no el último) |
| R-020-13 | `unit/test_world_list_rules.gd::test_r_020_13_max_by_entitlement`; `unit/test_world_limit_data.gd::test_r_020_13_values_from_specs`; `unit/test_save_manager.gd::test_r_020_13_full_game_creates_second_world_untouched`, `test_r_020_13_local_store_is_demo` |
| R-020-14 | `unit/test_save_manager.gd::test_r_020_14_create_new_world_fields` (id nuevo, NORMAL, número, escrito al momento, los otros iguales); `unit/test_world_list_rules.gd::test_r_020_14_next_number`; `integration/test_main_scene.gd::test_r_020_14_refused_creation_returns_to_menu` (D23) |
| R-020-15 | `unit/test_save_manager.gd::test_r_020_15_create_refused_at_limit`; `integration/test_world_list_screen.gd::test_r_020_15_new_disabled_with_text` |
| R-020-16 | `unit/test_save_manager.gd::test_r_020_16_more_than_max_all_playable` (dos mundos y demo: los dos listados y jugables, crear no) |
| R-020-17 | `unit/test_save_manager.gd::test_r_020_17_discard_deletes_world_and_backup`; `integration/test_main_menu.gd::test_r_020_17_confirm_names_world`, `test_r_020_17_cancel_changes_nothing`, `test_r_020_17_confirm_deletes` |
| R-020-18 | `unit/test_save_manager.gd::test_r_020_18_newer_listed_not_playable_no_block`, `test_r_020_18_discard_sets_newer_aside`, `test_r_020_18_set_aside_stops_counting`; `integration/test_world_list_screen.gd::test_r_020_18_newer_row_shows_notice` |
| R-020-19 | `unit/test_save_manager.gd::test_r_020_19_damaged_set_aside_once` (aviso una vez; la segunda lista no lo ve) |
| R-020-20 | `unit/test_save_manager.gd::test_r_020_20_profile_untouched` (bytes del Perfil iguales tras crear, guardar y descartar) |
| R-020-21 | `integration/test_main_menu.gd::test_r_020_21_closing_list_refreshes_menu` (borrar el último → "Jugar") |
| R-020-22 | `unit/test_game_menu_screen.gd::test_r_020_22_buttons_above_list_and_overlay` |
| R-020-23 | `integration/test_game_menu_flow.gd::test_r_020_23_menu_freezes_world` (la batería no baja, el zombie no se mueve tras N frames), `test_r_020_23_attack_in_pause_does_not_swing_on_resume`; `unit/test_player_input.gd::test_r_020_23_attack_button_ignored_while_blocked`; M1 |
| R-020-24 | `integration/test_game_menu_flow.gd::test_r_020_24_inventory_does_not_freeze` |
| R-020-25 | `integration/test_game_menu_flow.gd::test_r_020_25_real_clocks_count_while_paused` (`FakeTimeService`: un objeto caducado durante la pausa se va al reanudar; el generador cobra el tiempo de la pausa) |
| R-020-26 | `integration/test_game_menu_flow.gd::test_r_020_26_every_close_path_unfreezes` (Continuar, "•••", atrás, toque fuera), `test_r_020_26_menu_button_with_options_on_top` (cierra las dos y descongela después) |
| R-020-27 | `integration/test_game_menu_flow.gd::test_r_020_27_pause_opens_menu`, `test_r_020_27_not_while_travelling`, `test_r_020_27_not_while_dead`; M2 (atrás en Android) |
| R-020-28 | `integration/test_game_menu_flow.gd::test_r_020_28_save_writes_and_toasts`, `test_r_020_28_failed_save_shows_error`; `unit/test_hud.gd::test_r_020_28_manual_save_announced` |
| R-020-29 | `integration/test_game_menu_flow.gd::test_r_020_29_exit_saves_and_switches_to_menu` (con `SceneSwitchDouble`: nada de la partida en el árbol, D3); `unit/test_save_manager.gd::test_r_020_29_close_world_then_close_saves_nothing`; M1 ("Continuar" devuelve al robot donde estaba) |
| R-020-30 | `integration/test_game_menu_flow.gd::test_r_020_30_failed_exit_save_stays` |
| R-020-31 | `integration/test_main_scene.gd::test_r_020_31_new_game_starts_without_notices` (un `Main` nuevo tras salir: lista y toasts vacíos) |
| R-020-32 | `integration/test_game_menu_flow.gd::test_r_020_32_background_opens_menu` (notificación enviada a `Main`; también con el inventario abierto), `test_r_020_32_not_during_travel`; M2 |
| R-020-33 | `unit/test_options_screen.gd::test_r_020_33_controls`; `integration/test_game_menu_flow.gd::test_r_020_33_options_from_game_menu` |
| R-020-34 | `unit/test_options_screen.gd::test_r_020_34_change_applies_at_once`; `unit/test_settings_applier.gd::test_r_020_34_follows_changes` |
| R-020-35 | `unit/test_device_settings.gd::test_r_020_35_save_and_load_round_trip`, `test_r_020_35_not_in_profile_or_world`, `test_r_020_35_saved_text_passes_whitelist`; `unit/test_save_manager.gd::test_r_020_35_world_changes_leave_settings` (`settings.cfg` igual tras `create_new_world` y `discard_world`); `unit/test_options_screen.gd::test_r_020_35_saves_on_close`; M1 (cerrar y abrir la app) |
| R-020-36 | `unit/test_device_settings.gd::test_r_020_36_missing_file_defaults`; `integration/test_main_menu.gd::test_r_020_36_settings_applied_before_menu` |
| R-020-37 | `unit/test_device_settings.gd::test_r_020_37_bad_value_defaults_and_warns` (tipo, rango, paso; los demás quedan), `test_r_020_37_object_constructor_rejects_file` (forma canónica, con espacios, tabulador, comentario intercalado y `Resource("user://…")`); `unit/test_settings_rules.gd::test_r_020_37_whitelist_*`, `test_r_020_37_*` |
| R-020-38 | `unit/test_project_settings.gd::test_r_020_38_bus_layout` (tres buses, envíos a Master); `unit/test_settings_rules.gd::test_r_020_38_volume_db_and_mute`; `unit/test_settings_applier.gd::test_r_020_38_sets_bus_volume` (lee `get_bus_volume_db` y `is_bus_mute`, y los restaura) |
| R-020-39 | `unit/test_options_config_data.gd::test_r_020_39_presets_match_balance`; `unit/test_settings_applier.gd::test_r_020_39_quality_to_viewport_and_sun`, `test_r_020_39_applies_to_next_zone`; `integration/test_zone_loader.gd::test_r_020_39_every_zone_has_sun`; M2 (FPS en Baja y Alta) |
| R-020-40 | `unit/test_settings_rules.gd::test_r_020_40_thresholds_from_controls`, `test_r_020_40_walk_back_never_under_dead_zone`; `unit/test_joystick_logic.gd::test_r_020_40_interpret_with_thresholds`; `unit/test_floating_joystick.gd::test_r_020_40_set_thresholds`; `integration/test_robot_movement.gd::test_r_020_40_keyboard_run_unchanged` (con la sensibilidad al 95 %, Shift sigue corriendo); los de R-002-16 siguen en verde; M2 |
| R-020-41 | `unit/test_device_settings.gd::test_r_020_35_not_in_profile_or_world`; `unit/test_save_manager.gd::test_r_010_03_variable_whitelist` sin cambios; revisión de `architecture-guardian` |
| R-020-42 | `unit/test_loading_screen.gd::test_r_020_42_progress_never_goes_back`, `test_r_020_42_starts_at_zero`; `integration/test_zone_loader.gd::test_r_020_42_emits_progress_up_to_one` |
| R-020-43 | `unit/test_tip_rules.gd::test_r_020_43_never_repeats_last`, `test_r_020_43_single_tip`; `unit/test_loading_screen.gd::test_r_020_43_tip_changes_between_shows` |
| R-020-44 | `unit/test_loading_tips_data.gd::test_r_020_44_tips_are_translated_keys` (10 claves con ES y EN); revisión de textos en esta revisión del plan (D16) |
| R-020-45 | Los tests de R-009-07 en `test_main_scene.gd` siguen en verde; `integration/test_game_menu_flow.gd::test_r_020_27_not_while_travelling` |
| R-020-46 | `unit/test_menu_texts.gd::test_r_020_46_keys_have_es_and_en` (lista de D21); `i18n-auditor` |
| R-020-47 | `integration/test_main_menu.gd::test_r_020_47_screens_return_to_opener`; M1 (ratón) y M2 (táctil) |

Pasos manuales:

- **M1 (PC, criterio de hecho §5).** Abrir el juego: menú con fondo; sin mundos "Jugar"; jugar entra en la base tras la
  barra y un consejo. Volver con "Salir al menú": "Continuar" y "Mundos". En la lista, el mundo con nombre y fecha,
  "Nuevo mundo" desactivado con su texto. "Borrar" → confirmación → aceptar → el menú dice "Jugar". Crear otro: base con
  otra semilla (lista de depuración). En la zona verde: "•••" y Escape pausan (la batería no baja, los zombies se paran);
  "Continuar" sigue; "Guardar" da "Partida guardada"; "Salir al menú" y "Continuar" devuelven al robot donde estaba.
  Opciones: "Música" a 0 deja el bus mudo (monitor de audio del editor), la calidad cambia sombras y nitidez al momento,
  subir la sensibilidad (modo `force_touch_debug`) obliga a empujar más. Cerrar y abrir la app: los ajustes siguen.
- **M2 (Android, APK debug).** Atrás en el menú principal no cierra; atrás en la zona pausa; mandar la app a segundo
  plano y volver la encuentra en pausa; el joystick con 50 % y 95 %; FPS con la base y la zona verde en Baja y Alta
  (lista de depuración), anotados en `docs/systems/`. Si el atlas o el MSAA no cambian nada medible, se anota y se
  revisa BALANCE §11 (spec pregunta 4).

## 7. Check de constitución

| Principio | Cumple | Nota |
|---|---|---|
| P1 Spec primero | ✅ | Cada decisión cita su requisito. Interpretaciones marcadas: D7 (texto del mundo no jugable), D9 (el fondo tapa el mundo 3D, no el HUD), D24 (solo mundos no jugables), D25 (`MSG_WORLD_SET_ASIDE` como "su aviso" de R-020-19) |
| P2 Una fuente de verdad | ✅ | Límites en `world_limits.tres`; rangos y presets en `options.tres`; sensibilidad por defecto, margen y zona muerta derivados de `controls.tres` (D10); la regla de "atrás" en `UIManager` (D14); la guarda de "puede abrirse algo" en una función de `Main` |
| P3 Lógica separada | ✅ | `WorldListRules`, `SettingsRules`, `TipRules` y `JoystickLogic` puros; las pantallas solo emiten; `MainMenu`, `Main` y `SettingsApplier` cablean |
| P4 Estado por jugador | ✅ | Los ajustes son del dispositivo y no del jugador ni del mundo (R-020-41); `GameManager` solo da acceso, como al reloj. La pausa congela todo el `World` porque el PMV es de un jugador (spec §4, cooperativo fuera) |
| P5 Datos como recursos | ✅ | `WorldLimitData`, `OptionsConfigData`, `GraphicsPresetData`, `LoadingTipsData` con `class_name` y `.tres` |
| P6 Señales | ✅ | Pantallas → flujos por señales; `unhandled_back`, `menu_open_changed`, `load_progressed`, `DeviceSettings.changed`; `%Sun` y `@export`, sin rutas largas. `MainMenu` carga `Main` por export y `Main` carga el menú por ruta (D2): no es `get_node` |
| P7 Tipado | ✅ | Todo tipado; `Dictionary[OptionsConfigData.Quality, GraphicsPresetData]` como los de la spec 019 |
| P8 Plataforma | ✅ | Sin `OS.*` en juego; atrás de Android y segundo plano por notificaciones en `UIManager` y `Main` (capa de UI/arranque); el renderer sigue siendo Compatibility en las dos |
| P9 Determinismo | ✅ | La semilla de un mundo nuevo sigue saliendo de `Crypto` (creación, no generación, spec 010 pregunta 9); los consejos usan su propio RNG, nunca el global |
| P10 Servicios | ✅ | El máximo pregunta a `IStore` por el derecho; `DeviceSettings` sin contrato `I…` (spec pregunta 10: nunca irá a un servidor) |
| P11 i18n | ✅ | Todo texto nuevo por clave en ES y EN (D21); nombre de mundo y fecha formateados al enseñarlos |
| P12 Presupuesto móvil | ✅ | La calidad Baja quita sombras y baja la escala; se mide en Android (M2); el menú es 2D sin 3D vivo (el fondo es una imagen) |
| P13 Test primero | ✅ | Reglas puras, `DeviceSettings` y `SaveManager` con sus tests antes que las escenas |
| P14 Alcance | ✅ | Sin música, SFX, animaciones, idioma, semilla elegible, nombre editable ni recuperar mundos apartados (spec §4) |

## 8. Riesgos y alternativas descartadas

- **`change_scene_to_node` en 4.7.2** podría no existir o comportarse distinto → T-020-01 lo comprueba antes de nada;
  si falta, `MainMenu` y `Main` añaden el nodo nuevo a `root`, ponen `current_scene` y liberan el viejo (mismo
  `Callable`, D3).
- **Un fotograma sin pantalla de carga** entre quitar el menú y el `_ready` de `Main`: según la documentación el cambio se
  hace al final del fotograma; si se ve un parpadeo en M1/M2, el menú enseña su propia `LoadingScreen` antes de llamar a
  `change_scene`.
- **Mundo de versión más nueva elegido por carrera** (la lista lo vio jugable y el archivo cambió): `load_game(id)`
  sigue la regla de la spec 010 (bloqueo y `NoticeScreen`); no se busca otra salida (fuera de alcance).
- **`ConfigFile` y objetos** (D11): la lista blanca rechaza todo lo que no sea el subconjunto que escribimos; un archivo
  editado a mano con otra forma válida (por ejemplo, espacios raros) vuelve a los valores por defecto, con aviso. Se
  acepta: los ajustes son baratos de rehacer. Descartada la lista negra de constructores (revisión de
  `architecture-guardian`).
- **Leer todos los mundos** para la lista descifra cada archivo; con el máximo de la demo es uno. Si v1.1 permite muchos
  y se nota, se cachean las cabeceras.
- **`Main` bloqueado sin salida.** Un mundo que pasa a ser de una versión más nueva entre listarlo y jugarlo deja `Main`
  con la `NoticeScreen` de la spec 010 y `_blocked` en `SaveManager` hasta cerrar la app (`_can_open_overlay` excluye el
  juego bloqueado). Se acepta por alcance (carrera muy rara); si hace falta, la `NoticeScreen` gana "Salir al menú".
- **Cargar `main.tscn` con el menú** alarga el arranque. Se mide en M2; si molesta, el menú lo pide con
  `load_threaded_request` al mostrarse.
- **Botón "Salir" en iOS** va contra las pautas de Apple; el PMV es Android. Se revisa cuando llegue iOS.
- **Fecha con el desfase horario actual:** un guardado de antes de un cambio de hora sale con una hora de diferencia.
  Cosmético; se acepta.
- **Descartado:** crear el mundo en el menú antes de instanciar `Main` (el documento escrito al momento no tendría al
  robot; D2); un `NoticeScreen` en el menú para el Perfil nuevo (R-020-09 quiere "Opciones" y "Salir" usables);
  guardar los ajustes en el Perfil (R-020-41); un `Timer` de duración mínima en la carga (spec 009).

## 9. Cambios durante la implementación

Lo que el código necesitó y el plan no decía, anotado al implementarlo (2026-11-29). Ninguno cambia un requisito.

- **Fecha de la lista (D8):** `ITimeService.utc_offset_minutes()` y `civil_from_days` en `WorldListRules`, por la guarda
  `test_r_012_19` (decisión del usuario, anotada en D8).
- **`GameManager.use_entitlement_store()`** en vez de `use_store()`: la guarda `test_r_010_02` prohíbe `use_store(`
  fuera de `SaveManager` (anotado en §3).
- **`SaveManager._aside_failures_reported`** entra en la lista de `test_r_010_03_variable_whitelist` (anotado en D25).
- **`MSG_WORLD_LIMIT` en `notices.tres`** (`FEEDBACK`), además de `MSG_WORLD_SET_ASIDE`: el menú enseña el aviso de D23
  con `notices.tres`, y sin fila sería un error.
- **Creación negada (D23):** `SaveFlow.start` también llama a `SaveManager.close_world()`, porque un `create_world` que
  no pudo escribir deja un mundo empezado en memoria que el cierre de la app guardaría desde el menú. `SaveFlow` da la
  clave con `get_refused_creation()`.
- **Métodos pequeños fuera del contrato de §3:** `DeviceSettings.get_path()` y `get_graphics_preset()`,
  `SettingsRules.default_run_percent()` y las constantes de sección, `FloatingJoystick.get_thresholds()`,
  `WorldRow.world_name()`, `WorldListScreen.get_rows()`, `OptionsScreen.options` (export del mismo `options.tres`),
  `MainMenu.notice_catalog` (export de `notices.tres`) y sus `BUTTON_*`; `SceneSwitchDouble.adds_next`,
  `free_switched()`, `get_current()` y `as_callable()` para que un test del menú nunca arranque un `Main`.
- **Tests:** los de arranque de `Main` (R-020-03, R-020-10, R-020-12, R-020-14 de D23, R-020-31 y el `change_scene` de
  D3) viven en `integration/test_main_start.gd` y no en `test_main_scene.gd`, cuyo `before_each` ya arranca un `Main`.
  `test_game_menu_flow.gd::test_r_018_23_menu_opens_through_ui_manager_and_blocks` cambia "el robot sigue procesando"
  por "el `World` está congelado", porque R-020-23 sustituye esa parte de R-018-23. `test_r_005_28_nothing_open_does_not_consume_pause`
  se sustituyó como decía D14.
- **Revisión de `architecture-guardian` de la implementación (2026-11-29):** la lista blanca aceptaba `#` como
  comentario y `ConfigFile.parse` cargaba `#x=Resource("…")` como una clave más; ahora solo `;` es comentario (D11
  corregido, tests de los dos casos). Un mundo pedido que ya no existe pasa por `create_new_world()` (con el límite) y,
  si se niega, `Main` vuelve al menú como en D23. `OptionsScreen` lee los rangos de `DeviceSettings.get_options()`
  (una sola fuente). La lista lee los mundos una vez y crear un mundo las lee una vez. `SaveFlow` desconecta los avisos
  al salir del árbol; los cambios de escena informan de un fallo. Test nuevo `test_r_020_32_not_during_travel`.
- **Prueba manual M1 (2026-11-30):** la lista de `DebugHud` está en su propio `CanvasLayer` (capa 10) y tapaba
  Opciones, que se abre centrada encima del menú de juego. `GameMenuFlow` oculta la lista mientras Opciones está abierta
  y la vuelve a mostrar al cerrarla si el menú sigue abierto (`test_r_020_33_options_hide_debug_list`). Solo afecta a
  builds de depuración.
- **R-020-48 (2026-11-30, aprobado tras la prueba M1):** el menú de juego pausa, así que los FPS no se podían medir
  jugando. `%FpsLabel` sale de la lista de `DebugHud` y pasa a ser hija directa del `CanvasLayer`, anclada arriba a la
  derecha entre el panel de estado y el sonar (x 1160–1592, y 24–80 a 1920×1080); se ve siempre en depuración, también
  en pausa y con pantallas abiertas, y se oculta con todo `DebugHud` en *release*. No lee el área segura (solo `Hud` lo
  hace, spec 018): con una muesca a la derecha podría quedar debajo, y es solo de depuración. Tests:
  `test_debug_hud.gd::test_r_020_48_*` (sustituye a `test_r_007_22_xp_below_fps`, cuyo orden ya no aplica) y
  `test_game_menu_flow.gd::test_r_020_48_fps_shown_while_paused` (visible en pausa, sin solaparse con el panel de
  estado, el sonar, "•••", el menú ni la lista). Comprobado con una captura a 1920×1080.
- **Prueba manual M1, calidad (2026-11-30):** la lista desplegable de "Calidad gráfica" salía con la letra por defecto
  (16 px) y filas diminutas: el `PopupMenu` de un `OptionButton` es una ventana aparte y no hereda los *overrides* del
  botón. `OptionsScreen` le pone el tamaño de letra del botón y una separación que deja cada fila tan alta como el botón
  (72 px), para tocarla con el dedo (`test_options_screen.gd::test_r_020_33_quality_list_readable`). Comprobado con una
  captura a 1920×1080.
- **Resultado M1 y M2 (2026-12-01, usuario): correctos** en el PC y en el APK de Android, con los arreglos de arriba.
  FPS en Android: 60 en calidad Alta (el tope); Baja y Media no se midieron, porque Alta ya llega al objetivo de PMV
  §3.2. Con el tope alcanzado no se puede saber si el atlas o el MSAA cambian algo, así que BALANCE §11 no cambia; se
  vuelve a medir si un móvil más modesto no llega a 30 FPS.
