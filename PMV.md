# PMV — CyberScrap (Android/iOS)

> Documento de Producto Mínimo Viable. Godot 4.7+ / GDScript. Local-first.
> **Estado: En diseño. Decisión: 3D isométrico estilo LDOE.**
> **Objetivo PMV: €0 de inversión (solo assets gratuitos).**
> **Nombre decidido: CyberScrap** (antes Scrap Circuit; cambio nov 2026)
> **Duración estimada: ~17 semanas (4 meses)** (ver §5.2 y ACTION_PLAN.md)

**Referencias cruzadas**:
- Para features futuras (post-PMV): ver **SPECS.md**
- Para implementación paso a paso: ver **ACTION_PLAN.md**
- Para balance numérico: ver **BALANCE.md**
- Para arquitectura multijugador: ver **ONLINE.md**
- Para herramientas/servicios técnicos: ver **TOOLING.md**

---

## 1. Concepto en una línea

Supervivencia 3D isométrica estilo *Last Day on Earth* donde controlas un robot modular: farmeo de materiales, combate contra zombies y robots hostiles, personalización por piezas intercambiables (brazos/piernas/core) que alteran batería y rendimiento, y base con bancos de trabajo.

**Visión post-PMV (nov 2026)**: eres un robot con consciencia, fruto fallido de un experimento de transferencia de consciencia humana a máquinas, en un mundo dividido entre una IA rebelde telepática, infectados con mente de colmena y humanos (SPECS.md §21, §28). Cada partida es un mundo generado por semilla (SPECS.md §26), con modo Normal y modo Hardcore opcional (SPECS.md §27). Modelo de negocio: demo gratis + desbloqueo único, sin anuncios (SPECS.md §23).

---

## 2. Alcance del PMV simplificado

### 2.1 Qué INCLUYE el PMV

| Sistema | Detalle |
|---|---|
| **Personaje robot** | 3 ranuras, cada una con su papel: Brazos = pelear, Piernas = moverse, Core = aguantar y progresar (batería máxima y consumo pasivo, huecos de los recuerdos; BALANCE.md §4.2). Cada pieza altera batería + rendimiento. Degradación hasta rotura. Las piezas se equipan, quitan y cambian a mano, también el Core. |
| **Batería** | Recurso principal. Llega a 0 = muerte. Se consume en todas partes, también dentro de la base. Se recarga al 100% al interactuar con una Estación de carga (instantáneo) o +20 puntos con baterías portátiles. Consumo pasivo: 0.1/s, movimiento: +0.05/s, correr: +0.15/s. |
| **Movimiento** | Viaje entre zonas = instantáneo con animación, y se inicia en un punto de salida físico de la zona o de la base (§10). Dentro de zona = joystick virtual: empujado hasta el 80 % de su radio anda, más allá corre (umbral ajustable en opciones). En PC: WASD y Shift para correr. Sin piernas no se puede correr. Velocidades en BALANCE.md §4.2. |
| **Zona de farmeo** | **1 zona** (verde). Recolecta: chatarra, cables, hierro. Spawns de zombies y robots. |
| **Zombies (2 tipos)** | Lento, Rápido. No sueltan piezas. |
| **Robots hostiles (1 tipo)** | Básico (daño físico). Suelta piezas al morir. |
| **Sistema de daño por partes** | Cada golpe recibido (zombies y robots) degrada -5 la primera pieza equipada intacta, en orden: Brazos (al romperse vuelves a pelear con un brazo, más débil) → Piernas (movimiento muy lento) → Core (sin Core el robot drena batería: consumo pasivo doble, y los recuerdos se apagan sin perderse). Brazos y piernas protegen al Core; como el Core se conserva al morir con su desgaste, repararlo es mantenimiento entre muertes. Ver BALANCE.md §4.1-§4.2. |
| **Mecánica de muerte** | Al morir (batería = 0): pierdes TODO excepto el Core. Reapareces en la base. Ventana temporal para volver a la zona y recuperar piezas. |
| **Base** | Safe zone, sin muros ni ataques dentro. **Colocación libre en cuadrícula** dentro de los límites de la escena de la base: el jugador elige dónde va cada estructura que construye (estaciones, generador, cofres) y puede moverla después (decisión nov 2026; base en cualquier sitio del mundo en v1.1, SPECS.md §32). Contiene: |
| — Banco de reparaciones | Incluido desde el inicio (lo único que trae la base). Reparar o crear piezas básicas; construir estaciones de carga, generador eólico y cofres. |
| — Generador eólico | Uno por base (decisión nov 2026, spec 012). Aumenta capacidad de batería (+20 máx). **Genera baterías portátiles con el tiempo** (1 batería cada 4h, máx 3 almacenadas). En v1.1 se añadirán bancos avanzados que requieren baterías portátiles (horno, ensamblador, reciclador). Ver SPECS.md §3. |
| — Estación de carga | **Crafteable** (receta barata, BALANCE.md §5.3), todas las que quieras, solo dentro de la base. La base empieza sin ninguna. Al interactuar: batería al 100% (instantáneo) + guardado. Al entrar en la base hay autoguardado, pero no recarga (decisión nov 2026: tensión desde el minuto 0). |
| — Cofres | 5 slots inventario personaje. Hasta 5 cofres, 4 slots cada uno. |
| **XP / Progresión** | El personaje gana XP al matar enemigos, craftear y reparar piezas y coger loot (cada pila del botín de una caja o del drop de un enemigo). 10 niveles de chasis: el inventario crece poco (de 5 a 8 slots), y cada nivel enseña un recuerdo (mejora pasiva) o abre un hueco del Core para instalarlo (ver §6). |
| **Piezas intercambiables** | **3 piezas básicas** (brazos, piernas, core). Cada una con ventaja/desventaja clara. |
| **Persistencia** | Guardado local en dispositivo (JSON/encriptado), separado en **Perfil** (global) y **Mundo** (por partida; en el PMV solo hay uno). Ver §4.5. |
| **Controles táctiles** | Joystick virtual flotante (aparece donde tocas en la mitad izquierda de la pantalla), Botón atacar grande (derecha), Minimapa (arriba derecha), HUD batería + estado piezas (arriba izquierda), Botón consumibles (junto a atacar), Botón interactuar (bancos/objetos), Botón almacenamiento (abajo). |
| **Guía básica** | 5 pasos iniciales (muévete, abre caja, ataca, vuelve a base, craftea tu primera estación de carga). |

### 2.2 Piezas básicas del PMV

| Pieza | Ranura | Ventaja | Desventaja |
|---|---|---|---|
| Brazos básicos | Brazo | Daño 10, velocidad 1.0 golpe/s | Sin habilidades especiales |
| Piernas básicas | Piernas | Velocidad 3.0 m/s andando, 4.8 m/s corriendo | Sin habilidades especiales |
| Core básico | Core | Batería máxima 100. Sostiene los 3 huecos de recuerdos (§6.3) | Sin habilidades especiales |

**Nota**: piezas avanzadas (minería, cuchillas, orugas, propulsores, overclockeado) en v1.1.

### 2.3 Qué NO incluye el PMV

- Más de 1 zona de farmeo (solo zona verde)
- Más de 2 tipos de zombies (solo lento y rápido)
- Más de 1 tipo de robot hostil (solo básico)
- Más de 3 piezas básicas (brazos, piernas, core básicos)
- Armas y banco de armas (v1.1). En el PMV el daño lo dan los brazos equipados.
- Habilidades activas (Overclock, Impulso, Pulso EMP): v1.1, las dan las piezas avanzadas (SPECS.md §6). Los recuerdos (mejoras pasivas) sí están en el PMV, fijos por nivel (§6.3); el sorteo aleatorio o condicional llega en v1.1
- Mundos por semilla con varias zonas y creación de partidas (v1.1, SPECS.md §26). En el PMV hay un solo mundo y una sola zona, aunque el código ya usa los ganchos de §4.5. La lista de mundos (jugar, crear, borrar) sí entra con los menús, con el máximo de la demo: un mundo (decisión 29 nov 2026, spec 020)
- Modo Hardcore, salón de la fama y Respaldo de consciencia (v1.1, SPECS.md §27)
- Gasolina y vehículos (v1.2, SPECS.md §19 y §7). Viajes ilimitados en el PMV
- Facciones con contenido propio: humanos, colmena inteligente, IA telepática (v1.2, SPECS.md §28). En el PMV la facción solo existe como dato
- Crafteo "uno mismo" y por nanobots, árbol de crafteo ampliado (v1.2+, SPECS.md §29)
- Multijugador / servidores (cooperativo en red local en v2.0)
- Muros o defensa de base (muros crafteables en v1.1, SPECS.md §32)
- Sigilo/agacharse y salto (v1.1, SPECS.md §30-31). En la demo no hay botón de agacharse
- Base en cualquier sitio del mundo (v1.1, SPECS.md §32). En el PMV la base es una escena fija con colocación libre dentro de sus límites
- Eventos temporales
- Compras de cualquier tipo: el PMV se publica como **demo gratis sin compras**. El desbloqueo de pago llega en v1.1 (SPECS.md §23)
- Cloud save
- Leaderboards
- Tienda in-game
- Tutorial complejo (solo guía básica)

