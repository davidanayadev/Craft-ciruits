# Spec 017 — Recuerdos, huecos del Core y fuentes nuevas de XP

| Campo | Valor |
|---|---|
| **Estado** | Aprobado (2026-11-27) |
| **Tarea(s) ACTION_PLAN** | 3.4 |
| **Fuentes** | ACTION_PLAN.md Tarea 3.4 (y 2.7, 3.1, 3.2, 4.1, 4.3, 5.2 para los límites) · PMV.md §2.1, §2.2, §2.3, §2.4, §6.1-§6.3, §10 ("Progresión y recuerdos", "Piezas, equipo y desgaste") · BALANCE.md §1.1, §4.1, §4.2, §5.2, §6.1-§6.3, §7.1, §7.2, §8.1, §8.2 · SPECS.md §6.3, §15, §21 · `docs/ideas/progresion-habilidades.md` §5, §8, §9 (razonamiento) · architecture.md §5, §7, §8, §9.4, §10.2 · specs 007 (R-007-17), 010, 011, 013, 014, 015 · Constitución P2, P3, P4, P5, P6, P11, P13, P14 |
| **Depende de** | 007 (`ExperienceComponent`, XP al matar), 010 (guardado por componentes, estado de la visita), 011 (`RepairBench`, `item_crafted`, `piece_repaired`, `BenchScreen`), 013 (cajas como contenedor, pantalla de contenedor), 014 (`ChassisLevelData`, `level_changed`, `level_up`), 015 (`StatsComponent`, `StatModifier`, `EquipmentComponent`, Core equipado y rotura, objeto caído como contenedor), 016 (drop del robot hostil) |
| **Rama** | `feat/017-memories-core-slots` |

## 1. Objetivo

Dar contenido a cada subida de nivel del chasis: 7 niveles enseñan un **recuerdo** (una mejora pasiva hecha de
modificadores de stats) y 3 (2, 6 y 10) abren un **hueco del Core** donde instalarlo en el banco de la base. Solo
cuentan los recuerdos instalados, y solo mientras hay un Core equipado. Además, la XP deja de depender solo de matar:
craftear una pieza, repararla y coger loot (cada pila del botín de una caja o del drop de un enemigo) también dan XP,
para que el nivel 10 llegue entre el día 30 y el 45 (BALANCE §8.2). Va ahora porque ya existen los 10 niveles (spec 014) y los stats por modificadores con el Core
equipado (spec 015), y cierra la Fase 3.

## 2. Historias

- Como jugador, quiero que cada nivel me enseñe un recuerdo o me abra un hueco, para que subir de nivel cambie cómo
  juega mi robot y no solo el inventario.
- Como jugador, quiero elegir en el banco qué recuerdos llevo en los huecos del Core, para adaptar el robot a mi forma
  de jugar (más combate, más autonomía, más velocidad).
- Como jugador, quiero no perder nunca un recuerdo aprendido, tampoco al morir o al romperse el Core, para que la
  progresión se sienta permanente.
- Como jugador, quiero ganar XP al craftear, reparar y coger loot, para progresar también cuando no peleo.
- Como desarrollador, quiero que un recuerdo sea un `.tres` con modificadores y que la tabla de niveles diga qué da
  cada nivel, para que el sorteo de v1.1 (SPECS §6.3) sea datos y no rompa las partidas guardadas.

## 3. Requisitos (EARS)

Los valores numéricos se citan por su fuente (`BALANCE.md §x`); el spec no los fija. "Recuerdo" es el término de
diseño; el nombre en inglés de las clases lo elige el plan y evita `Memory` (ACTION_PLAN 3.4, pregunta 15). En los
requisitos se escribe *memory* como palabra de dominio.

### 3.1 Datos

