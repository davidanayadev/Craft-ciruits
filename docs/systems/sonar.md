# Sonar

> Un pulso del robot que cuesta batería y enseña en el HUD dónde hay enemigos y botín cercanos, con una espera entre
> pulsos. El estado (listo o en espera) es del robot; el HUD solo dibuja.
> Specs: [018](../../specs/018-full-hud/spec.md) · Última actualización: spec 018

## Piezas

| Pieza | Tipo | Archivo | Responsabilidad |
|---|---|---|---|
| `SonarComponent` | Componente (nodo `Sonar` de `robot.tscn`, fuera del grupo `persistent`) | `game/scripts/components/sonar_component.gd` | Espera restante, `can_pulse`, `request_pulse`, `tick`, `reset`; señales `pulsed` y `cooldown_changed` |
| `SonarTargetComponent` | Componente (`Node3D`) | `game/scripts/components/sonar_target_component.gd` | Marca a su dueño como detectable con una categoría; se une al grupo `sonar_targets` mientras está en el árbol; `is_detectable()` |
| `SonarRules` | Sistema puro | `game/scripts/systems/sonar_rules.gd` | `is_in_range` (distancia en el plano XZ, borde dentro) y `to_sonar_point` (posición del mundo a punto del sonar, inversa de `LocomotionSystem.world_direction`) |
| `SonarContact` | Dato (`RefCounted`) | `game/scripts/data/sonar_contact.gd` | Una marca de un pulso: `category` (`ENEMY`, `LOOT`) y `world_position`; el enum vive en la capa de datos |
| `SonarConfigData`, `sonar.tres` | Recurso y `.tres` | `game/scripts/data/sonar_config_data.gd`, `game/resources/config/sonar.tres` | Alcance, coste, espera y desvanecido; lo lleva el componente y el HUD lo lee de ahí |
| `SonarView` | `Control` (nodo `%Sonar` del HUD) | `game/scenes/ui/sonar_view.gd` | Dibuja círculo, punto del jugador, barrido, marcas que se desvanecen y arco de espera; emite `pressed` al tocarlo |
| `PlayerInput` | Nodo | `game/scripts/components/player_input.gd` | `press_sonar_pulse` y `is_sonar_pulse_just_pressed` ([movement.md](movement.md)) |
| `Robot` | Escena | `game/scenes/entities/robot.gd` | `request_sonar_pulse`, cobro de batería, `get_camera_yaw`, reset |

Llevan `SonarTargetComponent` `zombie.tscn` y `hostile_robot.tscn` (`ENEMY`, con su `HealthComponent`), `loot_box.tscn` y
`dropped_item.tscn` (`LOOT`). Los robots de jugador no lo llevan, así que nunca se marcan.

## Cómo funciona

1. **Entrada.** La acción `sonar_pulse` (tecla R) o un toque en `SonarView`. El toque sale como `Hud.sonar_pressed`, que `main.gd`
   conecta a `PlayerInput.press_sonar_pulse` (se ignora bloqueado). `Robot._physics_process` lee `is_sonar_pulse_just_pressed()`.
2. **Petición.** `Robot.request_sonar_pulse` pregunta primero `sonar.can_pulse(bloqueado, agotada)` (sin espera, entrada
   libre, batería no agotada). Si no puede, no hace nada ni muestra mensaje, y no recorre el árbol. Si puede, pide
   `get_nodes_in_group(SonarTargetComponent.GROUP)` **una vez** y llama a `request_pulse(posición, candidatos, ...)`.
3. **Pulso.** `request_pulse` arranca la espera, filtra los candidatos (`is_detectable()` y `SonarRules.is_in_range`), crea un
   `SonarContact` por cada uno y emite `pulsed(coste, origen, contactos)` y `cooldown_changed`. Devuelve `ActionResult`.
4. **Cobro.** `Robot._on_sonar_pulsed` llama a `battery.consume(coste)`, como el golpe del cuerpo a cuerpo ([battery.md](battery.md)).
   Va conectado en `Robot._ready`, antes que el HUD, así la batería baja antes de dibujar.
5. **Dibujo.** `Hud._on_sonar_pulsed` llama a `SonarView.show_pulse(contactos, origen, robot.get_camera_yaw(), alcance, desvanecido)`.
   Cada contacto pasa por `SonarRules.to_sonar_point`, que lo gira con el yaw de la cámara para que "arriba" del sonar sea
   "arriba" de la pantalla; las marcas quedan donde estaban en el pulso y se desvanecen. `_process` de la vista corre solo
   mientras anima.
6. **Espera.** `Robot._physics_process` llama a `sonar.tick(delta)`; `Robot` está bajo `World`, así que la espera se para
   con `World` congelado. `cooldown_changed` (estado) alimenta el arco de `SonarView.show_cooldown`.
