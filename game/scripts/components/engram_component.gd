class_name EngramComponent
extends Node
## The memories of one player (spec 017, plan D9): the learned ones, in
## learning order, and the one installed in each Core slot. Per-player state
## (constitution P4), never in an autoload. It reads neither the level nor the
## Core: whoever uses it passes the level (learn_up_to) and the active slots
## (install, get_active_modifiers). Learned memories are never forgotten
## (R-017-11): nothing removes one from the learned list.

## State: the learned or installed memories changed; once per change and per valid load.
signal engrams_changed
## Fact: a memory was learned by a level-up (R-017-10). Never on load.
signal engram_learned(engram: EngramData)

## Save contract (spec 010, architecture §10.2).
const SAVE_KEY := &"engrams"
const _LEARNED_KEY := "learned"
const _INSTALLED_KEY := "installed"

## Validates ids on install and on load; DataRegistry's catalog when left null.
var catalog: DataCatalog = null

## Null when the table is missing or its rewards are invalid (plan 017 D5).
var _levels: ChassisLevelData = null
var _learned: Array[EngramData] = []
## One entry per Core slot of the table; null = free.
var _installed: Array[EngramData] = []
## Learned by the last learn_up_to, waiting for announce_learned (plan 017 D10).
var _pending: Array[EngramData] = []
## Level of the last learn_up_to; 0 before the first one.
var _known_level: int = 0


func _ready() -> void:
	_ensure_catalog()


## Sizes the slots to the table's Core slots, keeping what is installed. A
## missing table or invalid rewards → push_error, no slots and nothing to learn
## (plan 017 D5).
func set_level_table(levels: ChassisLevelData) -> void:
	_ensure_catalog()
	var problems: PackedStringArray = (
		PackedStringArray(["there is no table"]) if levels == null
		else levels.validate_rewards(catalog)
	)
	if not problems.is_empty():
		push_error("EngramComponent '%s': invalid level rewards: %s." % [name, problems])
		_levels = null
		_installed.clear()
		return
	_levels = levels
	_installed.resize(_levels.get_core_slot_count())


## Learns, with no fact, the memories of levels 1..level not learned yet and
## returns them; engrams_changed if any. The pending list of announce_learned
## is REPLACED by them, also by an empty list, never accumulated: otherwise a
## memory learned in _ready() or by a load would be announced at the next
## level-up (plan 017 D10).
func learn_up_to(level: int) -> Array[EngramData]:
	_known_level = level
	var learned: Array[EngramData] = []
	if _levels != null:
		for engram: EngramData in EngramRules.learned_up_to(level, _levels, catalog):
			if not _has_id(_learned, engram.id):
				_learned.append(engram)
				learned.append(engram)
	_pending = learned.duplicate()
	if not learned.is_empty():
		engrams_changed.emit()
	return learned


## engram_learned for each memory of the last learn_up_to, then forgets them.
## Robot calls it on level_up, which ExperienceComponent emits right after the
## level_changed of the same gain (plan 014 D4), so the list is that gain's.
func announce_learned() -> void:
	var announced: Array[EngramData] = _pending
	_pending = []
	for engram: EngramData in announced:
		engram_learned.emit(engram)


## Installs engram_id into slot, replacing what it holds (the replaced memory
## stays learned, R-017-16). The rule is EngramRules.check_install. An unknown
## id → push_error, ERR_INVALID_REQUEST. Any refusal changes and emits nothing.
func install(slot: int, engram_id: StringName, active_slots: int) -> ActionResult:
	if catalog == null or not catalog.has_engram(engram_id):
		push_error("EngramComponent '%s': unknown memory '%s'." % [name, engram_id])
		return ActionResult.failure(ActionResult.ERR_INVALID_REQUEST)
	var engram: EngramData = catalog.get_engram(engram_id)
	var checked: ActionResult = EngramRules.check_install(_learned, _installed, slot, engram, active_slots)
	if not checked.ok:
		return checked
	_installed[slot] = engram
	engrams_changed.emit()
	return checked