### 2.4 Mecánica de muerte y recuperación

**Al morir (batería = 0, en la zona de farmeo o dentro de la base)**:

1. **Pierdes**: todas las piezas equipadas (brazos, piernas) y los materiales del inventario. La XP no se pierde.
2. **Conservas**: el Core (siempre), progresión de base, cofres almacenados.
3. **Reaparición**: en la base, con la batería al 100% y animación de "Transferencia de Consciencia".
4. **Ventana de recuperación**: tus piezas quedan dropeadas en la zona donde moriste (si fue en la base, en la base). Tienes tiempo limitado para volver y recuperarlas: los items caducan por tiempo de juego, que sigue contando con la app cerrada (§10).
5. **Safety net**: si no tienes NADA (sin piezas, sin materiales), conservas el Core, peleas con un brazo y andas con una pierna, y las cajas de la zona verde garantizan chatarra (BALANCE.md §2.1) para reconstruirte. Volver sin piernas es lento a propósito: o guardas repuestos en la base o te arriesgas a perder el equipo (decisión nov 2026, spec 015).

**Diseño intencional**: la muerte duele pero no es permanente. El jugador siempre puede recuperarse.

**Modo de juego**: todo lo anterior es el modo **Normal**, el principal. En v1.1 llega el modo **Hardcore**, opcional y solo individual: si mueres, pierdes el mundo, salvo que tengas un Respaldo de consciencia (SPECS.md §27). Por eso, desde el PMV, la reacción a la muerte la decide el ruleset del mundo (§4.5), aunque solo exista `NORMAL`.

### 2.5 Decisión tomada: 3D isométrico estilo LDOE

**Decisión**: Godot 4.7 3D con perspectiva isométrica, estilo low poly cartoon gritty.

**Justificación**:
- Referencia visual: Last Day on Earth (3D low poly isométrico).
- Perfil: programador con experiencia, publicación propia, hobby hasta validar futuro.
- Presupuesto PMV: €0 (solo assets gratuitos).
- Viabilidad: Godot 4.7 3D funciona para low poly en móvil. Gama media/alta sin problemas. Gama baja requiere optimización.

**Assets gratuitos para 3D low poly**:
- **Kenney.nl** — Packs 3D low poly gratuitos (CC0): robots, vehículos, edificios, naturaleza.
- **itch.io** — Sección "3D" con filtros "free" y "low poly".
- **Sketchfab** — Modelos CC Attribution. Buscar "low poly robot", "low poly zombie".
- **OpenGameArt.org** — Modelos 3D gratuitos (ver licencias).
- **Quaternius** — Packs low poly gratuitos (animales, naturaleza, edificios).

**Limitaciones Godot 3D móvil**:
- Renderer Compatibility (OpenGL ES 3.0) para máxima compatibilidad.
- Evitar post-procesado pesado (glow, DOF) en gama baja.
- Limitar polígonos en pantalla: ~50K-100K triángulos máximo.
- Usar LOD (Level of Detail) para objetos lejanos.
- Texturas comprimidas (ETC2 para Android, PVRTC para iOS).

---

## 3. Viabilidad técnica

### 3.1 Motor: Godot 4.7+

| Aspecto | Evaluación |
|---|---|
| **3D en móvil** | Godot 4.7 3D funciona para low poly en gama media/alta. Usar renderer **Compatibility** (OpenGL ES 3.0) para máxima compatibilidad. Evitar post-procesado pesado en gama baja. |
| **GDScript** | Suficiente para el PMV. No necesitas C#/GDExtension. Si el juego escala, migrar sistemas críticos a GDExtension (C++). |
| **Export Android** | Necesitas: JDK 17+, Android SDK, keystore de firma. Google Play exige AAB (no APK). Cuenta developer: $25 (una vez). Nuevo requisito: 12 testers durante 14 días antes de publicar en producción. |
| **Export iOS** | **Requiere Mac con Xcode** para compilar y firmar. No hay workaround. Apple Developer Program: $99/año. Prepararse para al menos 1 rechazo en el primer envío. |
| **Guardado local** | `FileAccess` de Godot con JSON. Cifrado AES-256 con el cifrado de archivos de `FileAccess` para evitar trampas simples; la clave va en el cliente y es ofuscación, no un secreto (decisión nov 2026, spec 010). |
| **Tamaño APK esperado** | 100-250 MB (3D low poly, modelos, texturas). Aceptable para el mercado. |

### 3.2 Rendimiento esperado (3D low poly)

- **Objetivo**: 30-60 FPS en gama media (Samsung A-series, Xiaomi Redmi). 60 FPS en gama alta.
- **Polígonos en pantalla**: máximo ~50K-100K triángulos (low poly permite esto).
- **Enemigos simultáneos**: máximo ~20-30 en pantalla (usar LOD y frustum culling).
- **Object Pooling**: obligatorio para balas, proyectiles, partículas, enemigos.
- **GridMap**: para el mapa de farmeo (equivalente 3D de TileMap). Usar meshes simples.
- **Texturas**: atlas para reducir draw calls. Compresión ETC2 (Android) / PVRTC (iOS).
- **Luces**: máximo 2-3 luces dinámicas en pantalla. Usar lightmaps para estáticas.
- **Sombras**: solo 1 luz direccional con sombras. Desactivar en gama baja.

### 3.3 Riesgos técnicos

| Riesgo | Probabilidad | Impacto | Mitigación |
|---|---|---|---|
| Rendimiento pobre en gama baja Android | Media | Alto | Usar renderer Compatibility, limitar sprites on-screen, testear en 3-4 dispositivos reales. |
| Bugs de export iOS por falta de Mac | Alta | Alto | Usar Mac en la nube (MacStadium ~$50/mes) o CI con runners macOS (GitHub Actions). |
| Savegame corrupto | Baja | Alto | Sistema de autosave + backup del slot anterior. |

---

## 4. Arquitectura de código

### 4.1 Principios

- **Clean Code**: nombres descriptivos, funciones cortas (<20 líneas), una responsabilidad por clase/nodo.
- **Escalable**: sistemas modulares que se puedan extender sin romper lo existente.
- **Reutilización**: señales, recursos custom (`.tres`), scenes instanciables.
- **Testeable**: lógica de negocio separada de la presentación (patrón MVC-lite).

### 4.2 Estructura de proyecto propuesta

```
res://
├── scenes/
│   ├── base/              # Escena de la base (bancos, cofres, estación de carga)
│   ├── farm_zone/         # Zona de farmeo (GridMap 3D, spawns, recolección)
│   ├── ui/                # HUD, menús, inventario (2D overlay sobre 3D)
│   └── entities/          # Robot jugador, zombies, robots hostiles (modelos 3D)
├── scripts/
│   ├── autoload/          # Singletons: GameManager, SaveManager, AudioManager
│   ├── components/        # Componentes reutilizables: HealthComponent, BatteryComponent, InventoryComponent, EquipmentComponent, StatsComponent
│   ├── data/              # Recursos: PieceData, EnemyData, MaterialData, RecipeData, RulesetData, ChassisLevelData (.tres)
│   ├── systems/           # Lógica pura: CraftingSystem, CombatSystem, DegradationSystem
│   └── util/              # Helpers: MathUtils, EncryptionHelper
├── assets/
│   ├── models/            # Modelos 3D: robots, zombies, items, edificios (FBX/glTF)
│   ├── textures/          # Texturas y materiales
│   ├── animations/        # Animaciones 3D (AnimationPlayer)
│   ├── audio/             # SFX y música
│   └── fonts/
├── resources/             # Definiciones de datos (.tres): piezas, enemigos, materiales
└── project.godot
```

### 4.3 Patrones clave

| Patrón | Uso |
|---|---|
| **Autoload (Singleton)** | GameManager (estado global de la partida, no del jugador), SaveManager (persistencia) |
| **Componentes** | BatteryComponent, InventoryComponent, EquipmentComponent (ranuras y desgaste de las piezas), StatsComponent (stats finales) — attachables a cualquier entidad. El estado de cada jugador (batería, inventario) vive en sus componentes, no en autoloads (§4.5) |
| **Recursos custom** | `PieceData extends Resource` — definir piezas en el editor, sin hardcodear |
| **Señales** | Comunicación entre sistemas sin acoplamiento directo |
| **Object Pool** | Enemigos, proyectiles, partículas de recolección |
| **State Machine** | IA de zombies/robots (Idle, Patrol, Chase, Attack, Flee) |
| **Strategy** | Cada pieza define su comportamiento (Strategy pattern) para alterar stats del robot |

### 4.4 Convenciones

- GDScript con tipado estático (`var battery: float`, `func take_damage(amount: int) -> void`).
- Nombres en inglés para código.
- **i18n obligatorio**: todos los textos del juego en archivos de traducción (ES + EN). No hardcodear strings visibles.
- Escenas: 1 escena = 1 responsabilidad.
- No usar `get_node()` con rutas hardcodeadas; usar `%UniqueNode` o referencias exportadas.
- Señales para todo lo transversal; nunca llamadas directas entre sistemas no relacionados.

