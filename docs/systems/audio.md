# Audio

> Efectos de sonido y música: el autoload `AudioManager` solo reproduce lo que le piden; quien decide cuándo suena
> algo son nodos de presentación que escuchan hechos que el juego ya emite. Ninguna regla de juego depende del audio.
> Specs: [023](../../specs/023-audio/spec.md) · Última actualización: spec 023

## Piezas

| Pieza | Tipo | Archivo | Responsabilidad |
|---|---|---|---|
| `AudioManager` | Autoload (sin `class_name`) | `game/scripts/autoload/audio_manager.gd` | Catálogo, pool de 8 voces, música con fundido, pausa/parada de sonidos del mundo, silencio en segundo plano |
| `AudioCatalog` | Recurso | `game/scripts/data/audio_catalog.gd` | Sonidos y pistas por id, más `AudioConfigData`; aparte de `DataCatalog` |
| `SoundData`, `MusicTrackData`, `AudioConfigData` | Recursos | `game/scripts/data/` | Un sonido (stream, bus, mezcla, `positional`, `unit_size_m`, `plays_while_frozen`), una pista, los números de BALANCE |
| `AudioIds` | Constantes | `game/scripts/data/audio_ids.gd` | Los 18 ids de sonido y 3 de pista; el código nunca escribe un id suelto |
| `AudioRules` | Sistema puro | `game/scripts/systems/audio_rules.gd` | `pick_voice` (libre, o la más antigua) y `next_groan_interval_s` con RNG dado |
| `StepCadence` | Sistema puro | `game/scripts/systems/step_cadence.gd` | Cuándo suena un paso según la marcha y el tiempo |
| `MusicCrossfade` | Sistema puro | `game/scripts/systems/music_crossfade.gd` | Pista entrante y saliente y sus ganancias lineales |
| `SoundPlayerSetup` | Util estática | `game/scripts/util/sound_player_setup.gd` | Configura un reproductor plano o 3D desde un `SoundData` (lo comparten el pool y `LoopingSound`) |
| `AudioFeedback` | Nodo de `Main` | `game/scenes/feedback/audio_feedback.gd` | Hechos del robot local, `EventBus`, viaje, pasos y música de zona → `AudioManager` |
| `UiSounds` | Nodo (`Main/UI` y `MainMenu`) | `game/scenes/ui/ui_sounds.gd` | `ui_click` en cada botón activo bajo su raíz y `ui_open` al entrar una `UIScreen` |
| `LoopingSound` | Nodo 3D | `game/scenes/audio/looping_sound.gd` | Un bucle con reproductor propio: `%AmbientWind` en cada zona y `%Hum` en el generador |
| `EnemyVoice` | Nodo 3D de cada enemigo | `game/scenes/entities/enemy_voice.gd` | Gemido a intervalos con RNG sembrado y sonido de muerte, por el pool |
| `%Listener` | `AudioListener3D` de `CameraRig` | `game/scenes/camera/camera_rig.tscn` | Oyente en el origen del rig (el robot seguido), con el yaw de la cámara |

## Cómo funciona

1. `AudioManager._ready` crea dos reproductores de música y `use_catalog` carga `audio_catalog.tres`, valida el índice
   (`build_index`, un `push_error` por problema) y construye el pool: cada voz es un `AudioStreamPlayer` más un
   `AudioStreamPlayer3D`.
2. `play_sfx(id)` y `play_sfx_at(id, pos)` buscan el `SoundData`; id desconocido o tipo equivocado (posicional con
   `play_sfx`, o al revés) → `push_error` y no suena. `AudioRules.pick_voice` elige voz; con todas ocupadas roba la
   más antigua. La ocupación es un registro propio del pool (libre al `finished` o al parar).
3. `play_music(id)` pasa por `MusicCrossfade.request`: misma pista → nada; otra → fundido cruzado entre los dos
   reproductores; `&""` → fundido a silencio. `_process` avanza el fundido (`advance_fade` en tests).
4. `AudioFeedback.bind(robot, zone_loader)` escucha: `melee.swing_started` (`attack_swing`), `melee.hit_dealt`
   (`hit_impact` en el enemigo, salvo si el golpe lo mata: entonces solo suena su muerte), `hit_received`,
   `battery_low`, `piece_broken`, `level_up`, `sonar.pulsed`, `gait_changed` (guarda la marcha), y del bus
   `zone_changed`, `player_died`, `item_crafted`, `piece_repaired` y `structure_built`. Solo hechos, nunca señales de estado: cargar un mundo no suena.
