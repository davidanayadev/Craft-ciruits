class_name EngramRules
extends RefCounted
## Pure rules of the Core slots and the memories (spec 017, plan D8). No nodes,
## no autoloads. Active slots are always the first ones (0..n-1): the level
## opens them in order and a Core with fewer slots turns off the last ones.

const ERR_ENGRAM_NOT_LEARNED := &"ERR_ENGRAM_NOT_LEARNED"
const ERR_ENGRAM_ALREADY_INSTALLED := &"ERR_ENGRAM_ALREADY_INSTALLED"
const ERR_ENGRAM_SLOT_NOT_ACTIVE := &"ERR_ENGRAM_SLOT_NOT_ACTIVE"
const ERR_ENGRAM_SLOT_EMPTY := &"ERR_ENGRAM_SLOT_EMPTY"


## No Core → 0; else mini(open_slots, the Core's engram_slots) (R-017-12).
static func active_slot_count(open_slots: int, core: ItemStack) -> int:
	if core == null:
		return 0
	var piece: PieceData = core.item as PieceData
	if piece == null:
		push_error("EngramRules: the Core stack holds no PieceData.")
		return 0
	return maxi(mini(open_slots, piece.engram_slots), 0)


## Success when engram is learned, installed in no slot (also not in slot) and
## slot is active (R-017-15, R-017-16, R-017-18). Active slots are limited to
## installed.size() (plan 017 D8). A slot outside installed or a null engram →
## push_error, ERR_INVALID_REQUEST.
static func check_install(
	learned: Array[EngramData], installed: Array[EngramData], slot: int, engram: EngramData,
	active_slots: int
) -> ActionResult:
	if slot < 0 or slot >= installed.size():
		push_error("EngramRules: slot %d is outside 0..%d." % [slot, installed.size() - 1])
		return ActionResult.failure(ActionResult.ERR_INVALID_REQUEST)
	if engram == null:
		push_error("EngramRules: there is no memory to install.")
		return ActionResult.failure(ActionResult.ERR_INVALID_REQUEST)
	if not _has_id(learned, engram.id):
		return ActionResult.failure(ERR_ENGRAM_NOT_LEARNED)
	if _has_id(installed, engram.id):
		return ActionResult.failure(ERR_ENGRAM_ALREADY_INSTALLED)
	if slot >= mini(active_slots, installed.size()):
		return ActionResult.failure(ERR_ENGRAM_SLOT_NOT_ACTIVE)
	return ActionResult.success()


## Modifiers of the memories installed in slots 0..active_slots - 1, slot
## order (R-017-21). Active slots are limited to installed.size() (plan 017 D8).
static func active_modifiers(installed: Array[EngramData], active_slots: int) -> Array[StatModifier]:
	var modifiers: Array[StatModifier] = []
	for slot: int in clampi(active_slots, 0, installed.size()):
		var engram: EngramData = installed[slot]
		if engram != null:
			modifiers.append_array(engram.modifiers)
	return modifiers


## Memories of levels 1..level, level order (R-017-09). No table, invalid
## rewards (ChassisLevelData.validate_rewards) or a level outside the table →
## push_error and empty.
static func learned_up_to(level: int, levels: ChassisLevelData, catalog: DataCatalog) -> Array[EngramData]:
	var learned: Array[EngramData] = []
	if levels == null:
		push_error("EngramRules: no chassis level table.")
		return learned
	var problems: PackedStringArray = levels.validate_rewards(catalog)
	if not problems.is_empty():
		push_error("EngramRules: invalid level rewards: %s." % problems)
		return learned
	if level < ChassisLevelData.FIRST_LEVEL or level > levels.get_level_count():
		push_error("EngramRules: level %d is outside the table." % level)
		return learned
	for each_level: int in range(ChassisLevelData.FIRST_LEVEL, level + 1):
		var engram: EngramData = levels.get_engram(each_level)
		if engram != null:
			learned.append(engram)
	return learned


static func _has_id(engrams: Array[EngramData], id: StringName) -> bool:
	for engram: EngramData in engrams:
		if engram != null and engram.id == id:
			return true
	return false
