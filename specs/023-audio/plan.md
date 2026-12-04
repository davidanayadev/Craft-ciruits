# Plan 023 — Audio: SFX, música y `AudioManager`

| Campo | Valor |
|---|---|
| **Spec** | [spec.md](spec.md) (*Aprobado* 2026-12-02) |
| **Estado** | Planificado (2026-12-02) |

## 1. Enfoque

El audio es presentación pura y se monta en tres piezas que no conocen reglas de juego:

1. **`AudioManager`** (autoload, ya previsto en architecture §5): carga un catálogo de audio (`AudioCatalog`,
   aparte de `DataCatalog`, D2), tiene un pool fijo de 8 voces para los efectos de un disparo (cada voz, un
   `AudioStreamPlayer` y un `AudioStreamPlayer3D`, D14) y dos reproductores de música con fundido. Solo reproduce lo que le piden; no escucha el `EventBus` ni señales
   de entidades (spec pregunta 3).
2. **Quien traduce hechos en sonidos**, siempre en presentación y escuchando señales que ya existen:
   - `AudioFeedback` en `Main`, hermano de `CombatFeedback`: los hechos del robot local, el `EventBus`, el viaje
     y los pasos; también la música de cada zona.
   - `UiSounds` en `Main` y en `MainMenu`: el "click" de los botones y la apertura de pantallas.
   - Las entidades con sonido propio, desde su escena: `EnemyVoice` (gemido y muerte) en las dos escenas de
     enemigo y `LoopingSound` (bucle de ambiente) en cada zona y en el generador eólico.
   - `MainMenu` pide su pista al arrancar.
3. **Lógica pura** que se testea sin árbol (P3, P13): elegir voz del pool (`AudioRules.pick_voice`), intervalo de
   gemido con RNG sembrado (`AudioRules.next_groan_interval_s`), cadencia de pasos (`StepCadence`) y fundido de
   música (`MusicCrossfade`).

Los bucles de ambiente y el gemido viven bajo `World`, así que se congelan con el mundo y desaparecen con la zona;
las voces del pool (fuera de `World`) se pausan y se paran por orden explícita de `Main` a través de
`AudioFeedback` (D6, D7). La música está fuera de `World` y nunca se congela (R-023-12).

Alternativa principal descartada: que `AudioManager` escuche el `EventBus` y las señales del robot (lo que decía
la fila de architecture §5). Haría del autoload el dueño de decidir cuándo suena algo, tendría que saber cuál es el
robot local (P4) y no podría separar los sonidos de una entidad concreta (posición, gemido por zombie). La spec la
descarta (pregunta 3).

## 2. Archivos

| Archivo (`game/…`) | Nuevo / Cambia | Responsabilidad |
|---|---|---|
| `scripts/autoload/audio_manager.gd` | Nuevo | Autoload `AudioManager`: catálogo, pool de voces, música con fundido, pausa y parada de sonidos del mundo, silencio en segundo plano |
| `project.godot` | Cambia | Registra el autoload `AudioManager` después de `SaveManager` |
| `scripts/data/sound_data.gd` | Nuevo | `SoundData`: id, stream, bus, nivel de mezcla, posicional, suena con el mundo congelado |
| `scripts/data/music_track_data.gd` | Nuevo | `MusicTrackData`: id, stream, bus, nivel de mezcla |
| `scripts/data/audio_config_data.gd` | Nuevo | `AudioConfigData`: los números de BALANCE §11 ("Audio") |
| `scripts/data/audio_catalog.gd` | Nuevo | `AudioCatalog`: sonidos, pistas y configuración, indexados por id (como `DataCatalog`) |
| `scripts/data/audio_ids.gd` | Nuevo | `AudioIds`: constantes `StringName` de los 18 sonidos y 3 pistas, para que el código nunca escriba un id suelto (como `StatIds`) |
| `scripts/systems/audio_rules.gd` | Nuevo | `AudioRules`: `pick_voice`, `next_groan_interval_s` (puras, estáticas) |
| `scripts/systems/step_cadence.gd` | Nuevo | `StepCadence`: cuándo suena un paso según la marcha y el tiempo |
| `scripts/systems/music_crossfade.gd` | Nuevo | `MusicCrossfade`: pista actual, saliente y ganancias del fundido |
| `scripts/util/sound_player_setup.gd` | Nuevo | `SoundPlayerSetup`: configura un `AudioStreamPlayer` o `AudioStreamPlayer3D` desde un `SoundData` (stream, bus, mezcla, distancia máxima); lo usan el pool y `LoopingSound` (DRY) |
| `resources/audio/audio_catalog.tres` | Nuevo | El catálogo: 18 `SoundData`, 3 `MusicTrackData`, `audio_config.tres` |
| `resources/audio/audio_config.tres` | Nuevo | `AudioConfigData` con los valores de BALANCE §11 |
| `resources/audio/sounds/<id>.tres` (18) | Nuevo | Un `SoundData` por id de la tabla de la spec §3 |
| `resources/audio/music/<id>.tres` (3) | Nuevo | `menu`, `base`, `farm` |
| `assets/audio/sfx/<id>.ogg` (18), `assets/audio/music/<id>.ogg` (3) | Nuevo | Placeholders CC0 (D12), renombrados al id. Pistas y bucles importados con `loop=true` en su `.import` |
| `assets/CREDITS.md` | Cambia | Una fila por archivo de audio: fuente (URL), autor, licencia y nombre original (R-023-35, D12) |
| `scenes/feedback/audio_feedback.gd` | Nuevo | `AudioFeedback`: hechos del robot local, `EventBus`, viaje, pasos y música de zona → `AudioManager` |
| `scenes/main.tscn`, `scenes/main.gd` | Cambia | Nodo `AudioFeedback` (hermano de `CombatFeedback`) y nodo `UiSounds` bajo `UI`; `bind` en `_ready`; `_set_world_frozen` avisa a `AudioFeedback` (D6) |
| `scenes/ui/ui_sounds.gd` | Nuevo | `UiSounds`: `ui_click` en cada botón activo bajo su raíz salvo los del grupo `silent_buttons`, `ui_open` al entrar una `UIScreen` (D9) |
| `scenes/ui/hud.tscn` | Cambia | `AttackButton` en el grupo `silent_buttons` (R-023-24). El sonar del HUD es un `Control`, no un botón: no suena por `UiSounds` |
| `scenes/menu/main_menu.tscn`, `scenes/menu/main_menu.gd` | Cambia | Nodo `UiSounds`; `_ready` pide `AudioIds.TRACK_MENU` (R-023-09) |
| `scenes/audio/looping_sound.gd` | Nuevo | `LoopingSound`: un bucle del catálogo, posicional o no según su `SoundData`, que se para al salir del árbol (D8) |
| `scenes/base/base.tscn`, `scenes/farm_zone/farm_zone_green.tscn` | Cambia | Un `LoopingSound` `%AmbientWind` (`ambient_wind`, arranca solo) en cada zona (R-023-26) |
| `scenes/base/wind_generator.tscn`, `scenes/base/wind_generator.gd` | Cambia | Un `LoopingSound` `%Hum` (`generator_hum`, sin arranque automático) que empieza en `bind_state` con estado: la vista previa de colocación nunca se enlaza y no suena (R-023-27, D8) |
| `scenes/entities/enemy_voice.gd` | Nuevo | `EnemyVoice`: gemido a intervalos con su RNG y sonido de muerte de su `EnemyData`, en su posición |
| `scenes/entities/zombie.tscn`, `scenes/entities/hostile_robot.tscn` | Cambia | Nodo `EnemyVoice` con `health = %Health` |
| `scenes/entities/enemy.gd` | Cambia | `activate()` arranca su `EnemyVoice` con una semilla derivada de `brain_seed` (D10) |
| `scripts/data/enemy_data.gd` | Cambia | `death_sound_id`, `idle_sound_id` (D11) |
| `resources/enemies/*.tres` | Cambia | `zombie_slow`, `zombie_fast`: `zombie_death`, `zombie_groan`; `hostile_robot_basic`: `machine_death`, sin gemido |
| `scripts/util/seeded_rng.gd` | Cambia | Nuevo flujo `STREAM_ENEMY_VOICE` (no mueve nada de lo ya sembrado) |
| `scripts/data/zone_data.gd`, `resources/zones/base.tres`, `green_zone.tres` | Cambia | `music_track_id` (`base`, `farm`) (D11) |
| `scenes/entities/robot.gd` | Cambia | Señal de estado `gait_changed(gait)` en `_move` cuando cambia la marcha (D5) |
| `scenes/camera/camera_rig.tscn`, `camera_rig.gd` | Cambia | `AudioListener3D` `%Listener` en el origen del rig (la posición del robot seguido, con la orientación de la pantalla), actual al arrancar (R-023-29, D4) |
| `tests/unit/test_audio_rules.gd`, `test_step_cadence.gd`, `test_music_crossfade.gd`, `test_audio_catalog.gd` | Nuevo | Lógica pura y catálogo |
| `tests/integration/test_audio_manager.gd`, `test_audio_feedback.gd`, `test_ui_sounds.gd`, `test_enemy_voice.gd`, `test_looping_sound.gd` | Nuevo | Autoload y cableado |
| `tests/unit/test_project_settings.gd` | Cambia | Autoload `AudioManager` |
| `specs/architecture.md` (raíz del repo) | Cambia | §5 fila de `AudioManager` (no escucha eventos), §6 árbol (`AudioFeedback`, `UiSounds`, `%Listener`), §7 quién escucha `zone_changed`, `player_died`… para el audio y la señal `gait_changed` |
| `docs/systems/audio.md` | Nuevo | `system-documenter` en el cierre |

