# Balance Numérico — CyberScrap (PMV simplificado)

> Spreadsheet de referencia para balance del juego. Todos los valores son iniciales y ajustables en playtesting.
> **Alcance PMV**: 1 zona, 2 zombies, 1 robot, 3 piezas básicas, 2 bancos.

**Referencias cruzadas**:
- Para alcance del PMV: ver **PMV.md**
- Para features futuras (post-PMV): ver **SPECS.md**
- Para implementación paso a paso: ver **ACTION_PLAN.md**

---

## 1. Recursos del jugador

### 1.1 Batería (recurso principal)

| Parámetro | Valor | Notas |
|---|---|---|
| **Batería máxima base** | 100 puntos | Sin mejoras de core |
| **Consumo pasivo (encendido)** | 0.1 puntos/segundo | 1 punto cada 10 segundos. Con un Core equipado; sin Core, 0.2/s (§4.2) |
| **Consumo movimiento (andar)** | +0.05 puntos/segundo | Total: 0.15/s moviéndose. Valor de las Piernas básicas (ver §4.2) |
| **Consumo movimiento (correr)** | +0.15 puntos/segundo | Total: 0.25/s corriendo. Solo con piernas equipadas: sin piernas no se puede correr (§4.2) |
| **Consumo ataque (golpe básico)** | 1 punto/golpe | Un brazo y Brazos básicos (sin armas en PMV; §4.2). Se cobra por golpe lanzado, también si falla, y aunque vacíe la batería (decisión nov 2026, spec 007) |
| **Recarga en base** | Instantánea al 100% | Al interactuar con una Estación de carga (ver §5.3). Sin recarga automática: la batería se consume también dentro de la base (decisión nov 2026) |
| **Batería al reaparecer** | 100% | Tras morir, en la base (PMV.md §2.4) |
| **Umbral de batería baja** | 20% de la batería máxima | Dispara el aviso "Batería baja" (decisión nov 2026). Con la máxima base, 20 puntos. Por debajo, la barra del HUD se pone naranja (decisión nov 2026, spec 015) |
| **Baterías portátiles (item)** | +20 puntos | Pensadas para la zona de farmeo, pero se pueden usar en cualquier sitio, también en la base. Sin pasar de la máxima; con la batería llena no se gastan (decisión nov 2026, spec 012) |
| **Tiempo máximo en zona (quieto)** | ~16 minutos | 100 / 0.1 = 1000s ≈ 16.6 min |
| **Tiempo máximo en zona (moviéndose)** | ~6.6 minutos | 100 / 0.25 = 400s ≈ 6.6 min |

### 1.2 Viajes entre zonas

| Parámetro | Valor | Notas |
|---|---|---|
| **Sistema en PMV** | Viajes ilimitados | Sin coste. Instantáneo (decisión nov 2026): no se adelanta el coste de batería de v1.1 |
| **Cómo se inicia el viaje (PMV)** | Punto de salida físico | Uno en la zona y otro en la base (decisión nov 2026). Cada visita a una zona repone sus cajas y enemigos (§7.2) |
| **Zonas disponibles** | 1 (zona verde) | Zona roja en v1.1, como tipo de zona de los mundos por semilla (SPECS.md §26) |
| **Viaje a pie entre zonas (v1.1)** | Coste de batería según la distancia | Decisión nov 2026. Valor por punto de distancia por definir al diseñar v1.1 |
| **Gasolina (v1.2)** | Item crafteable, sin regeneración | Complemento de movilidad para vehículos y movimiento asistido, no un limitador de viajes (SPECS.md §19). Valores (stack, receta, consumo por distancia) por definir aquí |

### 1.3 Inventario

| Parámetro | Valor | Notas |
|---|---|---|
| **Slots personaje** | 5 | A nivel 1 de chasis; crecen con el nivel hasta 8 (§6.1) |
| **Slots por cofre** | 4 | Fijo en PMV |
| **Cofres máximos en base** | 5 | Límite duro en PMV (20 en v1.1) |
| **Slots totales (base)** | 5 + (5 × 4) = 25 | Personaje + cofres |

---

## 2. Materiales (loot)

| Material | Drop fuente | Uso principal | Stack máximo |
|---|---|---|---|
| **Chatarra** | Cajas, robot hostil | Crafteo básico (piezas) | 20 (antes 99) |
| **Cables** | Cajas, robot hostil | Reparación, crafteo | 10 (antes 50) |
| **Hierro** | Cajas, robot hostil | Reparación de piezas, estructura | 10 (antes 50) |
| **Baterías (item)** | Cajas raras, generador eólico | Recargar batería (+20 puntos) | 5 (decisión nov 2026, spec 012) |

> **Stack máximo de los materiales** (decisión nov 2026): 20 / 10 / 10 en vez de 99 / 50 / 50, para que el inventario (5 a 8 slots, §6.1) obligue a elegir qué loot vuelve a la base. Una visita a la zona verde da unas 20-30 chatarra, 6-8 cables y 3-5 hierro (estimación con §2.1, §3 y §7.1): 1-2 stacks de chatarra y uno de cables y de hierro, así que los materiales de una visita ocupan 4-5 slots. Toda receta cabe en un stack (la más cara, el Core básico: 6 chatarra, 3 cables, 2 hierro, §4.3.1; la reparación más cara: 3 hierro y 2 cables, §4.3.2). Valores iniciales, a revisar en la prueba en el juego (ACTION_PLAN Tarea 5.2).

> **XP (núcleos de datos)**: no es un item. Se otorga directamente al matar un enemigo (ver §6.2), no ocupa slot y no se pierde al morir. "Núcleos" es solo el nombre de la unidad de XP.

### 2.1 Tasas de drop (por contenedor/enemigo)

