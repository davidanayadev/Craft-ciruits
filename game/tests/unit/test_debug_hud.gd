extends GutTest
## DebugHud XP (spec 007, R-007-22): the debug overlay shows the XP of the
## player it is bound to and follows xp_changed. The amounts are test inputs.
## Spec 009: "Fill base" fills every free cell through BaseStructures.place,
## paying like a player (tool for R-009-22).
## Spec 010: it shows the world seed and a "New world" button (R-010-65), and
## "Fill base" saves once after placing, not once per structure (plan D17).
## Spec 014: it shows the chassis level next to the XP and follows
## level_changed (R-014-19); "Level up" adds the XP missing for the next
## threshold of the table, and nothing at the last level (R-014-20).
## After the phone test of spec 015: everything sits in one list, closed at
## start, so it covers no screen. Spec 018: the list has no button of its own;
## it shows while the game menu is open, and never in a release build (R-018-33).
## Spec 020: the game menu pauses, so the FPS leave the list and show at all
## times in debug builds, to measure while playing (R-020-48).

const DEBUG_HUD_SCENE := preload("res://scenes/ui/debug_hud.tscn")
const ROBOT_SCENE := preload("res://scenes/entities/robot.tscn")

var _debug_hud: DebugHud
var _robot: Robot
var _xp_label: Label


func before_each() -> void:
	_robot = ROBOT_SCENE.instantiate() as Robot
	add_child_autofree(_robot)
	_debug_hud = DEBUG_HUD_SCENE.instantiate() as DebugHud
	add_child_autofree(_debug_hud)
	_xp_label = _debug_hud.get_node("%XpLabel") as Label


func after_each() -> void:
	SaveTestSupport.reset()


func test_r_007_22_shows_xp() -> void:
	assert_not_null(_xp_label, "%XpLabel exists")
	if _xp_label == null:
		return
	_debug_hud.bind(_robot)
	assert_eq(_xp_label.text, "XP: 0", "the XP it was bound to")
	_robot.experience.add_xp(2)
	assert_eq(_xp_label.text, "XP: 2", "it follows xp_changed")
	_robot.experience.add_xp(3)
	assert_eq(_xp_label.text, "XP: 5", "with the total, not the last gain")


func test_r_007_22_shows_current_xp_when_bound() -> void:
	_robot.experience.add_xp(7)
	_debug_hud.bind(_robot)
	assert_eq(_xp_label.text, "XP: 7", "XP earned before binding is shown")


func _menu() -> Control:
	return _debug_hud.get_node("%Menu") as Control


func _fps_label() -> Label:
	return _debug_hud.get_node("%FpsLabel") as Label


func test_r_020_48_fps_outside_the_list() -> void:
	assert_false(_menu().is_ancestor_of(_fps_label()), "the FPS are not in the game menu's list")
	assert_eq(_xp_label.get_index(), 0, "the XP heads the list now")


func test_r_020_48_fps_always_shown_in_debug() -> void:
	_debug_hud.apply_build(true)
	assert_true(_fps_label().is_visible_in_tree(), "shown with the game menu closed")
	_debug_hud.set_menu_open(true)
	assert_true(_fps_label().is_visible_in_tree(), "and with it open")
	_debug_hud.set_menu_open(false)
	assert_true(_fps_label().is_visible_in_tree(), "and after it closes")


func test_r_020_48_fps_text_refreshes() -> void:
	_debug_hud.apply_build(true)
	(_debug_hud.get_node("%Refresh") as Timer).timeout.emit()
	assert_string_starts_with(_fps_label().text, "FPS: ", "the frame rate")


