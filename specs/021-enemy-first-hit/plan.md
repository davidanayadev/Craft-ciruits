# Plan 021 — Primer golpe de los enemigos al llegar

| Campo | Valor |
|---|---|
| **Spec** | [spec.md](spec.md) (*Aprobado* 2026-12-01) |
| **Estado** | Planificado (2026-12-01; revisado por `architecture-guardian`, hallazgos aplicados) |

## 1. Enfoque

El cambio vive entero en `EnemyBrain` (R-021-07). Hoy la espera es `_attack_timer`, que solo avanza en `ATTACK`,
vuelve a 0 al entrar en `ATTACK`, al salir del rango, en `IDLE` y en `PATROL`, y el paso que cambia de estado nunca
golpea. Se sustituye por **el tiempo desde el último golpe**, `_seconds_since_hit`, con la misma forma que ya usa
el robot del jugador para sus golpes (`MeleeAttackComponent._seconds_since_swing` + `CombatSystem.can_start_swing`,
spec 007):

- Empieza en `INF` ("ningún golpe previo") al crear el cerebro y en cada `reset()` (R-021-06).
- Avanza con el `delta` de cada `tick()`, al principio del paso y **en todos los estados** (R-021-05). Ni
  `_enter_idle()` ni `_enter_patrol()` lo tocan (R-021-04).
- Un golpe cae cuando el enemigo está en rango (el paso `CHASE → ATTACK` o un paso que sigue en `ATTACK`) y
  `_seconds_since_hit + CombatSystem.TIME_EPSILON >= _attack_interval`; al golpear vuelve a 0 (R-021-01..03).
- Salir del rango (`ATTACK → CHASE`) o abandonar (`→ PATROL`) no golpea ni reinicia nada (R-021-04).

La contrapartida (D1) es que **ya no se guarda el resto** del intervalo al golpear: el intervalo pasa a ser el
tiempo mínimo entre dos golpes reales (R-021-02, BALANCE §3.1 "nunca van más juntos que su intervalo"), como en
el golpe del jugador. Con la física a paso fijo (60 Hz) 1.5 s y 2 s son 90 y 120 pasos exactos, y
`CombatSystem.TIME_EPSILON` absorbe el error de sumar floats, así que el ritmo en rango no cambia (R-006-15).

`Enemy` no cambia: ya crea un `EnemyBrain` nuevo en cada `activate()` (R-021-06), ya llama a
`Robot.receive_hit` en el mismo paso en que `tick()` devuelve `true` (R-021-01) y `_find_target()` ya descarta al
robot sin batería, que llega al cerebro como `INF` (R-021-08). La congelación de `World` (spec 020) deshabilita
`_physics_process` del enemigo, así que el cerebro no recibe `delta` mientras dura (R-021-05).

**Alternativa descartada:** conservar la espera en `ATTACK` y añadir un "primer golpe gratis" con un booleano.
Exige recordar cuándo fue el último golpe igualmente para R-021-02 y R-021-04, y deja dos variables para una sola
regla.

## 2. Archivos

| Archivo (`game/…`) | Nuevo / Cambia | Responsabilidad |
|---|---|---|
| `scripts/systems/enemy_brain.gd` | Cambia | `_attack_timer` → `_seconds_since_hit`; golpe en el paso que entra en `ATTACK`; docstrings de la clase, `reset()` y `tick()` |
| `tests/unit/test_enemy_brain.gd` | Cambia | Sustituye los tests de la regla anterior (§5.2) y añade los de R-021-01..08 |
| `tests/integration/test_enemy.gd` | Cambia | Ajusta `test_r_006_16_*` a la regla nueva; añade los tests de zombie de R-021 |
| `tests/integration/test_hostile_robot.gd` | Cambia | Sustituye los dos tests de la regla anterior de R-016-08 y ajusta el de desgaste |

Fuera de `game/`: una nota en la pregunta 4 de `specs/006-zombies/spec.md` y en R-016-08 de
`specs/016-hostile-robot/spec.md` que remite a esta spec (pregunta 3), y otra en la pregunta 1 de la 016, que
repite la regla antigua, y `docs/systems/enemies.md` al cerrar
(`system-documenter`). `BALANCE.md` §3.1 y §3.2 ya llevan la regla revisada (cambio de la spec, sin números
nuevos).

## 3. Contratos

La API pública de `EnemyBrain` no cambia; cambia lo que promete `tick()`.

