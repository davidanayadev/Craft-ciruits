extends GutTest
## Clicks on the HUD are not attacks (spec 007, R-007-15), in the main scene
## with real mouse events: a left click on a HUD button is consumed by the
## button and starts no swing, although the left button is bound to `attack`;
## a click on the scenery does swing, and the attack button swings once.
## Mouse positions go in window coordinates (plan 007 §5.1, point 3).
## Spec 009: the game starts by travelling to the base; the tests wait for it,
## since the input is blocked while a travel runs.
## Spec 018: a click on the consumables button, the sonar or the menu button "•••"
## is no attack and does not move the robot (R-018-14, R-018-20, R-018-23).

const MAIN_SCENE := preload("res://scenes/main.tscn")
## Frames for a parsed event to reach the GUI and the next physics step.
const INPUT_FRAMES := 4
const TRAVEL_TIMEOUT_S := 10.0

var _main: Node
var _robot: Robot
var _hud: Hud
## The test runner draws its own panel over the right side of the screen,
## where the attack button is; it is hidden while these tests click.
var _runner_layer: CanvasLayer


func before_all() -> void:
	_runner_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer


func before_each() -> void:
	# First: Main reads the visit counter of its zone in _ready.
	GameManager.clear_visit_counts()
	SaveTestSupport.start_world()
	if _runner_layer != null:
		_runner_layer.visible = false
	_main = MAIN_SCENE.instantiate()
	add_child_autofree(_main)
	_robot = _main.get_node("%Robot") as Robot
	_hud = _main.get_node("%Hud") as Hud
	var loader: ZoneLoader = _main.get_node("%ZoneLoader") as ZoneLoader
	if loader.is_travelling():
		await wait_for_signal(loader.travel_finished, TRAVEL_TIMEOUT_S)
	watch_signals(_robot.melee)
	await wait_process_frames(2)


func after_each() -> void:
	Input.action_release(&"attack")
	GameManager.clear_visit_counts()
	SaveTestSupport.reset()
	if _runner_layer != null:
		_runner_layer.visible = true


func _click(viewport_position: Vector2, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.device = InputEvent.DEVICE_ID_MOUSE
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = get_viewport().get_final_transform() * viewport_position
	event.global_position = event.position
	Input.parse_input_event(event)
	await wait_process_frames(INPUT_FRAMES)
	await wait_physics_frames(INPUT_FRAMES)


func _centre_of(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


func test_r_007_15_click_on_hud_button_is_not_attack() -> void:
	var storage: Button = _hud.get_node("%StorageButton") as Button
	var ui_manager: UIManager = _main.get_node("%UIManager") as UIManager
	await _click(_centre_of(storage), true)
	assert_true(Input.is_action_pressed(&"attack"), "the click does set the attack action")
	await _click(_centre_of(storage), false)
	assert_true(ui_manager.is_modal_open(), "the storage button got the click")
	ui_manager.close_all()
	await wait_physics_frames(INPUT_FRAMES)
	assert_signal_not_emitted(_robot.melee, "swing_started", "and the robot did not swing")


func test_r_007_15_click_on_scenery_attacks() -> void:
	var empty_spot: Vector2 = get_viewport().get_visible_rect().size * Vector2(0.75, 0.3)
	await _click(empty_spot, true)
	await _click(empty_spot, false)
	assert_signal_emit_count(_robot.melee, "swing_started", 1, "a click on the scenery is an attack")


func test_r_007_15_click_on_attack_button_swings_once() -> void:
	var attack: Button = _hud.get_node("%AttackButton") as Button
	watch_signals(_hud)
	await _click(_centre_of(attack), true)
	assert_signal_emitted_with_parameters(_hud, "attack_held_changed", [true])
	await _click(_centre_of(attack), false)
	assert_signal_emitted_with_parameters(_hud, "attack_held_changed", [false])
	assert_signal_emit_count(_robot.melee, "swing_started", 1, "one swing: from the button, not also from the click")


func test_r_018_14_consumable_button_not_an_attack_nor_move() -> void:
	var button: Button = _hud.get_node("%ConsumablesButton") as Button
	var start: Vector3 = _robot.global_position
	watch_signals(_hud)
	await _click(_centre_of(button), true)
	await _click(_centre_of(button), false)
	assert_signal_emit_count(_hud, "consumable_pressed", 1, "the button got the click")
	assert_signal_not_emitted(_robot.melee, "swing_started", "no swing")
	var moved: float = Vector2(_robot.global_position.x - start.x, _robot.global_position.z - start.z).length()
	assert_lt(moved, 0.01, "the robot did not move")


func test_r_018_20_sonar_tap_not_attack_move_nor_joystick() -> void:
	var sonar: Control = _hud.get_node("%Sonar") as Control
	var start: Vector3 = _robot.global_position
	watch_signals(_robot.sonar)
	await _click(_centre_of(sonar), true)
	await _click(_centre_of(sonar), false)
	assert_signal_emit_count(_robot.sonar, "pulsed", 1, "one pulse from the tap")
	assert_signal_not_emitted(_robot.melee, "swing_started", "no swing")
	var moved: float = Vector2(_robot.global_position.x - start.x, _robot.global_position.z - start.z).length()
	assert_lt(moved, 0.01, "the robot did not move")


func test_r_018_23_menu_press_not_an_attack() -> void:
	var button: Button = _hud.get_node("%GameMenuButton") as Button
	var ui_manager: UIManager = _main.get_node("%UIManager") as UIManager
	await _click(_centre_of(button), true)
	await _click(_centre_of(button), false)
	assert_true(ui_manager.is_open(GameMenuScreen.SCREEN_ID), "the game menu opened")
	assert_signal_not_emitted(_robot.melee, "swing_started", "no swing")
	ui_manager.close_all()


## Touches go in as screen touches; the toast ignores them (R-019-08), so they
## reach the joystick half and never the attack, whichever half of the toast.
func test_r_019_08_touch_on_toast_is_not_attack() -> void:
	_hud.show_notice(&"MSG_INVENTORY_FULL")
	await wait_process_frames(2)
	var stack: Rect2 = (_hud.get_node("%ToastStack") as Control).get_global_rect()
	assert_gt(stack.size.y, 0.0, "a toast is on screen")
	for fraction: float in [0.25, 0.75]:
		var point: Vector2 = Vector2(stack.position.x + stack.size.x * fraction, stack.position.y + 8.0)
		for pressed: bool in [true, false]:
			var touch: InputEventScreenTouch = InputEventScreenTouch.new()
			touch.index = 0
			touch.pressed = pressed
			touch.position = get_viewport().get_final_transform() * point
			Input.parse_input_event(touch)
			await wait_process_frames(INPUT_FRAMES)
			await wait_physics_frames(INPUT_FRAMES)
	assert_signal_not_emitted(_robot.melee, "swing_started", "a touch on a toast is no attack")
