# Pausa en el menú de juego

> El menú "•••" es la pausa: mientras está abierto `World` está congelado. Ofrece Continuar, Guardar, Opciones y
> Salir al menú; Escape, atrás de Android y pasar a segundo plano lo abren.
> Specs: [018](../../specs/018-full-hud/spec.md), [020](../../specs/020-menus-options/spec.md) · Última actualización: spec 023 (sonido con el menú abierto); antes, spec 020

## Piezas

| Pieza | Tipo | Archivo | Responsabilidad |
|---|---|---|---|
| `GameMenuScreen` | `UIScreen` | `game/scenes/ui/game_menu_screen.gd`, `.tscn` | Fondo oscuro, cuatro botones que solo emiten y la lista de avisos |
| `GameMenuFlow` | Nodo de `Main` | `game/scenes/ui/game_menu_flow.gd` | `open_menu()`, `menu_open_changed`, `save_requested`, `exit_to_menu_requested`; abre y cierra Opciones encima |
| `UIManager` | Nodo bajo `UI` | `game/scenes/ui/ui_manager.gd` | `unhandled_back`: pausa o atrás de Android sin pantalla abierta |
| `Main` | Escena | `game/scenes/main.gd` | Motivo de congelado `_FREEZE_PAUSE`, `_can_open_overlay`, `_on_unhandled_back`, `_on_background` |
| `SaveFlow` | Nodo de `Main` | `game/scenes/save/save_flow.gd` | `save_now()` y `save_and_close_world()` |
| `PlayerInput` | Nodo del robot | `game/scripts/components/player_input.gd` | `set_attack_button_held(true)` no guarda la pulsación con la entrada bloqueada |

## Cómo funciona

1. **Abrir.** Por "•••" (`Hud.menu_pressed`, un segundo toque cierra), por `unhandled_back` o por
   `NOTIFICATION_APPLICATION_PAUSED`. `UIManager._on_back_pressed` emite `unhandled_back` si no hay pantalla y, si la
   hay, la cierra como antes. `Main` abre el menú solo si `_can_open_overlay()`: robot con batería, sin viaje y sin
   guardado bloqueado. En segundo plano también se abre sobre otra pantalla (inventario).
2. **Congelar.** `GameMenuFlow` emite `menu_open_changed(true)` al abrir; `Main._on_menu_open_changed` suelta el joystick
   y el botón de atacar, llama a `CombatFeedback.release_all()` y `_set_world_frozen(true, _FREEZE_PAUSE)`.
   El motivo propio se suma a viaje y muerte ([travel.md](travel.md)). Inventario, banco y contenedor no congelan.
3. **Relojes reales.** No se detienen: caducidad de objetos caídos y generador leen `ITimeService`, así que al
   reanudar se descarta lo caducado y el generador cobra lo producido.
4. **Continuar** (o "•••", atrás, tocar fuera) cierra el menú. `_on_menu_closed` cierra antes Opciones si seguía abierta
   y después emite `menu_open_changed(false)`: el mundo nunca corre con Opciones abierta.
5. **Guardar.** `save_requested` → `SaveFlow.save_now()` → `SaveManager.save_game(REASON_MANUAL)`. `Hud._on_game_saved`
   anuncia `MSG_GAME_SAVED` también con esa razón (`FEEDBACK`). Un fallo ya emite `ERR_SAVE_FAILED`.
6. **Opciones.** `options_pressed` abre `OptionsScreen` encima con el `DeviceSettings` de `bind`
   ([device_settings.md](device_settings.md)).
7. **Salir al menú.** `exit_to_menu_requested` → [main_menu.md](main_menu.md), paso 6.
8. **Ataque en pausa.** Con `World` congelado `poll_attack` no corre, así que una pulsación sobre el fondo quedaba
   pendiente y golpeaba al reanudar; `set_attack_button_held` ya no la guarda con la entrada bloqueada.

## Datos

Sin recursos ni números. Textos `GAME_MENU_CONTINUE`, `GAME_MENU_SAVE`, `GAME_MENU_OPTIONS`, `GAME_MENU_EXIT`.

## Decisiones

| Decisión | Por qué | Fuente |
|---|---|---|
| Pausar = congelar `World` con motivo propio | Mismo mecanismo que viaje y muerte; solo el menú, no las demás pantallas | R-020-23, R-020-24, [plan D9](../../specs/020-menus-options/plan.md) |
| "Atrás" tiene un solo dueño (`unhandled_back`) | Una pulsación no puede cerrar el menú y volver a abrirlo | R-020-07, R-020-27, [plan D14](../../specs/020-menus-options/plan.md) |
| Cambia la intención de `test_r_005_28_nothing_open_does_not_consume_pause` | Sin pantalla, el juego recibe la pausa por la señal | [plan D14](../../specs/020-menus-options/plan.md) |
| El HUD se dibuja sobre el fondo oscuro | Interpretación de "fondo que tapa el juego" = tapa el mundo 3D | [plan D9](../../specs/020-menus-options/plan.md) |
| Segundo plano abre el menú aunque haya otra pantalla | R-020-32 no pide "sin pantalla" | R-020-32, [plan D14](../../specs/020-menus-options/plan.md) |
| `set_attack_button_held` no guarda con la entrada bloqueada | Igual que sonar y consumibles | [plan D9](../../specs/020-menus-options/plan.md), R-018-13 |
| "Guardar" guarda donde está el robot | Lo pide ACTION_PLAN 4.2 | [spec 020 pregunta 11](../../specs/020-menus-options/spec.md) |

## Relación con otros sistemas

[ui.md](ui.md) (`UIManager`, avisos, `DebugHud`), [save.md](save.md), [main_menu.md](main_menu.md),
[device_settings.md](device_settings.md), [death.md](death.md) (reloj de lo caído), [wind_generator_chests.md](wind_generator_chests.md).

## Trampas y límites

- Spec 023: con el menú abierto la música sigue y el viento, los gemidos y los pasos se paran con `World` (`Main` avisa a `AudioFeedback`); abrirlo suena `ui_open` ([audio.md](audio.md)).
- En el PC `NOTIFICATION_APPLICATION_PAUSED` no llega: la pausa al segundo plano solo se prueba en Android.
- La pausa congela todo `World` porque el PMV es de un jugador; en cooperativo (v2.0) no podrá ([spec 020 §4](../../specs/020-menus-options/spec.md)).
- Muerte y transferencia quedan fuera por `_can_open_overlay` (el robot muerto no tiene batería hasta reaparecer).

## Cómo extenderlo

Botón nuevo: señal en `GameMenuScreen`, conexión en `GameMenuFlow._open` y señal reenviada a `Main`. Otra pantalla que
pause: usar `_set_world_frozen` con un motivo nuevo.

## Tests

| Archivo | Verifica |
|---|---|
| `tests/integration/test_game_menu_flow.gd` | Congela, ataque en pausa, inventario no congela, relojes reales, cada camino de cierre, Escape, segundo plano, Guardar (también fallido), Salir (también fallido) |
| `tests/unit/test_game_menu_screen.gd` | Botones sobre la lista y fondo |
| `tests/unit/test_ui_manager.gd` | `unhandled_back` solo sin pantalla |
| `tests/unit/test_player_input.gd`, `test_hud.gd` | Ataque ignorado con la entrada bloqueada; aviso del guardado manual |