| ID | Requisito | Fuente |
|---|---|---|
| R-017-01 | THE game SHALL describe each memory as a data resource with its id, its translated name and its `StatModifier` list, with one `.tres` per memory for the 7 memories of BALANCE §6.3, all listed in the `DataCatalog` (`DataRegistry`), with no gameplay literal in any script. | ACTION_PLAN 3.4, BALANCE §6.3, architecture §8, §9.4, Constitución P2, P5 |
| R-017-02 | THE modifiers of each memory SHALL reproduce its effect in BALANCE §6.3 on the stats of `StatIds`: a percentage as a `MULTIPLY` and an absolute change as an `ADD`, and every modifier SHALL name a stat of `RobotBaseStatsData`. | BALANCE §6.3, architecture §9.4, stats.md "Trampas y límites" — pregunta 3 |
| R-017-03 | THE chassis level table (`ChassisLevelData`) SHALL say, for each level, its reward from BALANCE §6.1: either one memory or one Core slot, never both and never none. | ACTION_PLAN 3.4, BALANCE §6.1, PMV §6.1 |
| R-017-04 | THE validation of the level table SHALL reject a level with no reward or with two, a memory that appears in two levels and a memory that is not in the catalog. | ACTION_PLAN 3.4 ("sin literales en el código"), Constitución P5 |
| R-017-05 | THE number of Core slots open at a level SHALL be the number of Core-slot rewards of that level and every level below it, read from the table. | PMV §6.3, BALANCE §6.1 |
| R-017-06 | THE `PieceData` of a Core SHALL carry how many memory slots it supports as data, with the value of the basic Core from BALANCE §4.2 / §6.3; arms and legs support none. | ACTION_PLAN 3.4, BALANCE §4.2, §6.3, SPECS §15 |
| R-017-07 | THE XP for crafting a piece, for repairing a piece and for each looted stack SHALL be data with the values of BALANCE §6.2. | ACTION_PLAN 3.4, BALANCE §6.2, Constitución P2 — preguntas 1, 10 |
| R-017-08 | THE name and effect text of every memory, the title of the new bench tab and every new label, button and reason SHALL be translation keys with ES and EN texts. | ACTION_PLAN 3.4, Constitución P11 — pregunta 8 |

### 3.2 Aprender

| ID | Requisito | Fuente |
|---|---|---|
| R-017-09 | WHILE the chassis level of a player is N, THE player SHALL have learned the memory of every level from 1 to N that rewards one; a new world SHALL start with the memory of level 1 learned and no Core slot open. | PMV §6.3, BALANCE §6.1, ACTION_PLAN 3.4 (test "el nivel 1 enseña Célula eficiente") |
| R-017-10 | WHEN `level_up` reports a new level, THE player SHALL learn the memory of each level crossed, also when one gain crosses several levels, and SHALL emit one local fact signal per memory learned, after the level and the inventory slots have changed. | PMV §6.3, spec 014 (orden `xp_changed` → `level_changed` → `level_up`), architecture §7 — pregunta 12 |
| R-017-11 | THE learned memories SHALL be permanent: no death, no loss or break of the Core, no uninstall and no XP reset SHALL remove a learned memory. | PMV §6.3, §2.4, docs/ideas §5 |
| R-017-12 | THE active Core slots of a player SHALL be the minimum of the slots open by the level (R-017-05) and the slots supported by the equipped Core (R-017-06); with no Core equipped they SHALL be 0. | ACTION_PLAN 3.4, PMV §6.3 |

### 3.3 Instalar en el banco

| ID | Requisito | Fuente |
|---|---|---|
| R-017-13 | THE `BenchScreen` SHALL have a new "Memories" tab, after Build, Craft and Repair, where the player installs, replaces and uninstalls memories; no other screen SHALL change the installed memories. | ACTION_PLAN 3.4, PMV §6.3 ("en el banco de la base, nunca en la zona"), spec 011 |
| R-017-14 | THE memories tab SHALL show each Core slot with its state (active and free, active with its memory, closed until the level that opens it, inactive for lack of a Core) and the learned memories with their name, their effect and whether they are installed. | ACTION_PLAN 3.4 — preguntas 7, 8 |
| R-017-15 | WHEN the player installs a learned memory that is not installed into an active free slot, THE player's memory component SHALL install it in that slot. | PMV §6.3 |
| R-017-16 | WHEN the player installs a learned memory into an active slot that holds another one, THE player's memory component SHALL replace it; the replaced memory SHALL stay learned and become not installed. | PMV §6.3 ("instalar y cambiar") |
| R-017-17 | WHEN the player uninstalls a memory, THE player's memory component SHALL free its slot; the memory SHALL stay learned. | PMV §6.3, R-017-11 |
| R-017-18 | IF the player asks to install a memory that is not learned, that is already installed in another slot, or into a slot that is not active, THEN THE player's memory component SHALL refuse it with a reason, change nothing and emit nothing. | PMV §6.3 — pregunta 6 |
| R-017-19 | THE installing, replacing and uninstalling of memories SHALL cost no materials and no battery. | PMV §6.3 (no hay coste) — pregunta 9 |
| R-017-20 | WHEN the installed memories of a player change, THE game SHALL emit a new `EventBus` fact with the player's `player_uid`, added to the table of architecture §7, and the World SHALL be saved, as after crafting or repairing. | Spec 010 ("Cuándo se guarda"), spec 011, architecture §7 — pregunta 16 |