7. **Reset.** `Robot.respawn_at` y `Robot.enter_zone` llaman a `sonar.reset()`: listo al reaparecer y al llegar a una zona
   ([death.md](death.md), [travel.md](travel.md)). No se guarda: un robot nuevo o cargado empieza listo.

```
R / toque -> PlayerInput -> Robot.request_sonar_pulse -> SonarComponent.request_pulse
                                                     -> pulsed -> battery.consume
                                                              -> Hud -> SonarView.show_pulse
```

## Datos

`SonarConfigData` (`range_m`, `pulse_cost`, `cooldown_s`, `mark_fade_s`): valores en [BALANCE §11](../../BALANCE.md).
`SonarView.sweep_s`, los colores y `mark_radius` son presentación y viven en la vista.

## Decisiones

| Decisión | Por qué | Fuente |
|---|---|---|
| El estado del sonar es un componente del robot, no del HUD | Estado por jugador, y el HUD no conoce el árbol del mundo | [plan 018 §1](../../specs/018-full-hud/plan.md) (alternativa descartada), R-018-21 |
| `SonarTargetComponent` con categoría propia; el sonar no nombra `Enemy`, `LootBox` ni `DroppedItem` | Una entidad nueva se marca añadiendo el componente | R-018-19, [plan 018 D4](../../specs/018-full-hud/plan.md) |
| `SonarContact.Category` en la capa de datos | `scripts/data/` no depende de un componente | [plan 018 D4](../../specs/018-full-hud/plan.md) (revisión de arquitectura) |
| Se pregunta `can_pulse` antes de buscar en el grupo | Una pulsación rechazada no recorre el árbol | [plan 018 D6](../../specs/018-full-hud/plan.md), P12 |
| No se compara `zone_id` | Solo hay una zona cargada y los objetos caídos de otras van al pool | [plan 018 D7](../../specs/018-full-hud/plan.md), R-018-20 |
| Un pulso rechazado no enseña mensaje | La spec no lo pide | R-018-17, [plan 018 D5](../../specs/018-full-hud/plan.md) |
| `SonarView` solo atiende el clic izquierdo (el toque llega emulado) y acepta el evento | El toque no llega al joystick ni al ataque | R-018-20, [plan 018 D18](../../specs/018-full-hud/plan.md) |
| Sin eventos en el `EventBus` | Todo son señales locales del robot | [plan 018 D24](../../specs/018-full-hud/plan.md) |

## Relación con otros sistemas

Usa [battery.md](battery.md) (`consume`, `is_depleted`), [movement.md](movement.md) (`PlayerInput`, yaw de cámara) y
[enemies.md](enemies.md) y [loot.md](loot.md) (sus escenas llevan el marcador). Lo dibuja [ui.md](ui.md).

## Trampas y límites

- Una entidad del pool está fuera del árbol, así que no está en el grupo; un enemigo muerto con `health` asignado deja de detectarse.
- `SonarComponent` sin `config` hace `push_error` y `can_pulse` devuelve `false`.
- `Hud._on_sonar_pulsed` asume `sonar.config` asignado.
- La marca es una foto del instante del pulso: no sigue al objetivo.
- Que el toque en el sonar no arranque el joystick se verifica con toque real en el móvil (T-018-01 del plan).

## Cómo extenderlo

- Algo marcable nuevo: añadir un `SonarTargetComponent` a su escena con una categoría.
- Categoría nueva: ampliar `SonarContact.Category` (al final) y su color en `SonarView._draw`.
- Alcance, coste o espera: `sonar.tres`, con BALANCE §11 primero.

## Tests

| Archivo | Verifica |
|---|---|
| `tests/unit/test_sonar_rules.gd` | Alcance con borde, punto con cualquier yaw (ida y vuelta con `LocomotionSystem`) |
| `tests/unit/test_sonar_component.gd` | `can_pulse`, filtrado, espera, `tick`, `reset`, rechazo sin efectos |
| `tests/unit/test_sonar_target_component.gd` | Grupo solo dentro del árbol, dueño muerto o en borrado no detectable, las escenas declaran su categoría |
| `tests/unit/test_sonar_view.gd`, `test_sonar_resources.gd` | Marcas, barrido, desvanecido, arco de espera, toque; recurso contra BALANCE |
| `tests/integration/test_robot_sonar.gd` | Toque y acción cobran batería, rechazo sin cobro, una sola consulta por pulso, otro robot no se marca, listo tras reaparecer y viajar, espera parada con `World` congelado, no persistente, marca enemigos, cajas y objetos caídos, no los de una zona descargada |
