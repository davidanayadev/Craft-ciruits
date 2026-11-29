# Plan 019 — Avisos con prioridad y toasts

| Campo | Valor |
|---|---|
| **Spec** | [spec.md](spec.md) (*Aprobado* 2026-11-28) |
| **Estado** | Planificado (2026-11-28; revisado por `architecture-guardian`, hallazgos aplicados) |

## 1. Enfoque

Un solo canal. `Hud.show_notice(key, args)` deja de ser "el mensaje corto" y pasa a ser la única entrada de todos los
avisos: los que ya llegaban por ahí (inventario lleno, `use_refused`, generador, guardado) y los hechos del robot que
hoy van directos a `NoticeLog.add` (batería baja, pieza rota, nivel, recuerdo, hueco del Core). Para cada aviso, el
`Hud` busca su severidad en un recurso (`NoticeCatalogData`, clave → severidad) y una regla pura (`NoticeRules`) decide
si entra en la lista y si sale como toast. Los toasts los ordena una cola pura (`ToastQueue`: tope visible, cola,
prioridad de `WARNING`, fusión de repetidos) y los pinta un nodo de presentación (`ToastStack` con `ToastView`s) en el
sitio del mensaje corto, que desaparece.

Se mantiene el nombre `show_notice` porque `SaveFlow` (`SaveManager.save_notice`) y `StructureUseFlow` (generador) ya lo
llaman: no cambian. La lógica nueva es pura (`NoticeRules`, `ToastQueue`) y se prueba sin escena; la escena solo pinta.

Descartado: que cada emisor diga su severidad (`show_notice(key, args, severity)`). R-019-02 la quiere en datos, y
repartirla por `SaveFlow`, `StructureUseFlow` y el `Hud` duplicaría la tabla de §3.

## 2. Archivos

| Archivo (`game/…`) | Nuevo / Cambia | Responsabilidad |
|---|---|---|
| `scripts/systems/notice_rules.gd` | Nuevo | `NoticeRules`: la tabla de §3 (`goes_to_list`, `shows_toast`) |
| `scripts/data/notice_catalog_data.gd` | Nuevo | `NoticeCatalogData`: enum `Severity` y clave de traducción → severidad |
| `resources/ui/notices.tres` | Nuevo | Las 13 claves de hoy con su severidad (§4) |
| `scripts/data/toast_entry.gd` | Nuevo | `ToastEntry`: un toast (clave, argumentos, severidad, repeticiones, tiempo) |
| `scripts/systems/toast_queue.gd` | Nuevo | `ToastQueue`: visibles, cola, prioridad, fusión y caducidad |
| `scripts/data/toast_style_data.gd` | Nuevo | `ToastStyleData`: duración, icono, nombre de accesibilidad y acento de una severidad |
| `scripts/data/toast_config_data.gd` | Nuevo | `ToastConfigData`: toasts visibles a la vez y un estilo por severidad con toast |
| `resources/ui/toasts.tres` | Nuevo | 3 visibles; estilos `FEEDBACK`, `SUCCESS`, `WARNING` (§4) |
| `resources/ui/alert_fill.tres` | Nuevo | `StyleBoxFlat` naranja de alerta, sacado de `hud.tscn` (D8) |
| `scenes/ui/toast_view.gd`, `.tscn` | Nuevo | Pinta un toast: acento, icono, texto y "×N"; se retraduce |
| `scenes/ui/toast_stack.gd`, `.tscn` | Nuevo | Dueño de la `ToastQueue`; pinta los visibles; avanza el tiempo solo con toasts |
| `assets/textures/icons/hud/notice_feedback.svg`, `notice_success.svg`, `notice_warning.svg` | Nuevo | Iconos propios de una tinta (D9) |
| `assets/CREDITS.md` | Cambia | Tres filas (obra propia, CC0) |
| `scripts/systems/notice_log.gd` | Cambia | `is_reading() -> bool` (D10) |
| `scenes/ui/hud.gd`, `hud.tscn` | Cambia | `show_notice` enruta por severidad; los hechos pasan por `show_notice`; `clear_toasts()`; `%ToastStack` sustituye a `%MessageLabel` y `%MessageTimer`; `low_battery_fill` apunta a `alert_fill.tres` |
| `scenes/main.gd` | Cambia | `clear_toasts()` al morir el jugador local y al empezar un viaje desde una zona cargada (D12) |
| `i18n/strings.csv` | Cambia | `TOAST_REPEAT`, `NOTICE_SEVERITY_FEEDBACK`, `NOTICE_SEVERITY_SUCCESS`, `NOTICE_SEVERITY_WARNING` |
| `tests/support/toast_test_support.gd` | Nuevo | `ToastTestSupport.texts(hud)`, `severities(hud)` y `entries(hud)`: lo que enseñan los toasts visibles; `expire_all(hud)`: deja correr su reloj hasta que se van |
| `tests/unit/test_notice_rules.gd`, `test_notice_catalog_data.gd`, `test_toast_config_data.gd`, `test_toast_queue.gd`, `test_toast_stack.gd`, `test_toast_view.gd` | Nuevo | §5 |
| `tests/unit/test_hud.gd`, `test_notice_log.gd` | Cambia | Tests de spec 019; los del mensaje corto pasan a toasts (D14) |
| `tests/integration/test_main_scene.gd`, `test_save_triggers.gd`, `test_structure_use_flow.gd`, `test_hud_notices.gd`, `test_game_menu_flow.gd`, `test_hud_attack_input.gd` | Cambia | Leen toasts en vez de `%MessageLabel` (D14) y añaden los de R-019-08 a R-019-11 |

