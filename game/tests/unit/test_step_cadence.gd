extends GutTest
## StepCadence (spec 023, R-023-22): footstep timing by gait. Deltas are powers
## of two so the float sums are exact.


const WALK_S: float = 0.5
const RUN_S: float = 0.25


func _cadence() -> StepCadence:
	return StepCadence.new(WALK_S, RUN_S)


func _count_steps(cadence: StepCadence, gait: LocomotionSystem.Gait, total: float, delta: float) -> int:
	var steps: int = 0
	var elapsed: float = 0.0
	while elapsed < total:
		if cadence.advance(delta, gait):
			steps += 1
		elapsed += delta
	return steps


func test_r_023_22_first_walk_frame_steps() -> void:
	assert_true(_cadence().advance(0.125, LocomotionSystem.Gait.WALK), "step as soon as it moves")


func test_r_023_22_first_run_frame_steps() -> void:
	assert_true(_cadence().advance(0.125, LocomotionSystem.Gait.RUN), "step as soon as it runs")


func test_r_023_22_walk_cadence() -> void:
	var cadence: StepCadence = _cadence()
	var steps: Array[float] = []
	var elapsed: float = 0.0
	for i: int in 16:
		if cadence.advance(0.125, LocomotionSystem.Gait.WALK):
			steps.append(elapsed)
		elapsed += 0.125
	assert_eq(steps, [0.0, 0.5, 1.0, 1.5] as Array[float], "first frame, then every interval")


func test_r_023_22_walk_count_over_two_seconds() -> void:
	assert_eq(_count_steps(_cadence(), LocomotionSystem.Gait.WALK, 2.0, 0.125), 4, "frames at 0, 0.5, 1.0, 1.5")
	var cadence: StepCadence = _cadence()
	var steps: int = 0
	for i: int in 17:
		if cadence.advance(0.125, LocomotionSystem.Gait.WALK):
			steps += 1
	assert_eq(steps, 5, "the step at 2.0 s makes five including the first")


func test_r_023_22_run_steps_more_often_than_walk() -> void:
	var walk_steps: int = _count_steps(_cadence(), LocomotionSystem.Gait.WALK, 4.0, 0.125)
	var run_steps: int = _count_steps(_cadence(), LocomotionSystem.Gait.RUN, 4.0, 0.125)
	assert_gt(run_steps, walk_steps, "run cadence is faster")


func test_r_023_22_idle_never_steps() -> void:
	var cadence: StepCadence = _cadence()
	for i: int in 20:
		assert_false(cadence.advance(0.125, LocomotionSystem.Gait.IDLE), "idle is silent")


func test_r_023_22_idle_restarts_cadence() -> void:
	var cadence: StepCadence = _cadence()
	assert_true(cadence.advance(0.125, LocomotionSystem.Gait.WALK), "first step")
	assert_false(cadence.advance(0.125, LocomotionSystem.Gait.WALK), "not yet")
	assert_false(cadence.advance(0.125, LocomotionSystem.Gait.IDLE), "stopped")
	assert_true(cadence.advance(0.125, LocomotionSystem.Gait.WALK), "moving again steps at once")


func test_r_023_22_at_most_one_step_per_call() -> void:
	var cadence: StepCadence = _cadence()
	assert_true(cadence.advance(0.125, LocomotionSystem.Gait.WALK), "first step")
	assert_true(cadence.advance(2.0, LocomotionSystem.Gait.WALK), "one step for a long frame")
	assert_false(cadence.advance(0.0, LocomotionSystem.Gait.WALK), "no second step in the same frame")


func test_r_023_22_remainder_is_kept() -> void:
	var cadence: StepCadence = _cadence()
	assert_true(cadence.advance(0.0, LocomotionSystem.Gait.WALK), "first step")
	assert_true(cadence.advance(0.75, LocomotionSystem.Gait.WALK), "0.75 reaches 0.5, remainder 0.25")
	assert_true(cadence.advance(0.25, LocomotionSystem.Gait.WALK), "0.25 + 0.25 reaches 0.5")


func test_r_023_22_gait_change_keeps_accumulated_time() -> void:
	var cadence: StepCadence = StepCadence.new(0.5, 0.33)
	assert_true(cadence.advance(0.0, LocomotionSystem.Gait.WALK), "step at t=0")
	assert_false(cadence.advance(0.3, LocomotionSystem.Gait.WALK), "0.3 < 0.5")
	assert_true(cadence.advance(0.05, LocomotionSystem.Gait.RUN), "0.35 >= 0.33 with the run interval")


func test_r_023_22_run_to_walk_uses_walk_interval() -> void:
	var cadence: StepCadence = _cadence()
	assert_true(cadence.advance(0.0, LocomotionSystem.Gait.RUN), "first step")
	assert_false(cadence.advance(0.125, LocomotionSystem.Gait.RUN), "0.125 < 0.25")
	assert_false(cadence.advance(0.125, LocomotionSystem.Gait.WALK), "0.25 < 0.5 for walk")
	assert_true(cadence.advance(0.25, LocomotionSystem.Gait.WALK), "0.5 reached")


func test_r_023_22_reset_steps_at_once() -> void:
	var cadence: StepCadence = _cadence()
	assert_true(cadence.advance(0.0, LocomotionSystem.Gait.WALK), "first step")
	assert_false(cadence.advance(0.125, LocomotionSystem.Gait.WALK), "mid interval")
	cadence.reset()
	assert_true(cadence.advance(0.125, LocomotionSystem.Gait.WALK), "reset restarts the cadence")