## Frees slot, also an inactive one (spec 017, question 6); the memory stays
## learned (R-017-17). An empty slot → ERR_ENGRAM_SLOT_EMPTY; a slot that does
## not exist → push_error, ERR_INVALID_REQUEST. A refusal emits nothing.
func uninstall(slot: int) -> ActionResult:
	if slot < 0 or slot >= _installed.size():
		push_error("EngramComponent '%s': slot %d does not exist." % [name, slot])
		return ActionResult.failure(ActionResult.ERR_INVALID_REQUEST)
	if _installed[slot] == null:
		return ActionResult.failure(EngramRules.ERR_ENGRAM_SLOT_EMPTY)
	_installed[slot] = null
	engrams_changed.emit()
	return ActionResult.success()


## Copy, learning order.
func get_learned() -> Array[EngramData]:
	return _learned.duplicate()


## Copy, one entry per slot, null = free.
func get_installed() -> Array[EngramData]:
	return _installed.duplicate()


func get_slot_count() -> int:
	return _installed.size()


## Modifiers of the memories installed in slots 0..active_slots - 1 (R-017-21).
func get_active_modifiers(active_slots: int) -> Array[StatModifier]:
	return EngramRules.active_modifiers(_installed, active_slots)


func get_save_key() -> StringName:
	return SAVE_KEY


## Ids only; the open and active slots are derived, never saved (R-017-28).
func to_save_data() -> Dictionary:
	var learned: Array = []
	for engram: EngramData in _learned:
		learned.append(String(engram.id))
	var installed: Array = []
	for engram: EngramData in _installed:
		installed.append(null if engram == null else String(engram.id))
	return {_LEARNED_KEY: learned, _INSTALLED_KEY: installed}


## Learned = valid saved ids ∪ those of the last known level (R-017-31); a bad
## learned or installed entry is dropped with push_error and the rest loads
## (R-017-32). engrams_changed once, never engram_learned (R-017-29). No learned
## list or installed that is not a list → push_error, no change.
func from_save_data(data: Dictionary) -> void:
	var saved_learned: Variant = data.get(_LEARNED_KEY)
	var saved_installed: Variant = data.get(_INSTALLED_KEY)
	if not saved_learned is Array or not saved_installed is Array:
		push_error("EngramComponent '%s': no saved learned and installed lists in %s; no change." % [name, data])
		return
	var learned_entries: Array = saved_learned
	var installed_entries: Array = saved_installed
	var learned: Array[EngramData] = _learned_from_save(learned_entries)
	if _levels != null and _known_level >= ChassisLevelData.FIRST_LEVEL:
		for engram: EngramData in EngramRules.learned_up_to(_known_level, _levels, catalog):
			if not _has_id(learned, engram.id):
				learned.append(engram)
	_installed = _installed_from_save(installed_entries, learned)
	_learned = learned
	_pending = []
	engrams_changed.emit()


func _learned_from_save(entries: Array) -> Array[EngramData]:
	var learned: Array[EngramData] = []
	for entry: Variant in entries:
		var engram: EngramData = _engram_from_save(entry)
		if engram == null:
			push_error("EngramComponent '%s': saved learned memory %s is lost." % [name, entry])
		elif not _has_id(learned, engram.id):
			learned.append(engram)
	return learned


func _installed_from_save(entries: Array, learned: Array[EngramData]) -> Array[EngramData]:
	var installed: Array[EngramData] = []
	installed.resize(_installed.size())
	for slot: int in entries.size():
		var entry: Variant = entries[slot]
		if entry == null:
			continue
		var engram: EngramData = _engram_from_save(entry)
		if slot >= installed.size():
			push_error("EngramComponent '%s': saved slot %d is beyond the table; %s is lost." % [name, slot, entry])
		elif engram == null or not _has_id(learned, engram.id) or _has_id(installed, engram.id):
			push_error("EngramComponent '%s': saved memory %s of slot %d is lost." % [name, entry, slot])
		else:
			installed[slot] = engram
	return installed


## The catalog's memory for a saved id; null for anything else.
func _engram_from_save(entry: Variant) -> EngramData:
	if not entry is String or catalog == null:
		return null
	var id: StringName = StringName(entry as String)
	return catalog.get_engram(id) if catalog.has_engram(id) else null


func _ensure_catalog() -> void:
	if catalog == null:
		catalog = DataRegistry.get_catalog()


static func _has_id(engrams: Array[EngramData], id: StringName) -> bool:
	for engram: EngramData in engrams:
		if engram != null and engram.id == id:
			return true
	return false