| Fuente | Chatarra | Cables | Hierro | Batería |
|---|---|---|---|---|
| **Caja básica (zona verde)** | 2-5 | 0-2 | 0-1 | 0% |
| **Robot hostil básico** | 2-4 | 1-2 | 1-2 | 0% |

> **Cómo se tira un rango** (decisión nov 2026, spec 004): cantidad entera uniforme entre ambos extremos, incluidos ("2-5" da 2, 3, 4 o 5 con la misma probabilidad). El contenido de cada caja sale del RNG con semilla de su zona (semilla del mundo + `zone_id` + índice de la caja + número de visita, §7.2), así que no depende del orden en que se abren ni cambia al recargar la partida. Un material que sale 0 no se entrega.

---

## 3. Enemigos

### 3.1 Zombies (2 tipos en PMV)

| Tipo | HP | Daño | Velocidad | Habilidad especial | XP |
|---|---|---|---|---|---|
| **Lento** | 20 | 5 | 1.5 m/s | Ninguna | 2 |
| **Rápido** | 15 | 4 | 3.5 m/s | Ninguna | 3 |

**Notas**:
- Zombies no sueltan piezas, solo materiales básicos (0-1 chatarra). Se tira con la regla de rangos de §2.1, así que la mitad de las veces no cae nada, y cae al suelo como objeto caído (§7.2; decisión nov 2026, spec 008).
- Daño de zombie se aplica cada 1.5 segundos (si está en rango de ataque). El primer golpe llega nada más entrar en rango, salvo que su último golpe sea de hace menos de un intervalo: dos golpes del mismo zombie nunca van más juntos que su intervalo, y salir y volver a entrar no reinicia la espera ni da golpes de más (decisión 2026-12-01, spec 021; sustituye a la regla de la spec 006, que esperaba un intervalo completo en rango).
- **El daño son puntos de batería, 1:1** (decisión nov 2026, spec 006): un golpe de zombie lento quita 5 puntos de batería y uno rápido, 4. Sin defensa del jugador en el PMV (la `defensa_jugador` de §9.2 vale 0).
- XP se otorga al jugador al matar.

**IA de zombies** (valores iniciales, decisión nov 2026, spec 006; iguales para los dos tipos y ajustables en el móvil):

| Parámetro | Valor | Notas |
|---|---|---|
| **Radio de visión** | 8 m | Al entrar el jugador, pasa a perseguir |
| **Rango de ataque** | 1.5 m | Dentro, se para y golpea cada intervalo |
| **Radio de patrulla** | 5 m | Alrededor de su punto de aparición |
| **Pausa entre patrullas** | 2-4 s | Rango uniforme, con el RNG de la zona |
| **Distancia de abandono** | 12 m | Más lejos, deja de perseguir y vuelve a patrullar |

### 3.2 Robots hostiles (1 tipo en PMV)

| Tipo | HP | Daño | Velocidad | Habilidad especial | XP | Piezas que suelta |
|---|---|---|---|---|---|---|
| **Básico** | 50 | 8 | 2.0 m/s | Daño físico normal | 10 | Pieza dañada (50% durabilidad), 15% probabilidad |

**Notas**:
- Robot hostil tiene un 15% de probabilidad de soltar 1 pieza al morir, **cualquiera de las tres piezas básicas** (Brazos, Piernas o Core) con la misma probabilidad, 1/3 cada una. El robot hostil no tiene equipo real (ni piezas visibles ni desgaste propio): las piezas que puede soltar son un dato de su drop. Así también da Cores de repuesto (decisión nov 2026, spec 016).
- La pieza suelta está **dañada** (50% durabilidad). Requiere reparación en banco: con 50 de 100 cae en el tramo "pieza dañada" de §4.3.2.
- Siempre suelta además los materiales de su fila de §2.1 (2-4 chatarra, 1-2 cables, 1-2 hierro). Materiales y pieza caen en un solo objeto caído, que caduca como el material de cualquier enemigo (§7.2; decisión nov 2026, spec 016).
- **Intervalo de ataque: 2 s** (decisión nov 2026, spec 016). Misma regla que los zombies (§3.1, revisada en la spec 021): golpea nada más entrar en rango y nunca da dos golpes más juntos que su intervalo. El daño son puntos de batería, 1:1, y cada golpe desgasta las piezas como cualquier golpe recibido (§4.1). Con 8 de daño son 4 puntos por segundo, frente a 3.3 del zombie lento.
- Andando con Piernas básicas (3.0 m/s, §4.2) se le escapa; sin piernas (0.5 m/s), no.
- XP se otorga al jugador al matar.

**IA del robot hostil** (valores iniciales, decisión nov 2026, spec 016). Empiezan iguales que los de los zombies (§3.1), pero son **valores propios**, en un recurso aparte, para ajustarlos por separado en las pruebas:

| Parámetro | Valor | Notas |
|---|---|---|
| **Radio de visión** | 8 m | Al entrar el jugador, pasa a perseguir |
| **Rango de ataque** | 1.5 m | Dentro, se para y golpea cada intervalo |
| **Radio de patrulla** | 5 m | Alrededor de su punto de aparición |
| **Pausa entre patrullas** | 2-4 s | Rango uniforme, con el RNG de la zona |
| **Distancia de abandono** | 12 m | Más lejos, deja de perseguir y vuelve a patrullar. Si la enmienda pendiente de la spec 006 (persecución sin abandono) llega, decide si vale también para el robot |

---

## 4. Piezas del robot

### 4.1 Durabilidad y degradación

| Parámetro | Valor | Notas |
|---|---|---|
| **Durabilidad máxima (pieza nueva)** | 100 puntos | Todas las piezas |
| **Degradación por golpe recibido** | -5 puntos | Cada golpe recibido (zombies y robots) degrada solo la primera pieza equipada intacta, en orden: Brazos → Piernas → Core |
| **Pieza rota** | 0 puntos | Se pierde, queda ranura vacía |
| **Reparación (banco)** | Coste según el estado (§4.3.2) | Restaura a 100% |
| **Color de la durabilidad** | Verde > 50 %, amarillo de 50 % a más de 25 %, rojo ≤ 25 % | Barra bajo cada pieza equipada. El rojo coincide con el tramo "muy dañada" de §4.3.2, así el color dice lo que cuesta reparar (decisión nov 2026, spec 015) |

