class_name JoystickLogic
extends RefCounted
## Pure interpretation of a virtual joystick offset (spec 002). Stateless:
## the caller keeps `was_running` between frames, so the run hysteresis
## (R-002-16) stays testable without any scene or touch event.


## Immutable reading of the stick for one frame.
class Sample:
	extends RefCounted

	var direction: Vector2 = Vector2.ZERO
	var active: bool = false
	var run_intent: bool = false


## The three ratios of the stick, from controls.tres or from the options
## (spec 020, R-020-40).
class Thresholds:
	extends RefCounted

	var dead_zone: float = 0.0
	var run: float = 0.0
	var walk_back: float = 0.0

	static func from_config(config: ControlConfigData) -> Thresholds:
		var thresholds: Thresholds = Thresholds.new()
		thresholds.dead_zone = config.joystick_dead_zone_ratio
		thresholds.run = config.joystick_run_ratio
		thresholds.walk_back = config.joystick_walk_back_ratio
		return thresholds


static func clamp_to_radius(offset: Vector2, radius: float) -> Vector2:
	return offset.limit_length(radius)


## With the thresholds of config (BALANCE §11 defaults).
static func interpret(
	offset: Vector2, radius: float, was_running: bool, config: ControlConfigData
) -> Sample:
	return interpret_with(offset, radius, was_running, Thresholds.from_config(config))


static func interpret_with(
	offset: Vector2, radius: float, was_running: bool, thresholds: Thresholds
) -> Sample:
	var sample: Sample = Sample.new()
	if radius <= 0.0:
		push_error("JoystickLogic.interpret: radius must be > 0, got %f" % radius)
		return sample
	var strength: float = minf(offset.length() / radius, 1.0)
	if strength < thresholds.dead_zone:
		return sample
	sample.active = true
	sample.direction = offset.normalized()
	if was_running:
		sample.run_intent = strength >= thresholds.walk_back
	else:
		sample.run_intent = strength > thresholds.run
	return sample