## 3. Contratos

```gdscript
class_name NoticeRules
extends RefCounted
## The severity table of spec 019 §3. The enum lives in the data layer (D2).

## INFO, SUCCESS and WARNING (R-019-03).
static func goes_to_list(severity: Severity) -> bool
## FEEDBACK always; SUCCESS and WARNING unless the list is on screen
## (R-019-04, R-019-09); INFO never.
static func shows_toast(severity: Severity, list_on_screen: bool) -> bool
```

```gdscript
class_name NoticeCatalogData
extends Resource

## The four severities of spec 019 §3 (R-019-01).
enum Severity { FEEDBACK, INFO, SUCCESS, WARNING }

## Translation key of a notice → its severity (R-019-02).
@export var severities: Dictionary[StringName, NoticeCatalogData.Severity] = {}  # verified in 4.7.2 (T-019-01)

## An unknown key → push_error and FEEDBACK: it is still shown and never
## enters the list (D3).
func get_severity(key: StringName) -> NoticeCatalogData.Severity
```

```gdscript
class_name ToastEntry
extends RefCounted

var key: StringName
var args: Array            # already translated, as NoticeEntry (plan 012 D18)
var severity: NoticeCatalogData.Severity
var count: int = 1         # times it arrived (R-019-07)
var duration_s: float
var time_left_s: float     # counts only while shown

func _init(entry_key: StringName, entry_args: Array, entry_severity: NoticeCatalogData.Severity, entry_duration_s: float) -> void
## Same key and same args (R-019-07).
func matches(other_key: StringName, other_args: Array) -> bool
```

```gdscript
class_name ToastQueue
extends RefCounted
## Shown toasts and the waiting queue (R-019-06, R-019-07). Pure: time comes
## through advance().

## The shown or the waiting list changed (a toast in, out, merged or cleared).
signal changed

## max_visible < 1 → push_error and 1.
func _init(max_visible: int) -> void
## Merges with a shown or waiting toast of the same key and args (D4);
## else shows it if there is room; else queues it (WARNING before every
## waiting non-WARNING, D4). duration_s <= 0 → push_error, ignored.
func push(key: StringName, args: Array, severity: NoticeCatalogData.Severity, duration_s: float) -> void
## Takes delta from every shown toast; the expired leave and the first waiting
## ones take their place with their full time. delta < 0 → push_error.
func advance(delta: float) -> void
func clear() -> void
## Top to bottom: arrival order on screen.
func get_shown() -> Array[ToastEntry]
## In the order they will be shown.
func get_waiting() -> Array[ToastEntry]
func is_empty() -> bool
```

```gdscript
class_name ToastStyleData
extends Resource

@export var duration_s: float = 0.0
@export var icon: Texture2D
@export var icon_accessibility_key: StringName = &""
## Colour of the severity (R-019-05); WARNING's is alert_fill.tres.
@export var accent: StyleBox
```

