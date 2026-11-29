# Spec 019 — Avisos con prioridad y toasts

| Campo | Valor |
|---|---|
| **Estado** | Hecho (2026-11-29; pruebas manuales M1 y M2 del plan §6 correctas) |
| **Tarea(s) ACTION_PLAN** | 4.1 (revisión de los avisos de la spec 018) |
| **Fuentes** | Decisión del usuario 2026-11-28 (pregunta 1) · Spec 018 (R-018-23 a R-018-34, pregunta 7) · PMV.md §2.1 ("Controles táctiles"), §3.2 · `docs/systems/ui.md` (`Hud`, `NoticeLog`) · ACTION_PLAN.md Tarea 4.2 (opciones), 4.3 (SFX de batería baja, pieza rota y nivel up) |
| **Depende de** | 018 (`NoticeLog`, `NoticeEntry`, `GameMenuScreen`, mensaje corto del HUD) |
| **Rama** | `feat/019-notice-priority` |

## 1. Objetivo

Que el jugador se entere a tiempo de lo que le pasa sin tener que abrir el menú "•••". Con la spec 018, "Batería baja"
y "Pieza rota" solo suben un contador, aunque piden actuar en ese momento, normalmente en combate. La subida de nivel,
el momento de recompensa, tampoco se ve. Además, el mensaje corto y la lista siguen reglas distintas: "Inventario
lleno" sale en pantalla y no queda en la lista, y "Pieza rota" va a la lista y no sale en pantalla. Esta spec junta los
dos en un solo canal de avisos. Cada aviso lleva una **severidad**, y la severidad decide si sale como **toast** (aviso
breve en pantalla), si entra en la lista o las dos cosas.

## 2. Historias

- Como jugador en combate, quiero ver en pantalla que mi batería es baja o que una pieza se ha roto, para retirarme o
  reparar sin tener que abrir un menú.
- Como jugador, quiero ver que he subido de nivel en el momento en que pasa, para sentir la recompensa.
- Como jugador, quiero poder repasar después en "•••" lo que me ha pasado, como hoy.
- Como jugador que repite una acción que no se puede hacer, quiero un solo aviso con un contador y no una ristra de
  avisos iguales.

## 3. Requisitos (EARS)

Los tamaños, colores, duraciones de los toasts y el número de toasts visibles no son balance: viven en un recurso de
datos de la UI (como `ControlConfigData`) y se documentan en `docs/systems/ui.md`.

Severidades:

| Severidad | Avisos | Toast | Lista "•••" |
|---|---|---|---|
| `FEEDBACK` | Los mensajes cortos de R-018-34: inventario lleno, `use_refused`, generador, "Partida guardada", `SaveManager.save_notice` | Sí | No |
| `INFO` | Recuerdo aprendido (R-018-29), hueco del Core abierto (R-018-30) | No | Sí |
| `SUCCESS` | Subida de nivel (R-018-28) | Sí | Sí |
| `WARNING` | Batería baja (R-018-26), pieza rota (R-018-27) | Sí | Sí |

### 3.1 Severidad

| ID | Requisito | Fuente |
|---|---|---|
| R-019-01 | THE game SHALL have four notice severities, `FEEDBACK`, `INFO`, `SUCCESS` and `WARNING`, and every notice and every short message of the HUD SHALL carry one. | Decisión de este spec |
| R-019-02 | THE severity of each kind of notice SHALL come from a data resource that maps the notice's translation key to its severity, never from a literal next to the code that raises the notice. | Constitución (datos en recursos), P14 |
| R-019-03 | THE notice list of the game menu SHALL keep the notices of `INFO`, `SUCCESS` and `WARNING` with the rules of R-018-24, R-018-25 and R-018-32, and SHALL never hold a `FEEDBACK` one (as R-018-34). | R-018-24, R-018-25, R-018-32, R-018-34 |

### 3.2 Toasts