Sin cambios: `EventBus` (ningún evento nuevo, R-023-33), los componentes del robot, `CombatFeedback`,
`SettingsApplier` y `DeviceSettings` (los volúmenes siguen en los buses, R-023-05), `default_bus_layout.tres`,
`UIManager`, `ZoneLoader`, `i18n/strings.csv` (ningún texto visible nuevo).

## 3. Contratos

```gdscript
# scripts/autoload/audio_manager.gd — autoload "AudioManager", sin class_name (chocaría con el autoload).
extends Node

const CATALOG_PATH := "res://resources/audio/audio_catalog.tres"

## Non-positional one-shot on its SoundData's bus (R-023-01, R-023-05). Unknown id or a
## positional sound → push_error, nothing plays (R-023-03). A world sound asked while the
## world is paused does not play (D6).
func play_sfx(sound_id: StringName) -> void
## Positional one-shot at world_position, heard from the current AudioListener3D (R-023-29).
## Unknown id or a non-positional sound → push_error, nothing plays.
func play_sfx_at(sound_id: StringName, world_position: Vector3) -> void
## Same track → nothing; another → crossfade over music_fade_s; &"" → fade to silence
## (R-023-07). Unknown id → push_error, the music does not change (R-023-03).
func play_music(track_id: StringName) -> void
## Advances the music fade; _process calls it, tests call it with a fixed delta (P13).
func advance_fade(delta: float) -> void
## Pauses (true) or resumes (false) every voice whose SoundData.plays_while_frozen is false
## (R-023-30). Music and interface sounds go on. Main asks through AudioFeedback.
func set_world_paused(paused: bool) -> void
## Stops at once every voice whose SoundData.plays_while_frozen is false (R-023-31).
func stop_world_sounds() -> void
## For LoopingSound and EnemyVoice. Unknown id → push_error, null.
func get_sound(sound_id: StringName) -> SoundData
func get_config() -> AudioConfigData
## Loads a catalog and rebuilds the pool from its config: _ready with the real catalog, and
## tests that need sounds of their own. Stops whatever sounds. Problems → push_error.
func use_catalog(catalog: AudioCatalog) -> void
## A voice is busy from its play until its player's finished or a stop; the pool keeps
## its own record and never asks the driver (D14, V7).
## For tests: ids of the busy voices in start order, the position of the voice that plays
## the latest one-shot of sound_id (Vector3.INF if none), the track asked for last, and a
## reset that stops voices and music at once.
func get_playing_sfx() -> Array[StringName]
func get_sfx_position(sound_id: StringName) -> Vector3
func get_current_track() -> StringName
func stop_all() -> void
## For tests: the player of the latest one-shot of sound_id (null if none), and the incoming
## and outgoing music players.
func get_sfx_player(sound_id: StringName) -> Node
func get_music_players() -> Array[AudioStreamPlayer]
# _notification: NOTIFICATION_APPLICATION_PAUSED mutes the Master bus and remembers whether
# it was already muted, only when not already in the background (_backgrounded);
# NOTIFICATION_APPLICATION_RESUMED restores that state once (R-023-32, D3).
```

