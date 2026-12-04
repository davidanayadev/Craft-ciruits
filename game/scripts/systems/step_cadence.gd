class_name StepCadence
extends RefCounted
## When a footstep sounds (spec 023, R-023-22): the first step the frame the
## robot starts to move, then one each interval of its gait. Pure: the caller
## gives the delta and the gait (P3, P13).

var _walk_interval_s: float
var _run_interval_s: float
var _moving: bool = false
## Time since the last step.
var _elapsed_s: float = 0.0


func _init(walk_interval_s: float, run_interval_s: float) -> void:
	if walk_interval_s <= 0.0 or run_interval_s <= 0.0:
		push_error(
			"StepCadence: the step intervals must be > 0 (walk %f, run %f); no step will sound after the first."
			% [walk_interval_s, run_interval_s]
		)
	_walk_interval_s = walk_interval_s
	_run_interval_s = run_interval_s


## true when a step sounds in this delta. IDLE resets the cadence. A change
## between WALK and RUN keeps the time walked and uses the new interval. At most
## one step per call: a long frame does not burst steps.
func advance(delta: float, gait: LocomotionSystem.Gait) -> bool:
	if gait == LocomotionSystem.Gait.IDLE:
		reset()
		return false
	if not _moving:
		_moving = true
		_elapsed_s = 0.0
		return true
	_elapsed_s += delta
	var interval_s: float = _run_interval_s if gait == LocomotionSystem.Gait.RUN else _walk_interval_s
	if interval_s <= 0.0 or _elapsed_s < interval_s:
		return false
	_elapsed_s = fmod(_elapsed_s, interval_s)
	return true


## The next step that moves sounds at once.
func reset() -> void:
	_moving = false
	_elapsed_s = 0.0
