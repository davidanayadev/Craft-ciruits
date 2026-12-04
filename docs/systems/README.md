# Documentación de sistemas — CyberScrap

> Cómo funciona **hoy** el código ya implementado, organizado por sistema y no por spec, con enlaces al porqué.
> Para consultar como programador qué se ha hecho, dónde está y por qué se hizo así.

## Qué es y qué no es

| Esta carpeta | Dónde vive lo demás |
|---|---|
| Cómo funciona cada sistema de punta a punta: clases, escenas, recursos, flujo y señales | — |
| Por qué es así: **enlaces** a requisitos, planes, ADRs y arquitectura, con una frase de resumen | El porqué completo sigue en `specs/NNN-*/`, `specs/decisions/` y `specs/architecture.md` |
| Trampas conocidas, cómo extenderlo y qué tests lo cubren | — |
| — | **Números**: `BALANCE.md` (aquí solo se cita la sección) |
| — | **Requisitos**: `spec.md` de cada spec (aquí solo se citan sus IDs) |
| — | **Firma de cada método**: los docstrings `##` del código |
| — | **Teclas de PC y candidatas**: [../controls.md](../controls.md) |

Si una página y el código no coinciden, manda el código y la página se corrige. Si el código no coincide con su
spec o su plan, es un hallazgo: se anota en la página y se avisa, no se documenta como si fuera lo previsto.

Las páginas las escribe y actualiza el subagente `system-documenter` al cerrar cada spec (`/sdd-implement`).

## Estructura de una página

Archivo `docs/systems/<sistema>.md` (`snake_case`), prosa en español e identificadores en inglés. Objetivo: menos
de 150 líneas.

```markdown
# <Sistema>

> Una o dos frases: qué hace y para qué sirve en el juego.
> Specs: [NNN](../../specs/NNN-slug/spec.md), … · Última actualización: spec NNN

## Piezas
| Pieza | Tipo | Archivo | Responsabilidad |
(clase de sistema, componente, escena, recurso .tres, autoload, pantalla…)

## Cómo funciona
Flujo de punta a punta en pasos numerados: qué lo dispara, quién llama a quién, qué señales se emiten y
quién las escucha. Un diagrama corto en texto si ayuda.

## Datos
Recursos que lo configuran (`.tres` y su clase) y la sección de BALANCE.md de cada valor. Sin copiar números.

## Decisiones
| Decisión | Por qué | Fuente |
(una frase por decisión; la fuente es un R-NNN-XX, una sección de plan.md, un ADR o architecture.md §x)

## Relación con otros sistemas
Qué usa y quién lo usa, con enlace a la página del otro sistema.

## Trampas y límites
Lo que es fácil hacer mal, lo que todavía no existe (y qué spec lo traerá).

## Cómo extenderlo
Dónde tocar para el cambio típico (por ejemplo, un enemigo o un ítem nuevo).

## Tests
Archivos de test que lo cubren y qué verifica cada uno.
```

Si el porqué de algo no está escrito en ninguna fuente, se pone **"Sin documentar"**; no se deduce ni se inventa.

## Índice

