extends GutTest
## EnemyBrain (specs 006 and 021): the pure Idle/Patrol/Chase/Attack state machine.
## Covers R-006-11 (transition table), R-006-12 (idle/patrol cycle), the logic
## part of R-006-13 (chase on vision), R-006-14 (give up), R-006-15 (no hit on
## every tick, rate independent of the step), the logic part of R-006-18 (no
## living player, INF) and spec 021: R-021-01 (hit on the step that reaches
## range), R-021-02 (never closer than the interval), R-021-03 (one hit per
## interval in range), R-021-04 (leaving range keeps counting, never hits),
## R-021-05 (counts in every state, only with delta), R-021-06 (reset and new
## brain have no previous hit), R-021-07 (interval from the data of the enemy)
## and R-021-08 (no target, no first hit).
## AI values come from zombie_ai.tres and the interval from zombie_slow.tres;
## the hostile robot case reads hostile_robot_basic.tres and its AI.

const AI_PATH: String = "res://resources/ai/zombie_ai.tres"
const ENEMY_PATH: String = "res://resources/enemies/zombie_slow.tres"
const HOSTILE_PATH: String = "res://resources/enemies/hostile_robot_basic.tres"
const DT: float = 1.0 / 60.0
const EPS: float = 0.0001
const HOME: Vector3 = Vector3(3.0, 2.0, -4.0)
const SEEDS: int = 50


func _ai() -> EnemyAiData:
	var ai: EnemyAiData = load(AI_PATH) as EnemyAiData
	return ai


func _interval() -> float:
	var data: EnemyData = load(ENEMY_PATH) as EnemyData
	return data.attack_interval


func _make(rng_seed: int = 1) -> EnemyBrain:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = rng_seed
	var brain: EnemyBrain = EnemyBrain.new(_ai(), _interval(), rng)
	brain.reset(HOME)
	return brain


func _to_patrol(brain: EnemyBrain) -> void:
	brain.tick(_ai().patrol_pause_max + 0.5, INF, false)


func _to_chase(brain: EnemyBrain) -> void:
	brain.tick(DT, _ai().vision_radius, false)


## Reaches ATTACK. The hit of the arrival (spec 021) lands on the second tick
## and is not returned, so the counting helpers only see the hits after it.
func _to_attack(brain: EnemyBrain) -> void:
	_to_chase(brain)
	brain.tick(DT, _ai().attack_range, false)


func _mid_distance() -> float:
	var ai: EnemyAiData = _ai()
	return (ai.vision_radius + ai.give_up_distance) / 2.0


## Ticks inside attack range until a hit lands; returns the ticks used, or -1.
func _ticks_to_hit(brain: EnemyBrain, step: float, max_ticks: int) -> int:
	var in_range: float = _ai().attack_range
	for i: int in max_ticks:
		if brain.tick(step, in_range, false):
			return i + 1
	return -1


func _count_hits(brain: EnemyBrain, step: float, total_time: float) -> int:
	var in_range: float = _ai().attack_range
	var hits: int = 0
	var ticks: int = int(total_time / step)
	for i: int in ticks:
		if brain.tick(step, in_range, false):
			hits += 1
	return hits


# --- R-006-11: transition table -------------------------------------------

func test_r_006_11_starts_in_idle() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	var brain: EnemyBrain = EnemyBrain.new(_ai(), _interval(), rng)
	assert_eq(brain.get_state(), EnemyBrain.State.IDLE, "a new brain is idle")


func test_r_006_11_reset_goes_idle_from_any_state() -> void:
	var brain: EnemyBrain = _make()
	_to_patrol(brain)
	brain.reset(HOME)
	assert_eq(brain.get_state(), EnemyBrain.State.IDLE, "from PATROL")
	_to_chase(brain)
	brain.reset(HOME)
	assert_eq(brain.get_state(), EnemyBrain.State.IDLE, "from CHASE")
	_to_attack(brain)
	brain.reset(HOME)
	assert_eq(brain.get_state(), EnemyBrain.State.IDLE, "from ATTACK")