### 4.5 Ganchos de arquitectura para el futuro (decisión nov 2026)

Decisiones que cuestan poco en el PMV y semanas si se retrofitan después. Cubren el mundo por semilla, el Hardcore, el cooperativo, el crafteo por niveles y el modelo de pago (SPECS.md §23, §26-29). Se reparten entre tareas existentes de ACTION_PLAN.md (estimación total: ~2-4 días).

| # | Gancho | Por qué | Tarea |
|---|---|---|---|
| 1 | **Dos niveles de guardado**: *Perfil* (UUID anónimo del jugador, derechos de compra, salón de la fama, cosméticos y planos desbloqueados; sobrevive a los mundos) y *Mundo* (un archivo por partida: semilla, ruleset, versión de esquema, jugador, base, cambios por zona) | Hardcore, salón de la fama y compras necesitan algo que sobreviva a un mundo | 2.3 |
| 2 | **Identidad de zona**: todo se guarda como `(zone_id, posición local)`, con zonas alineadas a una cuadrícula | Varias zonas por mundo y, en el futuro, carga de zonas vecinas | 1.1, 1.5, 2.3 |
| 3 | **Aleatoriedad con semilla**: la generación (colocación de cajas, spawns) usa `RandomNumberGenerator` con semilla derivada de `semilla del mundo + zone_id`, nunca `randf()` global | Mundo reproducible desde la semilla; imposible de arreglar después sin romper partidas | 1.1, 1.3 |
| 4 | **Ruleset como dato** (`RulesetData`): la reacción a la muerte la decide el ruleset del mundo. En el PMV solo existe `NORMAL` | Hardcore sin reescribir la mecánica de muerte | 1.5 |
| 5 | **Receta como dato** (`RecipeData` con `station`, `tier`, `requires`) | El árbol de crafteo se rellena con datos | 2.4 |
| 6 | **Facción como dato**: campo `faction` en `EnemyData`; tabla de relaciones en el mundo | Facciones de v1.2 sin tocar enemigos existentes | 1.3 |
| 7 | **Estado por jugador en componentes**: batería en `BatteryComponent` e inventario en `InventoryComponent`, ambos en la entidad del jugador; ningún autoload guarda estado de un jugador | Cooperativo en red local (v2.0) sin reescribir | 0.4, 1.2 |
| 8 | **Tienda detrás de una clase base** (`IStore` + `LocalStore` que siempre devuelve "demo") y derechos (`entitlements`) en el Perfil | Desbloqueo de pago en v1.1 sin tocar el juego | 2.3 |

`VehicleData` (propulsión `ELECTRIC` o `FUEL`) no se crea en el PMV: llega con los vehículos en v1.2.

---

## 5. Estimación de tiempos

### 5.1 Perfil asumido

Desarrollador solo, tiempo completo (40h/semana), con experiencia previa en Godot o motores similares.

### 5.2 Fases y duración (PMV simplificado)

| Fase | Semanas | Entregable |
|---|---|---|
| **F0 — Prototipo jugable** | 2 | Robot 3D se mueve, cámara isométrica, batería funciona, 1 zombie, 1 zona vacía. Validar feel 3D. |
| **F1 — Core loop** | 3 | Farmeo completo: recolectar materiales, combatir, morir, volver a base. 2 tipos zombie + 1 robot. Sistema de daño por partes. |
| **F2 — Base y crafteo** | 3 | 2 bancos funcionales (reparaciones + generador). Reparar/crear piezas básicas. Cofres (máx 5). Estaciones de carga crafteables. |
| **F3 — Piezas y personalización** | 2 | 3 piezas básicas con stats. Degradación. Equipar/desequipar. |
| **F4 — UI/UX y pulido** | 3 | HUD completo, inventario, menús, feedback visual/sonoro, animaciones 3D. |
| **F5 — QA y balance** | 2 | Playtesting, ajuste de dificultad, fix de bugs, optimización 3D móvil. |
| **F6 — Export y publicación** | 2 | Build Android (Play Store). Testing en dispositivos reales. |
| **TOTAL** | **~17 semanas (4 meses)** | |

**Nota**: PMV simplificado vs original: 17 semanas vs 25 semanas. Ahorro: 8 semanas.

**Nota (nov 2026)**: los ganchos de §4.5, la tarea de subida de nivel (ACTION_PLAN Tarea 2.7) y el spike de navmesh (Tarea 0.5) suman ~34h (de 392h a 426h). La colocación libre en la base (Tarea 2.8) añade ~20h más: 446h. Los recuerdos y huecos del Core (Tarea 3.4) añaden ~20h más: 466h. Caben en las 17 semanas, que ya tenían margen sobre las horas estimadas (estimación).

### 5.3 Factores de riesgo en el timeline

- Sin experiencia previa en Godot: +3-4 semanas de curva de aprendizaje.
- Sin assets propios (compra de packs): +1 semana de integración y adaptación visual.
- iOS sin Mac disponible: +2-3 semanas de configuración de CI o Mac cloud.
- Scope creep (añadir "solo una cosita más"): +20-40% del tiempo total. **Riesgo real y frecuente.**

---

## 6. Progresión (XP / Inventario / Recuerdos)

> **Decisión nov 2026**: el PMV llega al **nivel 10**. Las ranuras de inventario dejan de ser la recompensa principal: cada nivel enseña un **recuerdo** o abre un **hueco del Core**. El inventario crece poco (de 5 a 8), para que ayude sin que quepa todo: hay que elegir qué loot vuelve a la base y cuántas piezas de repuesto se llevan. Razonamiento en `docs/ideas/progresion-habilidades.md`.

### 6.1 Niveles de chasis

Umbrales de XP acumulada, ranuras y recompensas en BALANCE.md §6.1.

| Nivel | Ranuras de inventario | Recompensa |
|---|---|---|
| **1** | 5 | Recuerdo: Célula eficiente |
| **2** | 5 | 1er hueco del Core |
| **3** | 5 | Recuerdo: Servos ágiles |
| **4** | 5 | Recuerdo: Puño reforzado |
| **5** | 6 | Recuerdo: Golpe económico |
| **6** | 7 | 2º hueco del Core |
| **7** | 8 | Recuerdo: Batería ampliada |
| **8** | 8 | Recuerdo: Zancada eficiente |
| **9** | 8 | Recuerdo: Chasis reforzado |
| **10** | 8 | 3er hueco del Core |

Regla de slots: +1 en los niveles 5, 6 y 7.

### 6.2 Fuentes de XP (núcleos de datos)

Matar enemigos, craftear una pieza, reparar una pieza y coger loot: una XP por cada pila del botín de una caja o del drop de un enemigo, la primera vez que se coge (lo que dejas tú y vuelves a coger, y tus propios objetos caídos, no dan XP). Valores en BALANCE.md §6.2.

La XP se otorga directamente; los "núcleos de datos" no son un item (ver BALANCE.md §2).

La subida de nivel (umbral de XP → nuevo nivel → más slots de inventario) la implementa ACTION_PLAN.md Tarea 2.7, con los umbrales y slots en un `.tres` según BALANCE.md §6. Los recuerdos, los huecos y las fuentes nuevas de XP los implementa la Tarea 3.4.

### 6.3 Recuerdos y huecos del Core

Los recuerdos son fragmentos de memoria del humano cuya consciencia lleva el robot (SPECS.md §21). Cada uno es una mejora pasiva; valores en BALANCE.md §6.3.

- **Contrapartida**: como las piezas (§2.2), un recuerdo puede tener ventaja y desventaja (Puño reforzado: más daño, pero cada golpe cuesta más batería; Servos ágiles: más velocidad, pero más consumo al moverse). Así los 3 huecos marcan un estilo de juego y no se eligen siempre los mismos.

- **Fijos en el PMV**: cada nivel enseña siempre el mismo recuerdo, para probar la dinámica. En v1.1 el sistema pasa a aleatorio o condicional (SPECS.md §6.3).
- **Permanentes**: un recuerdo aprendido no se pierde, tampoco al morir, como la XP. Se guardan por id, no por nivel, para que el cambio de v1.1 no rompa las partidas.
- **Huecos**: los abren los niveles 2, 6 y 10, y los sostiene el Core. El Core básico admite los 3. Solo funcionan los recuerdos instalados en un hueco.
- **Instalar y cambiar**: en el banco de la base, nunca en la zona.
- **Core roto**: los recuerdos instalados se desactivan hasta equipar otro Core; no se pierden.
- El nivel 1 enseña un recuerdo y el nivel 2 abre el hueco para instalarlo, así el sistema se aprende con la primera subida.

> **Nota**: las habilidades activas de v1.1 (vienen de las piezas) y el sorteo de recuerdos están en SPECS.md §6.

---

## 7. Costes

### 7.1 Costes directos PMV (objetivo: €0)

| Concepto | Coste | Notas |
|---|---|---|
| Godot Engine | €0 | Open source, sin royalties. |
| Assets 3D (modelos, texturas) | €0 | Packs gratuitos: Kenney.nl, itch.io (free), Sketchfab (CC), Quaternius. |
| Audio (SFX, música) | €0 | Packs gratuitos: freesound.org (CC0), OpenGameArt, itch.io audio. |
| Dispositivos de test | €0 | Asumiendo que tienes Android para testear. iOS opcional en PMV. |
| **TOTAL PMV** | **€0** | Solo inversión de tiempo. |

