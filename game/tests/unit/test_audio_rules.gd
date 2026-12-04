extends GutTest
## AudioRules (spec 023, R-023-06 voice pool choice, R-023-28 random groan interval).
## Seeded RNGs only.


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_r_023_06_first_free_voice() -> void:
	var busy: Array[bool] = [true, false, false]
	var started: Array[int] = [10, 0, 0]
	assert_eq(AudioRules.pick_voice(busy, started), 1, "first voice that is not busy")


func test_r_023_06_all_free_picks_first() -> void:
	var busy: Array[bool] = [false, false, false]
	var started: Array[int] = [5, 1, 3]
	assert_eq(AudioRules.pick_voice(busy, started), 0, "free voice wins over age")


func test_r_023_06_all_busy_steals_oldest() -> void:
	var busy: Array[bool] = [true, true, true]
	var started: Array[int] = [30, 10, 20]
	assert_eq(AudioRules.pick_voice(busy, started), 1, "smallest started_at")


func test_r_023_06_all_busy_tie_picks_lowest_index() -> void:
	var busy: Array[bool] = [true, true, true]
	var started: Array[int] = [7, 4, 4]
	assert_eq(AudioRules.pick_voice(busy, started), 1, "tie goes to the lowest index")


func test_r_023_06_empty_pool() -> void:
	var busy: Array[bool] = []
	var started: Array[int] = []
	assert_eq(AudioRules.pick_voice(busy, started), AudioRules.NO_VOICE, "no voices")
	assert_eq(AudioRules.NO_VOICE, -1, "sentinel value")


func test_r_023_06_size_mismatch_is_an_error() -> void:
	var busy: Array[bool] = [true, true]
	var started: Array[int] = [1]
	assert_eq(AudioRules.pick_voice(busy, started), AudioRules.NO_VOICE, "mismatch gives no voice")
	assert_push_error_count(1)


func test_r_023_28_interval_within_range() -> void:
	var rng: RandomNumberGenerator = _rng(5)
	for i: int in 200:
		var interval: float = AudioRules.next_groan_interval_s(rng, 4.0, 9.0)
		assert_between(interval, 4.0, 9.0, "inside [min, max]")


func test_r_023_28_same_seed_same_sequence() -> void:
	var a: RandomNumberGenerator = _rng(42)
	var b: RandomNumberGenerator = _rng(42)
	for i: int in 20:
		assert_eq(
			AudioRules.next_groan_interval_s(a, 4.0, 9.0),
			AudioRules.next_groan_interval_s(b, 4.0, 9.0),
			"deterministic")


func test_r_023_28_different_seed_different_sequence() -> void:
	var a: RandomNumberGenerator = _rng(1)
	var b: RandomNumberGenerator = _rng(2)
	var differs: bool = false
	for i: int in 10:
		if AudioRules.next_groan_interval_s(a, 4.0, 9.0) != AudioRules.next_groan_interval_s(b, 4.0, 9.0):
			differs = true
	assert_true(differs, "other seed, other intervals")


func test_r_023_28_equal_bounds() -> void:
	assert_eq(AudioRules.next_groan_interval_s(_rng(3), 6.0, 6.0), 6.0, "min == max")


func test_r_023_28_inverted_bounds_is_an_error() -> void:
	var interval: float = AudioRules.next_groan_interval_s(_rng(3), 9.0, 4.0)
	assert_eq(interval, 9.0, "returns min_s")
	assert_push_error_count(1)