5. Pasos: `_physics_process` alimenta `StepCadence` con la última marcha; no cuenta con el mundo congelado.
6. Música: `zone_changed` pide el `music_track_id` del `ZoneData`; durante la pantalla de carga sigue la anterior.
   `MainMenu._ready` pide la pista `menu`. `player_died` local suena `player_death` y funde la música a silencio; la
   pista de la base vuelve con el `zone_changed` del viaje de reaparecer.
7. Mundo congelado: `Main._set_world_frozen` llama a `AudioFeedback.set_world_frozen`, que llama a
   `AudioManager.set_world_paused`: pausa las voces con `plays_while_frozen = false`; un sonido del mundo pedido en
   pausa no suena. La música y la interfaz no se pausan. Los bucles y gemidos viven bajo `World` y se congelan solos
   (`LoopingSound` atiende `NOTIFICATION_PAUSED`/`UNPAUSED` él mismo).
8. Descarga: `travel_started` con una zona cargada → `stop_world_sounds` y `travel`. `AudioFeedback._exit_tree`
   (salir al menú) quita la pausa y para los sonidos del mundo; los bucles y `EnemyVoice` se van con su escena.
9. Segundo plano: `NOTIFICATION_APPLICATION_PAUSED` silencia el bus `Master` y recuerda si ya lo estaba (el 0 % de
   Opciones); `RESUMED` lo restaura. Nada se para.
10. `EnemyVoice.start(data, seed)` lo llama `Enemy.activate` con una semilla derivada de `brain_seed`
    (`SeededRng.STREAM_ENEMY_VOICE`); al morir (`health.died`) suena `death_sound_id` en su posición por el pool.

## Datos

| Recurso | Clase | Valores desde |
|---|---|---|
| `resources/audio/audio_catalog.tres` | `AudioCatalog` | Lista a mano los 18 `SoundData` (`resources/audio/sounds/`) y 3 `MusicTrackData` (`music/`) |
| `resources/audio/audio_config.tres` | `AudioConfigData` | [BALANCE §11, "Audio"](../../BALANCE.md): voces, fundido, pasos, gemidos, distancia máxima |
| `EnemyData.death_sound_id`, `idle_sound_id` | Campos de `resources/enemies/*.tres` | Dato por enemigo; el robot hostil no gime |
| `ZoneData.music_track_id` | Campo de `resources/zones/*.tres` | `base` y `farm` |
| `assets/audio/sfx/<id>.ogg`, `music/<id>.ogg` | OGG; `loop=true` en pistas, `ambient_wind` y `generator_hum` | Placeholders CC0; origen y autor en `game/assets/CREDITS.md` |

`volume_db` y `unit_size_m` de cada sonido son mezcla, no balance: se ajustan de oído y viven solo en su `.tres`.

## Decisiones

| Decisión | Por qué | Fuente |
|---|---|---|
| `AudioManager` solo reproduce; no escucha el bus ni señales de entidades | No debe decidir cuándo suena algo ni saber cuál es el robot local | [plan D1](../../specs/023-audio/plan.md), R-023-01, R-023-33 |
| Catálogo propio, no `DataCatalog` | El audio es presentación y nunca viaja a un servidor | [plan D2](../../specs/023-audio/plan.md) |
| Sin `set_volume`: los sonidos van a los buses `SFX` y `Music` | Los volúmenes ya son de Opciones | R-023-05, [device_settings.md](device_settings.md) |
| Silencio en segundo plano sobre `Master`, recordando su estado | `SettingsApplier` también usa el mudo para el 0 % | [plan D3](../../specs/023-audio/plan.md) |
| Oyente en el robot, no en la cámara | La cámara está a 20 m: todo sonaría al límite | [plan D4](../../specs/023-audio/plan.md), R-023-29 |
| `Robot.gait_changed` (señal de estado) para los pasos | Reutiliza la marcha que el robot ya calcula; R-023-33 se enmendó para admitirla | [plan D5](../../specs/023-audio/plan.md), R-023-33 |
| El mundo congelado pausa las voces del pool por orden de `Main` | Las voces viven en el autoload, fuera de `World` | [plan D6, D7](../../specs/023-audio/plan.md), R-023-30, R-023-31 |
| Bucles como nodos de escena, no en el pool | El pool es para disparos sueltos; un bucle se va con su zona | [plan D8](../../specs/023-audio/plan.md) |
| `UiSounds` sigue `SceneTree.node_added` en su raíz | Ni `UIManager` ni cada botón llevan código de audio | [plan D9, D16](../../specs/023-audio/plan.md) |
| Una voz = un reproductor plano + uno 3D | Un solo límite de 8 voces para ambos tipos | [plan D14](../../specs/023-audio/plan.md) |
| Atenuación con `unit_size_m` por sonido | Con 10 m por defecto se corta en seco al llegar al máximo | [plan D17](../../specs/023-audio/plan.md) |
| Sin sonido de viaje en el primer viaje; `structure_built` sin `player_uid` | No hay zona cargada; el bus no lleva uid todavía (co-op, v2.0) | [plan D15](../../specs/023-audio/plan.md) |

