# Opciones del dispositivo

> Volumen de Master, Music y SFX, calidad gráfica y sensibilidad del joystick. Se guardan en `user://settings.cfg`,
> aparte del Perfil y de los mundos, y se aplican al momento.
> Specs: [020](../../specs/020-menus-options/spec.md) · Última actualización: spec 020

## Piezas

| Pieza | Tipo | Archivo | Responsabilidad |
|---|---|---|---|
| `DeviceSettings` | `RefCounted` sin contrato `I…` | `game/scripts/services/device_settings.gd` | Valores, `ensure_loaded`/`load`/`save` de `settings.cfg`, setters con `changed(key)`; lo da `GameManager.get_settings()` |
| `SettingsRules` | Sistema puro | `game/scripts/systems/settings_rules.gd` | Lista blanca del texto, validar y ajustar porcentajes, id de calidad, dB y mudo, umbrales del joystick |
| `SettingsApplier` | Nodo (en `MainMenu` y en `Main`) | `game/scenes/settings/settings_applier.gd` | Aplica los ajustes al motor, a la zona cargada y al joystick |
| `OptionsScreen` | `UIScreen` | `game/scenes/ui/options_screen.gd`, `.tscn` | Tres deslizadores de volumen, calidad y sensibilidad; guarda al cerrarse |
| `OptionsConfigData`, `GraphicsPresetData` | Recursos | `game/scripts/data/options_config_data.gd`, `graphics_preset_data.gd` | Rangos, pasos, valores por defecto y los tres presets |
| `options.tres` | `.tres` | `game/resources/config/options.tres` | Los valores de los recursos anteriores |
| `default_bus_layout.tres` | `AudioBusLayout` | `game/default_bus_layout.tres` | Master, Music y SFX (estos dos envían a Master) |
| `JoystickLogic.Thresholds`, `interpret_with` | Sistema puro | `game/scripts/systems/joystick_logic.gd` | Zona muerta, correr y volver a andar como objeto; `interpret` antiguo lo usa con `controls.tres` |
| `FloatingJoystick.set_thresholds` | Control | `game/scenes/ui/floating_joystick.gd` | Recibe los umbrales; sin llamar usa `controls.tres` |
| `SettingsTestSupport` | Apoyo de tests | `game/tests/support/settings_test_support.gd` | Instala `DeviceSettings` sobre `user://tests/settings.cfg` |

## Cómo funciona

1. **Leer.** `ensure_loaded` (una vez por ejecución; `MainMenu` y `Main` lo llaman) lee `settings.cfg`. Sin archivo,
   valores por defecto. Con archivo: `FileAccess.get_file_as_string` y `SettingsRules.is_safe_settings_text`; si una sola
   línea no encaja, **todo** vuelve a sus valores por defecto con `push_warning` y `ConfigFile` nunca ve el texto. Si
   pasa, `ConfigFile.parse` y cada clave se valida (tipo, rango, paso); una mala cae a su valor por defecto y las
   demás se conservan. `load` emite `changed` para cada clave.
2. **Aplicar.** `SettingsApplier.bind` aplica todo una vez y sigue `changed`:
   - Volumen: `set_bus_mute(SettingsRules.is_muted)` y `set_bus_volume_db(volume_db)`; un bus que no existe es `push_error`.
   - Calidad: `msaa_3d` y `scaling_3d_scale` (escalado bilineal) del viewport raíz, `directional_shadow_atlas_set_size`
     solo si el preset tiene sombras, y `shadow_enabled` del `%Sun` de la zona cargada (`Zone.get_sun()`), también de las
     que carguen después (`zone_loaded`).
   - Sensibilidad: `FloatingJoystick.set_thresholds(get_joystick_thresholds())`.
3. **Cambiar.** Cada control de `OptionsScreen` llama a un `set_*` (ajusta al paso y al rango, emite `changed` si cambió).
   Sin botón "Aplicar".
4. **Guardar.** `OptionsScreen.on_closed` llama a `DeviceSettings.save()` por cualquier camino de cierre (Volver, atrás,
   Escape, tocar fuera). Si falla, `push_error` y los valores siguen aplicados esa sesión.
5. **Umbrales.** `run = porcentaje / 100`; `walk_back = max(run - margen, zona muerta)`. Sensibilidad por defecto y
   margen salen de `controls.tres` ([BALANCE §11](../../BALANCE.md)). Solo el joystick táctil; correr con Shift no cambia.
6. **Abrir.** `OptionsScreen` sale de `menu_screens.tres` (menú principal) y de `screens.tres` (menú de juego), con
   `CONTEXT_SETTINGS`.

## Datos

Rangos, pasos, valores por defecto y presets de `options.tres`: [BALANCE §11](../../BALANCE.md), "Opciones" y "Calidad
Baja/Media/Alta" (estimaciones a medir en Android). Claves del archivo: `[audio] master, music, sfx`,
`[graphics] quality` (`"low"`/`"medium"`/`"high"`), `[controls] joystick_run_percent`. Textos `OPTIONS_*`.