```gdscript
class_name ToastConfigData
extends Resource

@export var max_visible: int = 0
## Width of the stack and of each toast, gap between toasts and text size
## (spec §3: sizes live in the UI resource).
@export var width: float = 0.0
@export var separation: int = 0
@export var font_size: int = 0
@export var styles: Dictionary[NoticeCatalogData.Severity, ToastStyleData] = {}  # verified in 4.7.2 (T-019-01)

## A severity without a style → push_error and null.
func get_style(severity: NoticeCatalogData.Severity) -> ToastStyleData
```

```gdscript
class_name ToastStack
extends VBoxContainer
## The toasts of the HUD (R-019-04): owns a ToastQueue and paints its shown
## toasts top to bottom. Processes only while there are toasts, like
## DamageFlash. Never takes input (R-019-08).

@export var config: ToastConfigData

## No style for the severity → push_error (from get_style), nothing shown.
func show_toast(key: StringName, args: Array, severity: NoticeCatalogData.Severity) -> void
func clear() -> void
## Called by _process; public so tests drive the time, like DamageFlash.advance.
func advance(delta: float) -> void
## Top to bottom (a copy, read-only).
func get_shown() -> Array[ToastEntry]
```

```gdscript
class_name ToastView
extends PanelContainer
## One toast: accent, icon with its accessibility name, text and "×N".
## Translates again on NOTIFICATION_TRANSLATION_CHANGED (R-019-12).

const TOAST_REPEAT := &"TOAST_REPEAT"

func show_entry(entry: ToastEntry, style: ToastStyleData) -> void
## ToastStack passes ToastConfigData.font_size (D6).
func set_font_size(font_size: int) -> void
```

```gdscript
# Hud (changes)
## The severity of every notice (R-019-02).
@export var notice_catalog: NoticeCatalogData

## The one entry of every notice (spec 019): its severity decides the list
## (R-019-03) and the toast (R-019-04, R-019-09). Args are translated by the
## caller, as today.
func show_notice(message_key: StringName, args: Array = []) -> void
## Drops shown and waiting toasts; the list keeps its notices (R-019-11).
func clear_toasts() -> void

# NoticeLog (change)
## True while the game menu shows the list (R-018-25, R-019-09).
func is_reading() -> bool
```

Se borran `Hud._on_message_timer_timeout`, `%MessageLabel` y `%MessageTimer`. Sin señales nuevas en el `EventBus`, sin
autoload, sin cambios en el guardado.

## 4. Datos

Ningún valor es de balance (spec §3): son de UI y se documentan en `docs/systems/ui.md`.

`resources/ui/notices.tres` (`NoticeCatalogData.severities`), desde la tabla de la spec §3:

| Clave | Constante que la emite | Severidad |
|---|---|---|
| `MSG_INVENTORY_FULL` | `InventoryComponent.MSG_INVENTORY_FULL` | `FEEDBACK` |
| `ERR_BATTERY_FULL`, `ERR_NO_PORTABLE_BATTERY` | `ConsumableRules` (`use_refused`) | `FEEDBACK` |
| `MSG_GENERATOR_EMPTY` | `WindGeneratorComponent.MSG_GENERATOR_EMPTY` | `FEEDBACK` |
| `MSG_GAME_SAVED` | `Hud.MSG_GAME_SAVED` | `FEEDBACK` |
| `ERR_SAVE_FAILED`, `MSG_WORLD_DAMAGED`, `MSG_PROFILE_DAMAGED` | `SaveManager.save_notice` | `FEEDBACK` |
| `NOTICE_ENGRAM_LEARNED`, `NOTICE_CORE_SLOT_OPENED` | `Hud` | `INFO` |
| `NOTICE_LEVEL_UP` | `Hud` | `SUCCESS` |
| `NOTICE_BATTERY_LOW`, `MSG_PIECE_BROKEN` | `Hud` | `WARNING` |

`resources/ui/toasts.tres` (`ToastConfigData`), desde la spec pregunta 6:

| Campo | Valor |
|---|---|
| `max_visible` | 3 |
| `width`, `separation`, `font_size` | 960 (el ancho del mensaje corto de hoy, (480,144)-(1440,204)), 12, 40 (su tamaño de letra) |
| `FEEDBACK` | 1,5 s · `notice_feedback.svg` · `NOTICE_SEVERITY_FEEDBACK` · acento gris azulado |
| `SUCCESS` | 2,5 s · `notice_success.svg` · `NOTICE_SEVERITY_SUCCESS` · acento verde |
| `WARNING` | 4 s · `notice_warning.svg` · `NOTICE_SEVERITY_WARNING` · `alert_fill.tres` |