func test_r_006_11_idle_stays_idle_when_far_and_pause_left() -> void:
	var brain: EnemyBrain = _make()
	brain.tick(DT, _ai().vision_radius + 1.0, false)
	assert_eq(brain.get_state(), EnemyBrain.State.IDLE, "far target, pause not over")


func test_r_006_11_idle_to_chase_on_vision() -> void:
	var brain: EnemyBrain = _make()
	brain.tick(DT, _ai().vision_radius - 1.0, false)
	assert_eq(brain.get_state(), EnemyBrain.State.CHASE, "IDLE -> CHASE")


func test_r_006_11_idle_to_patrol_when_pause_runs_out() -> void:
	var brain: EnemyBrain = _make()
	brain.tick(_ai().patrol_pause_max + 0.5, INF, false)
	assert_eq(brain.get_state(), EnemyBrain.State.PATROL, "IDLE -> PATROL")


func test_r_006_11_patrol_to_chase_on_vision() -> void:
	var brain: EnemyBrain = _make()
	_to_patrol(brain)
	brain.tick(DT, _ai().vision_radius - 1.0, false)
	assert_eq(brain.get_state(), EnemyBrain.State.CHASE, "PATROL -> CHASE")


func test_r_006_11_patrol_to_idle_when_arrived() -> void:
	var brain: EnemyBrain = _make()
	_to_patrol(brain)
	brain.tick(DT, INF, true)
	assert_eq(brain.get_state(), EnemyBrain.State.IDLE, "PATROL -> IDLE")


func test_r_006_11_vision_wins_over_arrival_in_patrol() -> void:
	var brain: EnemyBrain = _make()
	_to_patrol(brain)
	brain.tick(DT, _ai().vision_radius - 1.0, true)
	assert_eq(brain.get_state(), EnemyBrain.State.CHASE, "chase is checked before arrival")


func test_r_006_11_chase_to_attack_in_range() -> void:
	var brain: EnemyBrain = _make()
	_to_chase(brain)
	brain.tick(DT, _ai().attack_range, false)
	assert_eq(brain.get_state(), EnemyBrain.State.ATTACK, "CHASE -> ATTACK at exactly the range")


func test_r_006_11_chase_stays_between_vision_and_give_up() -> void:
	var brain: EnemyBrain = _make()
	_to_chase(brain)
	brain.tick(DT, _mid_distance(), false)
	assert_eq(brain.get_state(), EnemyBrain.State.CHASE, "keeps chasing past vision")
	brain.tick(DT, _ai().give_up_distance, false)
	assert_eq(brain.get_state(), EnemyBrain.State.CHASE, "exactly give_up_distance still chases")


func test_r_006_11_chase_gives_up_to_patrol() -> void:
	var brain: EnemyBrain = _make()
	_to_chase(brain)
	brain.tick(DT, _ai().give_up_distance + 1.0, false)
	assert_eq(brain.get_state(), EnemyBrain.State.PATROL, "CHASE -> PATROL")


func test_r_006_11_attack_to_chase_when_out_of_range() -> void:
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	brain.tick(DT, _ai().attack_range + 0.5, false)
	assert_eq(brain.get_state(), EnemyBrain.State.CHASE, "ATTACK -> CHASE")


func test_r_006_11_attack_stays_while_in_range() -> void:
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	brain.tick(DT, _ai().attack_range, false)
	assert_eq(brain.get_state(), EnemyBrain.State.ATTACK, "stays in ATTACK")


func test_r_006_11_give_up_wins_over_chase() -> void:
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	brain.tick(DT, _ai().give_up_distance + 1.0, false)
	assert_eq(brain.get_state(), EnemyBrain.State.PATROL, "ATTACK -> PATROL, not CHASE")


