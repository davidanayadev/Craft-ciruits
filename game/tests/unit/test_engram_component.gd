extends GutTest
## EngramComponent (spec 017, plan D9-D11, D14): the learned and installed
## memories of one player. Learning by level without a fact and announcing on
## level-up (R-017-09, R-017-10), installing, replacing and uninstalling
## (R-017-15 to R-017-18), permanence (R-017-11) and the save (R-017-27 to
## R-017-29, R-017-31, R-017-32).

const CATALOG_PATH := "res://resources/data_catalog.tres"
const CHASSIS_LEVELS_PATH := "res://resources/progression/chassis_levels.tres"

var _catalog: DataCatalog
var _learned_facts: Array[StringName] = []
var _changed_count: int = 0


func before_each() -> void:
	_catalog = load(CATALOG_PATH) as DataCatalog
	_learned_facts = []
	_changed_count = 0


func _on_learned(engram: EngramData) -> void:
	_learned_facts.append(engram.id)


func _on_changed() -> void:
	_changed_count += 1


## In the tree with the game table and catalog, learned up to level, counters connected after.
func _engrams(level: int = 1) -> EngramComponent:
	var engrams: EngramComponent = EngramComponent.new()
	engrams.catalog = _catalog
	add_child_autofree(engrams)
	engrams.set_level_table(load(CHASSIS_LEVELS_PATH) as ChassisLevelData)
	engrams.learn_up_to(level)
	engrams.engram_learned.connect(_on_learned)
	engrams.engrams_changed.connect(_on_changed)
	return engrams