func test_r_018_33_list_only_with_menu_open() -> void:
	assert_not_null(_menu(), "%Menu exists")
	if _menu() == null:
		return
	assert_null(_debug_hud.get_node_or_null("%MenuToggle"), "no button of its own (R-018-23 owns the menu)")
	assert_false(_menu().visible, "the data starts closed")
	for unique: String in ["%XpLabel", "%LevelLabel", "%LevelUpButton", "%FillBaseButton", "%SeedLabel", "%NewWorldButton"]:
		assert_true(_menu().is_ancestor_of(_debug_hud.get_node(unique)), "%s is in the menu" % unique)
		var control: Control = _debug_hud.get_node(unique) as Control
		if control is Button:
			assert_eq(control.auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED, "%s: debug text" % unique)


func test_r_018_33_set_menu_open_toggles_data() -> void:
	_debug_hud.apply_build(true)
	_debug_hud.set_menu_open(true)
	assert_true(_menu().visible, "the list shows with the game menu")
	_debug_hud.set_menu_open(false)
	assert_false(_menu().visible, "and hides when it closes")


func test_r_018_33_release_build_has_no_tools() -> void:
	_debug_hud.apply_build(false)
	assert_false(_debug_hud.visible, "hidden in a release build")
	assert_false(_fps_label().is_visible_in_tree(), "the FPS too (R-020-48)")
	assert_true((_debug_hud.get_node("%Refresh") as Timer).is_stopped(), "not refreshing")
	_debug_hud.set_menu_open(true)
	assert_false(_menu().visible, "the game menu never shows it")


func test_r_009_22_fill_base_places_on_every_free_cell() -> void:
	var grid: BuildGridData = load("res://resources/config/base_grid.tres") as BuildGridData
	var structures: BaseStructures = BaseStructures.new()
	structures.grid_config = grid
	add_child_autofree(structures)
	var base: BaseZone = (load("res://scenes/base/base.tscn") as PackedScene).instantiate() as BaseZone
	add_child_autofree(base)
	structures.bind_base(base)
	_robot.set_physics_process(false)
	_robot.global_position = base.get_spawn_position()
	_debug_hud.bind(_robot)
	_debug_hud.bind_base_structures(structures)
	(_debug_hud.get_node("%FillBaseButton") as Button).pressed.emit()
	var free_cells: int = grid.area_size_cells.x * grid.area_size_cells.y - grid.reserved_cells.size()
	assert_eq(structures.to_data().size(), free_cells, "a structure on every free cell")
	assert_false(structures.fits_anywhere(DataRegistry.get_recipe(&"charging_station").result_structure), "full")
	assert_true(_robot.inventory.is_empty(), "every cost was paid")


func test_r_010_65_shows_seed_and_new_world() -> void:
	var seed_label: Label = _debug_hud.get_node("%SeedLabel") as Label
	var new_world: Button = _debug_hud.get_node("%NewWorldButton") as Button
	assert_not_null(seed_label, "%SeedLabel exists")
	assert_not_null(new_world, "%NewWorldButton exists")
	if seed_label == null or new_world == null:
		return
	var big_seed: int = -8213372036854775807
	_debug_hud.show_world_seed(big_seed)
	assert_string_contains(seed_label.text, str(big_seed), "the seed is shown whole")
	watch_signals(_debug_hud)
	new_world.pressed.emit()
	assert_signal_emit_count(_debug_hud, "new_world_requested", 1, "pressing it is one request")


func test_r_010_17_fill_base_saves_once() -> void:
	var store: MemorySaveStore = SaveTestSupport.start_world()
	var saved_reasons: Array[StringName] = []
	var record: Callable = func(reason: StringName) -> void: saved_reasons.append(reason)
	EventBus.game_saved.connect(record)
	var grid: BuildGridData = load("res://resources/config/base_grid.tres") as BuildGridData
	var structures: BaseStructures = BaseStructures.new()
	structures.grid_config = grid
	add_child_autofree(structures)
	var base: BaseZone = (load("res://scenes/base/base.tscn") as PackedScene).instantiate() as BaseZone
	add_child_autofree(base)
	structures.bind_base(base)
	_robot.set_physics_process(false)
	_robot.global_position = base.get_spawn_position()
	_debug_hud.bind(_robot)
	_debug_hud.bind_base_structures(structures)
	var writes_before: int = store.write_count
	_debug_hud.fill_base()
	assert_gt(structures.to_data().size(), 1, "several structures were placed")
	assert_eq(store.write_count, writes_before, "nothing is written while it places or inside the call")
	await wait_process_frames(2)
	EventBus.game_saved.disconnect(record)
	assert_eq(store.write_count, writes_before + 1, "one save after it, not one per structure")
	assert_eq(saved_reasons, [SaveManager.REASON_STRUCTURE_BUILT], "with the reason of a build")


