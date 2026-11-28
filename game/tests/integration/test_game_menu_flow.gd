extends GutTest
## The game menu in the main scene (spec 018): the HUD button "•••" opens the
## GameMenuScreen through UIManager, which blocks the robot without pausing the
## game, in every build, and a second press closes it (R-018-23); the debug list
## follows the menu, only in debug builds (R-018-33).

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TRAVEL_TIMEOUT_S := 10.0

var _main: Node
var _hud: Hud
var _robot: Robot
var _ui_manager: UIManager
var _debug_hud: DebugHud


func before_each() -> void:
	GameManager.clear_visit_counts()
	SaveTestSupport.start_world()
	_main = MAIN_SCENE.instantiate()
	add_child_autofree(_main)
	_hud = _main.get_node("%Hud") as Hud
	_robot = _main.get_node("%Robot") as Robot
	_ui_manager = _main.get_node("%UIManager") as UIManager
	_debug_hud = _main.get_node("%DebugHud") as DebugHud
	var loader: ZoneLoader = _main.get_node("%ZoneLoader") as ZoneLoader
	if loader.is_travelling():
		await wait_for_signal(loader.travel_finished, TRAVEL_TIMEOUT_S)


func after_each() -> void:
	GameManager.clear_visit_counts()
	SaveTestSupport.reset()


func _debug_list() -> Control:
	return _debug_hud.get_node("%Menu") as Control


func test_r_018_23_menu_opens_through_ui_manager_and_blocks() -> void:
	_hud.menu_pressed.emit()
	assert_true(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "the game menu is open")
	assert_true(_robot.player_input.is_input_blocked(), "the robot is blocked")
	assert_false(get_tree().paused, "the game is not paused")
	assert_true(_robot.can_process(), "the robot keeps processing")


func test_r_018_23_second_press_closes() -> void:
	_hud.menu_pressed.emit()
	_hud.menu_pressed.emit()
	assert_false(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "closed")
	assert_false(_robot.player_input.is_input_blocked(), "the robot is free again")
	_hud.menu_pressed.emit()
	assert_true(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "and opens again")


func test_r_018_23_menu_button_in_release_too() -> void:
	_debug_hud.apply_build(false)
	var button: Button = _hud.get_node("%GameMenuButton") as Button
	assert_true(button.is_visible_in_tree(), "the button shows in a release build")
	button.pressed.emit()
	assert_true(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "and opens the menu")
	assert_false(_debug_list().visible, "without the debug tools")


func test_r_018_23_opening_reads_the_notices() -> void:
	_hud.get_notice_log().add(Hud.NOTICE_BATTERY_LOW)
	_hud.menu_pressed.emit()
	assert_eq(_hud.get_notice_log().get_unread_count(), 0, "read on opening")
	assert_false((_hud.get_node("%MenuBadge") as Label).visible, "the badge hides")


func test_r_018_33_debug_list_follows_menu() -> void:
	_debug_hud.apply_build(true)
	assert_false(_debug_list().visible, "closed with the menu closed")
	_hud.menu_pressed.emit()
	assert_true(_debug_list().visible, "shown with the menu")
	_ui_manager.close_all()
	assert_false(_debug_list().visible, "hidden by any path that closes the menu")