```gdscript
class_name EnemyBrain
extends RefCounted

enum State { IDLE, PATROL, CHASE, ATTACK }

func _init(ai: EnemyAiData, attack_interval: float, rng: RandomNumberGenerator) -> void

## Back to IDLE around home, with a new pause and no previous hit (R-021-06).
func reset(home: Vector3) -> void

## Advances one step and returns true when a hit lands in it. The time since
## the last hit counts in every state, only with delta (R-021-05). A hit lands
## in range, on the step that enters ATTACK too, once a full attack interval
## has passed since the last hit (R-021-01..03); a step that leaves ATTACK
## never hits. At most one transition per step.
func tick(delta: float, target_distance: float, patrol_arrived: bool) -> bool

func get_state() -> State
func get_patrol_point() -> Vector3
```

Estado privado: `var _seconds_since_hit: float = INF` sustituye a `var _attack_timer: float = 0.0`. Un helper
privado `_try_hit() -> bool` (comprueba el intervalo y pone el contador a 0) lo usan `_tick_chase` y
`_tick_attack`, que pasan a devolver `bool`. Sin señales nuevas, sin recursos nuevos.

## 4. Datos

| Recurso / `.tres` | Campos | Valores desde |
|---|---|---|
| `zombie_slow.tres`, `zombie_fast.tres` | `attack_interval` = 1.5 (sin cambios) | BALANCE §3.1 |
| `hostile_robot_basic.tres` | `attack_interval` = 2.0 (sin cambios) | BALANCE §3.2 |
| `zombie_ai.tres`, `hostile_robot_ai.tres` | `attack_range` = 1.5 (sin cambios) | BALANCE §3.1, §3.2 |

Ningún valor nuevo (R-021-07). `CombatSystem.TIME_EPSILON` (1e-6) es una holgura técnica de la suma de floats que
ya existe y se reutiliza, no un número de juego.

## 5. Verificación

### 5.1 Requisitos

`unit/` es `test_enemy_brain.gd`; las comprobaciones con escena usan `test_enemy.gd` (zombie) y
`test_hostile_robot.gd`. Los pasos unitarios usan deltas exactos en binario (`1/60` con `TIME_EPSILON`, o 0.25 /
0.5) para no depender del redondeo.

| Requisito | Test o paso manual |
|---|---|
| R-021-01 | `unit::test_r_021_01_hits_on_the_step_that_reaches_range` (el paso `CHASE → ATTACK` devuelve `true` sin haber golpeado antes); `unit::test_r_021_01_first_hit_with_fast_arrival` (llega en un paso con `delta` mínimo y golpea igual); `integration/test_enemy.gd::test_r_021_01_zombie_hits_on_arrival` (un `hit_received` dentro de `SETTLE_FRAMES`, con su daño); M1 |
| R-021-02 | `unit::test_r_021_02_returning_early_waits_for_the_rest_of_the_interval` (golpe, sale, vuelve a 0.4 intervalos: sin golpe hasta completar el intervalo desde el último golpe, y golpe en el primer paso que lo completa); `unit::test_r_021_02_never_two_hits_closer_than_interval` (entra y sale del rango cada pocos pasos durante 10 intervalos: el hueco entre golpes nunca baja del intervalo); M1 |
| R-021-03 | `unit::test_r_021_03_hits_once_per_interval_in_range` (sustituye a `test_r_006_15_hits_once_per_interval`); `test_r_006_15_no_hit_every_tick` y `test_r_006_15_rate_independent_of_step` se conservan; `integration/test_enemy.gd::test_r_021_03_zombie_hits_every_interval` (1 golpe al llegar, ninguno antes de un intervalo, 2 tras él) |
| R-021-04 | `unit::test_r_021_04_leaving_range_keeps_counting` (sustituye a `test_r_006_15_leaving_range_restarts_wait`: 0.8 intervalos fuera, vuelve y golpea a los 0.2 restantes, no a 1.0); `unit::test_r_021_04_no_hit_on_tick_that_leaves_range` (conserva `test_r_006_15_no_hit_on_tick_that_leaves_range` con id nuevo); `integration/test_hostile_robot.gd::test_r_021_04_hostile_leaving_range_keeps_count` (sustituye a `test_r_016_08_leaving_range_restarts_wait`) |
| R-021-05 | `unit::test_r_021_05_counts_in_idle_and_patrol` (golpe, abandona a `PATROL`, pasa un intervalo en `PATROL`/`IDLE`, vuelve: golpea en el paso que llega al rango); `unit::test_r_021_05_counts_while_chasing` (golpe, sale a `CHASE` un intervalo, vuelve: golpe al llegar); `unit::test_r_021_05_zero_delta_never_completes_the_interval` (miles de pasos con `delta` 0 tras un golpe, ninguno golpea: solo cuenta `delta`); `integration/test_enemy.gd::test_r_021_05_frozen_parent_stops_the_count` (zombie y robot bajo un `Node3D`; se espera `physics_frame` (que llega antes del paso de los nodos) hasta que `hit_received` cuenta 1, y ahí mismo, sin ningún paso tras el golpe, el `Node3D` pasa a `PROCESS_MODE_DISABLED`, el mecanismo de `Main._set_world_frozen`; congelado durante `_frames_for(2 × interval)`, ningún golpe; al descongelar, ninguno tras `wait_physics_frames(_frames_for(interval) − 3)` (GUT deja dar n + 1 pasos: 88 < 90, un paso de holgura) y exactamente uno tras `SETTLE_FRAMES` más. Corregido al implementar: la versión anterior (k ≤ 1, `− k − 1`) caía justo en el límite). Que no lee el reloj real: `EnemyBrain` no tiene más entrada de tiempo que `delta` (revisión del diff) |
| R-021-06 | `unit::test_r_021_06_reset_forgets_the_last_hit` (sustituye a `test_r_006_11_reset_clears_attack_timer`: golpe, `reset()`, llega al rango y golpea en ese paso); `unit::test_r_021_06_new_brain_has_no_previous_hit`; `integration/test_enemy.gd::test_r_021_06_reused_zombie_hits_on_arrival` (golpea, vuelve al pool a mitad de intervalo, se reactiva junto al robot y golpea al llegar) |
| R-021-07 | `unit::test_r_021_07_hostile_interval_from_its_data` (cerebro creado como en `Enemy.activate`, con `data.ai` (`hostile_robot_ai.tres`) y `data.attack_interval` de `hostile_robot_basic.tres`, no con la IA del zombie de `_ai()`: golpe al llegar, siguiente a los 2 s y no a 1.5); `integration/test_hostile_robot.gd::test_r_021_07_hostile_hits_on_arrival` (sustituye a `test_r_016_08_hits_after_full_interval`); los guardas de literales de `test_enemy_resources.gd` siguen en verde; `balance-auditor` al cerrar |
| R-021-08 | `unit::test_r_021_08_no_target_never_gets_a_first_hit` (sin golpe previo y distancia `INF`: nunca golpea; amplía `test_r_006_18_no_target_means_no_hit`); `integration/test_enemy.gd::test_r_021_08_depleted_robot_gets_no_first_hit` (zombie en `CHASE`, se agota la batería y el robot entra en rango: ningún `hit_received`); `test_r_006_18_ignores_depleted_robot` y `test_r_016_09_ignores_depleted_robot` se conservan |