### 4.2 Estadísticas de piezas básicas (PMV)

#### Brazos

| Pieza | Daño ataque | Velocidad ataque | Consumo batería/golpe | Efecto especial |
|---|---|---|---|---|
| **Un brazo (sin Brazos básicos)** | 5 | 1.0 golpe/s | 1 | Estado base del robot, no es una pieza: no se degrada ni se pierde al morir. Se empieza con él y se vuelve a él al romper o perder los Brazos básicos. El robot nunca se queda sin ataque (decisión nov 2026, spec 007) |
| **Brazos básicos** | 10 | 1.0 golpe/s | 1 | Ninguno |

#### Piernas

| Pieza | Velocidad andando | Velocidad corriendo | Consumo al andar | Efecto especial |
|---|---|---|---|---|
| **Sin piernas** | 0.5 m/s (muy lento) | No puede correr | +0.1/s | Movimiento a una pierna |
| **Piernas básicas** | 3.0 m/s | 4.8 m/s | +0.05/s | Ninguno |

> El consumo al andar sustituye al "consumo movimiento (andar)" de §1.1 según las piernas equipadas. Solo se aplica mientras el robot se mueve; quieto, solo cuenta el consumo pasivo (0.1/s).

> **Sin piernas es un castigo buscado** (decisión nov 2026, spec 015): al morir se pierden las piernas y se reaparece a 0.5 m/s. Para no recuperar a ese paso hay que guardar unas piernas de repuesto en la base o arriesgarse a perder el equipo. No hay "piezas medio rotas" de red de seguridad (PMV.md §2.4).

> **Por qué 4.8 m/s al correr** (decisión nov 2026, 1.6 × andar): andando (3.0) no se escapa del zombie rápido (3.5, §3.1); corriendo sí, a cambio de un 67 % más de consumo (0.25/s frente a 0.15/s). Correr por debajo de 3.5 m/s haría imposible huir de él.

#### Core

| Pieza | Batería máxima | Consumo pasivo | Efecto especial |
|---|---|---|---|
| **Sin Core** | 100 (no se reduce) | 0.2/s (el doble) | Estado base del robot, no es una pieza. El robot drena batería: sin recorte de carga al quitarlo o romperlo, y se reaparece al 100 %. Los recuerdos instalados se apagan sin perderse (§6.3). Valor del drenaje: estimación, a ajustar en la prueba del juego (decisión nov 2026, spec 015) |
| **Core básico** | 100 | 0.1/s (§1.1) | Ninguno. Sostiene los 3 huecos de recuerdos (§6.3) |

> **Papel del Core** (decisión nov 2026, spec 015): cada ranura tiene un papel. Brazos = pelear, piernas = moverse, Core = aguantar y progresar. El Core marca la batería máxima y el consumo pasivo, sostiene los huecos de los recuerdos y es la última capa de desgaste (§4.1): brazos y piernas lo protegen. Como se conserva al morir con su desgaste, repararlo es mantenimiento entre muertes. Se puede quitar y cambiar a mano como cualquier pieza. Un Core con armadura o defensa (por ejemplo, un Core blindado que absorbe parte del golpe a cambio de menos batería máxima) sería una pieza avanzada de v1.1, fuera del PMV.

> **Equipo inicial de un mundo nuevo** (decisión nov 2026, spec 015): Core básico y Piernas básicas equipados, nuevos (100 de durabilidad), y un brazo. Fabricar los Brazos básicos es el primer objetivo de crafteo.

### 4.3 Materiales para crear y reparar piezas

#### 4.3.1 Creación de piezas básicas (en banco de reparaciones)

| Pieza | Chatarra | Cables | Hierro | Total |
|---|---|---|---|---|
| **Brazos básicos** | 4 | 2 | 0 | 6 |
| **Piernas básicas** | 4 | 0 | 2 | 6 |
| **Core básico** | 6 | 3 | 2 | 11 |

#### 4.3.2 Reparación de piezas (en banco de reparaciones)

El coste va por tramos según la durabilidad que le queda a la pieza, en porcentaje de su máxima (decisión nov
2026, spec 011): reparar pronto sale más barato. Una pieza intacta (100 %) no se repara.

| Estado de la pieza | Durabilidad que queda | Coste de reparación | Notas |
|---|---|---|---|
| **Pieza dañada** | Más del 25 % y menos del 100 % | 2 hierro + 1 cable | Restauración completa |
| **Pieza muy dañada** | Del 25 % para abajo, sin llegar a 0 | 3 hierro + 2 cables | Restauración completa |
| **Pieza rota** | 0 | No reparable | Se pierde, hay que crear otra |

---

## 5. Crafteo (bancos de la base)

### 5.1 Banco de reparaciones

| Acción | Coste | Resultado |
|---|---|---|
| **Reparar pieza (a 100%)** | Según el estado (§4.3.2) | Pieza restaurada |
| **Crear Brazos básicos** | 4 chatarra + 2 cables | Brazos básicos (100% durabilidad) |
| **Crear Piernas básicas** | 4 chatarra + 2 hierro | Piernas básicas (100% durabilidad) |
| **Crear Core básico** | 6 chatarra + 3 cables + 2 hierro | Core básico (100% durabilidad) |
| **Construir cofre** | 3 chatarra + 1 hierro | Cofre (4 slots) |
| **Construir estación de carga** | 4 chatarra | Estación de carga (§5.3) |

### 5.2 Generador eólico