func test_r_010_17_fill_base_releases_the_hold() -> void:
	var store: MemorySaveStore = SaveTestSupport.start_world()
	var grid: BuildGridData = load("res://resources/config/base_grid.tres") as BuildGridData
	var structures: BaseStructures = BaseStructures.new()
	structures.grid_config = grid
	add_child_autofree(structures)
	var base: BaseZone = (load("res://scenes/base/base.tscn") as PackedScene).instantiate() as BaseZone
	add_child_autofree(base)
	structures.bind_base(base)
	_robot.set_physics_process(false)
	_robot.global_position = base.get_spawn_position()
	_debug_hud.bind(_robot)
	_debug_hud.bind_base_structures(structures)
	_debug_hud.fill_base()
	await wait_process_frames(2)
	var writes_after_fill: int = store.write_count
	SaveManager.request_save(SaveManager.REASON_CLOSE)
	await wait_process_frames(2)
	assert_eq(store.write_count, writes_after_fill + 1, "saves work again after Fill base")


# --- Spec 014: chassis level --------------------------------------------------


func _level_label() -> Label:
	return _debug_hud.get_node("%LevelLabel") as Label


func _level_up_button() -> Button:
	return _debug_hud.get_node("%LevelUpButton") as Button


func test_r_014_19_shows_level_and_follows() -> void:
	_debug_hud.bind(_robot)
	assert_eq(_level_label().text, "Level: %d" % ChassisLevelData.FIRST_LEVEL, "the level it was bound to")
	var level: int = ChassisLevelData.FIRST_LEVEL + 1
	_robot.experience.add_xp(_robot.chassis_levels.get_xp_required(level))
	assert_eq(_level_label().text, "Level: %d" % level, "it follows level_changed")


func test_r_014_19_level_next_to_xp() -> void:
	assert_eq(_level_label().get_parent(), _xp_label.get_parent(), "in the same list")
	assert_eq(_level_label().get_index(), _xp_label.get_index() + 1, "right under the XP")
	assert_eq(_level_up_button().auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED, "debug text, not translated")


func test_r_014_20_button_reaches_next_threshold() -> void:
	_robot.experience.add_xp(1)
	_debug_hud.bind(_robot)
	_level_up_button().pressed.emit()
	var next: int = ChassisLevelData.FIRST_LEVEL + 1
	assert_eq(_robot.experience.get_total(), _robot.chassis_levels.get_xp_required(next), "exactly the next threshold")
	assert_eq(_robot.experience.get_level(), next, "one level up")
	_level_up_button().pressed.emit()
	assert_eq(_robot.experience.get_level(), next + 1, "and one more on each press")


func test_r_014_20_button_does_nothing_at_last_level() -> void:
	var last: int = _robot.chassis_levels.get_level_count()
	_robot.experience.add_xp(_robot.chassis_levels.get_xp_required(last))
	_debug_hud.bind(_robot)
	watch_signals(_robot.experience)
	_debug_hud.level_up_player()
	assert_eq(_robot.experience.get_level(), last, "no level beyond the last")
	assert_signal_not_emitted(_robot.experience, "xp_changed", "and no XP added")
	assert_push_error_count(0)


func test_r_014_20_button_without_player_does_nothing() -> void:
	_level_up_button().pressed.emit()
	assert_eq(_robot.experience.get_total(), 0, "unbound, nobody gets XP")
	assert_push_error_count(0)