```gdscript
class_name SoundData
extends Resource
@export var id: StringName
@export var stream: AudioStream
## DeviceSettings.BUS_SFX for every sound (R-023-05); a test guards it.
@export var bus: StringName
## Mix level of this sound; not balance (BALANCE §11, "Audio").
@export var volume_db: float = 0.0
## Played with play_sfx_at / an AudioStreamPlayer3D (spec §3, column "Posicional").
@export var positional: bool = false
## Mix of a positional sound: AudioStreamPlayer3D.unit_size (V5). Not balance: tuned by ear
## in M1 like volume_db; 3 m leaves about -16 dB at the 20 m edge instead of a cut at -6 dB.
@export var unit_size_m: float = 3.0
## Interface sounds and the sounds of a fact that freezes the world (player_death,
## travel): they are never paused nor stopped with the world (D6).
@export var plays_while_frozen: bool = false

class_name MusicTrackData
extends Resource
@export var id: StringName
@export var stream: AudioStream          # AudioStreamOggVorbis with loop = true (R-023-08)
@export var bus: StringName              # DeviceSettings.BUS_MUSIC (R-023-05)
@export var volume_db: float = 0.0

class_name AudioConfigData
extends Resource
@export var sfx_voices: int = 0
@export var music_fade_s: float = 0.0
@export var step_interval_walk_s: float = 0.0
@export var step_interval_run_s: float = 0.0
@export var groan_interval_min_s: float = 0.0
@export var groan_interval_max_s: float = 0.0
@export var positional_max_distance_m: float = 0.0

class_name AudioCatalog
extends Resource
@export var sounds: Array[SoundData] = []
@export var tracks: Array[MusicTrackData] = []
@export var config: AudioConfigData
## One message per empty slot, missing id, repeated id or missing stream.
func build_index() -> PackedStringArray
func has_sound(id: StringName) -> bool
func get_sound(id: StringName) -> SoundData        # unknown → null (AudioManager reports)
func has_track(id: StringName) -> bool
func get_track(id: StringName) -> MusicTrackData   # unknown → null

class_name AudioIds
extends RefCounted
const ATTACK_SWING := &"attack_swing"   # ... the 18 ids of spec §3
const TRACK_MENU := &"menu"             # TRACK_BASE, TRACK_FARM
```

```gdscript
class_name AudioRules
extends RefCounted
const NO_VOICE := -1
## First voice that is not busy; all busy → the one with the smallest start stamp
## (R-023-06); empty pool → NO_VOICE. busy and started_at have the same size.
static func pick_voice(busy: Array[bool], started_at: Array[int]) -> int
## rng.randf_range(min_s, max_s); min_s > max_s → push_error and min_s (R-023-28).
static func next_groan_interval_s(rng: RandomNumberGenerator, min_s: float, max_s: float) -> float

class_name StepCadence
extends RefCounted
func _init(walk_interval_s: float, run_interval_s: float) -> void
## true when a step sounds in this delta (R-023-22). The first step sounds the frame the
## robot starts to move; then one each interval of its gait. IDLE resets. Changing between
## WALK and RUN keeps the time already walked and uses the new interval.
func advance(delta: float, gait: LocomotionSystem.Gait) -> bool
func reset() -> void

class_name MusicCrossfade
extends RefCounted
enum Change { NONE, FADE_IN, CROSSFADE, FADE_OUT }
func _init(fade_s: float) -> void
## What play_music must do for track_id (&"" = silence). The same track as the incoming one
## → NONE. A request during a fade: the incoming track becomes the outgoing one from its
## current gain, the older outgoing one is dropped (D13).
func request(track_id: StringName) -> Change
func advance(delta: float) -> void
func get_track() -> StringName           # incoming track, &"" in silence
func get_outgoing_track() -> StringName  # track fading out, &"" if none
func get_incoming_gain() -> float        # 0..1, linear
func get_outgoing_gain() -> float        # 0..1, linear
func is_outgoing_done() -> bool
```

```gdscript
class_name AudioFeedback
extends Node
## Hooks the local robot (R-023-34) and the zone loader. Missing data → push_error, no change.
func bind(robot: Robot, zone_loader: ZoneLoader) -> void
## Main calls it on every freeze change (D6): pauses world voices and steps. Works before
## bind(): Main freezes World in _ready when a newer save blocks the game.
func set_world_frozen(frozen: bool) -> void
# Listens: robot.melee.swing_started → attack_swing; robot.melee.hit_dealt(target) →
# hit_impact at target unless the hit killed it (its death sound plays instead, R-023-14); robot.hit_received → player_hurt; robot.battery.battery_low,
# robot.equipment.piece_broken, robot.experience.level_up → its id; robot.sonar.pulsed →
# sonar_pulse; robot.gait_changed → StepCadence in _physics_process; EventBus.item_crafted /
# piece_repaired (local player_uid) and structure_built → craft_success; EventBus.player_died
# (local) → player_death + play_music(&""); EventBus.zone_changed → the zone's
# music_track_id; zone_loader.travel_started with a zone loaded → stop_world_sounds + travel
# (the first travel at start-up has no zone loaded: no travel sound, D15).
# _exit_tree (Exit to menu frees Main) → set_world_paused(false) + stop_world_sounds().

class_name UiSounds
extends Node
const SILENT_GROUP := &"silent_buttons"
## Only nodes under root: Main's UI CanvasLayer, MainMenu itself.
@export var root: Node

class_name LoopingSound
extends Node3D
@export var sound_id: StringName
## The zone's wind starts in _ready; the generator's hum waits for start().
@export var autostart: bool = true
func start() -> void
func stop() -> void
func is_playing() -> bool

class_name EnemyVoice
extends Node3D
## died → AudioManager.play_sfx_at(death_sound_id, global_position), through the pool:
## the enemy leaves the tree when the spawner returns it to its ObjectPool, so the voice
## has no player of its own. No more groans after it.
@export var health: HealthComponent
## A new life: groans of data.idle_sound_id (none if empty) every next_groan_interval_s,
## drawn from an RNG seeded with voice_seed (R-023-28).
func start(data: EnemyData, voice_seed: int) -> void
func stop() -> void
```

