extends GutTest
## Checks over folders and data that belong to no single class (spec 023):
## no audio file paths in code (R-023-02), no audio calls in rules (R-023-33),
## credits for every audio file (R-023-35) and no platform checks in the audio
## scripts (R-023-37). Comments are ignored so documentation can name them.

const GAME_CODE_DIRS: Array[String] = ["res://scripts", "res://scenes"]
const RULE_DIRS: Array[String] = ["res://scripts/components", "res://scripts/systems"]
const EVENT_BUS_PATH := "res://scripts/autoload/event_bus.gd"
const AUDIO_DIR := "res://assets/audio"
const CREDITS_PATH := "res://assets/CREDITS.md"
## The scripts spec 023 adds that play or set up sound.
const AUDIO_SCRIPTS: Array[String] = [
	"res://scripts/autoload/audio_manager.gd",
	"res://scripts/data/sound_data.gd",
	"res://scripts/data/music_track_data.gd",
	"res://scripts/data/audio_config_data.gd",
	"res://scripts/data/audio_catalog.gd",
	"res://scripts/data/audio_ids.gd",
	"res://scripts/systems/audio_rules.gd",
	"res://scripts/systems/step_cadence.gd",
	"res://scripts/systems/music_crossfade.gd",
	"res://scripts/util/sound_player_setup.gd",
	"res://scenes/feedback/audio_feedback.gd",
	"res://scenes/ui/ui_sounds.gd",
	"res://scenes/audio/looping_sound.gd",
	"res://scenes/entities/enemy_voice.gd",
]


func _collect(dir_path: String, extension: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(dir_path):
		if file.ends_with(extension):
			found.append(dir_path.path_join(file))
	for dir: String in DirAccess.get_directories_at(dir_path):
		found.append_array(_collect(dir_path.path_join(dir), extension))
	return found


## "path line N" for each code line (comments stripped) that contains needle.
func _lines_with(paths: PackedStringArray, needle: String) -> PackedStringArray:
	var hits: PackedStringArray = PackedStringArray()
	for path: String in paths:
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for i: int in lines.size():
			if lines[i].get_slice("#", 0).contains(needle):
				hits.append("%s line %d" % [path, i + 1])
	return hits


func test_r_023_02_no_audio_path_in_scripts() -> void:
	var scripts: PackedStringArray = PackedStringArray()
	for dir: String in GAME_CODE_DIRS:
		scripts.append_array(_collect(dir, ".gd"))
	assert_gt(scripts.size(), 0, "game scripts found")
	assert_eq(_lines_with(scripts, AUDIO_DIR), PackedStringArray(), "code names sounds by id, never by path")


func test_r_023_33_no_audio_calls_in_rules() -> void:
	var scripts: PackedStringArray = PackedStringArray([EVENT_BUS_PATH])
	for dir: String in RULE_DIRS:
		scripts.append_array(_collect(dir, ".gd"))
	assert_eq(_lines_with(scripts, "AudioManager"), PackedStringArray(), "no rule or event plays sound")


func test_r_023_35_every_audio_file_has_credits() -> void:
	var credits: String = FileAccess.get_file_as_string(CREDITS_PATH)
	var files: PackedStringArray = _collect(AUDIO_DIR, ".ogg")
	assert_gt(files.size(), 0, "audio files exist")
	for path: String in files:
		var relative: String = path.trim_prefix("res://assets/")
		assert_true(credits.contains("`%s`" % relative), "%s has a row in CREDITS.md" % relative)


func test_r_023_37_no_platform_checks_in_audio() -> void:
	var scripts: PackedStringArray = PackedStringArray(AUDIO_SCRIPTS)
	for path: String in scripts:
		assert_true(FileAccess.file_exists(path), "%s exists" % path)
	for needle: String in ["OS.has_feature", "OS.get_name"]:
		assert_eq(_lines_with(scripts, needle), PackedStringArray(), "no %s in the audio scripts" % needle)


## R-023-10, plan D11: every zone of the catalog names its track by kind.
func test_r_023_10_zone_tracks() -> void:
	var catalog: DataCatalog = DataRegistry.get_catalog()
	assert_gt(catalog.zones.size(), 0, "zones in the catalog")
	for zone: ZoneData in catalog.zones:
		var expected: StringName = AudioIds.TRACK_BASE if zone.kind == ZoneData.Kind.BASE else AudioIds.TRACK_FARM
		assert_eq(zone.music_track_id, expected, "zone %s plays its kind's track" % zone.zone_id)


## R-023-16, plan D11: both zombies share zombie_death and groan; the hostile
## robot dies as a machine and never groans.
func test_r_023_16_enemy_death_sounds() -> void:
	var catalog: DataCatalog = DataRegistry.get_catalog()
	assert_gt(catalog.enemies.size(), 0, "enemies in the catalog")
	for enemy: EnemyData in catalog.enemies:
		var machine: bool = enemy.faction == EnemyData.Faction.MACHINE
		var death: StringName = AudioIds.MACHINE_DEATH if machine else AudioIds.ZOMBIE_DEATH
		var idle: StringName = &"" if machine else AudioIds.ZOMBIE_GROAN
		assert_eq(enemy.death_sound_id, death, "%s death sound" % enemy.id)
		assert_eq(enemy.idle_sound_id, idle, "%s idle sound" % enemy.id)