### 5.2 Tests de la regla anterior

Según el criterio de hecho de la spec, se sustituyen (no se debilitan: el requisito cambió):

| Test actual | Qué pasa |
|---|---|
| `unit::test_r_006_11_reset_clears_attack_timer` | → `test_r_021_06_reset_forgets_the_last_hit` |
| `unit::test_r_006_11_transition_tick_never_hits` | → `test_r_021_01_hits_on_the_step_that_reaches_range` (entrar sí golpea) + las dos aserciones de salida (`ATTACK → CHASE`, `ATTACK → PATROL`) pasan a `test_r_021_04_no_hit_on_tick_that_leaves_range` |
| `unit::test_r_006_15_first_hit_after_full_interval` | → `test_r_021_01_*` |
| `unit::test_r_006_15_hits_once_per_interval` | → `test_r_021_03_hits_once_per_interval_in_range` |
| `unit::test_r_006_15_leaving_range_restarts_wait` | → `test_r_021_04_leaving_range_keeps_counting` |
| `unit::test_r_006_15_no_hit_on_tick_that_leaves_range` | Sigue siendo válido; cambia de id a `test_r_021_04_no_hit_on_tick_that_leaves_range` y recibe las aserciones de salida de `test_r_006_11_transition_tick_never_hits` |
| `integration/test_enemy.gd::test_r_006_16_hit_drains_robot_battery` | Se conserva para R-006-16; pierde la aserción "no hit before a full interval" y espera `SETTLE_FRAMES` |
| `integration/test_hostile_robot.gd::test_r_016_08_hits_after_full_interval` | → `test_r_021_07_hostile_hits_on_arrival` |
| `integration/test_hostile_robot.gd::test_r_016_08_hit_wears_equipped_piece` | Se conserva para R-016-08 (desgaste); espera `SETTLE_FRAMES`, no un intervalo (con la regla nueva serían dos golpes) |
| `integration/test_hostile_robot.gd::test_r_016_08_leaving_range_restarts_wait` | → `test_r_021_04_hostile_leaving_range_keeps_count` |

Las cabeceras `##` de los tres archivos de test se actualizan con lo que cubren.
`test_r_006_15_no_hit_every_tick` y `test_r_006_15_rate_independent_of_step` se conservan y siguen dando 3 y 10
golpes porque el golpe al llegar cae en el paso de `_to_attack()`, que no se cuenta: el helper lo dice en un
comentario.

