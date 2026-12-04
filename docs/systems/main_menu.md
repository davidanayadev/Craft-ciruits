# Menú principal y cambio de escena

> `MainMenu` es la escena principal del juego: sin zona, sin mundo aplicado y sin robot. Ofrece Continuar, Jugar,
> Mundos, Opciones y Salir, y arranca una partida cambiando a un `Main` que ya sabe qué mundo cargar. "Salir al menú"
> hace el camino inverso y libera `Main` entero.
> Specs: [020](../../specs/020-menus-options/spec.md) · Última actualización: spec 023 (música del menú y `UiSounds`); antes, spec 020

## Piezas

| Pieza | Tipo | Archivo | Responsabilidad |
|---|---|---|---|
| `MainMenu` | Escena (`Control`), `run/main_scene` | `game/scenes/menu/main_menu.gd`, `.tscn` | Botones, modo bloqueado, fondo, toasts, abre lista, opciones y confirmación por su `UIManager` y arranca la partida |
| `Main` | Escena (`class_name Main`) | `game/scenes/main.gd` | `start_world_id`, `start_new_world` y `change_scene`, fijados antes de entrar al árbol; `_change_to_menu`, `_switch_to` |
| `ConfirmScreen` | `UIScreen` | `game/scenes/ui/confirm_screen.gd`, `.tscn` | Pregunta Sí/No con clave y argumentos; `answered(confirmed)` una sola vez |
| `menu_screens.tres` | `UIScreenCatalog` | `game/resources/ui/menu_screens.tres` | Catálogo del `UIManager` del menú: `world_list`, `options`, `confirm` |
| `SceneSwitchDouble` | Apoyo de tests | `game/tests/support/scene_switch_double.gd` | El `change_scene` de los tests: imita `change_scene_to_node` bajo un nodo del test |
| `main_menu_background.png` | Textura | `game/assets/textures/ui/` | Captura de la base, con su fila en `assets/CREDITS.md` |

## Cómo funciona

1. **Arranque.** `MainMenu._ready` asegura los ajustes (`DeviceSettings.ensure_loaded`), los aplica con su
   `SettingsApplier` ([device_settings.md](device_settings.md)), conecta `SaveManager.save_notice` a sus toasts
   **antes** de leer, llama a `SaveManager.load_profile()` y lee `list_worlds()` ([worlds.md](worlds.md)). No carga zona,
   no aplica ningún mundo y no instancia robot.
2. **Botones.** `_refresh` decide: Continuar si hay un mundo jugable, Jugar si no hay ninguno y el Perfil no está
   bloqueado, Mundos si hay alguno (también solo no jugables). Un Perfil de versión más nueva deja solo Opciones y
   Salir con `%BlockedLabel`.
3. **Continuar** arranca el jugable con el `saved_at` más reciente (`WorldListRules.latest_playable`); **Jugar** y
   "Nuevo mundo" de la lista arrancan un mundo nuevo; "Jugar" de una fila, ese `world_id`.
4. **Arrancar.** `_start(world_id, new_world)` instancia `game_scene` (export, `main.tscn` cargada con el menú), le pone
   `start_world_id`, `start_new_world` y su `change_scene`, y llama a `change_scene`. `Main._ready` pasa esos valores a
   `SaveFlow.start`, que carga el mundo o llama a `SaveManager.create_new_world()`; la `LoadingScreen` de `Main` se
   abre en ese mismo `_ready` con `_travel_to_start()` ([loading_screen.md](loading_screen.md)).
5. **Cambio de escena.** `change_scene` es un `Callable`: `_ready` le pone `get_tree().change_scene_to_node` solo si
   no era válido, así un doble asignado antes no se machaca. Quien instancia la escena siguiente le pasa el suyo.
6. **Salir al menú.** `GameMenuFlow.exit_to_menu_requested` → `Main._on_exit_to_menu_requested` →
   `SaveFlow.save_and_close_world()` (guarda con `REASON_EXIT_TO_MENU` y, solo si funcionó, `SaveManager.close_world()`)
   → `_change_to_menu`: instancia `MainMenu` por **ruta** (`MENU_SCENE_PATH`) y cambia. El árbol libera `Main`: zona,
   robot, pools, objetos caídos y HUD. Si el guardado falla, el menú de juego sigue abierto con `ERR_SAVE_FAILED`.
7. **Creación negada.** Si `SaveFlow.start` devuelve `false` por un `create_new_world()` rechazado, `Main` llama a
   `_return_if_creation_refused` y vuelve al menú con `start_notice` (clave del error), que el menú muestra como toast.
8. **Borrar.** `WorldListScreen.discard_requested` → `ConfirmScreen` con `CONFIRM_DELETE_WORLD` (jugable) o
   `CONFIRM_SET_ASIDE_WORLD` (no jugable) → `answered(true)` → `SaveManager.discard_world` y `refresh()`.