func test_r_006_11_one_transition_per_tick() -> void:
	var brain: EnemyBrain = _make()
	brain.tick(DT, 0.0, false)
	assert_eq(brain.get_state(), EnemyBrain.State.CHASE, "IDLE next to the target goes to CHASE only")
	brain.tick(DT, 0.0, false)
	assert_eq(brain.get_state(), EnemyBrain.State.ATTACK, "the next tick reaches ATTACK")
	brain.tick(DT, _ai().give_up_distance + 1.0, false)
	assert_eq(brain.get_state(), EnemyBrain.State.PATROL, "ATTACK gives up in one step")


# --- R-006-12: idle / patrol cycle ----------------------------------------

func test_r_006_12_idle_patrol_cycle() -> void:
	var ai: EnemyAiData = _ai()
	var step: float = 0.01
	var brain: EnemyBrain = _make(7)
	var pauses: Array[float] = []
	for cycle: int in 5:
		var ticks: int = 0
		while brain.get_state() == EnemyBrain.State.IDLE and ticks < 100000:
			brain.tick(step, INF, false)
			ticks += 1
		assert_eq(brain.get_state(), EnemyBrain.State.PATROL, "pause ends in PATROL")
		var pause: float = float(ticks) * step
		pauses.append(pause)
		assert_true(pause >= ai.patrol_pause_min - EPS, "pause %f not below min" % pause)
		assert_true(pause <= ai.patrol_pause_max + step + EPS, "pause %f not above max" % pause)
		brain.tick(step, INF, true)
		assert_eq(brain.get_state(), EnemyBrain.State.IDLE, "arrival returns to IDLE")
	var distinct: Dictionary[float, bool] = {}
	for p: float in pauses:
		distinct[p] = true
	assert_gt(distinct.size(), 1, "pauses are drawn again, not repeated")


func test_r_006_12_first_pause_within_range() -> void:
	var ai: EnemyAiData = _ai()
	var step: float = 0.01
	for rng_seed: int in SEEDS:
		var brain: EnemyBrain = _make(rng_seed)
		var ticks: int = 0
		while brain.get_state() == EnemyBrain.State.IDLE and ticks < 100000:
			brain.tick(step, INF, false)
			ticks += 1
		var pause: float = float(ticks) * step
		assert_true(
			pause >= ai.patrol_pause_min - EPS and pause <= ai.patrol_pause_max + step + EPS,
			"seed %d pause %f inside [min, max]" % [rng_seed, pause]
		)


func test_r_006_12_patrol_point_within_radius() -> void:
	var ai: EnemyAiData = _ai()
	var outside: int = 0
	var wrong_height: int = 0
	var points: Dictionary[Vector3, bool] = {}
	for rng_seed: int in SEEDS:
		var brain: EnemyBrain = _make(rng_seed)
		for i: int in 10:
			_to_patrol(brain)
			var point: Vector3 = brain.get_patrol_point()
			points[point] = true
			var offset: Vector2 = Vector2(point.x - HOME.x, point.z - HOME.z)
			if offset.length() > ai.patrol_radius + EPS:
				outside += 1
			if not is_equal_approx(point.y, HOME.y):
				wrong_height += 1
			brain.tick(DT, INF, true)
	assert_eq(outside, 0, "every point is within patrol_radius of home")
	assert_eq(wrong_height, 0, "points keep the height of home")
	assert_gt(points.size(), SEEDS, "points are varied")


func test_r_006_12_stays_in_patrol_until_arrived() -> void:
	var brain: EnemyBrain = _make()
	_to_patrol(brain)
	var left: int = 0
	for i: int in 2000:
		brain.tick(DT, INF, false)
		if brain.get_state() != EnemyBrain.State.PATROL:
			left += 1
	assert_eq(left, 0, "no timeout in PATROL")


func test_r_006_12_new_patrol_point_per_patrol() -> void:
	var brain: EnemyBrain = _make(3)
	_to_patrol(brain)
	var first: Vector3 = brain.get_patrol_point()
	brain.tick(DT, INF, true)
	_to_patrol(brain)
	var second: Vector3 = brain.get_patrol_point()
	assert_ne(first, second, "a new point is picked on each patrol")