| Parámetro | Valor | Notas |
|---|---|---|
| **Coste de construcción** | 5 chatarra + 3 cables + 2 hierro | Banco de reparaciones |
| **Efecto** | +20 batería máxima | Permanente mientras exista |
| **Generación de baterías** | 1 batería portátil cada 4 horas | Máximo 3 almacenadas |
| **Reloj de la generación** | Empieza vacío al construirlo | Cuenta también con la app cerrada y con la base sin cargar. Con el máximo lleno el tiempo no se acumula: el periodo siguiente empieza al recoger. Tiempo negativo (hora del móvil atrasada) = 0, como en §7.2 (decisión nov 2026, spec 012) |
| **Máximo en base** | 1 | Por ahora uno por base; con los mundos abiertos de v1.1 se revisa el número (decisión nov 2026, spec 012) |
| **Carga al construirlo** | Sin cambio | Sube la máxima, la carga actual se queda; se llena en una estación (decisión nov 2026, spec 012) |
| **Mantenimiento** | Ninguno en PMV | Funciona siempre |

**Nota**: en v1.1, el generador puede requerir mantenimiento (1 cable cada 24h).

### 5.3 Estación de carga (recarga batería + guardado)

> **Decisión nov 2026**: la base **empieza sin estación**. Hay que craftear la primera, y la batería se consume también dentro de la base: tensión desde el minuto 0. Por eso la receta es barata (solo chatarra, el material más común: 2-5 por caja, §2.1).

| Parámetro | Valor | Notas |
|---|---|---|
| **Coste de construcción** | 4 chatarra | Banco de reparaciones. Valor inicial: ajustar en playtesting manteniéndolo fácil |
| **Cantidad** | Sin límite de diseño | Todas las que quieras; el límite práctico es el espacio de la base (ver PMV.md §10) |
| **Ubicación** | Solo dentro de la base | No se pueden colocar en zonas de farmeo |
| **Efecto** | Recarga batería al 100% (de la batería máxima) + guardado | Instantáneo, al interactuar. Sin coste por uso |
| **Autoguardado** | Al entrar en la base | Se mantiene, pero ya **no recarga** la batería |
| **Mantenimiento** | Ninguno | Funciona siempre |

### 5.4 Cofres de almacenamiento

| Parámetro | Valor | Notas |
|---|---|---|
| **Coste de construcción** | 3 chatarra + 1 hierro | Banco de reparaciones |
| **Capacidad** | 4 slots | Fijo en PMV |
| **Máximo en base** | 5 cofres | Límite duro en PMV (20 en v1.1) |
| **Mantenimiento** | Ninguno | Funciona siempre |

### 5.5 Resumen de costes de construcción (bancos + estructuras)

| Estructura | Chatarra | Cables | Hierro | Total materiales |
|---|---|---|---|---|
| **Banco de reparaciones** | Incluido | - | - | 0 |
| **Generador eólico** | 5 | 3 | 2 | 10 |
| **Estación de carga (x1)** | 4 | 0 | 0 | 4 |
| **Cofre (x1)** | 3 | 0 | 1 | 4 |
| **Total base completa** (1 estación) | 5 + 4 + (5×3) = 24 | 3 | 2 + (5×1) = 7 | 34 materiales |

**Nota**: la base empieza solo con el Banco de reparaciones. La Estación de carga, el generador eólico y los cofres se construyen desde él.

### 5.6 Base y cuadrícula de colocación (decisión nov 2026, spec 009)

Valores iniciales; ajustar en el móvil. Si el área edificable se queda corta, se amplía.

| Parámetro | Valor | Notas |
|---|---|---|
| **Tamaño de la base** | 20x20 m | Escena fija, centrada en su celda del mapa global (§7) |
| **Tamaño de celda** | 1.0 m | Cuadrícula de colocación (ACTION_PLAN Tarea 2.8) |
| **Área edificable** | 12x8 celdas | 96 celdas, menos las reservadas (punto de aparición, frente del banco y del punto de salida), que son dato de la escena de la base |
| **Huella de la estación de carga** | 1x1 celdas | La huella es dato de cada estructura |
| **Huella del generador eólico** | 2x2 celdas | Decisión nov 2026, spec 012 |
| **Huella del cofre** | 1x1 celdas | Decisión nov 2026, spec 012. La base completa (1 generador, 5 cofres y unas estaciones) ocupa unas 12 de las 92 celdas libres |
| **Rotación de estructuras** | No | En el PMV no se giran |
| **Mover una estructura** | Sin coste | Modo edición |
| **Desmontar una estructura** | No | En el PMV las estructuras se mueven, no se quitan |

---

## 6. Progresión (XP / Mejora de chasis)

### 6.1 Niveles de chasis

| Nivel | XP requerida | Slots inventario | Recompensa (§6.3) |
|---|---|---|---|
| **1** | 0 | 5 | Recuerdo: Célula eficiente |
| **2** | 50 núcleos | 5 | 1er hueco del Core |
| **3** | 150 núcleos | 5 | Recuerdo: Servos ágiles |
| **4** | 300 núcleos | 5 | Recuerdo: Puño reforzado |
| **5** | 500 núcleos | 6 (+1) | Recuerdo: Golpe económico |
| **6** | 750 núcleos | 7 (+1) | 2º hueco del Core |
| **7** | 1000 núcleos | 8 (+1) | Recuerdo: Batería ampliada |
| **8** | 1300 núcleos | 8 | Recuerdo: Zancada eficiente |
| **9** | 1650 núcleos | 8 | Recuerdo: Chasis reforzado |
| **10** | 2000 núcleos | 8 | 3er hueco del Core |

