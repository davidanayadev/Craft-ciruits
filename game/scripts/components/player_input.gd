class_name PlayerInput
extends Node
## Single source of player input (R-002-13): merges the InputMap keyboard
## actions (PC) and the virtual joystick (touch). Gameplay reads this node and
## never touches events or keys directly.
## While blocked it reports no input. Several owners block it for their own
## reason (a UIManager screen R-005-27, a death R-008-29, a travel R-009-07);
## it stays blocked while any reason is active.
## The attack (spec 007) is not polled from Input: the action state changes
## before the GUI gets the event, so a click on a HUD button would count as an
## attack (R-007-15). It is taken from unhandled events and from the HUD attack
## button instead.
## Spec 018: the HUD sonar and consumables buttons press through here, so they
## reach the robot by the same path as their actions (R-018-11, R-018-16); a
## press while blocked is not kept (R-018-13, R-018-17).

## "Any reason active" went from false to true or back. Only on that change.
signal blocked_changed(blocked: bool)

const REASON_SCREEN := &"screen"
const REASON_DEATH := &"death"
const REASON_TRAVEL := &"travel"

var _joystick_sample: JoystickLogic.Sample = null
## A reason is on or off, never counted.
var _block_reasons: Dictionary[StringName, bool] = {}
## The attack action went down in an event no control consumed.
var _attack_action_down: bool = false
var _attack_button_held: bool = false
## A press since the last poll_attack(), so a tap shorter than a physics step
## is not lost.
var _attack_press_pending: bool = false
## A HUD sonar or consumables press since the last poll of that action.
var _sonar_press_pending: bool = false
var _consumable_press_pending: bool = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"attack"):
		_attack_action_down = true
		_attack_press_pending = true
	elif event.is_action_released(&"attack"):
		_attack_action_down = false


## Analog direction in screen space, |v| <= 1. Joystick wins while active.
func get_direction() -> Vector2:
	if is_input_blocked():
		return Vector2.ZERO
	if _joystick_sample != null and _joystick_sample.active:
		return _joystick_sample.direction
	return Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")


func is_run_intent() -> bool:
	if is_input_blocked():
		return false
	if _joystick_sample != null and _joystick_sample.active:
		return _joystick_sample.run_intent
	return Input.is_action_pressed(&"run")


## True only on the physics frame the interact action goes down. On touch the
## HUD button asks the robot directly (R-004-14).
func is_interact_just_pressed() -> bool:
	return not is_input_blocked() and Input.is_action_just_pressed(&"interact")


## True only on the physics frame the use_consumable action goes down (Q, spec
## 012, R-012-25) or after a HUD consumables press (R-018-11); the call clears
## that press. False while blocked (R-018-13).
func is_use_consumable_just_pressed() -> bool:
	var pressed: bool = _consumable_press_pending
	_consumable_press_pending = false
	if is_input_blocked():
		return false
	return pressed or Input.is_action_just_pressed(&"use_consumable")


## True only on the physics frame the sonar_pulse action goes down (R on PC) or
## after a HUD sonar press (R-018-16); the call clears that press. False while
## blocked (R-018-17).
func is_sonar_pulse_just_pressed() -> bool:
	var pressed: bool = _sonar_press_pending
	_sonar_press_pending = false
	if is_input_blocked():
		return false
	return pressed or Input.is_action_just_pressed(&"sonar_pulse")


## The HUD sonar was tapped; ignored while blocked (R-018-17).
func press_sonar_pulse() -> void:
	if not is_input_blocked():
		_sonar_press_pending = true


## The HUD consumables button was pressed; ignored while blocked (R-018-13).
func press_use_consumable() -> void:
	if not is_input_blocked():
		_consumable_press_pending = true


## True while the attack is held (action or HUD button) or if it was pressed
## since the last call; the call clears that press, so one that cannot become a
## swing is not kept for later (R-007-07). Call it once per physics step.
## False while blocked (R-007-09).
func poll_attack() -> bool:
	var pressed: bool = _attack_press_pending
	_attack_press_pending = false
	# The release can end in a control and never arrive here; the action state
	# then says it is up, and a later click on the HUD must not bring it back.
	if _attack_action_down and not Input.is_action_pressed(&"attack"):
		_attack_action_down = false
	if is_input_blocked():
		return false
	return pressed or _attack_action_down or _attack_button_held


## The HUD attack button went down or up. A press while blocked is not kept,
## like the sonar and consumables presses: a tap on the paused game must not
## swing on resume (spec 020, R-020-23, plan D9).
func set_attack_button_held(held: bool) -> void:
	if held and not _attack_button_held and not is_input_blocked():
		_attack_press_pending = true
	_attack_button_held = held


## Blocked input gives no direction, no run intent, no interact and no attack.
## The robot keeps processing, so the battery still drains. Each owner passes
## its own reason, so ending one block never lifts another. Empty reason →
## push_error, no change.
func set_input_blocked(blocked: bool, reason: StringName) -> void:
	if reason.is_empty():
		push_error("PlayerInput '%s': set_input_blocked() needs a reason." % name)
		return
	var was_blocked: bool = is_input_blocked()
	if blocked:
		_block_reasons[reason] = true
	else:
		_block_reasons.erase(reason)
	if is_input_blocked() != was_blocked:
		blocked_changed.emit(is_input_blocked())


## Any reason active.
func is_input_blocked() -> bool:
	return not _block_reasons.is_empty()


func set_joystick_sample(sample: JoystickLogic.Sample) -> void:
	_joystick_sample = sample


func clear_joystick() -> void:
	_joystick_sample = null