El aspecto fijo del toast (fondo del panel, radio, ancho del acento, icono de 48×48, separación de la fila, contorno
del texto) es presentación de `toast_view.tscn`, como los tamaños de `hud.tscn`; solo pasa a `ToastConfigData` lo que
la spec pregunta 6 quiere ajustar (visibles, ancho, separación, tamaño de letra, duraciones y acentos). Si M2 pide
ajustar algo más, se mueve entonces.

`INFO` no tiene estilo: nunca sale como toast (spec §3), así que el 2,5 s de la pregunta 6 para `INFO` no se usa y no se
escribe (P14). `alert_fill.tres`: `StyleBoxFlat` con `bg_color = Color(1, 0.55, 0.1, 1)`, el mismo valor que hoy está
como `sub_resource` en `hud.tscn`.

## 5. Decisiones

| # | Decisión | Requisitos y motivo |
|---|---|---|
| D1 | **Un canal.** `Hud.show_notice(key, args)`: `severity = notice_catalog.get_severity(key)`; `list_on_screen = _notices.is_reading()`; si `NoticeRules.goes_to_list(severity)`, `_notices.add(key, args)`; si `NoticeRules.shows_toast(severity, list_on_screen)`, `%ToastStack.show_toast(key, args, severity)`. Los hechos del robot llaman a `show_notice` en vez de a `_notices.add` (`battery_low` → `show_notice.bind(NOTICE_BATTERY_LOW)`, `piece_broken`, `level_up`, `engram_learned`), con el mismo orden de hoy en `level_up` (huecos primero, nivel después, plan 018 D13). Sin `notice_catalog` asignado → `push_error` en `_ready` y todo se trata como `FEEDBACK`: se ve, pero no entra en la lista; el `push_error` lo delata. | R-019-01, R-019-03, R-019-04. Un solo sitio decide (P2). |
| D2 | **La tabla de §3 en código puro.** `NoticeRules.goes_to_list` y `shows_toast` son la regla de la spec (qué hace cada severidad), no un valor ajustable; R-019-02 pide en datos solo la severidad de cada aviso. El enum `Severity` vive en la capa de datos (`NoticeCatalogData.Severity`), como `PieceData.SlotType`, porque `NoticeCatalogData` y `ToastConfigData` lo exportan y los datos no dependen de los sistemas (architecture §3); `NoticeRules` lo usa. | R-019-01, R-019-02, R-019-03, R-019-09. P3. Revisión de `architecture-guardian`. |
| D3 | **Clave desconocida.** `get_severity` de una clave sin fila → `push_error` con la clave y `FEEDBACK`: el jugador ve el aviso y la lista no se ensucia; el error delata la fila que falta en cualquier test que pase por ahí. Un test fija que cada constante de la tabla de §4 tiene la severidad de la spec. | R-019-02. Constitución §2 (nada de fallos silenciosos). |
| D4 | **Reglas de la cola.** `push`: (1) si un toast visible tiene la misma clave y argumentos (`ToastEntry.matches`, `Array ==` por valor: verificado en 4.7.2, T-019-01), `count += 1` y `time_left_s = duration_s`; (2) si no, si uno en espera coincide, `count += 1` (aún no tiene tiempo que reiniciar; sale con su "×N" y su duración entera); (3) si no, con sitio se muestra con su duración entera; (4) si no, espera: un `WARNING` se inserta tras el último `WARNING` en espera (delante de todos los demás), el resto al final. `advance`: resta `delta` a los visibles, quita los que llegan a ≤ 0 y sube los primeros en espera, cada uno con su duración entera. Los visibles se apilan en orden de llegada de arriba abajo; uno que sube va abajo. El punto (2) lo pide R-019-07, enmendado el 2026-11-28 a raíz de la revisión de `architecture-guardian` (spec pregunta 7). | R-019-06, R-019-07. P1, P3, P13. |
| D5 | **`ToastStack`** (`%ToastStack`, hijo de `%SafeArea`, en el sitio de `%MessageLabel`: (480,144)-(1440,…) anclado arriba al centro, crece hacia abajo; ancho y `separation` de `config`). En `_ready` crea `config.max_visible` `ToastView` ocultas y en cada `changed` de la cola pinta `get_shown()` en ellas (sin instanciar ni liberar nodos por aviso, P12). `_process(delta)` llama a `advance(delta)` y se apaga con `set_process(false)` cuando la cola queda vacía, como `DamageFlash`: no lee estado de juego (R-018-04). | R-019-04, R-019-06. |
| D6 | **`ToastView`.** `%Accent` (`Panel` con `style.accent` como `panel` override), `%Icon` (`TextureRect` con `accessibility_name = tr(style.icon_accessibility_key)`), `%Text` y `%Count` (`Label`, `auto_translate_mode` desactivado). Guarda la entrada y el estilo; `_render()` pone `tr(key)` o `tr(key) % args`, `tr(TOAST_REPEAT) % count` con `count > 1` (oculto con 1) y `%Icon.accessibility_name`; `font_size` de `ToastConfigData` (se lo pasa `ToastStack`). `NOTIFICATION_TRANSLATION_CHANGED` vuelve a llamar a `_render()`, así que texto, contador y nombre de accesibilidad se retraducen. Los argumentos ya vienen traducidos (nombre de pieza o de recuerdo): como en la lista, no cambian con el idioma (`docs/systems/ui.md`, trampas). | R-019-05, R-019-07, R-019-12. |
| D7 | **Duración y estilo por severidad** en `ToastConfigData.styles`. Un test comprueba que toda severidad con `shows_toast(…, false)` tiene estilo con duración > 0, icono, clave y acento. | R-019-04, R-019-05. |
| D8 | **Un solo color de alerta.** El `sub_resource` `low_battery_fill` de `hud.tscn` pasa a `resources/ui/alert_fill.tres`; `Hud.low_battery_fill` y el `accent` de `WARNING` apuntan a ese archivo. Un test comprueba que es el mismo recurso. | R-019-05, P2. |
| D9 | **Iconos** propios, SVG de una tinta como los de la spec 018: `notice_feedback` (bocadillo), `notice_success` (flecha arriba), `notice_warning` (triángulo con "!"), con su fila en `CREDITS.md`. Forma distinta por severidad: el color nunca va solo. | R-019-05. Sin descargas (presupuesto €0). |
| D10 | **Menú abierto.** `NoticeLog.is_reading()` lee el `_reading` que ya pone `GameMenuScreen` (`set_reading(true)` en `setup`, `false` en `on_closed`, plan 018 D15). El `Hud` no conoce `GameMenuFlow`. Un `SUCCESS` o `WARNING` con el menú abierto entra en la lista ya leído y no deja toast pendiente para después. Los toasts que ya se veían al abrir el menú siguen hasta caducar. | R-019-09. P6. |
| D11 | **Cargar.** Sin código: cargar emite solo señales de estado (architecture §7), así que ningún hecho de R-018-26 a R-018-30 llega a `show_notice`. Lo fija un test de integración. | R-019-10. |
| D12 | **Muerte y viaje.** `main.gd` llama a `_hud.clear_toasts()` en `_on_player_died` (tras filtrar el `player_uid` local) y en `_on_travel_started` solo si `_zone_loader.get_current_zone() != null`, junto a `_release_touch_input()`. **Interpretación de R-019-11**, que no distingue casos: la colocación inicial no es un viaje del jugador. Así no se borran los avisos de partida o perfil dañados que `SaveManager.save_notice` emite al cargar, antes del primer viaje. La lista no se toca. | R-019-11. `main.gd` ya es quien reacciona a la muerte y al viaje del jugador local; el `Hud` no conoce `ZoneLoader`. |
| D13 | **Toques.** `ToastStack`, `ToastView` y todos sus hijos con `mouse_filter = IGNORE`: un toque llega a lo de debajo y, en la mitad izquierda, al joystick (`_unhandled_input`). Un toque nunca es ataque: el ratón emulado desde un toque (`device = -1`) no casa con `attack` (`device = 32`, plan 007 §5.1 punto 1). Un clic de ratón en PC sobre un toast es un clic en lo de debajo (escenario → ataque, como `test_r_007_15_click_on_scenery_attacks`); la spec habla de toques. Sin filtro nuevo. | R-019-08, R-002-10, R-007-15. |
| D14 | **Tests del mensaje corto.** Los tests que leían `%MessageLabel` / `%MessageTimer` pasan a `ToastTestSupport.texts(hud)` con la misma intención. Los que afirmaban "uno nuevo sustituye al visible" (`test_r_010_45_new_notice_replaces_the_showing_one`, la segunda parte de `test_r_012_24_shows_use_refused` y de `test_r_012_20_notice_with_arguments_formats_the_translation`) pasan a afirmar que los dos se ven apilados, porque R-019-04 y R-019-06 sustituyen ese comportamiento (no es debilitar el test: el requisito cambió). `test_r_012_20_*` usa hoy `GENERATOR_STORED`, que no es un aviso: pasa a `MSG_GENERATOR_EMPTY` (la clave real del generador), que tiene severidad. `test_r_018_26_battery_low_adds_notice` y `test_r_018_27_piece_broken_to_list_not_short_message` se **adaptan**, no se borran: conservan la entrada de la lista (y en R-018-27 su argumento `tr(legs.name_key)`), y su "no como mensaje corto" pasa a "hay un toast `WARNING` con la misma clave y argumentos" (R-019-04 deja sin efecto esa parte de R-018-27). La comprobación de `test_r_018_34_short_message_sources_unchanged` ("ninguno va a la lista") pasa a `test_r_019_03_feedback_never_in_list`. `test_save_triggers.gd` espera hoy `NOTICE_STILL_UP_S = 1.0`: al migrarlo, la espera sale de `toasts.tres` (la mitad de la duración de `FEEDBACK`), para que ajustar la duración en M2 no lo rompa. Afectados: `test_hud.gd` (R-005-20, R-010-45, R-010-62, R-012-20, R-012-24, R-018-26, R-018-27, R-018-34), `test_main_scene.gd` (líneas 456, 801 y la disposición de 1579), `test_save_triggers.gd` (líneas 31 y 222), `test_structure_use_flow.gd` (`_message()`, líneas 76-77, usado en 154, 156 y 166). | P13 (nunca se debilita ni se borra un test). Revisión de `architecture-guardian`. |
| D15 | Sin eventos nuevos en el `EventBus` (todo son señales locales del robot o llamadas de `main.gd`, como en la spec 018), sin autoload, sin `schema_version`. Al cerrar: `architecture.md` (la línea del HUD en §6 y los avisos de §7 y §9.5: toasts por severidad), CLAUDE.md (estado), la casilla de ACTION_PLAN "Conectar `level_up` a la notificación 'Nivel up'" (la parte de la Tarea 4.1), `docs/systems/ui.md` con `system-documenter spec 019`. | P14. |