> XP **acumulada** (umbral total, no XP adicional por nivel; decisión nov 2026). Estos valores van a un `.tres` de `ChassisLevelData` y los aplica ACTION_PLAN.md Tarea 2.7 (umbrales y slots) y la Tarea 3.4 (recuerdos y huecos).
>
> **Niveles 6-10** (decisión nov 2026): objetivo, nivel 10 entre el día 30 y el 45 (§8.2). **Revisados** (28 nov 2026, spec 017) con `balance-auditor` y una prueba en el juego, junto con las fuentes nuevas de §6.2: se quedan como están. Se vuelven a mirar en el playtesting de la Tarea 5.2.
>
> **Slots** (decisión nov 2026, sustituye a 5/7/10/15/20): **+1 en los niveles 5, 6 y 7**, de 5 a 8. Cada subida da un solo slot, para que subir ayude sin que quepa todo: el inventario tiene que obligar a elegir qué loot vuelve a la base y cuántas piezas de repuesto se llevan. Con 20 slots el inventario igualaba a todos los cofres de la base juntos (5 × 4, §5.4).
>
> Qué cabe (estimación): con el stack máximo de §2 (20 / 10 / 10), los materiales de una visita ocupan 4-5 slots. Con 5 slots (niveles 1-4), traer todo el loot de una visita llena el inventario: no queda sitio para baterías portátiles ni piezas de repuesto, y hay que elegir. Con 8 (nivel 7), caben los materiales de una visita y 3-4 slots para baterías, repuestos y piezas soltadas por el robot hostil.

### 6.2 Fuentes de XP (núcleos de datos)

| Fuente | XP |
|---|---|
| Matar zombie lento | 2 |
| Matar zombie rápido | 3 |
| Matar robot hostil básico | 10 |
| Craftear una pieza en el banco | 5 |
| Reparar una pieza en el banco (equipada o en el inventario) | 3 |
| Coger loot: cada pila del botín de una caja o del drop de un enemigo | 1 por pila |

> Fuentes nuevas decididas en nov 2026 para que el nivel 10 no dependa solo de matar. **Valores iniciales** (decisión 27 nov 2026, spec 017; estimación): con 2 sesiones al día como la de §8.1 salen ≈30 XP/día de muertes, ≈23 de loot, ≈6 de reparar y ≈2-3 de craftear, unos 60 XP/día: el nivel 10 (2000) hacia el día 33, dentro del objetivo de §8.2. **Revisados** (28 nov 2026, spec 017) con `balance-auditor` y una prueba en el juego, junto con la curva 6-10 de §6.1: se quedan como están.
>
> **Loot** (decisión 27 nov 2026, spec 017; sustituye a "vaciar un sitio de cajas"): la XP se da una vez por pila del botín original de una caja (§2.1) o del drop de un enemigo muerto por un jugador (§3.1, §3.2: materiales y pieza), la primera vez que una unidad pasa al inventario, también si solo se coge parte. No dan XP lo que el jugador deja en un contenedor (caja, cofre u objeto caído), sus propios objetos caídos (muerte o tirados) ni una pila que ya la dio, aunque se deje y se vuelva a coger. Construir estructuras no da XP. Descartado: XP por unidad (obligaba a cambiar los umbrales) y por caja (no premia coger más).
>
> **Reparar en bucle** (riesgo aceptado, spec 017): recibir un golpe y reparar por 2 hierro + 1 cable (§4.3.2) da 3 XP. La prueba en el juego (28 nov 2026) no lo vio como granja: se mantiene. Si el playtesting de la Tarea 5.2 lo ve así, la XP de reparar se da solo en el tramo "muy dañada".

### 6.3 Recuerdos y huecos del Core

Mejoras pasivas fijas por nivel en el PMV (PMV.md §6.3). Cada recuerdo son uno o dos modificadores de estadísticas; solo funciona instalado en un hueco. El Core básico admite **3 huecos** (abiertos en los niveles 2, 6 y 10). Dos recuerdos tienen contrapartida, como las piezas, para que los huecos marquen un estilo de juego y no se elijan siempre los mismos (decisión nov 2026). Valores revisados (28 nov 2026, spec 017) con `balance-auditor` y una prueba en el juego: se quedan como están.

| Recuerdo | Nivel | Efecto | Notas |
|---|---|---|---|
| **Célula eficiente** | 1 | -20% consumo pasivo | 0.1/s → 0.08/s |
| **Servos ágiles** | 3 | +10% velocidad andando y corriendo; **+10% consumo al moverse** | Te mueves más rápido, pero gastas más batería. Andando, 3.3 m/s: sigue sin escapar del zombie rápido (3.5 m/s, §3.1). Con Piernas básicas, el consumo al andar pasa de +0.05/s a +0.055/s |
| **Puño reforzado** | 4 | +50% daño; **+20% batería por golpe** | Combate fuerte, pero cada golpe cuesta más: con un brazo o con Brazos básicos, de 1 a 1.2 por golpe. Brazos básicos 15: matan al zombie rápido de 1 golpe. Un brazo 7.5: mata al lento en 3 golpes en vez de 4. Con +20% de daño no cambiaba ningún número de golpes |
| **Golpe económico** | 5 | -50% batería por golpe | 1 → 0.5 por golpe |
| **Batería ampliada** | 7 | +15 batería máxima | Se suma al Core y al generador eólico |
| **Zancada eficiente** | 8 | -30% consumo al andar y correr | Sobre el consumo de las piernas (§4.2) |
| **Chasis reforzado** | 9 | -1 durabilidad perdida por golpe | 5 → 4 (§4.1) |