### 5.3 Paso manual

**M1 (PC, zona verde, build debug):** (a) dejar que un zombie lento alcance al robot quieto: pierde batería en
cuanto llega; quieto en rango, un golpe cada 1.5 s (batería en la barra del HUD). (b) Entrar y salir del borde del
rango varias veces seguidas: nunca dos golpes del mismo zombie con menos de 1.5 s. (c) Lo mismo con un robot
hostil y 2 s. (d) Abrir el "•••" justo tras un golpe, esperar más de 2 s y cerrar: el siguiente golpe no llega al
cerrar. No toca input, rendimiento ni UI: no requiere Android (constitución §4).

**Resultado M1 (2026-12-01):** correcto en (a)-(d) en PC. El usuario no señaló el golpe sin aviso del zombie rápido
como injusto, así que no se apunta nada para la Tarea 4.4.

## 6. Check de constitución

| Principio | Cumple | Nota |
|---|---|---|
| P1 Spec primero | ✅ | Spec 021 *Aprobado*; las notas en 006 y 016 no reescriben sus requisitos (pregunta 3) |
| P2 Una fuente de verdad | ✅ | Ningún número nuevo: los intervalos siguen en los `EnemyData`; la holgura reutiliza `CombatSystem.TIME_EPSILON` en vez de duplicarla. La regla de "intervalo desde el último" aparece dos veces (golpe del jugador y del enemigo): se abstrae a la tercera, no ahora |
| P3 Lógica separada | ✅ | Toda la regla en `EnemyBrain` (`RefCounted`, `delta` por parámetro); `Enemy` no cambia |
| P4 Estado por jugador | ✅ | El contador es del enemigo, no del jugador ni de un autoload (pregunta 4: por enemigo, no por objetivo) |
| P5 Datos como recursos | ✅ | Sin recursos nuevos; los intervalos siguen en `EnemyData` y el rango en `EnemyAiData` |
| P7 Tipado | ✅ | `float` tipado; `_tick_chase` y `_tick_attack` con retorno `bool` |
| P9 Determinismo | ✅ | No consume del RNG: las pausas y los puntos de patrulla de una semilla no cambian (`test_r_006_12_same_seed_same_sequence`) |
| P12 Presupuesto móvil | ✅ | Una suma y una comparación por paso; el pool de enemigos no cambia |
| P13 Test primero | ✅ | Los tests de §5.1 se escriben antes del cambio en `EnemyBrain` (T-021-01); deterministas, sin reloj real |
| P14 Alcance | ✅ | Ni amago, ni SFX, ni persecución sin abandono, ni números (spec §4) |

P6, P8, P10 y P11 no se tocan: sin señales, input, servicios ni textos nuevos.

## 7. Riesgos y alternativas descartadas

- **Golpe sin aviso del zombie rápido** (3.5 m/s frente a 3.0 m/s andando) → aceptado en la pregunta 1 hasta la
  Tarea 4.4; M1 lo observa y, si se ve injusto, se apunta allí.
- **Ritmo un paso más lento si la suma de `delta` se queda corta** → `CombatSystem.TIME_EPSILON`, como el golpe
  del jugador; `test_r_006_15_rate_independent_of_step` lo vigila a 1/60 y 1/30.
- **Tests de integración que dependían de la espera inicial** (el robot ya recibía golpes antes de lo que
  esperaban) → los que cuentan golpes o esperan un intervalo son los de §5.2. Otros ponen un enemigo en rango del
  robot y ahora reciben un golpe más al empezar: `test_r_006_21_*` y `test_r_006_22_*` (`test_enemy.gd`, no
  cuentan golpes antes de `watch_signals`), `test_r_007_20_kill_adds_xp` y `test_r_016_12_*`
  (`test_robot_combat.gd`) y `test_r_007_28_robot_kills_a_zone_zombie` (`test_main_scene.gd`, que solo comprueba
  que la batería no se agota; con el hostil, unos 6 golpes de 8 son 48 de 100). Deberían seguir en verde
  (inferencia); si fallan, son los primeros que mirar. `godot-runner` corre la suite entera en T-021-01.
- **Descartado:** guardar el resto del intervalo al golpear (lo que hacía `_attack_timer`). Con un golpe tardío
  (al llegar o tras volver al rango) daría el siguiente antes de un intervalo real, contra R-021-02.
- **Descartado:** una función compartida en `CombatSystem` para "intervalo cumplido". Sería la segunda repetición,
  no la tercera (P2); se reutiliza solo la constante.
- Ninguna API del motor nueva: `INF` en aritmética de `float` y `PROCESS_MODE_DISABLED` ya se usan en el proyecto
  (`MeleeAttackComponent`, `Main`). Nada que **(verificar)**.