## 6. Verificación

| Requisito | Test (`game/tests/…`) o paso manual |
|---|---|
| R-019-01 | `unit/test_notice_rules.gd::test_r_019_01_four_severities`; `unit/test_notice_catalog_data.gd::test_r_019_01_every_source_key_has_a_severity` (las constantes de §4) |
| R-019-02 | `unit/test_notice_catalog_data.gd::test_r_019_02_severities_match_spec_table`, `test_r_019_02_unknown_key_errors_and_is_feedback`; `unit/test_hud.gd::test_r_019_02_severity_comes_from_catalog` (con un catálogo duplicado y cambiado, el mismo aviso cambia de canal) |
| R-019-03 | `unit/test_notice_rules.gd::test_r_019_03_list_takes_info_success_warning`; `unit/test_hud.gd::test_r_019_03_feedback_never_in_list` (inventario lleno, `use_refused`, generador, guardado, `save_notice`); los de R-018-24, R-018-25 y R-018-26 a R-018-30 siguen en verde |
| R-019-04 | `unit/test_notice_rules.gd::test_r_019_04_toast_for_feedback_success_warning`; `unit/test_hud.gd::test_r_019_04_facts_and_answers_show_toasts` (batería baja, pieza rota, nivel, inventario lleno sí; recuerdo y hueco del Core no); `unit/test_toast_stack.gd::test_r_019_04_lasts_its_severity_duration`; `integration/test_main_scene.gd::test_r_018_01_layout` con `ToastStack` arriba al centro y `test_r_019_04_full_stack_covers_no_control` (con `max_visible` toasts, su rectángulo no corta "•••", `StatusPanel`, "Editar base" ni el sonar, criterio de hecho §5) |
| R-019-05 | `unit/test_toast_view.gd::test_r_019_05_icon_and_accent_per_severity` (iconos y acentos distintos); `unit/test_hud.gd::test_r_019_05_warning_uses_low_battery_colour` (mismo recurso); `test_r_018_06_icons_credited` ampliado a los tres iconos; `unit/test_toast_config_data.gd::test_r_019_05_every_toast_severity_has_a_style` (D7) |
| R-019-06 | `unit/test_toast_queue.gd::test_r_019_06_at_most_max_visible`, `test_r_019_06_waiting_in_arrival_order`, `test_r_019_06_warning_goes_ahead_of_non_warnings`, `test_r_019_06_warnings_keep_their_order`, `test_r_019_06_promoted_gets_full_duration`; `unit/test_toast_stack.gd::test_r_019_06_views_follow_config` |
| R-019-07 | `unit/test_toast_queue.gd::test_r_019_07_same_key_and_args_merge_and_restart`, `test_r_019_07_different_args_do_not_merge`, `test_r_019_07_merges_with_waiting` (cuenta sin tiempo y sale con su "×N" y su duración entera); `unit/test_toast_view.gd::test_r_019_07_counter_text`; `unit/test_hud.gd::test_r_019_07_list_gets_every_notice` |
| R-019-08 | `unit/test_toast_stack.gd::test_r_019_08_ignores_input_everywhere` (recorre todos los hijos); `integration/test_main_scene.gd::test_r_019_08_touch_on_toast_starts_joystick` (toque en la parte izquierda de un toast); `integration/test_hud_attack_input.gd::test_r_019_08_touch_on_toast_is_not_attack`; M2 |
| R-019-09 | `unit/test_hud.gd::test_r_019_09_no_fact_toast_while_list_on_screen`, `test_r_019_09_feedback_toast_still_shows`; `unit/test_notice_log.gd::test_r_019_09_is_reading`; `integration/test_game_menu_flow.gd::test_r_019_09_menu_open_hides_fact_toasts` |
| R-019-10 | `integration/test_hud_notices.gd::test_r_019_10_loading_shows_no_toast` (mismo montaje que R-018-31) |
| R-019-11 | `unit/test_hud.gd::test_r_019_11_clear_toasts_keeps_list`; `integration/test_main_scene.gd::test_r_019_11_death_drops_toasts`, `test_r_019_11_travel_drops_toasts`, `test_r_019_11_start_keeps_load_notices` |
| R-019-12 | `unit/test_hud.gd::test_r_019_12_keys_have_es_and_en` (`TOAST_REPEAT`, `NOTICE_SEVERITY_*`); `unit/test_toast_view.gd::test_r_019_12_translates_again_on_locale_change` (cambia el locale y lo restaura) |