### 7.2 Costes de publicación (cuando decidas publicar)

| Concepto | Coste | Notas |
|---|---|---|
| Google Play Developer | $25 | Una vez. |
| Apple Developer Program | $99/año | Recurrente. Si no hay Mac, MacStadium ~$50/mes. |
| Dominio web (landing) | €10-15/año | Opcional. |
| **TOTAL publicación** | **$25-124** | Solo si decides publicar. |

### 7.3 Coste real contando tu tiempo

Si valoras tu tiempo como freelance GDScript dev ($30-80/h, referencia mercado 2026):

| Escenario | Horas | Coste tiempo | + Gastos directos | **Total** |
|---|---|---|---|---|
| Optimista (con experiencia) | 680h (17 sem × 40h) | $20,400 - $54,400 | €0 | **$20,400 - $54,400** |
| Realista (curva aprendizaje) | 850h (21 sem × 40h) | $25,500 - $68,000 | €0 | **$25,500 - $68,000** |

---

## 8. Pros y contras

### Pros

| # | Ventaja |
|---|---|
| 1 | **Godot es gratuito y sin royalties** — no hay coste de motor. |
| 2 | **3D low poly es viable en Godot 4.7** — rendimiento aceptable en gama media/alta. Assets gratuitos disponibles. |
| 3 | **Mecánica de batería + piezas = loop adictivo** — el dilema "¿arriesgo batería por esta pieza?" genera tensión y rejugabilidad. |
| 4 | **Personalización no lineal** — cada pieza cambia el estilo de juego. |
| 5 | **Local-first reduce costes infraestructura** — sin servidores, sin backend, sin BD. |
| 6 | **Nicho poco explorado** — robots personalizables + supervivencia 3D no tiene un referente dominante en móvil. |
| 7 | **Escalable por diseño** — la arquitectura por componentes permite añadir piezas, zonas, enemigos sin reescribir. |
| 8 | **PMV simplificado = publicar rápido** — 4 meses vs 6 meses. Validas antes. |

### Contras

| # | Desventaja |
|---|---|
| 1 | **Godot 3D en móvil tiene limitaciones** — rendimiento en gama baja requiere optimización. |
| 2 | **iOS requiere Mac** — si no tienes uno, es un coste y fricción adicionales. |
| 3 | **Mercado móvil saturado** — sin marketing, nadie encontrará el juego. |
| 4 | **Solo 20% de juegos indie recuperan inversión el primer año** — estadística dura. |
| 5 | **Sin multijugador en PMV** — limita retención a largo plazo. |
| 6 | **Comisión de tiendas** — ~10-15% para desarrolladores pequeños (datos de nov 2026, ver SPECS.md §23.2; antes se asumía 30%). Con un desbloqueo único y pocas conversiones (0,5-4% orientativo), necesitas mucho volumen. |

---

## 9. Roadmap post-PMV

> **Ver SPECS.md** para especificaciones completas de features futuras.

> **Reorganizado en nov 2026.** Esta tabla es la fuente de verdad del roadmap; SPECS.md §25 la resume.

| Fase | Contenido |
|---|---|
| **PMV (v1.0)** | Alcance de §2.1 + ganchos de §4.5. Se publica como **demo gratis sin compras**. |
| **v1.1 — Mundos y versión completa** | Mundos por semilla y creación de partidas (SPECS §26), 2ª zona (roja) como tipo de zona, modo Hardcore + salón de la fama + Respaldo de consciencia (SPECS §27), **desbloqueo de pago** (SPECS §23), cosméticos básicos como recompensa del salón de la fama. Contenido ya previsto: 2 zombies nuevos (eléctrico, ácido), 1 robot eléctrico, 5 piezas avanzadas (SPECS §15), bancos avanzados (SPECS §3), banco de armas, habilidades activas de las piezas (overclock, impulso, pulso EMP), recuerdos aleatorios o condicionales (SPECS §6), tutorial completo, cofres expandidos (20), sigilo y agachado (SPECS §30), salto (SPECS §31), base libre en el mundo con muros, banco de reparaciones crafteable a mano y punto de aparición en tu estación de carga (SPECS §29, §32). |
| **v1.2 — Movilidad y facciones** | Gasolina crafteable (SPECS §19), vehículos eléctricos y de gasolina para viajar por el mapa global (SPECS §7), crafteo "uno mismo" y árbol ampliado (SPECS §29), facciones: humanos hostiles/amistosos, colmena inteligente, IA telepática (SPECS §28). |
| **v1.3** | Eventos temporales, misiones diarias, sistema de invitaciones (refer rewards), Google Play Games (logros, leaderboards de la tienda), tienda de cosméticos. |
| **v1.5** | Co-op asíncrono (ONLINE Fase 1: leaderboards globales, fantasmas, mercado, clanes, semillas compartidas), página web (política, FAQ), analíticas (ver TOOLING.md). Suscripción online si hay coste de servidor. |
| **v2.0** | Cooperativo en red local 4-6 jugadores, sin servidor y gratis tras el desbloqueo (ONLINE Fase 2). Co-op por internet y raids de jefe solo si escala. Cloud save, companion robot. |
| **v2.5** | Vehículos conducibles en 3D, nanorobots, cabeza mejorable, historia con IA. |
| **v3.0** | PvP masivo (ONLINE Fase 3, solo si factura). |

**Por qué este reparto**: v1.1 es la primera versión de pago y necesita contenido que justifique el precio (mundos, Hardcore, segunda zona). Gasolina, vehículos y facciones van juntos en v1.2 porque dependen del mapa global y del árbol de crafteo. **Riesgo**: v1.1 sigue siendo pesada; si se alarga, mover banco de armas, overclock y tutorial completo a v1.2 (el paso 5-6 del tutorial depende del banco de armas).

---

## 10. Decisiones pendientes

### Críticas (antes de programar)

- [x] **2D cenital vs 3D isométrico** — ✅ Decidido: 3D isométrico estilo LDOE.
- [x] **Arte propio o packs de assets** — ✅ Decidido: packs gratuitos (Kenney, itch.io, Sketchfab). €0.
- [x] **Balance numérico (spreadsheet)** — ✅ Creado: BALANCE.md con valores iniciales.
- [x] **Nombre del juego** — ✅ Decidido (nov 2026): **CyberScrap**, sustituye a Scrap Circuit. Paquete Android: `com.davidanaya.cyberscrap` (permanente una vez subido a Play Console).
- [ ] **Disponibilidad de "CyberScrap"** — Hay al menos dos proyectos pequeños con ese nombre en itch.io (uno en desarrollo con Unity y uno de una game jam). Comprobar en Play Store y en un registro de marcas (p. ej. TMview) antes de publicar.

### Importantes (antes de publicar)

- [x] **Android primero o ambas plataformas** — ✅ Decidido (nov 2026): Android primero; es el único producto del PMV (specs/decisions/0001).
- [x] **Mac para iOS** — ✅ Decidido (nov 2026): sin iOS en el PMV. Se decide cuando haya ingresos.
- [x] **Audio** — ✅ Decidido (nov 2026): packs gratuitos CC0 (freesound, OpenGameArt, itch.io), como en §11. Imprescindible: SFX combate, música zonas, UI feedback. Precisado (2 dic 2026, spec 023): **solo CC0** en el PMV, aunque OpenGameArt e itch.io publiquen también CC-BY; así no hace falta pantalla de créditos. Cada archivo anota fuente, autor y licencia en el repositorio. Si un sonido imprescindible solo existe en CC-BY, se decide entonces (con una pantalla de créditos en su propia spec).
- [ ] **Identidad visual final** — Moodboard con 3-5 referencias visuales concretas.

### Post-PMV

> **Ver SPECS.md** para especificaciones completas de features futuras.

- [x] **Modelo de negocio** — ✅ Decidido (nov 2026): demo gratis + desbloqueo único en v1.1, cosméticos opcionales, suscripción online solo si hay coste de servidor, sin anuncios (SPECS.md §23).
- [x] **Mundo** — ✅ Decidido: mapa de zonas generado por semilla, no mundo continuo (SPECS.md §26).
- [x] **Modos** — ✅ Decidido: Normal principal; Hardcore opcional, solo individual y sin online (SPECS.md §27).
- [x] **Gasolina** — ✅ Decidido: complemento de movilidad, solo crafteable, no se vende en el lanzamiento (SPECS.md §19).
- [x] **Vehículos** — ✅ Decidido: eléctricos y de gasolina; primero aceleran el viaje por el mapa global, en 3D en el futuro (SPECS.md §7).
- [x] **Multijugador local** — ✅ Decidido: cooperativo en red local 4-6, gratis tras el desbloqueo; el online por internet se cobra si cuesta (ONLINE.md Fase 2).
- [x] **Cuenta** — ✅ Decidido: UUID anónimo hasta que haya online.
- [x] **Multijugador / servidores por internet** — ✅ Decidido: solo si el juego escala (ONLINE.md Fase 2B y 3).
- [x] **Legal / privacidad** — ✅ Decidido: generador gratuito de política de privacidad antes de publicar; asesor legal si hay ingresos significativos (TOOLING.md §9). GDPR y COPPA se revisan con esa política.
- [x] **Google Play Games** — ✅ Decidido: v1.3 (TOOLING.md §5).
- [x] **Analíticas** — ✅ Decidido: Firebase Analytics + Crashlytics en v1.5 (TOOLING.md §1-2).

