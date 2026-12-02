# Tareas 023 — Audio: SFX, música y `AudioManager`

> Orden de ejecución. Cada tarea deja el proyecto compilando y los tests en verde, salvo los pasos de test
> primero, que dejan en rojo solo los tests nuevos de esa tarea. Marcar `[x]` al terminar.

- [ ] **T-023-01** Verificar en la documentación oficial de Godot 4.7 V1 a V7 del plan §7 y anotar el resultado
  en el plan; si V1 sale negativa, `LoopingSound` y `EnemyVoice` atienden la pausa ellos mismos (plan §7).
  Cubre: — (habilita R-023-08, R-023-22, R-023-24, R-023-25, R-023-29, R-023-30, R-023-32). Verifica: plan §7
  actualizado.
- [ ] **T-023-02** Test primero y lógica pura: `AudioRules` (`pick_voice`, `next_groan_interval_s`),
  `StepCadence`, `MusicCrossfade`, con `test_audio_rules.gd`, `test_step_cadence.gd`, `test_music_crossfade.gd`
  (`gut-test-writer`, spec 023, R-023-06, R-023-07, R-023-22, R-023-28). Cubre: R-023-06, R-023-07, R-023-22,
  R-023-28. Verifica: `test_r_023_06_*`, `test_r_023_07_*`, `test_r_023_22_*`, `test_r_023_28_*` unitarios.
- [ ] **T-023-03** Placeholders de audio (D12): proponer al usuario, para cada id de la spec §3, el archivo, el
  origen y el tamaño; descargar solo lo aprobado a una carpeta nueva y vacía fuera del proyecto, revisar y copiar
  a `assets/audio/sfx/<id>.ogg` y `assets/audio/music/<id>.ogg`; `loop=true` en el `.import` de las pistas,
  `ambient_wind` y `generator_hum`; reimportar; una columna "Author" nueva en la tabla de `assets/CREDITS.md` (las filas existentes, "Own
  work", con el autor del proyecto) y una fila por archivo. Cubre: R-023-35,
  R-023-08. Verifica: `--import` sin errores; filas en `CREDITS.md`.
- [ ] **T-023-04** Test primero y datos: `SoundData`, `MusicTrackData`, `AudioConfigData` (BALANCE §11),
  `AudioCatalog`, `AudioIds`, los 21 `.tres` y `audio_catalog.tres`; `test_audio_catalog.gd` (R-023-02, 04, 05, 08) y
  `test_audio_conventions.gd` (rutas de R-023-02, R-023-33, R-023-35, R-023-37, por búsqueda en carpetas). Cubre: R-023-02, R-023-04, R-023-05, R-023-08,
  R-023-33, R-023-35, R-023-37. Verifica: `unit/test_audio_catalog.gd`.
- [ ] **T-023-05** Test primero y autoload: `SoundPlayerSetup`, `AudioManager` (pool, música con
  `MusicCrossfade`, pausa y parada del mundo, segundo plano, getters de test), registro en `project.godot`;
  `test_audio_manager.gd` y el test del autoload. Cubre: R-023-01, R-023-03, R-023-05, R-023-06, R-023-07,
  R-023-29 (distancia), R-023-30, R-023-32, R-023-36. Verifica: `integration/test_audio_manager.gd`,
  `test_r_023_01_audio_manager_autoload`. Pool de 8 voces de dos reproductores (D14), `_backgrounded` (D3).
- [ ] **T-023-06** Bucles: `LoopingSound`, `%AmbientWind` en `base.tscn` y `farm_zone_green.tscn`, `%Hum` en
  `wind_generator.tscn` arrancado en `WindGenerator.bind_state`; `test_looping_sound.gd`. Cubre: R-023-26,
  R-023-27, R-023-30, R-023-31. Verifica: `integration/test_looping_sound.gd`.
- [ ] **T-023-07** Oyente: `%Listener` (`AudioListener3D`) en `camera_rig.tscn`, actual en `CameraRig._ready`.
  Cubre: R-023-29. Verifica: `integration/test_camera_rig.gd::test_r_023_29_listener_is_current_at_target`.
- [ ] **T-023-08** Test primero y hechos del robot y del mundo: `Robot.gait_changed`, `ZoneData.music_track_id`
  (+ `.tres`), `AudioFeedback` y su cableado en `main.tscn` / `main.gd` (`bind`, `set_world_frozen` en
  `_set_world_frozen`); `test_audio_feedback.gd` (`gut-test-writer`, spec 023, R-023-09 a R-023-23, R-023-29,
  R-023-31, R-023-34). Cubre: R-023-10 a R-023-15, R-023-17 a R-023-23, R-023-29, R-023-31, R-023-34.
  `set_world_frozen` válido antes de `bind`; sin sonido de viaje al arrancar (D15). Verifica: `integration/test_audio_feedback.gd` y la suite completa
  (`godot-runner`).
- [ ] **T-023-09** Enemigos: `EnemyData.death_sound_id` / `idle_sound_id` (+ `.tres`),
  `SeededRng.STREAM_ENEMY_VOICE`, `EnemyVoice` en `zombie.tscn` y `hostile_robot.tscn`, arranque en
  `Enemy.activate`; `test_enemy_voice.gd`. Cubre: R-023-16, R-023-28. Verifica:
  `integration/test_enemy_voice.gd`, `test_r_023_16_enemy_death_sounds` y `test_r_023_10_zone_tracks` (en
  `test_audio_conventions.gd`), `test_seeded_rng.gd` sin cambios.
- [ ] **T-023-10** Interfaz y menú: `UiSounds` en `main.tscn` (raíz `UI`) y `main_menu.tscn`, `AttackButton` en
  `silent_buttons`, `MainMenu` pide `AudioIds.TRACK_MENU`; `test_ui_sounds.gd` y R-023-09 en `test_main_menu.gd`; conexión única (D16). Cubre: R-023-09, R-023-24,
  R-023-25. Verifica: `integration/test_ui_sounds.gd`, `test_r_023_09_main_menu_asks_menu_track`.
- [ ] **T-023-11** Documentación: `specs/architecture.md` §5 (fila de `AudioManager`, D1), §6 (árbol: `AudioFeedback`,
  `UiSounds`, `%Listener`), §7 (quién escucha para el audio, `gait_changed`), §8 (el `AudioCatalog` aparte, D2). Cubre: R-023-33. Verifica: lectura.
- [ ] **T-023-12** M1 en PC (plan §5.3) y ajuste de `volume_db` de oído en los `.tres`. Cubre: R-023-29,
  R-023-37 y el criterio de hecho de la spec §5. Verifica: M1 correcta.
- [ ] **T-023-13** M2 en Android (plan §5.3). Cubre: R-023-32, R-023-37, P12. Verifica: M2 correcta.

## Cierre

- [ ] `godot-runner`, `i18n-auditor` y `balance-auditor` en paralelo, después `architecture-guardian`.
- [ ] `system-documenter spec 023` (`docs/systems/audio.md` y las páginas que cambian).
- [ ] Definición de hecho (constitución §4) revisada.
- [ ] ACTION_PLAN Tarea 4.3 (y los puntos de audio de 1.4, 2.7 y 4.2) marcados; `CLAUDE.md` "Repository state".
- [ ] Estado del spec actualizado en `spec.md` y en `specs/README.md §6`.