## Decisiones

| Decisión | Por qué | Fuente |
|---|---|---|
| Sin autoload `SettingsManager`; acceso por `GameManager` como el reloj | La lista de autoloads es cerrada | [spec 020 pregunta 10](../../specs/020-menus-options/spec.md), [plan §1](../../specs/020-menus-options/plan.md), R-020-41 |
| Ajustes del dispositivo, no del Perfil ni del mundo | Sobreviven a crear o borrar mundos | R-020-35, R-020-41 |
| Lista blanca del texto antes de `ConfigFile.parse` | `ConfigFile` construye objetos (`Resource(...)`); verificado en 4.7.2 | [plan D11](../../specs/020-menus-options/plan.md), R-020-37 |
| Solo `;` es comentario | Para `ConfigFile`, `#` empieza una clave | [plan D11, §9](../../specs/020-menus-options/plan.md) |
| Sensibilidad y margen derivados de `controls.tres` | Una sola fuente (P2) | [plan D10](../../specs/020-menus-options/plan.md), R-020-40 |
| Buses Master, Music, SFX sin `AudioManager` (hasta la spec 023) | El audio llegó con ACTION_PLAN 4.3: `AudioManager` solo elige el bus de cada sonido y no tiene volumen propio ([audio.md](audio.md)) | [spec 020 pregunta 5](../../specs/020-menus-options/spec.md), [plan D13](../../specs/020-menus-options/plan.md), R-023-05 |
| `default_bus_layout.tres` se carga solo | Verificado en 4.7.2; `project.godot` no cambia | [plan D13](../../specs/020-menus-options/plan.md) |
| Calidad: viewport, atlas y sol de la zona | Compatibility admite MSAA y escala 3D | [plan D12](../../specs/020-menus-options/plan.md), R-020-39 |
| Tests con archivo propio bajo `user://tests/` | Ningún test toca `user://settings.cfg` | [plan D20](../../specs/020-menus-options/plan.md) |

## Relación con otros sistemas

[movement.md](movement.md) (joystick), [world_zones.md](world_zones.md) y [travel.md](travel.md) (`Zone.get_sun`,
`zone_loaded`), [ui.md](ui.md) (`UIScreen`), [main_menu.md](main_menu.md), [pause_menu.md](pause_menu.md),
[data_catalog.md](data_catalog.md) (`GameManager`).

## Trampas y límites

- Un `settings.cfg` editado a mano con otra forma válida (espacios, otras secciones) vuelve entero a los valores por defecto.
- En Baja el atlas no se toca (`shadow_atlas_size = 0` es "no aplica"); queda el del preset anterior.
- FPS en Android (M2, 2026-12-01): 60 en Alta, el tope; Baja y Media sin medir. Con el tope alcanzado no se sabe si el
  atlas o el MSAA cambian algo medible ([plan 020 §9](../../specs/020-menus-options/plan.md)).
- La lista de "Calidad gráfica" es el `PopupMenu` del `OptionButton`, una ventana aparte que no hereda los *overrides*
  del botón: `OptionsScreen._size_quality_list` le copia el tamaño de letra y alarga las filas hasta la altura del botón.
- Cada zona nueva necesita `%Sun`: `Zone` lo exige y falla sin él.
- Sin música, SFX, idioma, reasignar controles ni escala del HUD ([spec 020 §4](../../specs/020-menus-options/spec.md)).

## Cómo extenderlo

Ajuste nuevo: clave y regla en `SettingsRules`, campo y setter en `DeviceSettings`, rango en `options.tres`, su lectura en
`_read_file`, su aplicación en `SettingsApplier._on_changed` y un control en `options_screen.tscn`. Si el valor no es un
entero ni una palabra en minúsculas, ampliar la lista blanca y su test.

## Tests

| Archivo | Verifica |
|---|---|
| `tests/unit/test_device_settings.gd` | Valores por defecto, ida y vuelta, valores malos, archivo con constructor de objeto rechazado, leer una vez |
| `tests/unit/test_settings_rules.gd` | Lista blanca, porcentaje y paso, calidad, dB y mudo, umbrales |
| `tests/unit/test_settings_applier.gd` | Buses, viewport, sol de la zona y de la siguiente, atlas en Baja, joystick |
| `tests/unit/test_options_screen.gd`, `test_options_config_data.gd` | Controles, guarda al cerrar; presets y rangos |
| `tests/unit/test_joystick_logic.gd`, `test_floating_joystick.gd`, `integration/test_robot_movement.gd` | `interpret_with`, `set_thresholds`, Shift sin cambios |
| `tests/unit/test_project_settings.gd` | Buses del `default_bus_layout.tres` |
