extends GutTest
## TipRules (spec 020, R-020-43): a random tip, never the last one shown when
## there is more than one. Seeded RNGs only (P13).


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_r_020_43_never_repeats_last() -> void:
	var rng: RandomNumberGenerator = _rng(7)
	var last: int = -1
	for i: int in 200:
		var next: int = TipRules.next_index(4, last, rng)
		assert_between(next, 0, 3, "in range")
		assert_ne(next, last, "never the last one")
		last = next


func test_r_020_43_every_tip_can_show() -> void:
	var rng: RandomNumberGenerator = _rng(11)
	var seen: Dictionary[int, bool] = {}
	for i: int in 200:
		seen[TipRules.next_index(4, 0, rng)] = true
	assert_eq(seen.keys().size(), 3, "every tip but the last one shows")
	assert_false(seen.has(0), "never the last one")


func test_r_020_43_single_tip() -> void:
	assert_eq(TipRules.next_index(1, 0, _rng(1)), 0, "the only tip repeats")
	assert_eq(TipRules.next_index(1, -1, _rng(1)), 0, "first show")


func test_r_020_43_no_tips() -> void:
	assert_eq(TipRules.next_index(0, -1, _rng(1)), -1, "no tip")


func test_r_020_43_last_out_of_range_is_ignored() -> void:
	var next: int = TipRules.next_index(3, 9, _rng(3))
	assert_between(next, 0, 2, "a stale last index from a longer list")