### 3.4 Efecto en los stats

| ID | Requisito | Fuente |
|---|---|---|
| R-017-21 | THE `StatsComponent` of a player SHALL compute the stats from the modifiers of the equipped pieces plus those of the memories installed in active slots; a memory that is learned but not installed, or installed in a slot that is not active, SHALL change no stat. | ACTION_PLAN 3.4, PMV §6.3, architecture §9.4 |
| R-017-22 | THE modifiers of pieces and memories SHALL combine with the order of `StatsCalculator` (`SET` → `ADD` → `MULTIPLY`), so that two memories on the same stat (Puño reforzado and Golpe económico, Servos ágiles and Zancada eficiente) give the result recorded in BALANCE §6.3. | BALANCE §6.3 (nota de combinación), architecture §9.4 — pregunta 3 |
| R-017-23 | WHEN a memory is installed, replaced or uninstalled, a Core is equipped, unequipped or broken, or a level-up opens a slot, THE `StatsComponent` SHALL recompute once and emit `stats_changed` once, so that movement, attack, battery and the wear per hit receive the new values. | Spec 015 (cableado "push", R-015-14), ACTION_PLAN 3.4 |
| R-017-24 | WHEN the equipped Core breaks, is unequipped or is lost, THE installed memories SHALL stop changing stats and SHALL stay installed in their slots; WHEN a Core is equipped again, they SHALL change stats again without being installed again. | PMV §6.3 ("Core roto"), BALANCE §4.2 (fila "Sin Core"), ACTION_PLAN 3.4 |
| R-017-25 | WHEN an active memory raises the maximum battery, THE current charge SHALL not change; IF the maximum battery falls because a memory stops counting, THEN THE current charge SHALL be capped at the new maximum. | BALANCE §5.2 (la carga no cambia al subir la máxima), §6.3 (Batería ampliada) — pregunta 4 |
| R-017-26 | THE stats listed by the inventory screen's equipment panel SHALL include the effect of the active memories. | Spec 015 (`EquipmentPanel` muestra los stats resultantes) |

### 3.5 Guardado y muerte

| ID | Requisito | Fuente |
|---|---|---|
| R-017-27 | THE learned and installed memories of a player SHALL live in a per-player component of the robot, in the `persistent` group, never in an autoload. | ACTION_PLAN 3.4, PMV §4.5 gancho 7, architecture §10.2, Constitución P4 |
| R-017-28 | THE save of that component SHALL hold the ids of the learned memories and, per slot, the id of the installed memory; it SHALL not hold the open or active slots, which are derived from the XP and the equipped Core. | ACTION_PLAN 3.4 (guardado por id, no "el recuerdo del nivel N"), PMV §6.3, spec 014 (R-014-15) |
| R-017-29 | WHEN a World loads, THE component SHALL emit its state signals only, never the learned fact of R-017-10, and the stats SHALL include the installed memories as they were saved, whatever the order in which the robot's persistent parts load. | Architecture §7, §10.2, spec 014 (R-014-17) |
| R-017-30 | WHEN a World loads with a charge above the base maximum because an active memory raised it, THE battery SHALL keep that charge. | Spec 010 (R-010-24), spec 015 (R-015-37), BALANCE §6.3 |
| R-017-31 | WHEN a World loads, THE learned memories SHALL be the saved ones plus the memory of every level reached (R-017-09), so that a World saved before this spec, with no memories part, loads with the memories of its level learned and none installed, without raising `schema_version`. | Architecture §10.2 (campo opcional), spec 014 — pregunta 5 |
| R-017-32 | IF the saved memories hold an id that is not in the catalog, an installed id that is not learned, the same memory in two slots or a slot beyond the table's maximum, THEN THE component SHALL drop that entry with `push_error` and load the rest. | Architecture §10.2, Constitución §2 ("Errores") |
| R-017-33 | WHEN the player dies, THE learned and installed memories SHALL not change; with the Normal ruleset, which keeps the Core, the installed memories SHALL stay active if they were. | PMV §2.4, §6.3, spec 008, spec 015 — pregunta 13 |