func test_r_006_12_patrol_point_follows_reset_home() -> void:
	var ai: EnemyAiData = _ai()
	var brain: EnemyBrain = _make()
	var new_home: Vector3 = Vector3(100.0, 0.0, 100.0)
	brain.reset(new_home)
	_to_patrol(brain)
	var point: Vector3 = brain.get_patrol_point()
	var offset: Vector2 = Vector2(point.x - new_home.x, point.z - new_home.z)
	assert_true(offset.length() <= ai.patrol_radius + EPS, "points are around the new home")


func test_r_006_12_same_seed_same_sequence() -> void:
	var a: EnemyBrain = _make(99)
	var b: EnemyBrain = _make(99)
	var mismatches: int = 0
	for i: int in 3000:
		var arrived: bool = i % 7 == 0
		a.tick(DT, INF, arrived)
		b.tick(DT, INF, arrived)
		if a.get_state() != b.get_state():
			mismatches += 1
		elif a.get_state() == EnemyBrain.State.PATROL and a.get_patrol_point() != b.get_patrol_point():
			mismatches += 1
	assert_eq(mismatches, 0, "same seed, same states and points")


# --- R-006-13 (logic): chase on vision -------------------------------------

func test_r_006_13_chase_on_vision() -> void:
	var radius: float = _ai().vision_radius
	var from_idle: EnemyBrain = _make()
	from_idle.tick(DT, radius, false)
	assert_eq(from_idle.get_state(), EnemyBrain.State.CHASE, "IDLE: exactly vision_radius chases")
	var from_patrol: EnemyBrain = _make()
	_to_patrol(from_patrol)
	from_patrol.tick(DT, radius, false)
	assert_eq(from_patrol.get_state(), EnemyBrain.State.CHASE, "PATROL: exactly vision_radius chases")


func test_r_006_13_no_chase_just_outside_vision() -> void:
	var outside: float = _ai().vision_radius + 0.01
	var from_idle: EnemyBrain = _make()
	from_idle.tick(DT, outside, false)
	assert_eq(from_idle.get_state(), EnemyBrain.State.IDLE, "IDLE: slightly beyond does not chase")
	var from_patrol: EnemyBrain = _make()
	_to_patrol(from_patrol)
	from_patrol.tick(DT, outside, false)
	assert_eq(from_patrol.get_state(), EnemyBrain.State.PATROL, "PATROL: slightly beyond does not chase")


# --- R-006-14: give up ------------------------------------------------------

func test_r_006_14_gives_up_beyond_distance() -> void:
	var ai: EnemyAiData = _ai()
	var brain: EnemyBrain = _make()
	_to_chase(brain)
	brain.tick(DT, ai.give_up_distance + 0.01, false)
	assert_eq(brain.get_state(), EnemyBrain.State.PATROL, "slightly beyond gives up")
	var point: Vector3 = brain.get_patrol_point()
	var offset: Vector2 = Vector2(point.x - HOME.x, point.z - HOME.z)
	assert_true(offset.length() <= ai.patrol_radius + EPS, "it goes to a patrol point near home")


func test_r_006_14_gives_up_from_attack() -> void:
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	brain.tick(DT, _ai().give_up_distance + 0.01, false)
	assert_eq(brain.get_state(), EnemyBrain.State.PATROL, "ATTACK gives up too")


func test_r_006_14_does_not_give_up_within_distance() -> void:
	var brain: EnemyBrain = _make()
	_to_chase(brain)
	for i: int in 100:
		brain.tick(DT, _mid_distance(), false)
	assert_eq(brain.get_state(), EnemyBrain.State.CHASE, "keeps chasing inside give_up_distance")


# --- R-006-15: no hit on every tick, rate independent of the step -----------

func test_r_006_15_no_hit_every_tick() -> void:
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	var hits: int = _count_hits(brain, DT, _interval() * 3.0 + 0.25)
	assert_eq(hits, 3, "three full intervals, three hits")