> Recuerdos que tocan la misma estadística se combinan con el orden de `StatsCalculator` (`SET` → `ADD` → `MULTIPLY`, specs/architecture.md §9.4), y los porcentajes **se multiplican** (decisión 27 nov 2026, spec 017): Puño reforzado (×1.2) con Golpe económico (×0.5) da **×0.6** de batería por golpe (1 → 0.6); Servos ágiles (×1.1) con Zancada eficiente (×0.7) da **×0.77** de consumo al moverse (Piernas básicas: andar 0.05 → 0.0385/s, correr 0.15 → 0.1155/s). Multiplicar nunca llega a 0 y no depende del orden de instalación; sumar porcentajes daría ×0.7 y ×0.8.
>
> **Batería ampliada** (decisión 27 nov 2026, spec 017): al instalarla, la carga actual no cambia, como con el generador (§5.2). Si deja de contar (Core roto o quitado, o se desinstala), la carga por encima de la nueva máxima se recorta.
>
> **Daño entero**: Puño reforzado con un brazo da 7.5, que se aplica como 8 (el daño es entero, spec 015). Los golpes para matar no cambian: zombie lento 3, rápido 2 (§3.1).
>
> **Instalar y cambiar** recuerdos es gratis (sin materiales ni batería), solo en el banco y solo en un hueco activo (hay Core equipado y el nivel lo ha abierto). Decisión 27 nov 2026, spec 017.

> Las habilidades activas de v1.1 vienen de las piezas, no del nivel: ver SPECS.md §6.

---

## 7. Zona de farmeo (diseño de encounter)

| Parámetro | Valor | Notas |
|---|---|---|
| **Celda del mapa global** | 80x80 m | Decisión nov 2026 (spec 004). Cada zona cabe en una celda de la cuadrícula (SPECS.md §26 prevé zonas de 50-80 m) y se centra en ella. **No cambiar** una vez haya partidas guardadas: las posiciones se guardan como `(zone_id, posición local)` |

### 7.1 Zona Verde (fácil, safety net)

| Parámetro | Valor |
|---|---|
| **Tamaño** | Pequeño (50x50m) |
| **Zombies** | 5-8 (lentos y rápidos). Primero uno de cada tipo; cada uno de los demás es lento o rápido al 50 %. Número, tipo y posición salen de semilla del mundo + `zone_id` + número de visita, así que cambian en cada visita (decisión nov 2026, spec 006) |
| **Robots hostiles** | 0-1 (básico), aparte de los zombies (5-8 zombies más 0-1 robot). Se tira con la regla de rangos de §2.1, así que sale en la mitad de las visitas. Número y marcador salen de semilla del mundo + `zone_id` + número de visita, entre marcadores propios del robot colocados lejos del punto de aparición del jugador, distintos de los de los zombies (decisión nov 2026, spec 016) |
| **Cajas** | 5-7 (básicas) |
| **Sitios de cajas** | 6, repartidos por toda la zona, con 3-4 marcadores cada uno. Cada visita elige cuántas cajas y en qué marcadores (§7.2), así que el recorrido cambia de una visita a otra (decisión nov 2026, spec 013) |
| **Máximo de cajas por sitio** | 2. Con 7 cajas quedan ocupados al menos 4 de los 6 sitios, y cada visita deja algún sitio vacío (spec 013) |
| **Comprobación de marcadores** | 50 visitas con una semilla fija: todos los marcadores reciben alguna caja (ningún marcador muerto; spec 013) |
| **Materiales principales** | Chatarra, cables (poco hierro) |
| **Riesgo** | Bajo. Jugador sin piezas puede sobrevivir. |

### 7.2 Reposición por visita (decisión nov 2026)

Las cajas y los enemigos se reponen **por visita**, nunca por tiempo: el reloj real no interviene (se saltaría cambiando la hora, y el PMV no tiene servidor). La única excepción es la caducidad de los items soltados al morir (abajo), que solo quita una ventana al jugador.

| Parámetro | Regla |
|---|---|
| **Contador de visitas** | Uno por zona, guardado en el mundo. Empieza en 0 |
| **Cuándo sube** | Al **salir** de la zona, y también al **morir** en ella: la muerte cuenta como salir. No sube al entrar ni al cargar la partida |
| **Items soltados al morir** | No dependen del contador: siguen en la zona hasta que se recuperan o caducan (ACTION_PLAN Tarea 1.5) |
| **Caducidad de los items soltados** | Por tiempo de juego, que sigue contando con la app cerrada. Medido con la hora del dispositivo desde la muerte (`ITimeService`), con el tiempo negativo tratado como 0. **Duración: 5 minutos** (valor inicial, decisión nov 2026; ajustable en playtesting, PMV.md §10) |
| **Items tirados del inventario** | Misma regla que los soltados al morir: siguen en la zona hasta que se recogen o caducan, con la misma duración (decisión nov 2026) |
| **Objeto caído como contenedor** | Todo objeto caído (muerte, material de zombie, objeto tirado) se abre en la pantalla de contenedor: se coge lo que se quiera y se pueden dejar cosas para hacer sitio. Tiene un solo reloj, el de su caída: coger o dejar no lo cambia, y al caducar desaparece todo lo que haya dentro, también lo que dejó el jugador (decisión nov 2026, spec 015) |
| **Cajas abiertas** | Se guardan mientras dura la visita: cerrar y abrir la app devuelve la misma visita con las mismas cajas abiertas |
| **Loot que no cabe en el inventario** | Se queda en la caja durante la visita; se recoge al volver a interactuar, sin nueva tirada. Se pierde al empezar la visita siguiente (decisión nov 2026) |
| **Caja como contenedor** | Desde que se abre, la caja es un contenedor con la capacidad de un cofre (§5.4): se coge lo que se quiera y se deja lo que no, también antes de vaciarla. Lo depositado se pierde al empezar la visita siguiente: no es un almacén entre visitas (decisión nov 2026; spec 012: siempre contenedor, no solo vaciada) |
| **Contenido de cada caja** | Semilla del mundo + `zone_id` + índice de la caja + número de visita (§2.1). Recargar no lo cambia |
| **Número y posición de las cajas** | Semilla del mundo + `zone_id` + número de visita, como los enemigos: cambian en cada visita, entre los sitios de §7.1. Recargar dentro de la visita no los cambia (decisión nov 2026, spec 013; antes solo semilla + `zone_id`) |
| **Enemigos** | Reaparecen con el mismo contador de visitas (spec 006) |
| **Enemigos muertos** | Se guardan mientras dura la visita: cerrar y abrir la app no los resucita ni repite su drop. Los vivos vuelven a su punto de aparición con la vida completa (decisión nov 2026, spec 010) |
| **Material soltado por los enemigos** | Misma regla que los soltados al morir: cae al suelo como objeto caído, no depende del contador y caduca con la misma duración (decisión nov 2026, spec 008) |
| **Quién lo aplica** | El contador y la reposición de cajas y enemigos: spec 008 (al morir) y spec 009 (al salir por el punto de salida). El guardado del contador, de las cajas abiertas, de los enemigos muertos y de los objetos caídos: spec 010 (decisión nov 2026, spec 008) |

