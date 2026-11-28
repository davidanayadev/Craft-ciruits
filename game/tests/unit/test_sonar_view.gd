extends GutTest
## SonarView (spec 018): the HUD's sonar. Between pulses only the circle and the
## player (R-018-15); a pulse marks each contact where it was, converted by
## SonarRules, and fades (R-018-18); the cooldown left shows (R-018-17); it
## processes only while it animates (R-018-04); a tap only reports pressed.

const RANGE_M := 20.0
const FADE_S := 3.0

var _view: SonarView


func before_each() -> void:
	_view = SonarView.new()
	_view.size = Vector2(280.0, 280.0)
	add_child_autofree(_view)


func _contacts() -> Array[SonarContact]:
	return [
		SonarContact.new(SonarContact.Category.ENEMY, Vector3(0.0, 0.0, -10.0)),
		SonarContact.new(SonarContact.Category.LOOT, Vector3(20.0, 0.0, 0.0)),
	]


func test_r_018_15_idle_shows_player_only() -> void:
	assert_eq(_view.get_marks().size(), 0, "no marks between pulses")
	assert_false(_view.is_animating(), "nothing animates")
	assert_eq(_view.get_cooldown_fraction(), 0.0, "ready")


func test_r_018_18_marks_fixed_and_fade() -> void:
	_view.show_pulse(_contacts(), Vector3.ZERO, 0.0, RANGE_M, FADE_S)
	var marks: Array[Vector2] = _view.get_marks()
	assert_eq(marks.size(), 2, "one mark per contact")
	assert_almost_eq(marks[0], Vector2(0.0, -0.5), Vector2(0.0001, 0.0001), "the enemy above, half way")
	assert_almost_eq(marks[1], Vector2(1.0, 0.0), Vector2(0.0001, 0.0001), "the loot at the right edge")
	assert_eq(_view.get_mark_alpha(), 1.0, "fully visible at the pulse")
	_view.advance(FADE_S * 0.5)
	assert_eq(_view.get_marks(), marks, "the marks do not move")
	assert_almost_eq(_view.get_mark_alpha(), 0.5, 0.0001, "half faded")
	_view.advance(FADE_S)
	assert_eq(_view.get_marks().size(), 0, "faded out")


func test_r_018_18_marks_use_the_camera_yaw() -> void:
	var contacts: Array[SonarContact] = [
		SonarContact.new(SonarContact.Category.ENEMY, Vector3(-10.0, 0.0, -10.0)),
	]
	_view.show_pulse(contacts, Vector3.ZERO, deg_to_rad(45.0), RANGE_M, FADE_S)
	var mark: Vector2 = _view.get_marks()[0]
	assert_almost_eq(mark.x, 0.0, 0.0001, "straight up the screen with the isometric yaw")
	assert_lt(mark.y, 0.0, "up")


func test_r_018_17_shows_cooldown_left() -> void:
	_view.show_cooldown(6.0, 8.0)
	assert_almost_eq(_view.get_cooldown_fraction(), 0.75, 0.0001, "three quarters left")
	_view.show_cooldown(0.0, 8.0)
	assert_eq(_view.get_cooldown_fraction(), 0.0, "ready")


func test_r_018_04_processes_only_while_animating() -> void:
	assert_false(_view.is_processing(), "idle: no _process")
	_view.show_pulse(_contacts(), Vector3.ZERO, 0.0, RANGE_M, FADE_S)
	assert_true(_view.is_processing(), "animating")
	_view.advance(FADE_S + _view.sweep_s)
	assert_false(_view.is_processing(), "stops at the end")
	_view.show_cooldown(4.0, 8.0)
	assert_false(_view.is_processing(), "the cooldown is pushed, not polled")


func test_r_018_20_tap_reports_pressed() -> void:
	watch_signals(_view)
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	_view._gui_input(press)
	var release: InputEventMouseButton = press.duplicate() as InputEventMouseButton
	release.pressed = false
	_view._gui_input(release)
	assert_signal_emit_count(_view, "pressed", 1, "one tap, one press")
