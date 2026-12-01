class_name TipRules
extends RefCounted
## Which tip the loading screen shows (spec 020, R-020-43). The caller owns the
## RandomNumberGenerator: never the global one (P9, P13).


## A random index in [0, count), different from last when count > 1; -1 when
## count is 0. A last outside the range counts as none.
static func next_index(count: int, last: int, rng: RandomNumberGenerator) -> int:
	if count <= 0:
		return -1
	if count == 1:
		return 0
	if last < 0 or last >= count:
		return rng.randi_range(0, count - 1)
	# Pick among the others: skip over the last one.
	var index: int = rng.randi_range(0, count - 2)
	return index + 1 if index >= last else index