Pasos manuales:

- **M1 (PC, criterio de hecho §5).** En la zona verde: bajar la batería del umbral, romper una pieza y subir de nivel con
  el menú "•••" cerrado → tres toasts con icono y color propios. El botón "Level up" de depuración solo se ve con el menú
  abierto (`DebugHud.set_menu_open`), donde R-019-09 calla el toast: para este paso se sube con XP de juego (matar o
  coger loot) o se deja la XP justo debajo del umbral con el menú y se cruza después con él cerrado. Resultado: el `WARNING` naranja como la barra; los tres en la
  lista de "•••" con el contador. Coger loot con el inventario lleno cinco veces seguidas → un toast "×5" que no entra
  en la lista. Con "•••" abierto, "Level up" → sin toast. Cerrar y volver a abrir el juego → sin toasts. Morir y viajar
  con toasts en pantalla → desaparecen.
- **M2 (Android, APK debug).** Tocar un toast en la mitad izquierda arranca el joystick y no golpea; en la derecha no
  golpea. Los toasts no tapan "•••", el panel de estado, "Editar base" ni el sonar, también con zona segura. Ajustar
  duraciones, ancho, separación y tamaño de letra en `toasts.tres` si hace falta (spec pregunta 6) y anotar los valores finales en `ui.md`.

