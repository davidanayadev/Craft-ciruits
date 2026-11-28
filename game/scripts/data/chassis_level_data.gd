class_name ChassisLevelData
extends Resource
## Chassis level table (BALANCE.md §6.1): the only place where the XP
## thresholds, the inventory slots per level and the number of levels live
## (R-014-01). ChassisLevelSystem turns a total XP into a level with it.

const FIRST_LEVEL := 1

## Total (accumulated) XP to reach each level, level 1 first (BALANCE §6.1).
@export var xp_required: Array[int] = []
## Inventory slots at each level, level 1 first (BALANCE §6.1).
@export var inventory_slots: Array[int] = []
## Memory taught at each level, level 1 first; null where the level opens a
## Core slot (BALANCE §6.1, spec 017).
@export var level_engrams: Array[EngramData] = []
## Whether each level opens a Core slot, level 1 first (BALANCE §6.1, spec 017).
@export var opens_core_slot: Array[bool] = []


func get_level_count() -> int:
	return inventory_slots.size()


## Level outside 1..get_level_count() → push_error and 0.
func get_inventory_slots(level: int) -> int:
	return _value_at(inventory_slots, level)


## Total XP to reach level; outside 1..get_level_count() → push_error and 0.
func get_xp_required(level: int) -> int:
	return _value_at(xp_required, level)


## Empty when valid: same size, at least one level, first threshold 0 (R-014-02),
## thresholds strictly increasing, slots never decreasing (plan 014 D8).
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if inventory_slots.is_empty():
		problems.append("there are no levels")
	if xp_required.size() != inventory_slots.size():
		problems.append("xp_required and inventory_slots differ in size")
	if not xp_required.is_empty() and xp_required[0] != 0:
		problems.append("the first level does not start at 0 XP")
	if not _is_increasing(xp_required):
		problems.append("xp_required does not increase with the level")
	if not _is_non_decreasing(inventory_slots):
		problems.append("inventory_slots decreases with the level")
	return problems


## Empty when valid (R-017-04): same size as inventory_slots, one reward per
## level, no memory twice, every memory in catalog, catalog not null. Apart from
## validate(): ChassisLevelSystem calls that one and needs no rewards (plan 017 D5).
func validate_rewards(catalog: DataCatalog) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if catalog == null:
		problems.append("there is no catalog to check the memories")
	if level_engrams.size() != inventory_slots.size():
		problems.append("level_engrams and inventory_slots differ in size")
	if opens_core_slot.size() != inventory_slots.size():
		problems.append("opens_core_slot and inventory_slots differ in size")
	var taught: Array[StringName] = []
	for index: int in mini(level_engrams.size(), opens_core_slot.size()):
		var level: int = FIRST_LEVEL + index
		var engram: EngramData = level_engrams[index]
		if (engram != null) == opens_core_slot[index]:
			problems.append("level %d must give exactly one reward" % level)
		if engram == null:
			continue
		if taught.has(engram.id):
			problems.append("level %d repeats the memory '%s'" % [level, engram.id])
		taught.append(engram.id)
		if catalog != null and not catalog.has_engram(engram.id):
			problems.append("level %d teaches '%s', which is not in the catalog" % [level, engram.id])
	return problems


## Memory taught at level, or null; outside 1..get_level_count() → push_error and null.
func get_engram(level: int) -> EngramData:
	if not _is_level(level):
		return null
	var index: int = level - FIRST_LEVEL
	return level_engrams[index] if index < level_engrams.size() else null


## Level that teaches engram_id; 0 when no level teaches it.
func get_engram_level(engram_id: StringName) -> int:
	for index: int in level_engrams.size():
		var engram: EngramData = level_engrams[index]
		if engram != null and engram.id == engram_id:
			return FIRST_LEVEL + index
	return 0


## Core slots opened by level and every level below it (R-017-05).
## Outside 1..get_level_count() → push_error and 0.
func get_open_core_slots(level: int) -> int:
	if not _is_level(level):
		return 0
	var open: int = 0
	for index: int in mini(level - FIRST_LEVEL + 1, opens_core_slot.size()):
		if opens_core_slot[index]:
			open += 1
	return open


## Core slots opened by the levels above from_level up to to_level, read from
## the table (R-018-30); 0 when to_level <= from_level.
func get_core_slots_opened(from_level: int, to_level: int) -> int:
	if to_level <= from_level:
		return 0
	return get_open_core_slots(to_level) - get_open_core_slots(from_level)


## Core slots the whole table opens.
func get_core_slot_count() -> int:
	return opens_core_slot.count(true)


## Level that opens slot (0-based); outside 0..get_core_slot_count() - 1 → push_error and 0.
func get_core_slot_level(slot: int) -> int:
	var seen: int = 0
	for index: int in opens_core_slot.size():
		if not opens_core_slot[index]:
			continue
		if seen == slot:
			return FIRST_LEVEL + index
		seen += 1
	push_error(
		"ChassisLevelData: slot %d is outside 0..%d." % [slot, get_core_slot_count() - 1]
	)
	return 0


func _is_level(level: int) -> bool:
	if level < FIRST_LEVEL or level > get_level_count():
		push_error(
			"ChassisLevelData: level %d is outside %d..%d."
			% [level, FIRST_LEVEL, get_level_count()]
		)
		return false
	return true


func _value_at(values: Array[int], level: int) -> int:
	var index: int = level - FIRST_LEVEL
	if index < 0 or index >= values.size():
		push_error(
			"ChassisLevelData: level %d is outside %d..%d."
			% [level, FIRST_LEVEL, get_level_count()]
		)
		return 0
	return values[index]


static func _is_increasing(values: Array[int]) -> bool:
	for i: int in range(1, values.size()):
		if values[i] <= values[i - 1]:
			return false
	return true


static func _is_non_decreasing(values: Array[int]) -> bool:
	for i: int in range(1, values.size()):
		if values[i] < values[i - 1]:
			return false
	return true