### Preguntas abiertas (nov 2026)

Anotadas para no implementar nada sobre una suposición. Preguntar antes de implementar lo que dependa de ellas.

Ninguna bloquea el PMV (la subida de nivel quedó resuelta con ACTION_PLAN Tarea 2.7).
- [x] **XP de §6.1**: ✅ Decidido (nov 2026): XP **acumulada** (50, 150, 300, 500 en total), no XP adicional por nivel. Ampliado al nivel 10 con 750, 1000, 1300, 1650 y 2000 (ver "Progresión y recuerdos").

**Progresión y recuerdos** (decididas el 23 nov 2026, salvo la última; razonamiento en `docs/ideas/progresion-habilidades.md`)
- [x] **Niveles del PMV**: ✅ hasta el **10** (antes 5).
- [x] **Máximo de pila de los materiales**: ✅ chatarra 20, cables 10, hierro 10 (antes 99 / 50 / 50); baterías portátiles sin cambio (5). Llevar 99 de chatarra era exagerado para el PMV: con estos valores los materiales de una visita ocupan 4-5 slots y el inventario obliga a elegir (BALANCE.md §2). Toda receta cabe en un stack. Valores iniciales, a revisar en la prueba en el juego.
- [x] **Recompensa del nivel**: ✅ 7 niveles enseñan un recuerdo y 3 (2, 6 y 10) abren un hueco del Core (§6.3). Las ranuras no motivaban: con los ítems del PMV, 7 ya bastaban para llevar uno de cada.
- [x] **Ranuras de inventario**: ✅ de 5 a 8, +1 en los niveles 5, 6 y 7 (sustituye a 5/7/10/15/20). Subir ayuda, pero no cabe todo: hay que elegir qué loot vuelve a la base y cuántas piezas de repuesto se llevan. Con el máximo de pila nuevo, los materiales de una visita ocupan 4-5 slots y compiten con las piezas y las baterías portátiles (BALANCE.md §6.1).
- [x] **Dinámica de los recuerdos**: ✅ **fija** en el PMV (más fácil de probar y equilibrar); en v1.1 pasa a aleatoria con semilla o condicional al estilo de juego (SPECS.md §6.3).
- [x] **Core**: ✅ el básico admite los 3 huecos; si se rompe, los recuerdos se desactivan pero no se pierden.
- [x] **Recuerdos con contrapartida**: ✅ dos de los siete, para que los huecos marquen un estilo de juego: Puño reforzado (+50% daño, +20% batería por golpe) y Servos ágiles (+10% velocidad, +10% consumo al moverse). Los otros cinco no cambian. Valores iniciales, a revisar con `balance-auditor` y en una prueba en el juego (BALANCE.md §6.3).
- [x] **Fuentes de XP nuevas**: ✅ craftear una pieza, reparar una pieza y vaciar un sitio de cajas, además de matar. Objetivo: nivel 10 entre el día 30 y el 45 (BALANCE.md §8.2). **Cambiado (27 nov 2026, spec 017)**: vaciar un sitio de cajas se sustituye por **coger loot**: una XP por cada pila del botín original de una caja o del drop de un enemigo, la primera vez que se coge. Lo que deja el jugador, sus propios objetos caídos y una pila que ya dio XP no dan nada. Descartado: por unidad y por caja.
- [x] **Orden de trabajo**: ✅ spec 014 (amplía la tabla de niveles hasta el 10, ranuras de 5 a 8 y máximo de pila de los materiales) → spec 015 (piezas y estadísticas) → spec 017 (recuerdos y huecos del Core, ACTION_PLAN Tarea 3.4). La 016 sigue siendo el robot hostil (Tarea 3.3).
- [x] **Valores de XP de las fuentes nuevas y curva 6-10**: ✅ valores iniciales decididos (27 nov 2026, spec 017): craftear una pieza 5, reparar una pieza 3, 1 por pila de loot (BALANCE.md §6.2). **Revisados (28 nov 2026, spec 017)** con `balance-auditor` y una prueba en el juego: se quedan como están, con la curva 6-10; las filas de BALANCE.md §8.2 se actualizan con esa estimación. Se vuelven a mirar en el playtesting (ACTION_PLAN Tarea 5.2).

**Estación de carga crafteable** (todas decididas en nov 2026)
- [x] **Morir dentro de la base**: ✅ mismas reglas que en zona (los items caen donde mueres, aquí fáciles de recuperar) y reapareces al 100% (§2.4).
- [x] **Morir como recarga gratis**: ✅ se acepta. Antes de tener la primera estación no tienes nada que perder; es la red de seguridad de §2.4 punto 5.
- [x] **Colocación**: ✅ la elige el jugador, en cuadrícula, dentro de los límites de la base (ACTION_PLAN Tarea 2.8).
- [x] **Base llena**: ✅ si no queda sitio en la cuadrícula, el botón de construir se desactiva con un aviso antes de gastar materiales.
- [x] **Banco de reparaciones**: ✅ fijo e incluido en la demo; no se mueve. En v1.1 se craftea a mano, sin límite de cantidad, para fundar bases donde quieras (SPECS.md §29, §32).
- [x] **Guía básica (Tarea 5.4)**: ✅ se añade el paso "Craftea tu primera estación de carga", tras "Vuelve a la base".
- [x] **Coste**: ✅ 4 chatarra como valor inicial (BALANCE.md §5.3). Tarea de playtesting (5.2): comprobar que la primera estación sale en los primeros minutos.

**Cajas de loot y viaje entre zonas (specs 004, 006, 009, 010)**
- [x] **Reposición de cajas abiertas**: ✅ Decidido (nov 2026): **por visita, nunca por tiempo** (no se usa el reloj real). Cada zona guarda en el mundo un contador de visitas que sube **al salir** de la zona, no al entrar ni al cargar la partida. Las cajas abiertas se guardan mientras dura la visita: cerrar y abrir la app devuelve la misma visita con las mismas cajas abiertas. El contenido de cada caja sale de semilla del mundo + `zone_id` + índice de la caja + número de visita, así que recargar no lo cambia; el número y la posición de las cajas siguen saliendo solo de la semilla y el `zone_id`. Los enemigos reaparecen con el mismo contador (spec 006). **Cambiado (nov 2026, spec 013)**: el número y la posición de las cajas también salen del número de visita, entre 6 sitios con varios marcadores cada uno repartidos por la zona, para que el recorrido cambie en cada visita (BALANCE.md §7.1, §7.2). La regla está en BALANCE.md §7.2 y la aplica el guardado por zona (spec 010). Descartado: temporizador real (se salta cambiando la hora del móvil y no hay servidor que lo impida) y no reponer nunca (con una sola zona el jugador se queda sin materiales).
- [x] **Coste del viaje en el PMV**: ✅ Decidido (nov 2026): se mantiene instantáneo, ilimitado y sin coste (§2.1, BALANCE.md §1.2). No se adelanta el coste de batería de v1.1.
- [x] **Cómo se dispara el viaje**: ✅ Decidido (nov 2026): con un **punto de salida físico** en la zona (y otro en la base), no con un botón disponible en cualquier sitio. Es un `InteractableComponent` con su propio prompt (por ejemplo `PROMPT_TRAVEL`), que lo implementa el spec 009.
- [x] **Morir en la zona y el contador de visitas**: ✅ Decidido (nov 2026): morir **cuenta como salir**, así que sube el contador de visitas de la zona. Al volver a recuperar las piezas (§2.4) las cajas están repuestas y los enemigos han reaparecido: es intencionado, para complicar la recuperación. Los items soltados por la muerte no se reponen ni desaparecen por la visita nueva (BALANCE.md §7.2): solo caducan por tiempo. Los aplican el spec 008 (muerte) y el 010 (guardado).
- [x] **Caducidad de los items soltados al morir**: ✅ Decidido (nov 2026): desaparecen al cumplirse su tiempo límite, y ese tiempo **sigue contando con la app cerrada**. Se mide con `ITimeService` desde la hora de la muerte, guardada en el mundo; al cargar la partida se descartan los que ya caducaron. Es una excepción acotada a "nunca se usa el reloj real" de la reposición: ahí el reloj regalaría materiales, aquí solo quita una ventana, y cambiar la hora del móvil se acepta como en el generador eólico (specs/architecture.md §14). Para que retrasar el reloj no congele la caducidad, un tiempo transcurrido negativo se trata como 0.
- [x] **Duración de la ventana de recuperación**: ✅ Decidido (nov 2026): **5 minutos** como valor inicial (BALANCE.md §7.2), ajustable en playtesting. ACTION_PLAN Tarea 1.5 la deja configurable.
- [x] **Coger el loot de una caja**: ✅ Decidido (nov 2026): **no es automático**. Interactuar con la caja abre una pantalla con su contenido y el inventario del jugador; tocar una pila la coge (lo que quepa) y el botón "Coger todo" coge todo lo que quepa. Al vaciarse la caja, la pantalla se cierra y la caja se desactiva. Desde esa pantalla no se deposita (ver "Tirar items y dejarlos en cajas"). Lo implementa el spec 005. **Cambiado (nov 2026, spec 012)**: la caja abierta es siempre un contenedor y abre la pantalla de transferencia de los cofres (con "Coger todo"); ya no se desactiva al vaciarse.
- [x] **Loot que no cabe en el inventario**: ✅ Decidido (nov 2026): se queda en la caja durante la visita y se recoge al volver a interactuar, sin nueva tirada; se pierde al empezar la visita siguiente (BALANCE.md §7.2). Lo implementa el spec 005.
- [x] **Tirar items y dejarlos en cajas**: ✅ Decidido (nov 2026): un item del inventario se puede **tirar** al suelo, donde caduca con la misma regla que lo soltado al morir (5 minutos, también con la app cerrada), o **dejar en una caja ya vaciada**, que funciona como contenedor con la capacidad de un cofre; lo depositado se pierde al empezar la visita siguiente (BALANCE.md §7.2). Tirar lo implementa el spec 008 (reutiliza el objeto caído y su caducidad); dejar en cajas, el de cofres (ACTION_PLAN Tarea 2.6), que comparte la UI de transferencia. **Cambiado (nov 2026, spec 012)**: no hace falta vaciarla; desde que se abre, la caja es un contenedor donde se coge lo que se quiera y se deja lo que no.