9. **Atrás.** `MainMenu` no conecta `UIManager.unhandled_back`: sin pantalla abierta, Escape y atrás no hacen nada; con
   una abierta, la cierran (el `UIManager` del menú). `quit_on_go_back` sigue en `false`.
10. **"Mundo nuevo" de depuración.** `SaveFlow.new_world_restart_requested` → `Main._on_new_world_restart_requested`
    instancia otro `Main` con `start_new_world = true` (en vez de `reload_current_scene`, que recargaría el menú).

## Datos

Sin números. `notices.tres` (`notice_catalog`, export de `MainMenu`) da la severidad de los avisos del menú; todos son
`FEEDBACK`. `world_limits.tres` en [worlds.md](worlds.md).

## Decisiones

| Decisión | Por qué | Fuente |
|---|---|---|
| `MainMenu` es la escena principal; "Jugar" instancia `Main` | La spec cerró así su pregunta 1; descartado el menú dentro de `Main` | [spec 020 pregunta 1](../../specs/020-menus-options/spec.md), [plan D1, D2](../../specs/020-menus-options/plan.md) |
| `Main` carga el menú por ruta, el menú a `Main` por export | Dos escenas que se referencian por export no cargan | [plan D2](../../specs/020-menus-options/plan.md) |
| `change_scene` inyectable (`Callable`) | Testear el cambio sin tocar la escena de GUT | [plan D3](../../specs/020-menus-options/plan.md) |
| El mundo nuevo se crea dentro de `Main`, no en el menú | El documento escrito al momento debe incluir al robot | [plan D2](../../specs/020-menus-options/plan.md), R-020-14 |
| `close_world` al salir al menú | Sin él, cerrar la app desde el menú guardaría un mundo vacío | [plan D4](../../specs/020-menus-options/plan.md) |
| Creación negada: volver al menú con el aviso | Carrera o límite: no se juega un mundo sin crear | [plan D23](../../specs/020-menus-options/plan.md) |
| Solo mundos no jugables: se ve "Mundos", no "Jugar" | Interpretación de R-020-02 y R-020-03 | [plan D24](../../specs/020-menus-options/plan.md) |
| Avisos del menú en su propio `ToastStack`, sin lista | El menú no tiene `Hud`; todo es `FEEDBACK` | [plan D25](../../specs/020-menus-options/plan.md) |
| Texto del borrado de un mundo no jugable no dice "no se puede deshacer" | No es verdad: se aparta | [plan D7](../../specs/020-menus-options/plan.md), spec pregunta 12 |

## Relación con otros sistemas

Usa [worlds.md](worlds.md), [device_settings.md](device_settings.md), [save.md](save.md) (`SaveFlow`, `load_profile`) y
[ui.md](ui.md) (`UIManager`, toasts). Lo usa [pause_menu.md](pause_menu.md) (salir al menú) y [world_zones.md](world_zones.md)
(`Main`).

## Trampas y límites

- Spec 023: `MainMenu._ready` pide la pista `menu` a `AudioManager` y su nodo `UiSounds` suena sus botones y pantallas ([audio.md](audio.md)).
- Un mundo que pasa a ser de versión más nueva entre listarlo y jugarlo deja `Main` bloqueado con la `NoticeScreen`
  hasta cerrar la app ([plan §8](../../specs/020-menus-options/plan.md)).
- `change_scene_to_node` falla dentro del `_ready` de la escena que entra: por eso la vuelta al menú de la creación
  negada es `call_deferred`.
- Los tests de arranque de `Main` viven en `test_main_start.gd`, no en `test_main_scene.gd`, cuyo `before_each` ya
  arranca un `Main`.
- Sin música ni SFX del menú (ACTION_PLAN 4.3) ni animaciones (4.4). El fondo es una captura provisional.
- El botón "Salir" va contra las pautas de iOS; se revisa cuando llegue iOS ([plan §8](../../specs/020-menus-options/plan.md)).

## Cómo extenderlo

Botón nuevo: nodo en `main_menu.tscn`, entrada en `_buttons` y regla en `_refresh`. Pantalla nueva del menú: escena
`UIScreen`, fila en `menu_screens.tres`, abrirla con `_ui_manager.open`. Texto: claves en `game/i18n/strings.csv`.

## Tests

| Archivo | Verifica |
|---|---|
| `tests/integration/test_main_menu.gd` | Sin mundo hasta jugar, botones según los mundos y el Perfil, opciones, salir, atrás, fondo, borrar con confirmación, avisos, ajustes aplicados antes del menú |
| `tests/integration/test_main_start.gd` | `Main` arranca el mundo pedido, nuevo o el último; carga cubierta; `change_scene`; creación negada vuelve al menú; arranque sin avisos |
| `tests/unit/test_confirm_screen.gd` | Texto con argumentos, respuesta única, atrás = "No" |
| `tests/unit/test_project_settings.gd` | `run/main_scene` es el menú |
| `tests/unit/test_menu_texts.gd` | Cada clave nueva con ES y EN |