func _ids(engrams: Array[EngramData]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for engram: EngramData in engrams:
		ids.append(&"" if engram == null else engram.id)
	return ids


func test_r_017_09_learns_every_level_up_to() -> void:
	var engrams: EngramComponent = _engrams(1)
	assert_eq(_ids(engrams.get_learned()), [&"efficient_cell"], "level 1 teaches efficient cell")
	assert_eq(engrams.get_slot_count(), 3, "one slot per Core-slot level of the table")
	assert_eq(_ids(engrams.get_installed()), [&"", &"", &""], "a new world installs nothing")
	var learned: Array[EngramData] = engrams.learn_up_to(4)
	assert_eq(_ids(learned), [&"agile_servos", &"reinforced_fist"], "the new ones, level order")
	assert_eq(engrams.get_learned().size(), 3, "learned up to level 4")
	assert_eq(_changed_count, 1, "one engrams_changed for the new ones")
	assert_eq(engrams.learn_up_to(4).size(), 0, "nothing new at the same level")
	assert_eq(_changed_count, 1, "no engrams_changed without new memories")


func test_r_017_10_learn_up_to_emits_no_fact() -> void:
	var engrams: EngramComponent = _engrams(1)
	engrams.learn_up_to(10)
	assert_eq(_learned_facts.size(), 0, "learning by level is not the fact")


func test_r_017_10_announce_emits_one_fact_per_learned() -> void:
	var engrams: EngramComponent = _engrams(1)
	engrams.learn_up_to(5)
	engrams.announce_learned()
	assert_eq(_learned_facts, [&"agile_servos", &"reinforced_fist", &"economic_strike"], "one fact each")
	engrams.announce_learned()
	assert_eq(_learned_facts.size(), 3, "announced ones are forgotten")


func test_r_017_10_pending_is_replaced_not_accumulated() -> void:
	var engrams: EngramComponent = _engrams(1)
	engrams.learn_up_to(3)
	engrams.learn_up_to(3)
	engrams.announce_learned()
	assert_eq(_learned_facts.size(), 0, "a later learn_up_to with nothing new empties the pending list")
	engrams.learn_up_to(4)
	engrams.from_save_data(engrams.to_save_data())
	engrams.announce_learned()
	assert_eq(_learned_facts.size(), 0, "a load empties the pending list")


func test_r_017_15_install_emits_changed_once() -> void:
	var engrams: EngramComponent = _engrams(2)
	var result: ActionResult = engrams.install(0, &"efficient_cell", 1)
	assert_true(result.ok, "installed in the active free slot")
	assert_eq(_ids(engrams.get_installed()), [&"efficient_cell", &"", &""], "in slot 0")
	assert_eq(_changed_count, 1, "engrams_changed once")
	assert_eq(_learned_facts.size(), 0, "installing is not learning")


func test_r_017_16_replace_keeps_old_learned() -> void:
	var engrams: EngramComponent = _engrams(3)
	engrams.install(0, &"efficient_cell", 1)
	var result: ActionResult = engrams.install(0, &"agile_servos", 1)
	assert_true(result.ok, "replaced")
	assert_eq(_ids(engrams.get_installed()), [&"agile_servos", &"", &""], "slot 0 holds the new one")
	assert_true(_ids(engrams.get_learned()).has(&"efficient_cell"), "the replaced one stays learned")
	assert_eq(_changed_count, 2, "one engrams_changed per change")


func test_r_017_17_uninstall_frees_slot() -> void:
	var engrams: EngramComponent = _engrams(2)
	engrams.install(0, &"efficient_cell", 1)
	var result: ActionResult = engrams.uninstall(0)
	assert_true(result.ok, "uninstalled")
	assert_eq(_ids(engrams.get_installed()), [&"", &"", &""], "slot 0 is free")
	assert_eq(_changed_count, 2, "install and uninstall")
	var empty: ActionResult = engrams.uninstall(0)
	assert_eq(empty.error_key, EngramRules.ERR_ENGRAM_SLOT_EMPTY, "nothing to uninstall")
	assert_eq(_changed_count, 2, "a refusal emits nothing")


func test_r_017_17_uninstall_from_inactive_slot() -> void:
	var engrams: EngramComponent = _engrams(2)
	engrams.install(0, &"efficient_cell", 1)
	# The Core is lost: slot 0 stops being active, the memory stays installed.
	var result: ActionResult = engrams.uninstall(0)
	assert_true(result.ok, "uninstalling needs no active slot (spec 017, question 6)")


func test_r_017_11_uninstall_keeps_learned() -> void:
	var engrams: EngramComponent = _engrams(2)
	engrams.install(0, &"efficient_cell", 1)
	engrams.uninstall(0)
	engrams.learn_up_to(1)
	assert_eq(_ids(engrams.get_learned()), [&"efficient_cell"], "never forgotten")


func test_r_017_18_refusal_changes_and_emits_nothing() -> void:
	var engrams: EngramComponent = _engrams(2)
	var before: Dictionary = engrams.to_save_data()
	var not_learned: ActionResult = engrams.install(0, &"agile_servos", 1)
	assert_eq(not_learned.error_key, EngramRules.ERR_ENGRAM_NOT_LEARNED, "agile servos is not learned")
	var inactive: ActionResult = engrams.install(1, &"efficient_cell", 1)
	assert_eq(inactive.error_key, EngramRules.ERR_ENGRAM_SLOT_NOT_ACTIVE, "slot 1 is closed")
	engrams.install(0, &"efficient_cell", 1)
	before = engrams.to_save_data()
	_changed_count = 0
	var twice: ActionResult = engrams.install(0, &"efficient_cell", 1)
	assert_eq(twice.error_key, EngramRules.ERR_ENGRAM_ALREADY_INSTALLED, "already in slot 0")
	var unknown: ActionResult = engrams.install(0, &"no_such_memory", 1)
	assert_eq(unknown.error_key, ActionResult.ERR_INVALID_REQUEST, "unknown id")
	assert_push_error("no_such_memory")
	var bad_slot: ActionResult = engrams.uninstall(7)
	assert_eq(bad_slot.error_key, ActionResult.ERR_INVALID_REQUEST, "slot 7 does not exist")
	assert_push_error("slot 7")
	assert_eq(engrams.to_save_data(), before, "nothing changed")
	assert_eq(_changed_count, 0, "nothing emitted")


func test_r_017_12_invalid_table_has_no_slots() -> void:
	var engrams: EngramComponent = EngramComponent.new()
	engrams.catalog = _catalog
	add_child_autofree(engrams)
	var levels: ChassisLevelData = ChassisLevelData.new()
	levels.xp_required = [0, 10]
	levels.inventory_slots = [5, 5]
	engrams.set_level_table(levels)
	assert_push_error("invalid")
	assert_eq(engrams.get_slot_count(), 0, "no slots with invalid rewards (plan 017 D5)")
	assert_eq(engrams.learn_up_to(2).size(), 0, "nothing learned")


func test_r_017_21_active_modifiers_only_of_active_slots() -> void:
	var engrams: EngramComponent = _engrams(3)
	engrams.install(0, &"agile_servos", 1)
	assert_eq(engrams.get_active_modifiers(1).size(), 4, "agile servos has 4 modifiers")
	assert_eq(engrams.get_active_modifiers(0).size(), 0, "no active slot, no modifier")


func test_r_017_27_in_persistent_group_with_contract() -> void:
	var engrams: EngramComponent = _engrams(1)
	assert_eq(engrams.get_save_key(), &"engrams", "save key")
	assert_true(engrams.has_method(&"to_save_data"), "to_save_data")
	assert_true(engrams.has_method(&"from_save_data"), "from_save_data")
	var scene: PackedScene = load("res://scenes/entities/robot.tscn") as PackedScene
	var robot: Node = scene.instantiate()
	var node: Node = robot.get_node_or_null(^"Engrams")
	assert_not_null(node, "robot.tscn has an Engrams node")
	if node != null:
		assert_true(node is EngramComponent, "it is an EngramComponent")
		assert_true(node.is_in_group(&"persistent"), "in the persistent group")
	robot.free()


func test_r_017_28_save_holds_ids_only() -> void:
	var engrams: EngramComponent = _engrams(3)
	engrams.install(0, &"agile_servos", 1)
	var data: Dictionary = engrams.to_save_data()
	assert_eq(data.keys().size(), 2, "learned and installed only, nothing derived")
	var learned: Array = data["learned"]
	var installed: Array = data["installed"]
	assert_eq(learned, ["efficient_cell", "agile_servos"], "learned ids, learning order")
	assert_eq(installed, ["agile_servos", null, null], "one entry per slot")


func test_r_017_28_round_trip() -> void:
	var source: EngramComponent = _engrams(5)
	source.install(0, &"reinforced_fist", 1)
	var data: Dictionary = JSON.parse_string(JSON.stringify(source.to_save_data()))
	var target: EngramComponent = _engrams(1)
	target.from_save_data(data)
	assert_eq(_ids(target.get_learned()), _ids(source.get_learned()), "same learned")
	assert_eq(_ids(target.get_installed()), _ids(source.get_installed()), "same installed")


func test_r_017_29_load_emits_state_only() -> void:
	var source: EngramComponent = _engrams(5)
	var data: Dictionary = source.to_save_data()
	var target: EngramComponent = _engrams(1)
	_changed_count = 0
	_learned_facts = []
	target.from_save_data(data)
	assert_eq(_changed_count, 1, "one engrams_changed per valid load")
	target.from_save_data(data)
	assert_eq(_changed_count, 2, "also when nothing changed")
	assert_eq(_learned_facts.size(), 0, "never engram_learned on load")


func test_r_017_31_saved_union_level() -> void:
	var engrams: EngramComponent = _engrams(4)
	engrams.from_save_data({"learned": ["economic_strike"], "installed": [null, null, null]})
	assert_eq(
		_ids(engrams.get_learned()),
		[&"economic_strike", &"efficient_cell", &"agile_servos", &"reinforced_fist"],
		"saved ones plus those of level 4"
	)


func test_r_017_32_drops_unknown_id() -> void:
	var engrams: EngramComponent = _engrams(2)
	engrams.from_save_data({"learned": ["efficient_cell", "nope"], "installed": ["nope", null, null]})
	assert_push_error("nope")
	assert_push_error("nope")
	assert_eq(_ids(engrams.get_learned()), [&"efficient_cell"], "the unknown learned id is dropped")
	assert_eq(_ids(engrams.get_installed()), [&"", &"", &""], "the unknown installed id is dropped")


func test_r_017_32_drops_installed_not_learned() -> void:
	var engrams: EngramComponent = _engrams(2)
	engrams.from_save_data({"learned": ["efficient_cell"], "installed": ["efficient_cell", "agile_servos", null]})
	assert_push_error("agile_servos")
	assert_eq(_ids(engrams.get_installed()), [&"efficient_cell", &"", &""], "not learned → dropped")


func test_r_017_32_drops_duplicate() -> void:
	var engrams: EngramComponent = _engrams(2)
	engrams.from_save_data({"learned": ["efficient_cell"], "installed": ["efficient_cell", null, "efficient_cell"]})
	assert_push_error("efficient_cell")
	assert_eq(_ids(engrams.get_installed()), [&"efficient_cell", &"", &""], "the second one is dropped")


func test_r_017_32_drops_slot_beyond_table() -> void:
	var engrams: EngramComponent = _engrams(3)
	engrams.from_save_data({
		"learned": ["efficient_cell", "agile_servos"],
		"installed": ["efficient_cell", null, null, "agile_servos"],
	})
	assert_push_error("slot 3")
	assert_eq(_ids(engrams.get_installed()), [&"efficient_cell", &"", &""], "slot 3 is beyond the table")


func test_r_017_32_malformed_changes_nothing() -> void:
	var engrams: EngramComponent = _engrams(2)
	engrams.install(0, &"efficient_cell", 1)
	var before: Dictionary = engrams.to_save_data()
	_changed_count = 0
	engrams.from_save_data({"installed": [null, null, null]})
	assert_push_error("no change")
	engrams.from_save_data({"learned": [], "installed": "efficient_cell"})
	assert_push_error("no change")
	assert_eq(engrams.to_save_data(), before, "nothing changed")
	assert_eq(_changed_count, 0, "nothing emitted")