func test_r_006_15_rate_independent_of_step() -> void:
	var total: float = _interval() * 10.5
	var fine: EnemyBrain = _make()
	_to_attack(fine)
	var slow: EnemyBrain = _make()
	_to_attack(slow)
	var hits_60: int = _count_hits(fine, 1.0 / 60.0, total)
	var hits_30: int = _count_hits(slow, 1.0 / 30.0, total)
	assert_eq(hits_60, 10, "10.5 intervals at 1/60 s")
	assert_eq(hits_30, 10, "10.5 intervals at 1/30 s")


# --- R-021-01: hit on the step that reaches range ---------------------------

func test_r_021_01_hits_on_the_step_that_reaches_range() -> void:
	var brain: EnemyBrain = _make()
	_to_chase(brain)
	var hit: bool = brain.tick(DT, _ai().attack_range, false)
	assert_true(hit, "the CHASE -> ATTACK step hits, with no earlier hit")
	assert_eq(brain.get_state(), EnemyBrain.State.ATTACK, "and the state is ATTACK")
	var ticks: int = _ticks_to_hit(brain, DT, 1000)
	assert_gt(ticks, 0, "the next hit lands")
	var elapsed: float = float(ticks) * DT
	assert_true(elapsed >= _interval() - EPS, "not before a full interval (%f)" % elapsed)
	assert_true(elapsed <= _interval() + DT + EPS, "and right when it is over (%f)" % elapsed)


func test_r_021_01_first_hit_with_fast_arrival() -> void:
	var brain: EnemyBrain = _make()
	var first: bool = brain.tick(DT, 0.0, false)
	assert_false(first, "IDLE -> CHASE does not reach range yet")
	assert_eq(brain.get_state(), EnemyBrain.State.CHASE, "next to the target: CHASE")
	var second: bool = brain.tick(DT, 0.0, false)
	assert_true(second, "arriving in one minimal step hits all the same")
	assert_eq(brain.get_state(), EnemyBrain.State.ATTACK, "in ATTACK")


# --- R-021-02: never two hits closer than the interval ----------------------

func test_r_021_02_returning_early_waits_for_the_rest_of_the_interval() -> void:
	var interval: float = _interval()
	var range_in: float = _ai().attack_range
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	brain.tick(interval * 0.5, range_in + 0.5, false)
	assert_eq(brain.get_state(), EnemyBrain.State.CHASE, "left the range")
	var back: bool = brain.tick(interval * 0.25, range_in, false)
	assert_eq(brain.get_state(), EnemyBrain.State.ATTACK, "back in range")
	assert_false(back, "0.75 intervals since the hit: no hit on return")
	assert_false(brain.tick(interval * 0.125, range_in, false), "0.875 intervals since the hit: still short")
	assert_true(brain.tick(interval * 0.125, range_in, false), "the step that completes the interval hits")


func test_r_021_02_never_two_hits_closer_than_interval() -> void:
	var interval: float = _interval()
	var range_in: float = _ai().attack_range
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	var steps: int = int(interval * 10.0 / DT)
	var last_hit_step: int = 0
	var hits: int = 0
	var too_close: int = 0
	for i: int in range(1, steps + 1):
		var distance: float = range_in if i % 10 < 7 else range_in + 0.5
		if brain.tick(DT, distance, false):
			hits += 1
			if float(i - last_hit_step) * DT < interval - EPS:
				too_close += 1
			last_hit_step = i
	assert_gt(hits, 5, "it keeps hitting while the target is mostly in range")
	assert_eq(too_close, 0, "no two hits closer than the interval")


# --- R-021-03: one hit per interval in range --------------------------------

func test_r_021_03_hits_once_per_interval_in_range() -> void:
	var interval: float = _interval()
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	var first: int = _ticks_to_hit(brain, DT, 1000)
	var second: int = _ticks_to_hit(brain, DT, 1000)
	assert_gt(first, 0, "first hit after the arrival one")
	assert_gt(second, 0, "second hit")
	var gap_first: float = float(first) * DT
	var gap_second: float = float(second) * DT
	assert_true(absf(gap_first - interval) <= DT + EPS, "arrival to first: one interval (%f)" % gap_first)
	assert_true(absf(gap_second - interval) <= DT + EPS, "and one interval again (%f)" % gap_second)