Entrar y salir en bucle no debe salir gratis: cada visita tiene que costar batería y riesgo (ACTION_PLAN Tarea 5.2). Morir tampoco es una vía segura de recuperación: al volver a por las piezas, la zona ya está repuesta, con los enemigos de nuevo en pie (decisión nov 2026).

---

## 8. Economía (balance de recursos por sesión)

### 8.1 Sesión típica (15-20 minutos de juego)

| Acción | Resultado esperado |
|---|---|
| Viajar a zona verde | Sin coste (viajes ilimitados en PMV), desde el punto de salida de la base |
| Matar 5 zombies | +10-15 XP, +0-5 chatarra (0-1 por zombie, §3.1) |
| Abrir 3 cajas | +6-15 chatarra, +0-6 cables, +0-3 hierro |
| Morir (50% probabilidad) | Pierdes piezas equipadas, materiales del inventario |
| Volver a base | Sin coste |
| Reparar piezas | -2 hierro, -1 cable por pieza |

### 8.2 Progresión esperada

> **Revisado** (28 nov 2026, spec 017, pregunta 2): los niveles de cada fila salen de la estimación de §6.2 (unos 60 XP/día con 2 sesiones como la de §8.1) y de la tabla de §6.1; el equipo inicial es el de la spec 015 (Core y Piernas básicas). Son una estimación: se comprueban en el playtesting de la Tarea 5.2.

| Día | Estado del jugador |
|---|---|
| **Día 1** | Core y Piernas básicas, sin brazos (pelea con un brazo, §4.2), 5 slots, zona verde. Aprende mecánicas. Guía básica. Craftea su primera Estación de carga. Nivel 2: abre el 1er hueco del Core e instala Célula eficiente. |
| **Día 2-3** | Craftea brazos básicos. Empieza a explorar con más confianza. Nivel 2-3. |
| **Día 4-7** | Tiene piezas básicas. Aprende a reparar. Generador eólico genera baterías. Nivel 3-4. |
| **Día 7-14** | Nivel de chasis 4-6 (6 slots en el 5; 2º hueco del Core en el 6). Elige qué recuerdos instalar. Optimiza rutas de farmeo. |
| **Día 14-30** | Nivel 6-9 (8 slots en el 7). Tiene piezas reparadas. Explora zona verde con estrategia. |
| **Día 30-45** | Nivel 10 (objetivo, decisión nov 2026): 3 huecos del Core, los 7 recuerdos aprendidos y 8 slots. Espera v1.1 (zona roja). |

---

## 9. Fórmulas de cálculo

### 9.1 Tiempo de muerte en zona (sin curación)

```
Tiempo_muerte = Batería_actual / Consumo_total_por_segundo

Donde:
Consumo_total = consumo_pasivo + consumo_movimiento + (consumo_ataque × frecuencia_ataque)
```

### 9.2 Daño recibido por minuto

```
Daño_recibido = (daño_enemigo × ataques_por_minuto) - (defensa_jugador)

Donde:
defensa_jugador = suma de defensa de piezas equipadas (si aplica)
```

### 9.3 Durabilidad restante después de encounter

```
Por cada golpe recibido:
  pieza = primera pieza equipada con durabilidad > 0, en orden Brazos → Piernas → Core
  pieza.durabilidad -= degradación_por_golpe

Si pieza.durabilidad <= 0 → Pieza rota; el siguiente golpe degrada la siguiente pieza del orden
```

---

## 10. Ajustes recomendados en playtesting

| Parámetro | Si el juego es muy difícil | Si el juego es muy fácil |
|---|---|---|
| **Batería máxima** | +20% | -10% |
| **Consumo pasivo** | -20% | +15% |
| **HP zombies** | -20% | +25% |
| **Daño zombies** | -25% | +20% |
| **Drop de materiales** | +30% | -20% |
| **Degradación de piezas** | -30% | +25% |
| **Coste de reparación** | -50% | +30% |

---

## 11. Controles y sensación

> Decisión nov 2026: BALANCE.md es dueño de todos los números, también los de sensación de juego. El código los lee de un `.tres` de configuración. Los ajustes que cambia el jugador en Opciones se guardan aparte, en `user://settings.cfg` (specs/architecture.md §10.2), y parten de estos valores.