```gdscript
# Cambios en clases existentes
# Robot
## The gait of the last physics step changed (state, D5): IDLE, WALK or RUN from the intent.
signal gait_changed(gait: LocomotionSystem.Gait)
# EnemyData
@export var death_sound_id: StringName       # R-023-16
@export var idle_sound_id: StringName        # zombie_groan; empty → no groans
# ZoneData
@export var music_track_id: StringName       # R-023-10
# SeededRng
const STREAM_ENEMY_VOICE := &"enemy_voice"
# CameraRig
@onready var listener: AudioListener3D = %Listener   # make_current() in _ready
# WindGenerator.bind_state(state, time_service): with a state → %Hum.start()
```

### Decisiones

- **D1. Un autoload solo reproduce.** `AudioManager` no conecta ninguna señal de juego; la fila "No hace" de
  architecture §5 pasa a "Decidir cuándo suena algo: lo deciden `AudioFeedback`, `UiSounds`, `MainMenu` y las
  entidades con sonido propio" (spec pregunta 3).
- **D2. Catálogo de audio propio**, cargado por `AudioManager` por ruta (`CATALOG_PATH`, como `DataRegistry`).
  `DataCatalog` es el catálogo de datos de juego que un servidor exportará a JSON (architecture §8); el audio es
  presentación y nunca viaja. Los ids siguen la regla de §8 (`StringName` estable, nunca una ruta). T-023-11 añade a architecture §8 una
  línea sobre este segundo catálogo.
- **D3. Segundo plano: silencio del bus `Master` y vuelta a su estado anterior.** `SettingsApplier` también usa
  `set_bus_mute` para el 0 % (R-020-38): `AudioManager` recuerda si `Master` ya estaba silenciado al pasar a
  segundo plano y lo deja igual al volver. Guarda ese estado solo al entrar (`_backgrounded`): dos
  `APPLICATION_PAUSED` seguidos no lo pisan y el juego no se queda mudo. En segundo plano nada reaplica los
  ajustes (`Main._on_background` solo abre el menú), así que no hay carrera con `SettingsApplier`. Nada se para ni se reinicia: la música sigue donde va (R-023-32). Si
  la verificación V4 muestra que Godot ya calla el audio en Android, el silencio queda igual (es inofensivo y en
  PC no llega la notificación).
- **D4. El oyente es el robot local** (spec pregunta 11). La cámara está a 20 m del robot (BALANCE §11): con
  ella como oyente, todo quedaría a ≥ 20 m y sonaría al límite. Un `AudioListener3D` en el origen de
  `CameraRig`, que sigue al robot, con la guiñada de la cámara para que izquierda y derecha coincidan con la
  pantalla. Solo `Main` tiene `CameraRig`; el robot remoto de un cooperativo no tiene oyente (R-023-34).
- **D5. `Robot.gait_changed(gait)`** (estado, se emite al cambiar). R-023-33 prohíbe componentes, sistemas y
  eventos del `EventBus` creados solo para el audio; esta es una señal local de estado de una entidad
  (architecture §7) con la marcha que el robot ya calcula, y la Tarea 4.4 la usará para andar y correr. La
  alternativa, leer la velocidad en `AudioFeedback`, duplica `LocomotionSystem.gait` (andar o correr depende de
  los stats de movimiento, privados del robot). Consecuencia: como la marcha sale de la intención (plan 003
  §7), empujar contra una pared suena a pasos, igual que gasta batería de andar; se escucha en M1.
  La revisión de `architecture-guardian` señaló que R-023-33 decía "existing signals"; el usuario eligió
  enmendarlo (2026-12-02): admite una señal local de estado de una entidad con un valor que ya calcula.
- **D6. Congelar el mundo también congela sus sonidos del pool.** Lo que vive bajo `World` (bucles, gemidos,
  pasos que dependen del robot) se congela con él (V1). Las voces del pool viven en el autoload: `Main`, que ya
  es el único que congela `World`, llama a `AudioFeedback.set_world_frozen(any_reason)` dentro de
  `_set_world_frozen`, y este pausa en `AudioManager` las voces de sonidos con `plays_while_frozen = false`, y
  deja de contar pasos. `plays_while_frozen = true` en `ui_click`, `ui_open`, `craft_success`, `travel` y
  `player_death`: los dos últimos suenan justo antes de congelarse. Un sonido del mundo pedido con el mundo
  pausado no suena. `set_world_frozen` funciona antes de `bind` (un guardado más nuevo congela `World` en
  `Main._ready`).
- **D7. Descargar una zona para sus sonidos.** Los bucles y `EnemyVoice` se van con la zona (están en su
  escena). Las voces del pool se paran con `stop_world_sounds()` cuando `AudioFeedback` recibe `travel_started`
  con una zona cargada, y en su `_exit_tree` al salir al menú, donde además quita la pausa del mundo (el autoload
  sobrevive a `Main`).
- **D8. Bucles como nodos de escena, no en el pool.** El pool es para disparos sueltos (R-023-06). Un bucle es
  un `LoopingSound` con su propio reproductor, configurado con `SoundPlayerSetup` desde el `SoundData` que pide
  a `AudioManager.get_sound`. El zumbido del generador arranca en `bind_state` con estado, porque
  `BaseZone.show_preview` instancia la misma escena para la vista previa (deshabilitada y sin enlazar).
- **D9. `UiSounds` por `SceneTree.node_added` dentro de su raíz.** Un botón que entra bajo `root` conecta su
  `pressed` (un botón desactivado no la emite, R-023-24); una `UIScreen` que entra es una pantalla que se abre
  (R-023-25; `UIManager.open` y la pantalla de mundos y Opciones del menú añaden la pantalla al árbol). Al
  arrancar recorre lo que ya está bajo `root`. Así ni `UIManager` ni cada botón ganan código de audio. Un botón
  que abre una pantalla suena dos veces (click y apertura): es lo que pide la spec y se escucha en M1.