# --- R-021-04: leaving range keeps counting, never hits ---------------------

func test_r_021_04_leaving_range_keeps_counting() -> void:
	var interval: float = _interval()
	var ai: EnemyAiData = _ai()
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	brain.tick(interval * 0.8, ai.attack_range + 0.5, false)
	assert_eq(brain.get_state(), EnemyBrain.State.CHASE, "stepped out of range")
	var back: bool = brain.tick(DT, ai.attack_range, false)
	assert_eq(brain.get_state(), EnemyBrain.State.ATTACK, "back in range")
	assert_false(back, "0.8 intervals since the last hit: not yet")
	var ticks: int = _ticks_to_hit(brain, DT, 1000)
	assert_gt(ticks, 0, "the hit lands")
	var since_hit: float = interval * 0.8 + float(ticks + 1) * DT
	assert_true(since_hit >= interval - EPS, "a full interval from the last hit (%f)" % since_hit)
	assert_true(since_hit <= interval + DT + EPS, "and not a whole new one from the return (%f)" % since_hit)


func test_r_021_04_no_hit_on_tick_that_leaves_range() -> void:
	var interval: float = _interval()
	var ai: EnemyAiData = _ai()
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	brain.tick(interval * 0.9, ai.attack_range, false)
	var hit: bool = brain.tick(interval, ai.attack_range + 0.5, false)
	assert_false(hit, "a tick that leaves the range never hits")
	var huge: float = interval * 5.0
	assert_false(brain.tick(huge, ai.attack_range + 0.5, false), "still CHASE with a huge delta: no hit")
	assert_eq(brain.get_state(), EnemyBrain.State.CHASE, "still CHASE")
	brain.tick(DT, ai.attack_range, false)
	assert_eq(brain.get_state(), EnemyBrain.State.ATTACK, "back in ATTACK")
	assert_false(brain.tick(huge, ai.give_up_distance + 1.0, false), "ATTACK -> PATROL tick with a huge delta")
	assert_eq(brain.get_state(), EnemyBrain.State.PATROL, "gave up")


# --- R-021-05: counts in every state, only with delta -----------------------

func test_r_021_05_counts_in_idle_and_patrol() -> void:
	var interval: float = _interval()
	var ai: EnemyAiData = _ai()
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	brain.tick(DT, ai.give_up_distance + 1.0, false)
	assert_eq(brain.get_state(), EnemyBrain.State.PATROL, "gave up")
	brain.tick(interval * 0.5, INF, false)
	assert_eq(brain.get_state(), EnemyBrain.State.PATROL, "half an interval walking")
	brain.tick(DT, INF, true)
	assert_eq(brain.get_state(), EnemyBrain.State.IDLE, "arrived and idle")
	brain.tick(interval * 0.5, INF, false)
	assert_eq(brain.get_state(), EnemyBrain.State.IDLE, "half an interval idle, inside the pause")
	assert_false(brain.tick(DT, ai.attack_range, false), "IDLE -> CHASE does not hit")
	assert_true(brain.tick(DT, ai.attack_range, false), "the step that reaches range hits")
	assert_eq(brain.get_state(), EnemyBrain.State.ATTACK, "in ATTACK")


func test_r_021_05_counts_while_chasing() -> void:
	var interval: float = _interval()
	var ai: EnemyAiData = _ai()
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	brain.tick(DT, ai.attack_range + 0.5, false)
	assert_eq(brain.get_state(), EnemyBrain.State.CHASE, "left the range")
	assert_false(brain.tick(interval, ai.attack_range + 0.5, false), "a whole interval chasing, no hit")
	assert_true(brain.tick(DT, ai.attack_range, false), "back in range: hit on arrival")


func test_r_021_05_zero_delta_never_completes_the_interval() -> void:
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	var hits: int = 0
	for i: int in 3000:
		if brain.tick(0.0, _ai().attack_range, false):
			hits += 1
	assert_eq(hits, 0, "only delta counts, not the number of steps")