### 3.6 Fuentes nuevas de XP

| ID | Requisito | Fuente |
|---|---|---|
| R-017-34 | WHEN `EventBus.item_crafted` reports a recipe whose result is a piece, THE player with that `player_uid` SHALL gain the crafting XP of BALANCE §6.2; building a structure (station, generator, chest) SHALL give no XP. | ACTION_PLAN 3.4, BALANCE §6.2, PMV §6.2 |
| R-017-35 | WHEN `EventBus.piece_repaired` reports a repair, equipped or in the inventory, THE player with that `player_uid` SHALL gain the repair XP of BALANCE §6.2. | ACTION_PLAN 3.4, BALANCE §6.2, spec 015 (R-015-30) — pregunta 11 |
| R-017-36 | WHEN a unit of a looted stack moves for the first time from its container into a player's inventory, THE game SHALL emit a new `EventBus` fact with that player's `player_uid`, added to the table of architecture §7, and that player SHALL gain the loot XP of BALANCE §6.2 once for that stack, also when only part of the stack is taken. A looted stack is a stack of the roll of a loot box or of the drop of an enemy killed by a player (materials and piece). | Decisión del usuario (2026-11-27, sustituye a "vaciar un sitio de cajas"), BALANCE §6.2, §2.1, §3.1, §3.2 — pregunta 10 |
| R-017-37 | THE stacks a player leaves in a container (box, chest or dropped item) and the stacks of a dropped item made by a player's death or by throwing from the inventory SHALL never give loot XP; a looted stack that already gave XP SHALL give none again, also when it is put back and taken again. | Decisión del usuario (2026-11-27: lo que dejas y vuelves a coger no da XP) — pregunta 10 |
| R-017-38 | THE looted stacks that have not given XP yet SHALL be saved as such with the box (visit state) and with the dropped item, so that closing and opening the game neither repeats nor loses that XP; a new visit SHALL bring new boxes with new looted stacks. | Spec 010, BALANCE §7.2 — pregunta 10 |
| R-017-39 | WHEN a World saved before this spec loads opened boxes or dropped items, THE stacks inside them SHALL give no loot XP, without raising `schema_version`; boxes still closed SHALL roll looted stacks as usual. | Architecture §10.2 (campo opcional) — pregunta 10 |
| R-017-40 | THE XP of the new sources SHALL be added through `ExperienceComponent.add_xp`, so that `xp_changed`, `level_changed`, `level_up` and the learning of R-017-10 happen as with a kill; an event with another player's `player_uid` SHALL give this player no XP. | Spec 014, spec 007 (R-007-17), PMV §4.5 gancho 7 |

## 4. Fuera de alcance

- **Recuerdos aleatorios o condicionales** y recuerdos con lógica propia (Modo ahorro, Último aliento…): v1.1,
  SPECS §6.3. En el PMV cada nivel da siempre el mismo recuerdo y todos son modificadores (PMV §2.3).
- **Habilidades activas** (Overclock, Impulso, Pulso EMP): v1.1, vienen de las piezas avanzadas (SPECS §6).
- **Cores con otro número de huecos** (Core Estándar y demás piezas avanzadas): v1.1, SPECS §15. El dato existe
  (R-017-06), pero el PMV solo tiene el Core básico.
- **Notificación, sonido y número de nivel en el HUD** al aprender un recuerdo o abrir un hueco: ACTION_PLAN 4.1 y
  4.3. Esta spec solo emite la señal local de R-017-10 donde se engancharán.
- **Guía básica** y textos de lore de los recuerdos (cómic, flavor de SPECS §21): Tarea 5.4 y v1.1+.
- **Ajuste fino de la curva 6-10 y de los valores de XP en el juego**: se revisan con `balance-auditor` y en una
  prueba en el juego dentro de esta tarea (criterio de hecho), pero el balance general de la economía es la Tarea 5.2.
