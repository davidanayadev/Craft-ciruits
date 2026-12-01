# Spec 021 — Primer golpe de los enemigos al llegar

| Campo | Valor |
|---|---|
| **Estado** | Hecho (2026-12-01; prueba manual M1 del plan §5.3 correcta en PC) |
| **Tarea(s) ACTION_PLAN** | Revisión de 1.3 y 3.3 (ataque de zombies y del robot hostil) |
| **Fuentes** | BALANCE.md §3.1, §3.2 (regla revisada el 2026-12-01); spec 006 (R-006-15, R-006-18, R-006-22, pregunta 4); spec 016 (R-016-06, R-016-08) |
| **Depende de** | 006 (`EnemyBrain`, `EnemyData.attack_interval`, pool), 016 (robot hostil con el mismo `EnemyBrain`) |
| **Rama** | `feat/021-enemy-first-hit` |

## 1. Objetivo

Hoy un enemigo que llega hasta el robot espera un intervalo completo en rango antes del primer golpe (1.5 s el
zombie, 2 s el robot hostil), y salir del rango reinicia esa espera. En las pruebas se ve como un enemigo que
llega y se queda quieto sin hacer nada. Con esta spec el enemigo golpea nada más entrar en rango, y su intervalo
pasa a ser el tiempo mínimo entre dos golpes suyos, no una espera tras cada llegada (BALANCE §3.1, §3.2).

Esta spec cambia la regla de la spec 006 (pregunta 4 cerrada en nov 2026: "tras un intervalo completo en rango;
salir y volver a entrar reinicia la espera") y la segunda frase de R-016-08. El ritmo de golpes dentro del rango
(R-006-15) y el daño no cambian.

## 2. Historias

- Como jugador, quiero que un zombie que me alcanza me golpee en cuanto llega, para que acercarse a él sea un
  riesgo real y no haya un margen gratis de 1.5-2 s.
- Como jugador, quiero que entrar y salir del borde del rango no cambie cuántos golpes recibo, para que el ritmo
  del enemigo sea predecible.

## 3. Requisitos (EARS)

| ID | Requisito | Fuente |
|---|---|---|
| R-021-01 | WHEN an enemy in `CHASE` reaches its attack range and none of its own hits landed within the last attack interval of its `EnemyData`, THE enemy SHALL land a hit in that same AI step. | BALANCE §3.1, §3.2 |
| R-021-02 | IF an enemy reaches its attack range less than one attack interval after its last hit, THEN THE enemy SHALL land its next hit when a full attack interval has passed since that last hit, and not before. | BALANCE §3.1, §3.2 |
| R-021-03 | WHILE the target stays within attack range, THE enemy SHALL keep landing one hit per attack interval of its `EnemyData`, counted from its previous hit. | BALANCE §3.1, §3.2; R-006-15 |
| R-021-04 | WHEN the target leaves an enemy's attack range, THE enemy SHALL keep counting the time since its last hit, so leaving and re-entering the range neither restarts the wait nor gives extra hits. | BALANCE §3.1, §3.2 (sustituye a la pregunta 4 de la spec 006 y a R-016-08 "leaving the range SHALL restart the wait") |
| R-021-05 | THE time since an enemy's last hit SHALL keep counting in every state (`IDLE`, `PATROL`, `CHASE`, `ATTACK`), and only with the AI's `delta` (game time), so it stops while `World` is frozen and never reads the real clock. | Constitución P3, P13; spec 020 (pausa congela `World`) |
| R-021-06 | WHEN an enemy is activated from the pool, THE enemy SHALL start with no previous hit, so its first hit in range follows R-021-01. | R-006-22 |
| R-021-07 | THE rule SHALL live in the pure `EnemyBrain` and apply equally to zombies and the hostile robot, each with the attack interval of its own `EnemyData`, with no new value in BALANCE or in any `.tres`. | R-016-06; BALANCE §3.1, §3.2; Constitución P2, P3 |
| R-021-08 | IF the player's battery is depleted when an enemy would land its first hit, THEN THE enemy SHALL not hit that player. | R-006-18 |

Los valores (intervalo de 1.5 s del zombie y 2 s del robot hostil, rango de ataque de 1.5 m) se citan de
BALANCE §3.1 y §3.2; esta spec no añade ninguno.

## 4. Fuera de alcance

- Persecución sin abandono (enmienda pendiente de la spec 006, decidida el 2026-11-16): va en su propia rama, no
  aquí.
- Animación o aviso previo al golpe (amago): ACTION_PLAN Tarea 4.4. Sin ella, el primer golpe llega sin aviso
  (pregunta 1).
- SFX de golpe: Tarea 4.3.
- Cambiar intervalos, daño o rangos: ACTION_PLAN Tarea 5.2, siempre en BALANCE primero.
- El ritmo de ataque del robot del jugador (BALANCE §4.2, spec 007): no cambia.

## 5. Criterio de hecho

- Los tests de `EnemyBrain` cubren R-021-01 a R-021-06 y R-021-08; los de la regla anterior (primer golpe tras un
  intervalo completo, salir reinicia la espera) se sustituyen por los de esta spec, porque el requisito cambia.
- En PC, en la zona verde: un zombie lento que alcanza al robot le quita batería nada más llegar; quedándose en
  rango, un golpe cada 1.5 s; entrando y saliendo del borde del rango, nunca dos golpes del mismo zombie con menos
  de 1.5 s entre ellos. Lo mismo con el robot hostil y 2 s.
- Las specs 006 y 016 llevan una nota que remite a esta spec en la regla sustituida (pregunta 3).

## 6. Preguntas abiertas

| # | Pregunta | Propuesta | ¿Bloquea? |
|---|---|---|---|
| 1 | ~~Golpe sin aviso~~ | **Cerrada (2026-12-01)**, como se proponía: sin amago, el zombie rápido (3.5 m/s, BALANCE §3.1) alcanza al robot que anda (3.0 m/s) y le golpea sin aviso, y se acepta hasta la Tarea 4.4. Si en la prueba se ve injusto, la Tarea 4.4 añade la animación de aviso y, si hace falta, un amago corto como número nuevo de BALANCE. | — |
| 2 | ~~Golpe en el mismo paso~~ | **Cerrada (2026-12-01)**, como se proponía: el golpe cae en el mismo paso en que el enemigo entra en `ATTACK` (R-021-01), aunque hoy `EnemyBrain.tick` no golpea en un paso que cambia de estado. Es verificable sin tolerancia. La forma (contador de tiempo desde el último golpe en vez de espera en `ATTACK`) la decide el plan. | — |
| 3 | ~~Notas en las specs 006 y 016~~ | **Cerrada (2026-12-01)**, como se proponía: en el PR de esta spec, una nota en la pregunta 4 de la 006 y en R-016-08 que remite a la 021, como hizo la 015 con R-008-13. Sin reescribir sus requisitos. | — |
| 4 | ~~Tiempo desde el último golpe en cooperativo (v2.0)~~ | **Cerrada (2026-12-01)**, como se proponía: se cuenta por enemigo, no por objetivo, así que cambiar de objetivo no da un golpe gratis. No afecta al PMV (un solo jugador). | — |