# --- R-021-06: reset and new brain have no previous hit ---------------------

func test_r_021_06_reset_forgets_the_last_hit() -> void:
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	brain.tick(_interval() * 0.8, _ai().attack_range, false)
	brain.reset(HOME)
	_to_chase(brain)
	var hit: bool = brain.tick(DT, _ai().attack_range, false)
	assert_true(hit, "after reset the arrival hits at once")


func test_r_021_06_new_brain_has_no_previous_hit() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	var brain: EnemyBrain = EnemyBrain.new(_ai(), _interval(), rng)
	assert_false(brain.tick(DT, 0.0, false), "IDLE -> CHASE")
	assert_true(brain.tick(DT, 0.0, false), "a brain that was never reset hits on arrival")


# --- R-021-07: the interval comes from the data of the enemy ----------------

func test_r_021_07_hostile_interval_from_its_data() -> void:
	var data: EnemyData = load(HOSTILE_PATH) as EnemyData
	var ai: EnemyAiData = data.ai
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	var brain: EnemyBrain = EnemyBrain.new(ai, data.attack_interval, rng)
	brain.reset(HOME)
	assert_gt(data.attack_interval, _interval(), "the hostile robot is slower than the zombie")
	assert_false(brain.tick(DT, ai.attack_range, false), "IDLE -> CHASE")
	assert_true(brain.tick(DT, ai.attack_range, false), "hit on arrival")
	var step: float = 0.25
	var steps: int = int(data.attack_interval / step)
	var early_hits: int = 0
	for i: int in steps - 1:
		if brain.tick(step, ai.attack_range, false):
			early_hits += 1
	assert_eq(early_hits, 0, "no hit before its own interval, the zombie one included")
	assert_true(brain.tick(step, ai.attack_range, false), "next hit at its own interval")


# --- R-021-08: no target, no first hit --------------------------------------

func test_r_021_08_no_target_never_gets_a_first_hit() -> void:
	var interval: float = _interval()
	var brain: EnemyBrain = _make()
	var hits: int = 0
	var attacks: int = 0
	for i: int in 1000:
		if brain.tick(interval * 2.0, INF, i % 5 == 0):
			hits += 1
		if brain.get_state() == EnemyBrain.State.ATTACK:
			attacks += 1
	assert_eq(hits, 0, "never hits without a target from the start")
	assert_eq(attacks, 0, "and never enters ATTACK")
	_to_chase(brain)
	assert_false(brain.tick(interval * 2.0, INF, false), "a chase that loses the target does not hit")
	assert_eq(brain.get_state(), EnemyBrain.State.PATROL, "it gives up")


# --- R-006-18 (logic): no living player ------------------------------------

func test_r_006_18_no_target_means_no_hit() -> void:
	var brain: EnemyBrain = _make()
	_to_attack(brain)
	brain.tick(_interval() * 0.9, _ai().attack_range, false)
	var hit: bool = brain.tick(_interval(), INF, false)
	assert_false(hit, "no hit when the target is gone")
	assert_eq(brain.get_state(), EnemyBrain.State.PATROL, "ATTACK gives up on INF")
	var hits: int = 0
	for i: int in 1000:
		if brain.tick(DT, INF, false):
			hits += 1
	assert_eq(hits, 0, "never hits without a target")


func test_r_006_18_chase_gives_up_on_no_target() -> void:
	var brain: EnemyBrain = _make()
	_to_chase(brain)
	brain.tick(DT, INF, false)
	assert_eq(brain.get_state(), EnemyBrain.State.PATROL, "CHASE gives up on INF")


func test_r_006_18_idle_and_patrol_never_chase_without_target() -> void:
	var brain: EnemyBrain = _make()
	var chases: int = 0
	for i: int in 3000:
		brain.tick(DT, INF, i % 5 == 0)
		if brain.get_state() == EnemyBrain.State.CHASE or brain.get_state() == EnemyBrain.State.ATTACK:
			chases += 1
	assert_eq(chases, 0, "INF never triggers CHASE or ATTACK")