| ID | Requisito | Fuente |
|---|---|---|
| R-019-04 | WHEN a notice of a severity that shows a toast (table of §3) arrives, THE HUD SHALL show it as a toast at the top centre, in the place of today's short message, with its translated text, for the duration its severity has in the UI resource. Sustituye al mensaje corto de R-018-34 (los mismos textos pasan a toasts `FEEDBACK`). | R-018-01, R-018-34 |
| R-019-05 | THE toast of each severity SHALL be told apart by an icon and by its colour, never by colour alone; `WARNING` SHALL use the same alert colour as the low battery bar. | Accesibilidad, R-015 (barra de batería naranja) |
| R-019-06 | THE HUD SHALL show at most the number of toasts of the UI resource at once, stacked; WHEN another arrives with that many shown, it SHALL wait in a queue in arrival order, except a `WARNING`, which SHALL go ahead of every waiting toast that is not a `WARNING`. | Decisión de este spec |
| R-019-07 | WHEN a notice arrives with the same key and the same arguments as a toast on screen or waiting, THE HUD SHALL not add a second toast: the one on screen SHALL show how many times it arrived ("×3") and its time SHALL start again; a waiting one SHALL count it and show the count when it appears. The list of R-019-03 SHALL still get one entry per notice. | Decisión de este spec; pregunta 7 |
| R-019-08 | THE toasts SHALL not take touches or clicks: a touch on one SHALL reach what is below it, start the joystick in the left half (R-002-10) and never be an attack. | R-002-10, R-007-15, R-018-02 |
| R-019-09 | WHILE the game menu is open, THE HUD SHALL show no toast for a notice of `SUCCESS` or `WARNING`, because the list on screen already shows it (R-018-25); `FEEDBACK` toasts SHALL still show. | R-018-25 |
| R-019-10 | WHEN a world loads, THE HUD SHALL show no toast for the notices of R-018-26 to R-018-30, because loading emits only state signals (as R-018-31). | R-018-31, architecture §7 |
| R-019-11 | WHEN the bound player dies or travels, THE HUD SHALL drop the toasts on screen and in the queue; the list SHALL keep its notices. | R-008 (`TransferScreen`), R-009 (`LoadingScreen`) |

### 3.3 Textos

| ID | Requisito | Fuente |
|---|---|---|
| R-019-12 | THE text of every toast, the repeat counter ("×%d") and the accessibility name of each severity icon SHALL be translation keys with ES and EN texts, and a toast SHALL be translated again when the language changes, as a notice of the list (R-018-35). | Constitución P11, R-018-35 |

## 4. Fuera de alcance

- Vibración del móvil con un `WARNING`: necesita una opción para apagarla, y las opciones llegan con la Tarea 4.2
  (pregunta 2).
- Sonido de los avisos: lo pone la Tarea 4.3 ("Feedback: batería baja, pieza rota, nivel up"), que puede colgarse de la
  severidad.
- Avisos que llevan a algún sitio al tocarlos (por ejemplo, "Hueco del Core abierto" abre la pestaña Recuerdos del
  banco): pregunta 4.
- Hora de cada aviso en la lista ("hace 2 min"): pregunta 5.
- Guardar la lista: sigue siendo solo de la sesión (R-018-32).

## 5. Criterio de hecho

En la zona verde, con la batería bajando del umbral, una pieza que se rompe y "Level up", sale un toast en pantalla de
cada uno, con su icono y su color, sin tapar controles ni quitar toques al joystick, y los tres siguen en la lista de
"•••" con el contador. Intentar coger loot con el inventario lleno varias veces seguidas deja un solo toast con "×N",
que no entra en la lista. Cargar una partida no saca toasts. Con el menú "•••" abierto no salen toasts de avisos.

## 6. Preguntas abiertas

| # | Pregunta | Propuesta | ¿Bloquea? |
|---|---|---|---|
| 1 | ~~Choca con la spec 018, pregunta 7 ("los hechos del juego no salen en pantalla")~~ | **Cerrada (2026-11-28)**, decisión del usuario: se reabre la pregunta 7 de la 018. Salen como toast `WARNING`, `SUCCESS` y `FEEDBACK`; `INFO` (recuerdo aprendido, hueco del Core) va solo a la lista, para no ensuciar la pantalla (tabla de §3). | — |
| 2 | ¿Vibración con un `WARNING` en Android? | No en esta spec. La Tarea 4.2 añade la opción "Vibración" (por defecto activada) y entonces se cuelga de la severidad. | No |
| 3 | ~~¿Spec aparte o dentro de la Tarea 4.2 (menús)?~~ | **Cerrada (2026-11-28)**, decisión del usuario: spec aparte, antes de la 4.2, porque es pequeña y solo toca el HUD. | — |
| 4 | ¿Avisos que llevan a algún sitio al tocarlos en la lista? | Más adelante, con la Tarea 4.2 o después: abrir el banco desde fuera de la base necesita decidir qué pasa si no estás en ella. | No |
| 5 | ¿Hora relativa en la lista? | No por ahora. Con 20 avisos de una sesión, el orden basta. | No |
| 6 | ¿Cuántos toasts a la vez y cuánto duran? | 3 a la vez. `FEEDBACK` 1,5 s, `INFO` y `SUCCESS` 2,5 s, `WARNING` 4 s. Son valores de UI, van al recurso de UI y se ajustan en la prueba manual. | No |
| 7 | ~~¿Un aviso repetido se junta también con uno que espera en la cola?~~ | **Cerrada (2026-11-28)**, decisión del usuario al revisar el plan: sí (R-019-07 enmendado). Con la pantalla llena, repetir una acción que no se puede hacer dejaba varios toasts iguales esperando y salían seguidos: la ristra que la historia 4 quiere evitar. El que espera suma la repetición y sale ya con su "×N". | — |