- **D10. La semilla del gemido sale de la del cerebro**: `SeededRng.derive_seed(brain_seed, Vector2i.ZERO,
  STREAM_ENEMY_VOICE)`. El sonido de muerte va por el pool de `AudioManager` (`play_sfx_at`), porque el
  enemigo sale del árbol al volver a su `ObjectPool`. No cambia la firma de `Enemy.activate` ni del spawner, y un flujo nuevo no mueve nada de
  lo ya sembrado (P9).
- **D11. Cada dato dice su sonido**: `EnemyData.death_sound_id` / `idle_sound_id` y `ZoneData.music_track_id`.
  La spec reparte por tipo (dos zombies `zombie_death`, el robot hostil `machine_death`; `BASE` → `base`,
  `FARM` → `farm`); un test lo comprueba sobre los `.tres`. Un enemigo o una zona nuevos eligen su sonido sin
  código. Son ids de texto estables en datos que un servidor exportaría (§8): un servidor los ignora y no
  arrastran ningún recurso de audio. Se acepta frente a la separación de D2 porque el sonido de un enemigo o de
  una zona es parte de su definición.
- **D12. Placeholders CC0** (decisión del usuario, 2026-12-02): los 18 SFX de paquetes de audio de Kenney
  (CC0) y las 3 pistas de OpenGameArt filtradas por CC0. Cada descarga se pide al usuario antes (archivo,
  origen, tamaño). Si algún id no tiene un sonido adecuado en Kenney (probable para `ambient_wind` y
  `zombie_groan`, **estimación**), sale de OpenGameArt o freesound, también solo CC0. OGG Vorbis para todo:
  bucle sin hueco al importar con `loop=true` (V3). Los créditos van en el `assets/CREDITS.md` que ya existe
  para todo `assets/` (spec pregunta 2 dejaba la ruta al plan): un solo archivo de créditos.
- **D13. Cambio de pista en mitad de un fundido**: la entrante pasa a saliente desde su ganancia actual y la
  saliente anterior se corta. Solo dos reproductores de música; un viaje rápido nunca suma tres pistas.
- **D14. Una voz del pool = un `AudioStreamPlayer` + un `AudioStreamPlayer3D`**, 8 voces en total (BALANCE §11,
  "8 SFX a la vez"). Cada disparo usa uno de los dos según `SoundData.positional`; la voz está ocupada si
  cualquiera suena. `AudioRules.pick_voice` trabaja sobre las 8 voces, no sobre reproductores.
- **D15. Viaje y construcción.** El primer viaje al arrancar no suena `travel` (no hay zona cargada); el viaje de
  reaparecer tras morir sí, porque sale de una zona cargada. `EventBus.structure_built` no lleva `player_uid`:
  en cooperativo (v2.0) la construcción de otro jugador sonaría aquí; se acepta en el PMV, de un jugador, y la
  spec que traiga el cooperativo le pondrá el `player_uid` (architecture §7, regla del bus).
- **D16. `UiSounds` conecta una vez**: `node_added` llega cada vez que un nodo vuelve a entrar en el árbol, así
  que comprueba `is_connected` antes de conectar `pressed`. El recorrido inicial de `root` solo conecta botones:
  no suena `ui_open` por las pantallas que ya están montadas al arrancar.

- **D17. Atenuación por sonido** (decisión del usuario en T-023-01, 2026-12-02): con el `unit_size` de 10 m por
  defecto, un sonido posicional suena a -6 dB a 19,9 m y se corta en seco en `max_distance` (V5).
  `SoundData.unit_size_m` es mezcla, no balance (como `volume_db`): empieza en 3 m (unos -16 dB en el borde) y se
  ajusta de oído en M1. `SoundPlayerSetup` lo pone en el `AudioStreamPlayer3D` junto con `max_distance` de
  `AudioConfigData`.

## 4. Datos

| Recurso / `.tres` | Campos | Valores desde |
|---|---|---|
| `resources/audio/audio_config.tres` (`AudioConfigData`) | `sfx_voices` 8, `music_fade_s` 1.5, `step_interval_walk_s` 0.5, `step_interval_run_s` 0.33, `groan_interval_min_s` 6.0, `groan_interval_max_s` 12.0, `positional_max_distance_m` 20.0 | BALANCE §11 ("Audio") |
| `resources/audio/sounds/<id>.tres` (`SoundData`) × 18 | `bus = SFX`; `positional` según la tabla de la spec §3 (`hit_impact`, `zombie_death`, `machine_death`, `generator_hum`, `zombie_groan`); `plays_while_frozen` según D6; `volume_db`; `unit_size_m` 3.0 en los posicionales (V5, D17) | Spec §3; el nivel de mezcla no es balance (BALANCE §11): 0 dB y se ajusta de oído en M1 |
| `resources/audio/music/<id>.tres` (`MusicTrackData`) × 3 | `bus = Music`, `volume_db` | Spec §3; mezcla de oído |
| `resources/enemies/zombie_slow.tres`, `zombie_fast.tres` | `death_sound_id = zombie_death`, `idle_sound_id = zombie_groan` | Spec §3, pregunta 4 |
| `resources/enemies/hostile_robot_basic.tres` | `death_sound_id = machine_death`, `idle_sound_id = ""` | Spec §3 |
| `resources/zones/base.tres`, `green_zone.tres` | `music_track_id = base` / `farm` | R-023-10 |

Ningún número de juego nuevo fuera de BALANCE §11. El valor 0.33 s es el de BALANCE tal cual.

## 5. Verificación

### 5.1 Requisitos