Resultado (2026-11-29, usuario): **M1 y M2 correctos** en el PC y en el APK de Android. `toasts.tres` no cambió: los
valores de `ui.md` son los finales.

## 7. Check de constitución

| Principio | Cumple | Nota |
|---|---|---|
| P1 Spec primero | ✅ | Spec 019 *Aprobado*; la fusión en la cola de D4 la pide R-019-07 enmendado (pregunta 7). D12 es una interpretación de R-019-11, marcada como tal |
| P2 Una fuente de verdad | ✅ | Severidades solo en `notices.tres`; duraciones, tamaños y estilos solo en `toasts.tres`; el color de alerta solo en `alert_fill.tres` (D8); la tabla de §3 solo en `NoticeRules` |
| P3 Lógica separada | ✅ | `NoticeRules` y `ToastQueue` puros (`RefCounted`, tiempo por parámetro); `ToastStack` y `ToastView` solo pintan |
| P4 Estado por jugador | ✅ | Toasts y lista viven en el `Hud` del jugador local, como la lista de la 018; nada en autoloads |
| P5 Datos como recursos | ✅ | `NoticeCatalogData`, `ToastConfigData`, `ToastStyleData` con `class_name` y `.tres` en `resources/ui/` |
| P6 Señales | ✅ | El `Hud` sigue oyendo solo señales del robot enlazado y del `EventBus`; `main.gd` llama a `clear_toasts` desde los manejadores de muerte y viaje que ya tiene; `%UniqueName` y `@export` |
| P7 Tipado | ✅ | Enums tipados en diccionarios exportados. Verificado en 4.7.2 (T-019-01): el inspector recibe el hint del enum y el `.tres` los guarda como `Dictionary[StringName, int]` / `Dictionary[int, Resource]`, que se cargan tipados; no hace falta el fallback |
| P9 Determinismo | N/A | Sin generación ni RNG |
| P10 Servicios | N/A | Sin servicios nuevos |
| P8 Plataforma | ✅ | Sin `OS.*`; los toques se resuelven con `mouse_filter` en la capa de UI (D13) |
| P11 i18n | ✅ | Textos por clave; `TOAST_REPEAT` y nombres de accesibilidad nuevos en ES y EN; se retraduce al cambiar el idioma |
| P12 Presupuesto móvil | ✅ | `max_visible` vistas creadas una vez y reutilizadas; `_process` solo con toasts; sin sombras ni shaders |
| P13 Test primero | ✅ | `NoticeRules`, `NoticeCatalogData` y `ToastQueue` con sus tests antes que la escena; tiempo por `advance`, sin reloj real |
| P14 Alcance | ✅ | Sin vibración, sonido, avisos tocables ni hora (spec §4); sin estilo para `INFO` |

