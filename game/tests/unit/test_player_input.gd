extends GutTest
## PlayerInput (spec 005, R-005-27): while input is blocked (a UIManager screen
## is open) it gives no direction, no run intent and no interact, from the
## keyboard actions or from the joystick; unblocking brings them back.
## Spec 007, the attack: a press is reported once and not kept (R-007-07),
## nothing is reported while blocked (R-007-09), and it comes only from events
## no control consumed or from the HUD attack button, never from the action
## state alone, which a click on any HUD button also sets (R-007-15).
## Spec 009: input is blocked for reasons (a screen, a death, a travel); each
## one blocks on its own and blocked_changed only reports when "any reason
## active" changes (R-009-07, R-009-57).
## Spec 018: the sonar pulse (action or HUD press) and the HUD consumables
## press are reported once, and nothing is kept while blocked (R-018-13,
## R-018-16, R-018-17).

const ACTIONS: Array[StringName] = [
	&"move_forward", &"run", &"interact", &"attack", &"sonar_pulse", &"use_consumable"
]
## Frames for a parsed event to reach _unhandled_input.
const INPUT_FRAMES := 2

var _input: PlayerInput


func before_each() -> void:
	_input = PlayerInput.new()
	add_child_autofree(_input)


func after_each() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)


func _joystick_sample() -> JoystickLogic.Sample:
	var sample: JoystickLogic.Sample = JoystickLogic.Sample.new()
	sample.active = true
	sample.direction = Vector2.RIGHT
	sample.run_intent = true
	return sample


func test_r_005_27_not_blocked_by_default() -> void:
	assert_false(_input.is_input_blocked(), "a new PlayerInput is not blocked")


func test_r_005_27_blocked_ignores_movement_and_interact() -> void:
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	Input.action_press(&"interact")
	assert_ne(_input.get_direction(), Vector2.ZERO, "the keyboard gives a direction")
	assert_true(_input.is_run_intent(), "and the run intent")
	assert_true(_input.is_interact_just_pressed(), "and the interact press")
	_input.set_input_blocked(true, PlayerInput.REASON_SCREEN)
	assert_true(_input.is_input_blocked(), "blocked")
	assert_eq(_input.get_direction(), Vector2.ZERO, "no direction while blocked")
	assert_false(_input.is_run_intent(), "no run intent while blocked")
	assert_false(_input.is_interact_just_pressed(), "no interact while blocked")
	_input.set_input_blocked(false, PlayerInput.REASON_SCREEN)
	assert_ne(_input.get_direction(), Vector2.ZERO, "the direction comes back when unblocked")
	assert_true(_input.is_run_intent(), "and the run intent")


func test_r_005_27_blocked_ignores_joystick() -> void:
	_input.set_joystick_sample(_joystick_sample())
	assert_eq(_input.get_direction(), Vector2.RIGHT, "the joystick gives a direction")
	_input.set_input_blocked(true, PlayerInput.REASON_SCREEN)
	assert_eq(_input.get_direction(), Vector2.ZERO, "no joystick direction while blocked")
	assert_false(_input.is_run_intent(), "no joystick run intent while blocked")
	_input.set_input_blocked(false, PlayerInput.REASON_SCREEN)
	assert_eq(_input.get_direction(), Vector2.RIGHT, "the joystick comes back when unblocked")


func _attack_action(pressed: bool) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = &"attack"
	event.pressed = pressed
	return event


func _left_click(device: int) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.device = device
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	return event


func test_r_007_07_poll_clears_press() -> void:
	assert_false(_input.poll_attack(), "no attack without input")
	# A tap shorter than a physics step: down and up before the next poll.
	_input._unhandled_input(_attack_action(true))
	_input._unhandled_input(_attack_action(false))
	assert_true(_input.poll_attack(), "the tap is reported once")
	assert_false(_input.poll_attack(), "and not kept for the next step")


func test_r_007_07_button_tap_reported_once() -> void:
	_input.set_attack_button_held(true)
	_input.set_attack_button_held(false)
	assert_true(_input.poll_attack(), "a tap on the HUD button is one press")
	assert_false(_input.poll_attack(), "and only one")