**Combate (spec 007)**
- [x] **Nunca sin ataque**: ✅ Decidido (nov 2026): sin Brazos básicos el robot pelea con **un brazo**, su estado base (como "una pierna" en las piernas): no es un item, no se degrada ni se pierde al morir. Daño 5, 1.0 golpe/s, 1 de batería por golpe (BALANCE.md §4.2). Se empieza con él y se vuelve a él al romper o perder los Brazos básicos: es la red de seguridad del combate. Descartado: "sin brazos no puede atacar", que dejaba indefenso a un jugador nuevo o recién muerto.
- [x] **Auto-apuntado**: ✅ Decidido (nov 2026): no existe en el PMV. El robot golpea hacia donde mira y apuntar es cosa del jugador; se quita esa facilidad a propósito. Puede moverse y girar mientras golpea.
- [x] **Coste del golpe**: ✅ Decidido (nov 2026): 1 punto de batería por golpe **lanzado**, también si falla, y aunque vacíe la batería (BALANCE.md §1.1). Mantener el botón golpea a la velocidad de los brazos.
- [x] **Material de los zombies**: ✅ Decidido (nov 2026): cae al suelo como objeto caído con la muerte del jugador (ACTION_PLAN Tarea 1.5, spec 008), no directo al inventario.
- [x] **SFX de combate**: ✅ Decidido (nov 2026): pasan a la Tarea 4.3 con `AudioManager`; la 007 solo trae feedback visual (BALANCE.md §11, "Combate").

**Muerte y objetos caídos (spec 008)**
- [x] **Reaparecer antes de tener base**: ✅ Decidido (nov 2026): hasta que la spec 009 traiga la base y el viaje, el robot reaparece en el punto de aparición de la zona, que hace de base provisional. Las reglas de §2.4 no cambian.
- [x] **Quién crea el contador de visitas**: ✅ Decidido (nov 2026): la spec 008 lo crea en memoria, lo sube al morir y repone cajas y enemigos; la 009 lo sube al salir por el punto de salida; la 010 solo lo guarda (BALANCE.md §7.2).
- [x] **Forma del objeto caído**: ✅ Decidido (nov 2026): **un solo objeto por muerte**, con todas las pilas. El material de un zombie y un item tirado son un objeto con una pila. Interactuar **coge directamente** todo lo que quepa, sin pantalla; lo que no cabe se queda con su hora original. Descartado: un objeto por pila (hasta 20 interacciones en el nivel 5) y abrir la pantalla de caja. **Cambiado (nov 2026, spec 015)**: el objeto caído es un **contenedor**, como las cajas y los cofres. Interactuar abre la pantalla de contenedor (spec 013) con el objeto y el inventario: "Coger todo" se lleva lo que quepa con un toque, o el jugador elige qué pilas coge y cuáles deja, y puede dejar cosas suyas para hacer sitio. El contenedor tiene el temporizador del objeto caído: lo que haya dentro al caducar desaparece, también lo dejado por el jugador. Vale para todo objeto caído (muerte, material de zombie, objeto tirado). Lo recogido va al inventario y se equipa desde la pantalla de inventario. Motivo: al morir con brazos y piernas equipados el objeto puede tener más pilas que ranuras libres al reaparecer, y coger en orden dejaba las piezas en el suelo. Descartado: equipar automáticamente al recoger y dar prioridad a las piezas en el orden de recogida.
- [x] **Piezas equipadas al morir**: ✅ Decidido (nov 2026): brazos y piernas se **sueltan** en el mismo objeto caído, con su durabilidad (recuperables, no destruidos); el Core se queda. Lo aplica la spec 015, que crea las ranuras; la 008 suelta solo el inventario.
- [x] **Pantalla de transferencia**: ✅ Decidido (nov 2026): termina sola, sin botón, a los 2,0 s (BALANCE.md §11). La animación definitiva es de ACTION_PLAN Tarea 4.4.
- [x] **Caducidad del material de los zombies**: ✅ Decidido (nov 2026): la misma regla que cualquier objeto caído (BALANCE.md §7.2).
- [x] **Aviso de caducidad**: ✅ Decidido (nov 2026): el objeto desaparece al cumplirse su tiempo, también a la vista. Sin cuenta atrás ni marcador en la 008; se decide con el HUD (ACTION_PLAN Tarea 4.1) y el playtesting.
- [x] **Dividir y colocar pilas**: ✅ Decidido (nov 2026): una pila se puede **dividir** para colocar sus unidades donde quieras. Al seleccionarla aparece un selector de cantidad (− / + y deslizador, por defecto la pila entera) y la acción usa esa cantidad. La spec 008 lo aplica a tirar; mover la pila o una parte a la ranura que elijas, y repartirla entre el inventario y un contenedor, llega con los cofres (ACTION_PLAN Tarea 2.6), con "tocar la pila y tocar el destino": se mueve, se suma si es el mismo item o se intercambia si es otro. Sustituye a "no se pide en el PMV" de la spec 005. Descartado: botón de dividir a la mitad y arrastrar y soltar. **Cambiado (nov 2026, spec 013)**: tocar solo selecciona; colocar en una ranura concreta es un modo explícito "Colocar…" con "Cancelar" (ver "Pantalla de contenedor").
- [x] **Red de seguridad, "piezas medio rotas"** (§2.4 punto 5): ✅ Decidido (nov 2026, spec 015): se quita la frase. La red es el brazo y la pierna base, el Core que se conserva y la chatarra de las cajas. Reaparecer sin piernas (0.5 m/s) es un castigo buscado: o guardas repuestos en la base o te arriesgas a perder el equipo.

**Base, viaje y colocación (spec 009)** (todas decididas en nov 2026)
- [x] **Construir la estación antes del banco completo**: ✅ la spec 009 adelanta lo mínimo de la Tarea 2.4: `RecipeData` con la receta de la estación, el cobro de materiales en `CraftingSystem` y el banco con una pantalla de construcción de una sola entrada. La spec 011 añade piezas, reparación y la UI completa. Los materiales se cobran al confirmar la colocación, no al pulsar "Construir".
- [x] **Guardado**: ✅ la spec 009 no escribe en disco; el autoguardado al entrar en la base y al recargar, y el mensaje "Partida guardada", los conecta la spec 010. Hasta entonces cada arranque es un mundo nuevo que empieza en la base.
- [x] **Cuadrícula**: ✅ celda de 1,0 m, base de 20x20 m y área edificable de 12x8 celdas (BALANCE.md §5.6); si se queda corta, se amplía. Huella como dato de cada estructura (estación 1x1), sin rotación.
- [x] **Controles de colocación**: ✅ tocar o hacer clic en una celda lleva ahí la vista previa; botones "Confirmar" y "Cancelar" (Enter / Escape en PC; el botón atrás de Android cancela). El robot no se mueve ni ataca mientras tanto, pero la batería sigue bajando. Descartado: vista previa que sigue al robot y arrastrar.
- [x] **Modo edición**: ✅ botón "Editar base" en el HUD, visible solo en la base; tocar una estructura la coge y se mueve sin coste. El banco y el punto de salida no se mueven.
- [x] **Celdas no edificables**: ✅ celdas reservadas como dato de la base (punto de aparición, frente del banco y del punto de salida); una celda con un robot encima es inválida. No se comprueba que el jugador se encierre.
- [x] **Desmontar estructuras**: ✅ fuera del PMV: se mueven, no se quitan.
- [x] **Detalles del viaje**: ✅ sin confirmación y también con enemigos persiguiéndote; la pantalla de carga dura lo que tarde la carga y el mundo queda congelado mientras.
- [x] **Techo y luces de la base**: ✅ sin techo (la cámara isométrica debe ver al robot) y como máximo 2 luces puntuales sin sombras más la direccional (§3.2).
- [x] **Contador de visitas de la base**: ✅ el contador solo se aplica a las zonas de farmeo; morir o salir de la base no sube nada.