| Requisito | Test (`game/tests/…`) o paso manual |
|---|---|
| R-023-01 | `unit/test_project_settings.gd::test_r_023_01_audio_manager_autoload`; `integration/test_audio_manager.gd::test_r_023_01_play_sfx_and_music` |
| R-023-02 | `unit/test_audio_catalog.gd::test_r_023_02_ids_unique_and_indexed`; `unit/test_audio_conventions.gd::test_r_023_02_no_audio_path_in_scripts` (ningún `res://assets/audio` en `scripts/` ni `scenes/*.gd`) |
| R-023-03 | `integration/test_audio_manager.gd::test_r_023_03_unknown_sound_errors_and_plays_nothing`, `test_r_023_03_unknown_track_keeps_music` |
| R-023-04 | `unit/test_audio_catalog.gd::test_r_023_04_every_spec_id_has_a_stream` (la lista de la spec escrita en el test, no leída de `AudioIds`) |
| R-023-05 | `unit/test_audio_catalog.gd::test_r_023_05_sounds_on_sfx_tracks_on_music`; `integration/test_audio_manager.gd::test_r_023_05_voice_uses_sound_bus` |
| R-023-06 | `unit/test_audio_rules.gd::test_r_023_06_*` (libre, todas ocupadas → la más antigua, pool vacío); `integration/test_audio_manager.gd::test_r_023_06_pool_size_and_reuse_oldest` (8 voces; posicionales y no posicionales comparten el límite, D14) |
| R-023-07 | `unit/test_music_crossfade.gd::test_r_023_07_*` (misma pista, cambio con fundido, silencio, petición a mitad); `integration/test_audio_manager.gd::test_r_023_07_same_track_not_restarted`, `test_r_023_07_crossfade_over_fade_time` (con `advance_fade`) |
| R-023-08 | `unit/test_audio_catalog.gd::test_r_023_08_tracks_and_loops_loop` (`AudioStreamOggVorbis.loop` en pistas, `ambient_wind` y `generator_hum`) |
| R-023-09 | `integration/test_main_menu.gd::test_r_023_09_main_menu_asks_menu_track` (con el doble de cambio de escena) |
| R-023-10 | `integration/test_audio_feedback.gd::test_r_023_10_track_by_zone_kind`, `test_r_023_10_track_kept_during_loading`; `unit/test_audio_conventions.gd::test_r_023_10_zone_tracks` |
| R-023-11 | `integration/test_audio_feedback.gd::test_r_023_11_death_fades_music_respawn_brings_base` |
| R-023-12 | `integration/test_audio_feedback.gd::test_r_023_12_game_menu_keeps_music` |
| R-023-13 | `integration/test_audio_feedback.gd::test_r_023_13_swing_sounds_also_on_miss` |
| R-023-14 | `integration/test_audio_feedback.gd::test_r_023_14_hit_impact_at_each_enemy`, `::test_r_023_14_killing_hit_has_no_impact` |
| R-023-15 | `integration/test_audio_feedback.gd::test_r_023_15_hit_received_sounds` |
| R-023-16 | `integration/test_enemy_voice.gd::test_r_023_16_death_sound_of_enemy_data_at_position`; `unit/test_audio_conventions.gd::test_r_023_16_enemy_death_sounds` |
| R-023-17 | `integration/test_audio_feedback.gd::test_r_023_17_player_death_once_local_only` |
| R-023-18 | `integration/test_audio_feedback.gd::test_r_023_18_battery_low`, `_piece_broken`, `_level_up` (una vez por hecho) |
| R-023-19 | `integration/test_audio_feedback.gd::test_r_023_19_sonar_pulse` |
| R-023-20 | `integration/test_audio_feedback.gd::test_r_023_20_craft_repair_build_sound_once` |
| R-023-21 | `integration/test_audio_feedback.gd::test_r_023_21_loading_a_world_plays_no_fact_sound` (Mundo guardado con XP alta, batería baja y equipo: ninguno de `level_up`, `battery_low`, `piece_broken`) |
| R-023-22 | `unit/test_step_cadence.gd::test_r_023_22_*` (andar, correr, parado, cambio de marcha); `integration/test_audio_feedback.gd::test_r_023_22_no_steps_while_frozen` |
| R-023-23 | `integration/test_audio_feedback.gd::test_r_023_23_travel_sounds_once`, `test_r_023_23_no_travel_sound_at_start_up` (D15) |
| R-023-24 | `integration/test_ui_sounds.gd::test_r_023_24_enabled_button_clicks`, `_disabled_button_silent`, `_attack_button_silent`, `_button_added_later_clicks`, `_button_reentering_clicks_once` (D16) |
| R-023-25 | `integration/test_ui_sounds.gd::test_r_023_25_screen_open_sounds_once`, `_game_menu_open_sounds`, `_no_open_sound_at_start` (D16) |
| R-023-26 | `integration/test_looping_sound.gd::test_r_023_26_each_zone_has_wind_playing`, `_wind_gone_after_unload` |
| R-023-27 | `integration/test_looping_sound.gd::test_r_023_27_placed_generator_hums`, `_preview_does_not_hum` |
| R-023-28 | `unit/test_audio_rules.gd::test_r_023_28_groan_interval_in_range_seeded`; `integration/test_enemy_voice.gd::test_r_023_28_groans_repeat_and_stop_on_death`, `_hostile_robot_never_groans`, `_same_seed_same_intervals` |
| R-023-29 | `unit/test_camera_rig.gd::test_r_023_29_listener_is_current_at_target`; `integration/test_audio_manager.gd::test_r_023_29_positional_voice_max_distance`; M1 (más fuerte cerca, nada a más de 20 m) |
| R-023-30 | `integration/test_audio_manager.gd::test_r_023_30_world_paused_keeps_interface_and_music`; `integration/test_looping_sound.gd::test_r_023_30_loop_pauses_with_world` (V1) |
| R-023-31 | `integration/test_audio_feedback.gd::test_r_023_31_travel_stops_world_voices`, `_exit_to_menu_stops_world_voices` |
| R-023-32 | `integration/test_audio_manager.gd::test_r_023_32_background_mutes_and_restores` (también con `Master` ya silenciado al 0 % y con dos `APPLICATION_PAUSED` seguidos, D3); M2 en Android |
| R-023-33 | Revisión del diff por `architecture-guardian` (DoD): ningún `AudioManager.` en `scripts/components/`, `scripts/systems/` ni `EventBus`; `unit/test_audio_conventions.gd::test_r_023_33_no_audio_calls_in_rules` (búsqueda de `AudioManager` en esas carpetas) |
| R-023-34 | `integration/test_audio_feedback.gd::test_r_023_34_other_robot_facts_silent` (un segundo robot no enlazado golpea, sube de nivel y muere) |
| R-023-35 | `unit/test_audio_conventions.gd::test_r_023_35_every_audio_file_has_credits` (como `test_hud.gd` con los iconos) |
| R-023-36 | Toda la suite corre en modo headless (driver de audio ficticio); `integration/test_audio_manager.gd::test_r_023_36_missing_stream_never_breaks` (un `SoundData` sin stream: `push_error`, nada suena, ningún estado de juego cambia) |
| R-023-37 | `unit/test_audio_conventions.gd::test_r_023_37_no_platform_checks_in_audio` (ningún `OS.has_feature` / `OS.get_name` en los scripts nuevos); M1 y M2 |

