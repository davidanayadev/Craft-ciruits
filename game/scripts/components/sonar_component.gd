class_name SonarComponent
extends Node
## The robot's sonar (spec 018): whether a pulse is ready and the cooldown left.
## Per-player state on the robot, never saved (R-018-21, P4). It has no
## _process and reads no input, battery or tree: the owner ticks it and hands
## it the candidates of one group query per pulse (R-018-19, P3).

## Fact: a pulse left with the targets in range at that moment; the owner
## charges battery_cost (R-018-16, R-018-18).
signal pulsed(battery_cost: float, origin: Vector3, contacts: Array[SonarContact])
## State: the cooldown left; while it runs and once when it reaches 0 (R-018-17).
signal cooldown_changed(remaining_s: float, total_s: float)

## Range, cost, cooldown and fade (BALANCE §11); the HUD reads it from here.
@export var config: SonarConfigData

var _cooldown_left: float = 0.0


func _ready() -> void:
	if config == null:
		push_error("SonarComponent '%s': needs a config." % name)


## No cooldown, input not blocked and battery not depleted (R-018-17).
func can_pulse(blocked: bool, depleted: bool) -> bool:
	return config != null and is_ready() and not blocked and not depleted


## Emits a pulse from origin with every detectable candidate in range; a pulse
## that cannot leave → ERR_INVALID_REQUEST and nothing else (R-018-17).
func request_pulse(
	origin: Vector3, candidates: Array[Node], blocked: bool, depleted: bool
) -> ActionResult:
	if not can_pulse(blocked, depleted):
		return ActionResult.failure(ActionResult.ERR_INVALID_REQUEST)
	_cooldown_left = config.cooldown_s
	pulsed.emit(config.pulse_cost, origin, _contacts_in_range(origin, candidates))
	cooldown_changed.emit(_cooldown_left, config.cooldown_s)
	return ActionResult.success()


## Advances the cooldown by delta seconds of the robot's game time (R-018-21).
func tick(delta: float) -> void:
	if _cooldown_left <= 0.0 or config == null:
		return
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	cooldown_changed.emit(_cooldown_left, config.cooldown_s)


## Ready at once: after a death or a travel (R-018-21).
func reset() -> void:
	if _cooldown_left <= 0.0:
		return
	_cooldown_left = 0.0
	cooldown_changed.emit(0.0, config.cooldown_s)


func is_ready() -> bool:
	return _cooldown_left <= 0.0


func get_cooldown_left() -> float:
	return _cooldown_left


func _contacts_in_range(origin: Vector3, candidates: Array[Node]) -> Array[SonarContact]:
	var contacts: Array[SonarContact] = []
	for candidate: Node in candidates:
		var target: SonarTargetComponent = candidate as SonarTargetComponent
		if target == null or not target.is_detectable():
			continue
		if SonarRules.is_in_range(target.global_position, origin, config.range_m):
			contacts.append(SonarContact.new(target.category, target.global_position))
	return contacts