**Guardado (spec 010)** (todas decididas en nov 2026)
- [x] **Cifrado**: ✅ cifrado de archivos de `FileAccess` (AES-256); `EncryptionContext` no existe en Godot 4. Clave fija en el cliente, como ofuscación. En builds de depuración se puede guardar sin cifrar.
- [x] **Cerrar dentro de la zona**: ✅ al reabrir, el robot vuelve a su zona y posición en la misma visita; los enemigos muertos de esa visita no vuelven (se guardan por índice de aparición) y los vivos reaparecen en su punto de aparición con la vida completa (BALANCE.md §7.2). Descartado: guardar posición y vida de los vivos, y cargar siempre en la base contando el cierre como salida.
- [x] **Cuándo se guarda**: ✅ al entrar en la base, al recargar en una estación, tras morir, al construir o mover una estructura, al crear o reparar una pieza en el banco (spec 011), al recoger baterías del generador y al cerrar un cofre cuyo contenido cambió (spec 012), al cerrar el juego y al pasar a segundo plano en el móvil. Nunca un estado intermedio (viaje, transferencia, modo colocación). Solo la estación muestra "Partida guardada".
- [x] **Archivos dañados**: ✅ si fallan el principal y la copia, se apartan sin borrarlos y se empieza un mundo nuevo con aviso. Un guardado de una versión más nueva ni se carga ni se sobrescribe.
- [x] **Mundo del PMV**: ✅ uno solo, creado al primer arranque con semilla aleatoria y sin nombre; borrar el mundo borra su copia y deja el Perfil.

**Crafteo y reparación (spec 011)** (todas decididas en nov 2026)
- [x] **Piezas antes del equipo**: ✅ la spec 011 crea las tres piezas básicas como objetos únicos del inventario (con `uid` y durabilidad), sin efecto hasta que la spec 015 traiga el equipo, los stats y el desgaste. Su durabilidad y su `uid` se conservan al moverlas, tirarlas, morir y guardar.
- [x] **Coste de reparación**: ✅ por tramos según la durabilidad que queda (BALANCE.md §4.3.2): reparar pronto sale más barato; una pieza rota no se repara.
- [x] **Inventario lleno al crear**: ✅ si la pieza no cabe, contando la ranura que libera el pago, "Crear" está desactivado con aviso; no se deja en el suelo.
- [x] **Pantalla del banco**: ✅ una sola, con pestañas Construir, Crear y Reparar; abre en Construir. Crear y reparar la dejan abierta; construir la cierra para colocar.
- [x] **Reparar piezas equipadas**: ✅ llega con la spec 015, sin desequiparlas. Hasta entonces ninguna pieza se daña jugando y reparar se prueba con tests.
- [x] **Core de repuesto al morir** (§2.4): ✅ Decidido (nov 2026, spec 015): se conserva solo el Core equipado; uno de repuesto en el inventario cae como cualquier objeto.

**Piezas, equipo y desgaste (spec 015)** (decididas el 24 nov 2026, salvo la última)
- [x] **Equipo inicial**: ✅ un mundo nuevo empieza con Core básico y Piernas básicas equipados y con un brazo (BALANCE.md §4.2). Fabricar los Brazos básicos es el primer objetivo de crafteo.
- [x] **Dónde se equipa**: ✅ en un panel de equipo dentro de la pantalla de inventario (tres ranuras y stats): "Equipar" al seleccionar una pieza (se intercambia si la ranura está ocupada) y "Quitar" al seleccionar una ranura. En cualquier sitio, también en la zona, sin pausar el juego. Descartado: una pantalla propia con otro botón en el HUD.
- [x] **Colores de la durabilidad**: ✅ verde > 50 %, amarillo hasta más de 25 %, rojo ≤ 25 %, igual que el tramo de reparación "muy dañada" (BALANCE.md §4.1).
- [x] **Barra de batería baja**: ✅ por debajo del umbral de batería baja (20 % de la máxima, BALANCE.md §1.1) la barra del HUD se pone naranja. No amarillo, que ya es el tramo medio de la durabilidad.
- [x] **Papel del Core y robot sin Core**: ✅ el Core es "el corazón del robot" (aguantar y progresar). Marca la batería máxima; sin Core el robot **drena batería** (consumo pasivo doble, 0.2/s, estimación a ajustar en la prueba del juego), pero la máxima no se reduce: no hay recorte de carga de golpe y se reaparece al 100 %. Sostiene los huecos de los recuerdos (spec 017): se conserva al morir y, si se rompe, los recuerdos se apagan sin perderse. Es la última capa de desgaste: brazos y piernas lo protegen, y como se conserva con su desgaste, repararlo es mantenimiento entre muertes. Se quita y se cambia a mano como cualquier pieza. Descartado en el PMV: máxima reducida sin Core (recorte de golpe y reaparecer con menos batería), Core más resistente (casi no se rompería), Core indestructible (su receta y su reparación no servirían) y Core con armadura o defensa, que pasa a v1.1 como pieza avanzada (por ejemplo, un Core blindado que absorbe parte del golpe a cambio de menos batería máxima). Las habilidades activas vienen de las piezas avanzadas (SPECS.md §6).
- [ ] **Recoger el material de un zombie con pantalla** (riesgo, spec 015 pregunta 17): con el objeto caído como contenedor, la chatarra de un zombie pasa de un toque a tres (abrir, "Coger todo", cerrar). Se mantiene; medirlo en la prueba del juego y en la Tarea 5.1 y, si molesta, decidir un atajo.

**Generador y cofres (spec 012)** (todas decididas en nov 2026)
- [x] **Cuántos generadores**: ✅ uno por base (BALANCE.md §5.2). Con los mundos abiertos de v1.1 se revisa el número.
- [x] **Reloj del generador**: ✅ empieza vacío al construirlo; cuenta con la app cerrada; con el máximo lleno el tiempo no se acumula y el periodo siguiente empieza al recoger. Tiempo negativo = 0 (BALANCE.md §5.2).
- [x] **Carga al construirlo**: ✅ sube la máxima, la carga actual no cambia.
- [x] **Recoger**: ✅ un rótulo sobre el generador muestra cuántas baterías tiene y cuánto falta para la siguiente; interactuar recoge lo que quepa, sin pantalla.
- [x] **Usar baterías portátiles**: ✅ llega con la spec 012, antes que el botón de consumibles del HUD (ACTION_PLAN Tarea 4.1): botón "Usar" en la pantalla de inventario y la acción `use_consumable` (Q). En cualquier sitio, también en la base; con la batería llena no se gasta. Se apilan de 5 en 5 (BALANCE.md §2).
- [x] **Pantalla de contenedor** (cofres y cajas): ✅ tocar una pila la selecciona con el selector de cantidad; tocar una ranura (de cualquiera de las dos rejillas, también la misma) la coloca ahí; "Transferir" la manda al otro lado; "Coger todo" pasa al inventario todo lo que quepa. Solo se intercambian pilas enteras. **Cambiado (nov 2026, spec 013)**, porque el mismo toque seleccionaba, deseleccionaba o movía: cada rejilla tiene cabecera con su nombre y ocupación ("Caja 2/4", "Inventario 4/5"); debajo, una ficha de acción siempre visible y del mismo tamaño; tocar una pila solo la selecciona; el botón nombra el destino con una flecha ("Pasar al inventario →", "← Pasar a la caja", "← Guardar en el cofre"); "Colocar…" abre un modo explícito con las ranuras resaltadas y "Cancelar" (atrás sale del modo). Descartado: tocar mueve la pila entera y mantener pulsado elige la cantidad (no se descubre en el móvil). La pantalla de inventario adopta la misma ficha (dic 2026, spec 022): cabecera con ocupación, un botón principal que nombra la acción ("Usar", "Equipar" o "Quitar"), "Colocar…" también dentro del propio inventario y "Tirar".
- [x] **Cajas de loot**: ✅ siempre contenedor desde que se abren (ver "Coger el loot de una caja").
- [x] **Cerrar emergentes tocando fuera**: ✅ el banco, el inventario y la pantalla de contenedor se cierran también tocando o haciendo clic fuera de su panel, como "atrás"; ese toque no ataca ni mueve al robot. La colocación (los toques eligen celda) y el aviso de versión no se cierran así.
- [x] **Cooperativo (v2.0)**: ✅ el generador sube la batería máxima de todos los robots del mundo: es estado de la base, no de un jugador.