- **Campo del ruleset para los recuerdos al morir**: no se añade (pregunta 13); el Hardcore de v1.1 termina el mundo.
- **XP por otras acciones** (construir estructuras, abrir una caja sin coger nada, vaciar un sitio de cajas, recoger
  baterías del generador, sacar cosas de un cofre): no está en BALANCE §6.2. "Vaciar un sitio de cajas" se sustituye
  por la XP por pila de loot (pregunta 10).

## 5. Criterio de hecho

Coincide con el entregable de ACTION_PLAN 3.4: cada nivel enseña un recuerdo o abre un hueco, y los recuerdos
instalados cambian los stats del robot.

- Tests (los de ACTION_PLAN 3.4): el nivel 1 enseña Célula eficiente y el nivel 2 abre el hueco; un recuerdo sin
  instalar no cambia los stats e instalado sí; Core roto desactiva sin perder y otro Core reactiva; guardar y cargar
  conserva aprendidos e instalados; un Mundo sin la parte de recuerdos carga los del nivel; craftear, reparar y coger
  una pila de loot dan XP; dejar esa pila y volver a cogerla, o coger un objeto propio caído al morir, no.
- En el PC: con el botón "Level up" del HUD de depuración se sube al nivel 2, en el banco aparece la pestaña de
  recuerdos con Célula eficiente aprendida y un hueco activo; al instalarla, el consumo pasivo del panel de equipo
  baja según BALANCE §6.3; al quitar el Core, vuelve al valor sin Core y el recuerdo sigue instalado; al cerrar y abrir
  el juego, todo sigue igual.
- En el PC: coger cada pila de una caja y del drop de un zombie sube la XP del HUD de depuración una vez por pila;
  dejarla en la caja y volver a cogerla no la sube.
- BALANCE §6.2 tiene los valores de las fuentes nuevas, BALANCE §6.3 el resultado de las combinaciones, y la curva 6-10
  y esos valores se han revisado con `balance-auditor` y en una prueba en el juego; el punto abierto de PMV §10
  ("Valores de XP de las fuentes nuevas y curva 6-10") queda cerrado o con fecha de revisión.
- `i18n-auditor` sin claves que falten (ES + EN). La pestaña nueva se prueba también en Android (APK debug), porque toca
  UI.

## 6. Preguntas abiertas