## Relación con otros sistemas

Usa: [device_settings.md](device_settings.md) (buses y volúmenes), [movement.md](movement.md) (`gait_changed`, listener),
[combat.md](combat.md) (`swing_started`, `hit_dealt`), [enemies.md](enemies.md) (`EnemyVoice`), [travel.md](travel.md)
(`travel_started`, `zone_changed`), [ui.md](ui.md) (`UIScreen`), [sonar.md](sonar.md) (`pulsed`),
[wind_generator_chests.md](wind_generator_chests.md) (zumbido). Lo usan: `Main`, `MainMenu` ([main_menu.md](main_menu.md)).

## Trampas y límites

- Un `LoopingSound` que arranca dentro de una rama congelada no suena hasta descongelar (`play()` no se pausa solo);
  la zona entra congelada durante el viaje.
- La vista previa de colocación del generador nunca hace `bind_state`: no zumba.
- Un botón que abre una pantalla suena dos veces (`ui_click` y `ui_open`), a propósito.
- Empujar contra una pared suena a pasos: la marcha sale de la intención, como el gasto de batería.
- Los tests de audio nunca esperan a `finished` ni al reloj: usan streams largos y `advance_fade`.
- Pendientes (T-023-12, T-023-13): ajuste de mezcla de oído en PC y prueba en Android del segundo plano. Sin
  música de combate, sin sonidos de ataque ni pasos de enemigos ([spec §4](../../specs/023-audio/spec.md)).
- Los archivos de audio son placeholders: reemplazar uno exige actualizar su fila de `CREDITS.md` (lo vigila un test).

## Cómo extenderlo

- **Sonido nuevo**: id en `AudioIds`, `SoundData` en `resources/audio/sounds/`, entrada en `audio_catalog.tres`,
  archivo OGG y fila en `CREDITS.md`; pedirlo desde el nodo de presentación que escucha el hecho.
- **Pista nueva**: `MusicTrackData` con `loop=true`, y `music_track_id` en el `ZoneData`.
- **Enemigo con voz**: `death_sound_id` / `idle_sound_id` en su `EnemyData`; sin código.
- **Bucle en una escena**: nodo `LoopingSound` con `sound_id`.

## Tests

| Archivo (`game/tests/`) | Verifica |
|---|---|
| `unit/test_audio_rules.gd`, `test_step_cadence.gd`, `test_music_crossfade.gd` | Voz libre o más antigua, intervalo de gemido sembrado, cadencia de pasos y fundido |
| `unit/test_audio_catalog.gd` | Ids únicos, cada id de la spec con stream, buses, bucles y config frente a BALANCE |
| `unit/test_audio_conventions.gd` | Sin rutas de audio ni `AudioManager` en reglas, sin chequeos de plataforma, créditos, pistas de zona y sonidos de muerte |
| `integration/test_audio_manager.gd` | Pool, id desconocido, misma pista sin reinicio, fundido, pausa del mundo, segundo plano, stream ausente |
| `integration/test_audio_feedback.gd` | Un sonido por hecho, nada al cargar, solo el robot local, pasos, viaje y música por zona |
| `integration/test_ui_sounds.gd`, `test_looping_sound.gd`, `test_enemy_voice.gd` | Click y apertura; viento y zumbido; gemido y muerte con RNG sembrado |
| `unit/test_camera_rig.gd`, `integration/test_main_menu.gd`, `unit/test_project_settings.gd` | `%Listener` actual; el menú pide su pista; el autoload registrado |