| Sistema | Página | Specs | Código principal |
|---|---|---|---|
| Base del proyecto | [foundation.md](foundation.md) | 001, 007 | `game/project.godot`, `tools/run_tests.sh`, `tools/check_scripts.gd`, `.github/workflows/ci.yml` |
| Catálogo de datos y autoloads | [data_catalog.md](data_catalog.md) | 004, 005, 006, 007, 008, 009, 010, 011, 012, 017 | `EventBus`, `DataRegistry`, `GameManager`, `DataCatalog`, `ActionResult` |
| Movimiento y cámara | [movement.md](movement.md) | 002, 007, 009, 015, 018, 020 | `Robot`, `PlayerInput`, `LocomotionSystem`, `JoystickLogic`, `FloatingJoystick`, `CameraRig` |
| Batería | [battery.md](battery.md) | 003, 007, 008, 010, 012, 015 | `BatteryComponent` (`set_base_maximum`, `set_maximum_bonus`, `set_drain_rates`, `is_low`), `BatteryConfigData` |
| Mundo y zonas | [world_zones.md](world_zones.md) | 004, 006, 008, 009, 010, 013, 016 | `Main`, `FarmZone`, `ZoneData`, `ZonePopulation` (`pick_box_markers`), `SeededRng`, `ZoneMemory`, `GameManager` (Mundo y visitas), `Zone` |
| Interacción | [interaction.md](interaction.md) | 004, 008, 009, 015 | `InteractableComponent`, `InteractorComponent` |
| Botín | [loot.md](loot.md) | 004, 005, 008, 010, 012, 013, 016, 017 | `LootBox`, `LootSystem` (`roll_piece`, `roll_enemy_drop`), `LootTableData`, `PieceDropData`, `ItemData` |
| Inventario | [inventory.md](inventory.md) | 005, 008, 009, 010, 011, 012, 013, 014, 015, 017, 022 | `InventoryComponent`, `InventoryRules`, `ItemStack`, `QuantitySelector`, `ContainerScreen`, `InventorySlotView`, `InventoryScreen` |
| Interfaz (UI) | [ui.md](ui.md) | 002, 003, 005, 007, 008, 009, 010, 011, 012, 013, 015, 017, 018, 019, 020, 022 | `UIManager` (`close`), `EquipmentPanel`, `UIScreen`, `ContainerScreen`, `InventoryScreen`, `Hud`, `SafeArea`, `PieceIndicator`, `DurabilityBar`, `NoticeLog`, `NoticeRules`, `NoticeCatalogData`, `ToastQueue`, `ToastStack`, `ToastView`, `GameMenuScreen`, `GameMenuFlow`, `NoticeScreen`, `TransferScreen`, `AttackButton`, `QuantitySelector` |
| Enemigos (zombies y robot hostil) | [enemies.md](enemies.md) | 006, 007, 008, 010, 016, 021 | `Enemy`, `EnemySpawner` (`Population`, `rules_for`), `HealthComponent`, `HurtboxComponent`, `EnemyBrain`, `PieceDropData`, `ObjectPool` |
| Combate y XP | [combat.md](combat.md) | 007, 008, 009, 010, 014, 015, 016, 017 | `MeleeAttackComponent` (`set_attack`), `CombatSystem`, `HurtboxComponent`, `ExperienceComponent`, `CombatFeedback` |
| Muerte y objetos caídos | [death.md](death.md) | 008, 009, 010, 011, 015, 018 | `DeathController`, `RulesetData`, `DroppedItem`, `DroppedItemSpawner`, `DroppedItemFlow`, `DroppedItemRules`, `ITimeService`, `TransferScreen` |
| Viaje entre zonas | [travel.md](travel.md) | 009, 010, 016, 018, 020 | `ZoneLoader`, `Zone`, `ExitPoint`, `LoadingScreen`, `LocationComponent`, `GameManager` (zona actual) |
| Base, construcción y estación de carga | [base.md](base.md) | 009, 010, 011, 012, 022 | `BaseZone`, `BaseStructures`, `BuildGrid`, `BuildFlow`, `PlacementScreen`, `BenchBuildSection`, `RepairBench`, `ChargingStation` |
| Crafteo y reparación en el banco | [crafting.md](crafting.md) | 009, 011, 015, 017 | `CraftingSystem` (`check_repair_stack`), `RepairBench`, `BenchScreen`, `BenchEntry`, `PieceData`, `RepairCostData`, `InventoryComponent.craft/repair` |
| Guardado (Perfil, Mundo y tienda) | [save.md](save.md) | 010, 011, 012, 013, 015, 017, 020 | `SaveManager`, `SaveFlow`, `ISaveStore`, `LocalSaveStore`, `SaveCodec`, `SaveMigrations`, `SaveDocuments`, `ProfileData`, `IStore`, `LocalStore` |
| Nivel de chasis | [chassis_level.md](chassis_level.md) | 014, 017, 018 | `ChassisLevelSystem` (`level_progress`), `ChassisLevelData`, `ExperienceComponent` (`level_changed`, `level_up`), `Robot._on_level_changed`, `DebugHud` |
| Generador eólico, baterías portátiles y cofres | [wind_generator_chests.md](wind_generator_chests.md) | 012 | `StructureStates`, `WindGeneratorComponent`, `WindGeneratorRules`, `WindGenerator`, `StorageChest`, `StructureUseFlow`, `ConsumableRules` |
| Stats del robot | [stats.md](stats.md) | 015, 017 | `StatIds`, `StatModifier`, `RobotBaseStatsData`, `StatsCalculator`, `StatsComponent`, `Robot._apply_stats` |
| Equipo, desgaste y rotura | [equipment.md](equipment.md) | 015, 017, 018 | `EquipmentComponent`, `DurabilityBar`, `DegradationSystem`, `PieceData` (`slot_type`, `modifiers`), `DurabilityDisplayData`, `EquipmentPanel`, `InventoryComponent.exchange_slot` |
| Recuerdos y huecos del Core | [engrams.md](engrams.md) | 017 | `EngramData`, `EngramRules`, `EngramComponent`, `BenchEngramSection`, `ChassisLevelData` (`level_engrams`, `opens_core_slot`), `Robot.get_active_engram_slots` |
| Fuentes de XP y loot sin reclamar | [xp_sources.md](xp_sources.md) | 017 | `XpRewardData`, `ExperienceComponent` (`reward_craft/repair/loot`), `ItemStack.unclaimed_loot`, `InventoryComponent` (`claims_loot`, `loot_claimed`), `EventBus.loot_claimed` |
| Sonar | [sonar.md](sonar.md) | 018 | `SonarComponent`, `SonarTargetComponent`, `SonarRules`, `SonarContact`, `SonarConfigData`, `SonarView`, `PlayerInput.press_sonar_pulse` |
| Menú principal y cambio de escena | [main_menu.md](main_menu.md) | 020 | `MainMenu`, `Main` (`start_world_id`, `start_new_world`, `change_scene`), `ConfirmScreen`, `SceneSwitchDouble` |
| Lista de mundos y límites | [worlds.md](worlds.md) | 020 | `SaveManager` (`list_worlds`, `create_new_world`, `discard_world`, `close_world`), `WorldListRules`, `WorldSummary`, `WorldLimitData`, `WorldListScreen` |
| Pausa en el menú de juego | [pause_menu.md](pause_menu.md) | 018, 020 | `GameMenuFlow`, `GameMenuScreen`, `UIManager.unhandled_back`, `Main` (`_FREEZE_PAUSE`) |
| Opciones del dispositivo | [device_settings.md](device_settings.md) | 020 | `DeviceSettings`, `SettingsRules`, `SettingsApplier`, `OptionsScreen`, `options.tres`, `default_bus_layout.tres` |
| Audio (SFX y música) | [audio.md](audio.md) | 023 | `AudioManager`, `AudioCatalog`, `AudioRules`, `StepCadence`, `MusicCrossfade`, `AudioFeedback`, `UiSounds`, `LoopingSound`, `EnemyVoice` |
| Pantalla de carga | [loading_screen.md](loading_screen.md) | 009, 020 | `LoadingScreen`, `ZoneLoader.load_progressed`, `TipRules`, `LoadingTipsData` |