**HUD (spec 018)** (todas decididas el 28 nov 2026)
- [x] **Minimapa**: ✅ un **sonar** circular de corto alcance arriba a la derecha (en 2D, sin segundo render de la escena), también en la base, para que sea realista y se mire el juego más que el mapa. Tocarlo lanza un pulso que cuesta batería y tiene espera; el pulso marca en rojo los enemigos y en amarillo todas las cajas de la visita y todo objeto caído, donde estaban en ese momento, y las marcas se apagan en unos segundos. Es una función del chasis que todo robot tiene, no una habilidad activa (esas las dan las piezas en v1.1, SPECS.md §6.1). Alcance, coste, espera y desvanecido en BALANCE.md §11. Descartados: `SubViewport` con cámara cenital (dobla el coste de render en el móvil) y radar siempre encendido. Riesgo: con poco alcance cuesta más encontrar el objeto caído propio; si molesta en la prueba, una flecha en el borde del sonar. Para v1.1 se plantea un minimapa de una línea abajo en el centro (SPECS.md §33).
- [x] **Avisos**: ✅ los hechos del juego (batería baja, pieza rota, nivel nuevo, recuerdo aprendido, hueco abierto) no salen en pantalla: van a una lista en el menú de juego "•••" (arriba a la izquierda) con un contador de no leídos, para limpiar la interfaz. Las respuestas a una acción ("Inventario lleno", "Partida guardada") siguen unos segundos en pantalla. La lista guarda los últimos 20 y no se guarda en la partida. Si en la prueba queda mal, todo pasa a la lista.
- [x] **Menú de juego**: ✅ el botón "•••" deja de ser solo de depuración; las herramientas de depuración siguen dentro solo en builds de depuración. La Tarea 4.2 le añade pausa y opciones.
- [x] **Resto del HUD**: ✅ nivel y progreso de XP y estado de las tres piezas junto a la batería; botón de consumibles siempre visible con el número de baterías portátiles; iconos CC0 en los botones; zona segura de Android; cuenta atrás de la caducidad sobre cada objeto caído (cierra el "Aviso de caducidad" de la spec 008).

**Menús (spec 020)**
- [x] **Mundos**: ✅ Decidido (29 nov 2026): el código gestiona varios mundos desde el PMV: una lista en el menú principal para jugar, crear y borrar (con confirmación; borrar no se deshace y el Perfil se queda). El máximo sale de los derechos del Perfil por `IStore`: la demo admite **uno** (SPECS.md §23.1) y el desbloqueo de v1.1 lo sube sin tocar el juego (§4.5 gancho 8). Crear nunca sobrescribe: con el hueco ocupado hay que borrar antes. Con más mundos que el máximo, todos se siguen jugando. Descartados: un mundo que "Nuevo mundo" sustituye tras confirmar y mundos ilimitados en la demo (no se podrían quitar después: "nunca se quita lo que ya era gratis").
- [x] **Pausa**: ✅ Decidido (29 nov 2026): el menú de juego "•••" congela el mundo mientras está abierto (batería, robot y enemigos); el resto de pantallas sigue sin pausar. Escape, atrás de Android y pasar la app a segundo plano lo abren. Los relojes reales (caducidad de objetos caídos, generador) siguen contando. En el cooperativo (v2.0) no podrá congelar.
- [x] **Opciones**: ✅ Decidido (29 nov 2026): volumen general, música y SFX, calidad gráfica (Baja, Media, Alta) y sensibilidad del joystick, aplicados al momento y guardados en el dispositivo, fuera del Perfil y del Mundo. Valores en BALANCE.md §11. Sin selector de idioma: sigue al del dispositivo.

**Decidir antes de empezar v1.1**
- [ ] **Generadores por base en mundos abiertos** (SPECS §26, §32): en el PMV es uno (BALANCE.md §5.2); decidir el máximo cuando la base pueda estar en cualquier sitio.
- [x] **Número de piezas avanzadas de v1.1**: ✅ Decidido (nov 2026): las **5** de SPECS.md §15 (más el Core Estándar). Los enemigos de v1.1 quedan en 2 zombies + 1 robot (SPECS §17).
- [x] **Viaje a pie entre zonas** en mundos por semilla: ✅ Decidido (nov 2026): cuesta batería según la distancia (valor en BALANCE.md §1.2 al diseñar v1.1). La gasolina y los vehículos lo abaratan después (SPECS §26).

**Pueden esperar**
- [x] **"Local"** en el cooperativo: ✅ Decidido (nov 2026): misma Wi-Fi o punto de acceso del móvil, las dos si es posible; sin internet.
- [x] **Demo y cooperativo**: ✅ Decidido (nov 2026): un jugador con la demo **puede unirse** a la partida de alguien que pagó, pero **con tiempo limitado**, para que no pague uno y jueguen cuatro gratis (ONLINE.md Fase 2A).
- [x] **Tiempo del jugador demo en cooperativo**: ✅ Decidido (nov 2026): **1 hora por día**.
- [ ] **Rendimiento del anfitrión** en cooperativo de 6 con 20-30 enemigos en gama media: medir antes de prometer 6.
- [ ] **Respaldo de consciencia**: receta, banco, dónde debe llevarse (equipado, inventario o base) y si su uso tiene penalización extra.
- [ ] **Salón de la fama**: campos de la entrada y cómo se aplican los planos ganados a mundos nuevos.
- [ ] **Corte exacto de la demo** y **precio** del desbloqueo (estimación: 3,99-4,99 €; decidir cerca de v1.1).
- [x] **Pase de temporada cosmético**: ✅ Decidido (nov 2026): no. SPECS §25 promete contenido sin FOMO.
- [x] **Recompensas de invitación** (SPECS §14): ✅ Decidido (nov 2026): solo cosméticas; sin plano exclusivo ni ventajas de juego.
- [ ] **Gasolina**: materia prima, banco que la refina, si aparece como loot y qué piezas de movimiento la usan.
- [ ] **Vehículos**: qué propulsión usa cada vehículo y sus costes en BALANCE.md.
- [ ] **Nanobots**: ¿se adelanta el nivel de crafteo con nanobots (hoy v2.5)?
- [ ] **Crafteo "uno mismo"**: coste (tiempo o batería) y qué recetas permite.
- [ ] **Humanos**: ¿reputación por asentamiento o relación fijada por la semilla?
- [ ] **Lore**: nombre del programa de transferencia de consciencia y origen de la infección.
- [x] **Overclock (v1.1)**: ✅ Decidido (nov 2026): duración fija de 10 s, se apaga antes con batería < 10% o al cancelarlo, espera de 30 s desde que se apaga. Lo da el Core Overclockeado; ya no hay mejora por nivel (SPECS §6.2).
- [x] **Niveles 6-10**: ✅ Decidido (nov 2026): entran en el PMV con umbrales y recompensas (ver "Progresión y recuerdos").
- [x] **Habilidades activas (v1.1)**: ✅ Decidido (nov 2026): vienen de las piezas, no del nivel. El botón muestra la habilidad de la pieza equipada. Nadar pasa a una versión futura (SPECS §6.2).
- [ ] **Pulso EMP**: qué brazos lo dan (SPECS §6.2).
- [ ] **Multiplataforma**: el desbloqueo es por tienda hasta que haya cuentas; unificar Android e iOS requiere servidor.

---

## 11. Requisitos técnicos confirmados

| Requisito | Detalle |
|---|---|
| **Git** | Control de versiones obligatorio desde día 1. Repo privado (GitHub/GitLab). |
| **i18n** | Español + Inglés desde el inicio. No hardcodear textos. Usar sistema de traducción de Godot. |
| **Audio** | Imprescindible. SFX + música. Presupuesto PMV: €0 (freesound.org CC0, OpenGameArt, itch.io audio gratuito). |
| **Game feel** | Screen shake, hit stop, partículas, feedback visual. Imprescindible para combate satisfactorio. |

---

## 12. Estilo visual (3D low poly isométrico)

**Referencia**: *Last Day on Earth* — Modelado 3D estilizado low poly, tono cartoon gritty, perspectiva isométrica.

| Elemento | Descripción |
|---|---|
| **Personajes** | Robots modulares con piezas visibles. Estilo mecánico/industrial. Modelos 3D low poly (~500-1000 triángulos por robot). |
| **Zombies** | Orgánicos, degradados, contraste con los robots. Modelos 3D low poly (~300-800 triángulos). |
| **Entorno** | Post-apocalíptico: edificios en ruinas, vegetación reclaimando, chatarra esparcida. Tiles 3D modulares. |
| **Colores** | Paleta desaturada con acentos neón (cyberpunk sutil). |
| **UI** | 2D overlay sobre 3D. Limpia, industrial, con elementos mecánicos. |
| **Cámara** | Isométrica (45° rotación Y, ~35-45° tilt X). Zoom fijo o 2-3 niveles. |

**Assets 3D gratuitos recomendados**:
- **Kenney.nl** — Packs "Robot Kit", "Urban Planning Kit", "Nature Kit" (CC0).
- **Quaternius** — "Low Poly Animals", "Low Poly Buildings" (CC0).
- **itch.io** — Buscar "low poly robot free", "low poly zombie free".
- **Sketchfab** — Modelos CC Attribution. Filtrar por "downloadable" y "low poly".

---

*Documento actualizado: noviembre 2026. Revisar al inicio de cada fase.*