func test_r_007_07_button_held_keeps_attacking() -> void:
	_input.set_attack_button_held(true)
	assert_true(_input.poll_attack(), "held: attack")
	assert_true(_input.poll_attack(), "still held: still attack")
	_input.set_attack_button_held(false)
	assert_false(_input.poll_attack(), "released: no attack")


func test_r_007_09_blocked_reports_no_attack() -> void:
	_input.set_attack_button_held(true)
	_input.set_input_blocked(true, PlayerInput.REASON_SCREEN)
	assert_false(_input.poll_attack(), "no attack while blocked, even with the button held")
	_input.set_input_blocked(false, PlayerInput.REASON_SCREEN)
	assert_true(_input.poll_attack(), "the held button counts again when unblocked")


func test_r_007_09_press_while_blocked_not_kept() -> void:
	_input.set_input_blocked(true, PlayerInput.REASON_SCREEN)
	_input._unhandled_input(_attack_action(true))
	_input._unhandled_input(_attack_action(false))
	assert_false(_input.poll_attack(), "no attack while blocked")
	_input.set_input_blocked(false, PlayerInput.REASON_SCREEN)
	assert_false(_input.poll_attack(), "and the press is gone when the screen closes")


func test_r_007_15_unhandled_attack_counts() -> void:
	Input.parse_input_event(_attack_action(true))
	await wait_process_frames(INPUT_FRAMES)
	assert_true(_input.poll_attack(), "an attack event nobody consumed is an attack")
	assert_true(_input.poll_attack(), "and it stays held")
	Input.parse_input_event(_attack_action(false))
	await wait_process_frames(INPUT_FRAMES)
	assert_false(_input.poll_attack(), "until the action is released")


func test_r_007_15_action_state_alone_is_not_attack() -> void:
	# What a click on a HUD button leaves behind: the action is down for Input,
	# but the control consumed the event.
	Input.action_press(&"attack")
	assert_false(_input.poll_attack(), "the action state alone is no attack")


func test_r_007_15_mouse_click_counts_only_from_the_mouse() -> void:
	_input._unhandled_input(_left_click(InputEvent.DEVICE_ID_MOUSE))
	assert_true(_input.poll_attack(), "a left click nobody consumed is an attack")


func test_r_007_15_emulated_mouse_ignored() -> void:
	# A touch on the scenery or on the joystick also arrives as an emulated
	# left click, which must not swing.
	_input._unhandled_input(_left_click(InputEvent.DEVICE_ID_EMULATION))
	assert_false(_input.poll_attack(), "a mouse click emulated from a touch is no attack")


func test_r_007_15_not_stuck_after_release() -> void:
	Input.action_press(&"attack")
	_input._unhandled_input(_attack_action(true))
	assert_true(_input.poll_attack(), "held")
	# The release ends in a control and never reaches _unhandled_input.
	Input.action_release(&"attack")
	assert_false(_input.poll_attack(), "the attack does not stay stuck")
	Input.action_press(&"attack")
	assert_false(_input.poll_attack(), "and a later click on the HUD does not bring it back")


func test_r_009_07_reasons_block_independently() -> void:
	watch_signals(_input)
	_input.set_input_blocked(true, PlayerInput.REASON_TRAVEL)
	assert_true(_input.is_input_blocked(), "a travel blocks")
	assert_signal_emit_count(_input, "blocked_changed", 1, "unblocked -> blocked")
	assert_signal_emitted_with_parameters(_input, "blocked_changed", [true])
	_input.set_input_blocked(true, PlayerInput.REASON_DEATH)
	assert_signal_emit_count(_input, "blocked_changed", 1, "a second reason is no change")
	_input.set_input_blocked(false, PlayerInput.REASON_TRAVEL)
	assert_true(_input.is_input_blocked(), "the death still blocks after the travel ends")
	assert_signal_emit_count(_input, "blocked_changed", 1, "one of two reasons gone is no change")
	_input.set_input_blocked(false, PlayerInput.REASON_DEATH)
	assert_false(_input.is_input_blocked(), "no reason left")
	assert_signal_emit_count(_input, "blocked_changed", 2, "blocked -> unblocked")
	assert_signal_emitted_with_parameters(_input, "blocked_changed", [false])