## 8. Riesgos y alternativas descartadas

- **Una clave nueva sin fila** en `notices.tres` sale como `FEEDBACK` con `push_error` (D3) → en un test de GUT, el error
  sin esperar lo hace fallar. Mitigación: el test de §4 lista las constantes; quien añada un aviso añade su fila.
- **Los avisos de partida dañada al arrancar** se emiten con la `LoadingScreen` encima, que tapa el HUD; con 1,5 s
  pueden caducar antes de que se vea. Ya pasaba con el mensaje corto de 3 s (spec 010) y D12 no lo empeora. Fuera de
  alcance; si molesta, es una pregunta para la Tarea 4.2.
- **Toasts encima de una pantalla.** El HUD se dibuja sobre las pantallas (`UIManager` va antes que `Hud`): un toast
  arriba al centro puede tapar la cabecera del banco o del contenedor unos segundos. Se acepta (los `FEEDBACK` de esas
  pantallas son respuestas a lo que el jugador acaba de hacer) y se mira en M2.
- ~~**`Dictionary` con enum exportado** quizá no se serializa en `.tres` en 4.7.2~~ → descartado: T-019-01 lo verificó (P7).
- **Descartado:** `Timer` por toast (n nodos con su señal; la cola pura con `advance` se prueba sin esperar);
  instanciar y liberar un `ToastView` por aviso (P12); que `GameMenuFlow` avise al `Hud` de que el menú está abierto
  (la lista ya lo sabe, D10); que el `Hud` oiga `EventBus.player_died` y `ZoneLoader` por su cuenta (el viaje no es un
  evento del bus y `main.gd` ya filtra el jugador local).