| Parámetro | Valor | Notas |
|---|---|---|
| **Zona del joystick** | Mitad izquierda de la pantalla | Joystick flotante: aparece donde tocas (PMV.md §2.1) |
| **Zona muerta del joystick** | 15 % del radio | Por debajo no hay movimiento |
| **Umbral de correr** | 80 % del radio | Valor por defecto; lo ajusta la opción "sensibilidad de joystick" (ACTION_PLAN 4.2) |
| **Umbral para volver a andar** | 70 % del radio | Margen para no alternar andar/correr en el borde |
| **Cámara: rotación Y** | 45° | PMV.md §12, ACTION_PLAN 0.2 |
| **Cámara: inclinación X** | 35° | PMV.md §12 da 35-45°; ACTION_PLAN 0.2 fija 35° |
| **Cámara: tamaño ortográfico** | 10.0 m | Metros visibles en vertical (plan 002: cámara ortográfica, *keep height*; 14.0 hasta pasar a apaisado el 2026-11-14). Ajustar en el móvil (T-002-08) |
| **Cámara: distancia física** | 20.0 m | Solo afecta a near/far y sombras; con cámara ortográfica no cambia el encuadre |
| **Velocidad de giro del robot** | 10.0 rad/s | Media vuelta en ~0.3 s (plan 002). Ajustar en el móvil (T-002-08) |
| **Radio de interacción** | 2.0 m | Distancia a la que aparece el botón "Interactuar" para el objeto más cercano (spec 004, decisión nov 2026). Ajustar en el móvil |
| **Rango de la sensibilidad en Opciones** | Ver "Opciones" | Decisión 29 nov 2026, spec 020 |
| **Resaltado de la ranura destino** | 0.4 s | Pantallas de contenedor e inventario: tras mover una pila, la ranura o ranuras que la reciben se iluminan (decisión nov 2026, spec 013; el inventario con "Colocar…", dic 2026, spec 022) |

**Audio** (valores iniciales, decisión 2 dic 2026, spec 023; estimaciones a ajustar en el móvil). El nivel de mezcla de cada sonido (dB) no es balance: vive solo en su `.tres`:

| Parámetro | Valor | Notas |
|---|---|---|
| **SFX a la vez** | 8 | Tamaño del pool de reproductores. Lleno: el sonido nuevo usa el reproductor que empezó primero |
| **Fundido de música** | 1,5 s | Al cambiar de pista sale la anterior y entra la nueva en este tiempo; también al apagarla |
| **Intervalo de pasos al andar** | 0,5 s | Un `footstep` por paso |
| **Intervalo de pasos al correr** | 0,33 s | |
| **Gemido de zombie** | Cada 6 a 12 s, al azar | Por cada zombie vivo en la zona cargada |
| **Distancia máxima de los sonidos posicionales** | 20 m | Desde el robot. Igual que el alcance del sonar ("HUD"): lo que aún no se ve ya se oye |

**HUD** (valores iniciales, decisión nov 2026, spec 018; ajustar en el móvil):

| Parámetro | Valor | Notas |
|---|---|---|
| **Alcance del sonar** | 20 m | Estimación: unas dos veces la mitad del ancho del encuadre de la cámara (10 m de alto, ~17,8 m de ancho), para avisar de lo que aún no se ve sin abarcar media zona. La zona verde mide 50x50 m (§7.1). Sustituye al radio de 25 m del radar (decisión 28 nov 2026) |
| **Coste del pulso del sonar** | 1 punto de batería | Estimación: lo mismo que un golpe básico (§1.1). Se cobra al lanzarlo, como un golpe |
| **Espera del sonar** | 8 s | Estimación: entre pulso y pulso, para que no se mire el sonar a cada momento |
| **Desvanecido de las marcas del sonar** | 3 s | Estimación: las marcas se quedan donde estaba cada cosa al pulsar y se apagan en este tiempo |
| **Avisos en la lista del menú** | 20 | Los últimos; al llegar uno con la lista llena, sale el más antiguo. No se guardan en la partida |

**Opciones** (valores iniciales, decisión 29 nov 2026, spec 020; estimaciones a medir en Android). Son los valores por defecto y los límites; lo que elige el jugador va a `user://settings.cfg`:

| Parámetro | Valor | Notas |
|---|---|---|
| **Sensibilidad del joystick (umbral de correr)** | 50 % a 95 % del radio, en pasos de 5; por defecto 80 % | Cambia el "Umbral de correr" de arriba. Solo el joystick táctil; Shift no cambia |
| **Margen para volver a andar** | 10 puntos por debajo del umbral de correr | Con el valor por defecto da el 70 % de arriba. Nunca por debajo de la zona muerta (15 %) |
| **Volumen (general, música, SFX)** | 0 % a 100 %, en pasos de 10; por defecto 100 % los tres | 0 % silencia el bus |
| **Calidad gráfica por defecto** | Media | |
| **Calidad Baja** | Sin sombras, sin MSAA, escala 3D 0,75 | Escala 3D y MSAA en el renderer Compatibility: verificar en la documentación de Godot 4.7 (plan 020) |
| **Calidad Media** | Sombras 2048, sin MSAA, escala 3D 1,0 | Sombras = tamaño del atlas de la luz direccional |
| **Calidad Alta** | Sombras 4096, MSAA 2x, escala 3D 1,0 | |

**Combate** (valores iniciales, decisión nov 2026, spec 007; ajustar en el móvil):

| Parámetro | Valor | Notas |
|---|---|---|
| **Auto-apuntado** | No | El robot golpea hacia donde mira; apuntar es cosa del jugador |
| **Alcance del golpe** | 2.0 m | Caja delante del robot. Debe superar los 1.5 m a los que se para el zombie para atacar (§3.1) |
| **Ancho del golpe** | 1.0 m | Daña una vez a cada enemigo vivo dentro |
| **Momento del impacto** | 0.2 s | Desde el inicio del golpe. Menor que 1 / velocidad de ataque (§4.2) |
| **Destello blanco del enemigo** | 0.1 s | Al recibir un golpe del robot |
| **Sacudida de cámara al golpear** | 0.05 m durante 0.1 s | |
| **Sacudida de cámara al recibir un golpe** | 0.15 m durante 0.2 s | |
| **Borde rojo del HUD al recibir un golpe** | 0.3 s | |

**Muerte** (valores iniciales, decisión nov 2026, spec 008; ajustar en el móvil):

| Parámetro | Valor | Notas |
|---|---|---|
| **Pantalla de "Transferencia de Consciencia"** | 2.0 s | Termina sola, sin botón. Después el robot reaparece con la batería de §1.1 |

---

*Documento vivo. Ajustar según playtesting. Valores iniciales para PMV simplificado.*