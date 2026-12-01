# Tareas 021 — Primer golpe de los enemigos al llegar

> Orden de ejecución. Cada tarea deja el proyecto compilando y los tests en verde. Marcar `[x]` al terminar.

- [x] **T-021-01** Test primero (`gut-test-writer` con la spec 021 y R-021-01..08): en `unit/test_enemy_brain.gd`,
  sustituir o renombrar los seis tests de plan §5.2 y añadir los de plan §5.1, que fallan con el código actual.
  Después, en `EnemyBrain`, `_attack_timer` → `_seconds_since_hit` (`INF` al crear y en `reset()`, avanza al
  principio de cada `tick()`, en todos los estados), `_try_hit()` con `CombatSystem.TIME_EPSILON`, golpe en el paso
  `CHASE → ATTACK`, `_enter_idle()` / `_enter_patrol()` sin tocar el contador, y docstrings de plan §3. En la misma
  tarea, para que la suite siga en verde, adaptar los cuatro tests de integración de plan §5.2
  (`test_r_006_16_hit_drains_robot_battery`, `test_r_016_08_hits_after_full_interval` →
  `test_r_021_07_hostile_hits_on_arrival`, `test_r_016_08_hit_wears_equipped_piece`,
  `test_r_016_08_leaving_range_restarts_wait` → `test_r_021_04_hostile_leaving_range_keeps_count`) y las cabeceras
  `##`. Cubre: R-021-01..R-021-08 (lógica), R-021-04 y R-021-07 (escena). Verifica: `unit/test_enemy_brain.gd` y
  la suite entera con `godot-runner`.
- [x] **T-021-02** Tests de escena del zombie en `integration/test_enemy.gd`: `test_r_021_01_zombie_hits_on_arrival`,
  `test_r_021_03_zombie_hits_every_interval`, `test_r_021_05_frozen_parent_stops_the_count`,
  `test_r_021_06_reused_zombie_hits_on_arrival`, `test_r_021_08_depleted_robot_gets_no_first_hit`. Sin cambios de
  producción esperados: si alguno falla, se para y se revisa el plan. Cubre: R-021-01, R-021-03, R-021-05,
  R-021-06, R-021-08. Verifica: `godot-runner`.
- [x] **T-021-03** Notas en las specs sustituidas (pregunta 3): en la pregunta 4 de `specs/006-zombies/spec.md` y
  tras R-016-08 y en la pregunta 1 de `specs/016-hostile-robot/spec.md`, una nota "Sustituida por la spec 021 (2026-12-01): …" que
  remite a [021](../021-enemy-first-hit/spec.md), sin reescribir sus requisitos. Cubre: criterio de hecho de la
  spec. Verifica: revisión del diff.
- [x] **T-021-04** Paso manual M1 de plan §5.3 en PC (a-d). Cubre: R-021-01, R-021-02, R-021-04, R-021-05,
  R-021-07. Verifica: resultado anotado en el plan §5.3.

## Cierre

- [x] Definición de hecho (constitución §4): `godot-runner`, `i18n-auditor` y `balance-auditor` en paralelo,
  después `architecture-guardian`.
- [x] `system-documenter spec 021` (`docs/systems/enemies.md`: el temporizador del paso 8, línea 52, y el
  paso 10).
- [x] Estado del spec actualizado en `spec.md` y en `specs/README.md §6`.