### 5.2 Tests existentes que cambian

- `unit/test_project_settings.gd`: nuevo test del autoload; los existentes no cambian.
- Los tests que arrancan `Main` o `MainMenu` ahora oyen música y sonidos: `before_each` de los tests nuevos
  llama a `AudioManager.stop_all()`; los existentes no comprueban audio y no cambian.
- `integration/test_main_menu.gd` y `integration/test_camera_rig.gd` (o el archivo de test que ya tenga cada
  clase) ganan los tests de R-023-09 y R-023-29; `unit/test_audio_conventions.gd` reúne las comprobaciones sobre
  carpetas y datos que no son de una clase (como `test_project_settings.gd`).
- **Determinismo (P13, V7)**: los tests del pool y del fundido nunca esperan a `finished` ni al reloj. Usan un
  `AudioStreamWAV` generado en el test, más largo que el test, y `advance_fade` para el fundido: ninguna voz
  termina a mitad de un test aunque el driver ficticio mezcle.

### 5.3 Pasos manuales

- **M1 (PC, build de depuración)**: el menú tiene música; "Continuar" → al entrar en la base cambia con fundido;
  al ir a la zona verde, otra con fundido y la de la base sigue durante la carga. En la zona: golpe al aire,
  impacto, daño recibido, muerte de zombie y de robot hostil, pasos al andar y más rápidos con Shift, viento,
  gemidos más fuertes cerca y nada a más de ~20 m, izquierda y derecha como en pantalla. Batería baja, pieza
  rota (depuración), subida de nivel ("Level up" del menú de depuración), sonar, craftear, reparar, construir,
  botones y pantallas suenan una vez cada uno; el botón de ataque no hace click. "•••" para viento, gemidos y
  pasos pero no la música. Empujar contra una pared suena a pasos (D5). Morir apaga la música y vuelve la de la base. "Salir al menú" no deja sonidos de la
  zona. Los tres deslizadores de Opciones cambian lo que suena y 0 % silencia. Ajustar `volume_db` de cada
  `.tres` de oído.
- **M2 (Android, APK debug)**: lo mismo de M1 en el móvil; pasar a segundo plano calla todo y al volver la música
  sigue; FPS sin cambio apreciable en la zona con 6-8 zombies (P12).

## 6. Check de constitución

| Principio | Cumple | Nota |
|---|---|---|
| P1 Spec primero | ✅ | Spec 023 *Aprobado* |
| P2 Una fuente de verdad | ✅ | Números en `audio_config.tres` desde BALANCE §11; mezcla solo en cada `.tres`; ids en `AudioIds` y en los datos; un `SoundPlayerSetup` para pool y bucles; un `CREDITS.md` |
| P3 Lógica separada | ✅ | `AudioRules`, `StepCadence`, `MusicCrossfade` puros en `scripts/systems/`, como la lógica pura de presentación que ya vive ahí (`ToastQueue`, `TipRules`, `NoticeRules`, `JoystickLogic`): no llaman a `AudioManager` ni son reglas de juego, así que no son "sistemas creados solo para el audio" de R-023-33. Los nodos solo escuchan y piden |
| P4 Estado por jugador | ✅ | `AudioManager` no guarda estado de ningún jugador; `AudioFeedback` se enlaza al robot local y filtra el `player_uid` de los hechos del bus |
| P5 Datos como recursos | ✅ | `SoundData`, `MusicTrackData`, `AudioConfigData`, `AudioCatalog` |
| P6 Señales | ⚠️ | Todo por señales existentes salvo `Robot.gait_changed`, nueva (D5): señal local de estado, ni evento del bus ni componente, admitida por R-023-33 tras su enmienda (2026-12-02). `UiSounds` usa `SceneTree.node_added` en lugar de añadir señales a `UIManager` (D9) |
| P7 Tipado | ✅ | Todo tipado; `Array[bool]`, `Array[int]`, `Array[StringName]` |
| P8 Plataforma | ✅ | Sin comprobaciones de plataforma (R-023-37); segundo plano por la notificación que `Main` ya usa |
| P9 Determinismo | ✅ | Gemidos con RNG sembrado desde la semilla del cerebro por un flujo nuevo (D10); nunca `randf()` global |
| P10 Servicios | ✅ | Sin dependencias externas; los placeholders son archivos CC0 del repo (TOOLING no aplica) |
| P11 i18n | ✅ | Ningún texto visible nuevo |
| P12 Presupuesto móvil | ✅ | Pool fijo de 8 voces creado una vez; bucles: 1 viento + hasta `max_count` generadores; gemidos por el pool. OGG comprimido; el tamaño del APK lo mide la Tarea 5.3 (spec §4). Medido en M2 |
| P13 Test primero | ✅ | Lógica pura antes que nodos (T-023-02); cada requisito con test o paso manual (§5.1) |
| P14 Alcance | ✅ | Solo la lista cerrada de la spec; sin música de combate ni pantalla de créditos |

## 7. Riesgos y alternativas descartadas