func test_r_009_07_same_reason_twice_counts_once() -> void:
	_input.set_input_blocked(true, PlayerInput.REASON_SCREEN)
	_input.set_input_blocked(true, PlayerInput.REASON_SCREEN)
	_input.set_input_blocked(false, PlayerInput.REASON_SCREEN)
	assert_false(_input.is_input_blocked(), "a reason is on or off, not counted")
	watch_signals(_input)
	_input.set_input_blocked(false, PlayerInput.REASON_TRAVEL)
	assert_signal_not_emitted(_input, "blocked_changed", "removing an absent reason changes nothing")


func test_r_009_07_empty_reason_rejected() -> void:
	_input.set_input_blocked(true, &"")
	assert_false(_input.is_input_blocked(), "a block needs a reason")
	assert_push_error("reason")


func test_r_018_16_sonar_action_and_press() -> void:
	assert_false(_input.is_sonar_pulse_just_pressed(), "nothing pressed")
	_input.press_sonar_pulse()
	assert_true(_input.is_sonar_pulse_just_pressed(), "the HUD press counts")
	assert_false(_input.is_sonar_pulse_just_pressed(), "once")
	Input.action_press(&"sonar_pulse")
	assert_true(_input.is_sonar_pulse_just_pressed(), "the action counts")
	Input.action_release(&"sonar_pulse")
	# "Just pressed" lasts the whole frame; the next tests start clean.
	await wait_physics_frames(INPUT_FRAMES)


func test_r_018_17_sonar_press_ignored_while_blocked() -> void:
	_input.set_input_blocked(true, PlayerInput.REASON_SCREEN)
	_input.press_sonar_pulse()
	_input.set_input_blocked(false, PlayerInput.REASON_SCREEN)
	assert_false(_input.is_sonar_pulse_just_pressed(), "a press while blocked is not kept")
	_input.set_input_blocked(true, PlayerInput.REASON_SCREEN)
	Input.action_press(&"sonar_pulse")
	assert_false(_input.is_sonar_pulse_just_pressed(), "the action gives nothing while blocked")
	Input.action_release(&"sonar_pulse")
	await wait_physics_frames(INPUT_FRAMES)


func test_r_018_13_press_ignored_while_blocked() -> void:
	_input.set_input_blocked(true, PlayerInput.REASON_DEATH)
	_input.press_use_consumable()
	_input.set_input_blocked(false, PlayerInput.REASON_DEATH)
	assert_false(_input.is_use_consumable_just_pressed(), "a press while blocked is not kept")
	_input.press_use_consumable()
	assert_true(_input.is_use_consumable_just_pressed(), "a press while free counts")
	assert_false(_input.is_use_consumable_just_pressed(), "once")


func test_r_018_13_pending_press_dropped_when_blocked_before_poll() -> void:
	_input.press_use_consumable()
	_input.press_sonar_pulse()
	_input.set_input_blocked(true, PlayerInput.REASON_TRAVEL)
	assert_false(_input.is_use_consumable_just_pressed(), "blocked at the poll: nothing")
	assert_false(_input.is_sonar_pulse_just_pressed(), "blocked at the poll: nothing")
	_input.set_input_blocked(false, PlayerInput.REASON_TRAVEL)
	assert_false(_input.is_use_consumable_just_pressed(), "the press was consumed")
	assert_false(_input.is_sonar_pulse_just_pressed(), "the press was consumed")


## Spec 020 (R-020-23, plan D9): a press of the HUD attack button while input
## is blocked is not kept, so a tap on the paused game never swings on resume.
func test_r_020_23_attack_button_ignored_while_blocked() -> void:
	_input.set_input_blocked(true, PlayerInput.REASON_SCREEN)
	_input.set_attack_button_held(true)
	_input.set_attack_button_held(false)
	_input.set_input_blocked(false, PlayerInput.REASON_SCREEN)
	assert_false(_input.poll_attack(), "the tap during the block is gone")


func test_r_020_23_held_through_the_block_still_attacks() -> void:
	_input.set_input_blocked(true, PlayerInput.REASON_SCREEN)
	_input.set_attack_button_held(true)
	_input.set_input_blocked(false, PlayerInput.REASON_SCREEN)
	assert_true(_input.poll_attack(), "a button still held after the block attacks, as R-007-09")