| # | Pregunta | Propuesta | ¿Bloquea? |
|---|---|---|---|
| 1 | ~~Valores de XP de las fuentes nuevas~~ | **Cerrada (2026-11-27)**: valores iniciales (estimación) **craftear una pieza 5, reparar una pieza 3 y 1 por cada pila de loot** (pregunta 10, sustituye a "vaciar un sitio 4"). Cálculo: con 2 sesiones al día como la de §8.1 salen ≈30 XP/día de muertes (zombies y el robot hostil cuando sale), ≈23 de loot (≈7-8 pilas de 3 cajas, ≈2-3 de zombies y ≈1-2 del robot por sesión), ≈6 de reparar y ≈2-3 de craftear: ≈60 XP/día y el nivel 10 (2000) hacia el día 33, dentro del objetivo de 30-45 (§8.2). Anotados en BALANCE §6.2; se revisan con `balance-auditor` y en la prueba del juego (criterio de hecho). | — |
| 2 | ~~BALANCE §8.2 no casa con la curva de 10 niveles~~ | **Cerrada (2026-11-27)**, como se proponía: sus filas (nivel 2-3 en los días 7-14, 4-5 en los días 14-30, "sin piezas" el día 1) se revisan en la revisión de balance del criterio de hecho, con el día 30-45 como objetivo del nivel 10. No cambia ningún requisito. Anotado en BALANCE §8.2. | — |
| 3 | ~~Combinación de recuerdos sobre el mismo stat~~ | **Cerrada (2026-11-27)**, como se proponía: producto, lo que ya hace `StatsCalculator` (los `MULTIPLY` se encadenan). Puño reforzado (×1,2) con Golpe económico (×0,5) da ×0,6 de batería por golpe; Servos ágiles (×1,1) con Zancada eficiente (×0,7) da ×0,77 de consumo al moverse. Nunca llega a 0 y no depende del orden de instalación. Anotado en BALANCE §6.3 (R-017-22). | — |
| 4 | ~~Carga por encima de la máxima al apagarse Batería ampliada~~ | **Cerrada (2026-11-27)**, como se proponía: la carga se recorta a la nueva máxima (lo que ya hace `BatteryComponent`); subir la máxima no da carga, como el generador (R-017-25). Anotado en BALANCE §6.3. | — |
| 5 | ~~Aprendidos al cargar~~ | **Cerrada (2026-11-27)**, como se proponía: aprendidos = guardados ∪ recuerdos de los niveles alcanzados (R-017-31). En v1.1, con sorteo, la tabla ya no tendrá recuerdo fijo y solo contarán los guardados por id. | — |
| 6 | ~~Instalar sin Core~~ | **Cerrada (2026-11-27)**, como se proponía: solo se instala en un hueco activo (sin Core, la pestaña dice que hace falta un Core equipado); desinstalar se puede siempre (R-017-18). | — |
| 7 | ~~Qué muestra la pestaña de recuerdos~~ | **Cerrada (2026-11-27)**, como se proponía: los huecos con su estado y los 7 recuerdos; los aprendidos con nombre y efecto, los que faltan bloqueados con el nivel que los enseña. Diseño visual definitivo en la UI de la Fase 4 (R-017-14). | — |
| 8 | ~~Texto del efecto de cada recuerdo~~ | **Cerrada (2026-11-27)**, como se proponía: nombre traducido a mano; las líneas de efecto se generan desde sus modificadores con un formato traducido por stat y operación, así que cambiar un valor solo toca el `.tres` (R-017-08). | — |
| 9 | ~~Coste de instalar o cambiar~~ | **Cerrada (2026-11-27)**, como se proponía: gratis (R-017-19). | — |
| 10 | ~~XP por vaciar un sitio de cajas~~ | **Cerrada (2026-11-27), cambiada por el usuario**: no se da XP por vaciar un sitio, sino **al coger loot**: una XP fija (pregunta 1) por cada pila del botín original de una caja o del drop de un enemigo muerto por un jugador (materiales y pieza), la primera vez que una unidad pasa al inventario, también si solo se coge parte. Lo que el jugador deja en un contenedor, sus propios objetos caídos (muerte, tirados) y una pila que ya dio XP no dan nada, para que no haya granja. Se guarda qué pilas no han dado XP todavía; en un Mundo anterior a esta spec, lo que ya estaba en cajas abiertas y objetos caídos no da XP (R-017-36 a R-017-39). Descartado: XP por unidad (obligaba a cambiar los umbrales) y por caja (no premia coger más). Anotado en BALANCE §6.2, PMV §2.1, §6.2 y §10, y ACTION_PLAN 3.4. | — |
| 11 | ~~XP por reparar como bucle~~ | **Cerrada (2026-11-27)**, como se proponía: se acepta (cuesta materiales escasos y un golpe); si la prueba del juego lo ve como granja, la XP se da solo en el tramo "muy dañada" de §4.3.2. Lo mira `balance-auditor`. | — |
| 12 | ~~Aviso al aprender un recuerdo~~ | **Cerrada (2026-11-27)**, como se proponía: sin aviso visible; una señal local de hecho por recuerdo aprendido (R-017-10), donde la Tarea 4.1 enganchará la notificación. | — |
| 13 | ~~Recuerdos y ruleset~~ | **Cerrada (2026-11-27)**, como se proponía: sin campo nuevo en `RulesetData`; si un ruleset futuro baja la XP, decidirá también los recuerdos (R-017-33). | — |
| 14 | ~~Daño con Puño reforzado y un brazo~~ | **Cerrada (2026-11-27)**, como se proponía: 7,5 aplica 8 (`roundi`); los golpes para matar no cambian (zombie lento 3, rápido 2). Anotado en BALANCE §6.3. | — |
| 15 | ~~Nombre en código~~ | **Cerrada (2026-11-27)**, como se proponía: lo elige el plan, evitando `Memory`. | — |
| 16 | ~~Cuándo se guarda al instalar~~ | **Cerrada (2026-11-27)**, como se proponía: un hecho nuevo del `EventBus` por cada cambio de instalación, con `player_uid`, que guarda el Mundo (R-017-20). Aprender no necesita guardar. | — |