- **(verificar) en la documentación de Godot 4.7** (T-023-01), con el resultado anotado aquí antes de seguir:
  - **V1**: si un `AudioStreamPlayer`/`3D` se pausa solo cuando un antecesor pasa a
    `PROCESS_MODE_DISABLED` (`NOTIFICATION_PAUSED` o `NOTIFICATION_DISABLED`), y si `play()` suena dentro de un
    árbol deshabilitado. Si no, `LoopingSound` y `EnemyVoice` atienden esas notificaciones y pausan su
    reproductor (el test de R-023-30 lo comprueba en los dos casos).
  - **V2**: `AudioListener3D.make_current()`, y que un `AudioStreamPlayer3D` hijo de un nodo no 3D bajo `/root`
    (el autoload) usa el `World3D` y el oyente del viewport raíz.
  - **V3**: la opción de importación `loop` de OGG Vorbis y la propiedad `AudioStreamOggVorbis.loop`.
  - **V4**: si Godot en Android ya calla el audio al pasar a segundo plano (D3 se mantiene igual).
  - **V5**: `AudioStreamPlayer3D.max_distance`, `attenuation_model` y `unit_size`: más fuerte cerca y silencio
    más allá de la distancia máxima.
  - **V6**: `SceneTree.node_added` se emite para cada nodo que entra al instanciar una escena.
  - **V7**: `AudioStreamPlayer.finished` no se emite con `stop()`, y qué hace con el driver ficticio del modo
    headless. El pool lleva su propio registro de ocupadas (libre al `finished` o al parar), así que un driver
    que nunca termina solo hace que se reutilice la más antigua: sigue sonando. Los tests no dependen de ello
    (§5.2).
  - **V8**: `AudioStreamPlayer(3D).stream_paused` (lo usa `set_world_paused`), que un `BaseButton` desactivado no
    emite `pressed` (D9) y `NOTIFICATION_APPLICATION_RESUMED` (el repo solo usa `PAUSED`).
- **Resultado de V1-V8 (T-023-01, 2026-12-02)**. Fuentes: referencia de clases de docs.godotengine.org
  "latest" (4.7) y, donde la documentación calla, una prueba con `--script` sobre el binario 4.7.2 headless.
  - **V1, parcial**: la documentación solo dice de `AudioStreamPlayer.stream_paused` que cambia solo "when
    [...] this node is paused". Probado: con una reproducción ya en marcha, poner un antecesor en
    `PROCESS_MODE_DISABLED` pone `stream_paused = true` en `AudioStreamPlayer` y en `AudioStreamPlayer3D`, y
    volver a `INHERIT` lo quita; los nodos reciben `NOTIFICATION_PAUSED`/`DISABLED` y `UNPAUSED`/`ENABLED`. Pero
    `play()` dentro de una rama ya deshabilitada suena sin pausa, y `AudioStreamPlayer3D.play()` no arranca hasta
    el siguiente fotograma de física, que deja `stream_paused` en `false` aunque se pusiera antes. Esto pasa de
    verdad: la zona entra bajo un `World` congelado durante el viaje. Por eso **`LoopingSound` atiende la pausa
    él mismo**: `start()` solo llama a `play()` si `can_process()`, y si no, lo recuerda y suena con
    `NOTIFICATION_UNPAUSED`; `NOTIFICATION_PAUSED` pone `stream_paused`. `EnemyVoice` no tiene reproductor
    (gemido y muerte van por el pool, plan §3): su temporizador corre en `_process` bajo `World` y se para con
    él. Un sonido del mundo que empieza en el mismo fotograma en que se congela el mundo puede sonar entero (un
    disparo corto); se acepta.
  - **V2, sí**: `make_current()` "will override the current camera's listener"; sin oyente actual se oye desde
    la cámara. Probado: un `AudioStreamPlayer3D` bajo un `Node` hijo de `/root` usa el `World3D` del viewport raíz
    (el juego no usa `SubViewport`).
  - **V3, sí**: `AudioStreamOggVorbis.loop` / `loop_offset` y la opción `loop` de `ResourceImporterOggVorbis`
    (`loop_offset` 0 repite el archivo entero). Un audio en bucle nunca emite `finished`.
  - **V4, no documentado**: la documentación no dice que Android calle el audio en segundo plano. D3 se mantiene;
    se comprueba en M2.
  - **V5, sí**: `max_distance` solo actúa si es > 0, y más allá "can no longer be heard at all".
    `attenuation_model` por defecto es `ATTENUATION_INVERSE_DISTANCE`, y `unit_size` (10 por defecto) es "the
    factor for the attenuation effect".
  - **V6, sí**: `node_added` "Emitted when the node enters this tree". Probado: al añadir una escena se emite para
    la raíz y para cada hijo.
  - **V7, sí**: `AudioStreamPlayer.finished` "is not emitted when calling stop(), or when exiting the tree".
    Probado: tampoco con `stop()` en `AudioStreamPlayer3D`, aunque su documentación no lo excluya. El registro
    propio del pool (D14) cubre los dos.
  - **V8, sí**: `BaseButton.press()`: "If disabled is true, nothing happens"; un botón desactivado no se puede
    pulsar. `NOTIFICATION_APPLICATION_RESUMED` y `PAUSED` existen y son "Specific to the Android and iOS
    platforms".
- **Bloqueante de la revisión, resuelto (2026-12-02)**: `Robot.gait_changed` (D5) contradecía la letra de
  R-023-33 ("existing signals"). El usuario eligió enmendar R-023-33 para admitir una señal local de estado de
  una entidad con un valor que ya calcula. Descartado: quitar la señal y leer la marcha por fotograma con un
  método nuevo de `Robot` (también API nueva), o derivarla de `robot.velocity` (sin distinguir andar de correr
  sin los stats privados del robot).
- **Descargas**: cada archivo necesita el visto bueno del usuario (D12). Si un id no tiene sonido CC0 adecuado,
  se para y se decide (spec pregunta 2), sin pasar a CC-BY.
- **Doble sonido al pulsar un botón que abre pantalla** (D9) → aceptado por la spec; si molesta en M1, se ajusta
  la mezcla de `ui_click`, no la regla.
- **`node_added` es global** → `UiSounds` filtra por `root.is_ancestor_of(node)` y por tipo; el coste es una
  comprobación por nodo que entra (enemigos del pool incluidos), despreciable.
- **Descartado: un evento `EventBus.sound_requested`** para que todo pida sonidos por el bus: añade un evento
  solo para el audio (R-023-33) y oculta quién decide.
- **Descartado: `SoundData` dentro de `DataCatalog`** (D2).
- **Descartado: un bus nuevo "Game" para el silencio en segundo plano**: cambiaría la disposición de buses de la
  spec 020 por un caso que D3 resuelve recordando el estado anterior.
- **Descartado: la cámara como oyente** (D4).
