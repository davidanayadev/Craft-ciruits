extends GutTest
## BenchScreen (spec 011): the repair bench screen with three tabs, Build,
## Craft and Repair, that opens on Build (R-011-21). Build keeps the behaviour
## of the spec 009 build screen (R-009-38, R-009-39, R-009-64, R-009-65; its
## tests moved here with their names). Craft lists the workbench item recipes
## (R-011-22) with a disabled button and a notice when the player cannot craft
## (R-011-23) and creates at once (R-011-15). Repair lists the damaged pieces or
## says there is nothing to repair (R-011-24). The screen follows the inventory
## (R-011-25), stays open after crafting or repairing (R-011-26) and shows only
## translated keys (R-011-27).
## Headless cannot click Controls (ADR 0002): buttons are pressed by signal.

const SCREEN_SCENE := preload("res://scenes/ui/bench_screen.tscn")
const ROBOT_SCENE := preload("res://scenes/entities/robot.tscn")
const BENCH_SCENE := preload("res://scenes/base/repair_bench.tscn")
const BASE_GRID_PATH := "res://resources/config/base_grid.tres"
const RECIPE_ID := &"charging_station"
const PIECE_RECIPE_IDS: Array[StringName] = [&"basic_arms", &"basic_legs", &"basic_core"]
const SUPPORTED_LOCALES: PackedStringArray = ["en", "es"]
## R-017-13 adds the Memories tab after Repair.
const TAB_TITLE_KEYS: Array[StringName] = [&"BUILD_TITLE", &"CRAFT_TITLE", &"REPAIR_TITLE", &"ENGRAMS_TITLE"]
const KEYS: Array[StringName] = [
	&"BENCH_TITLE",
	&"BUILD_TITLE",
	&"CRAFT_TITLE",
	&"REPAIR_TITLE",
	&"BUILD_BUTTON",
	&"CRAFT_BUTTON",
	&"REPAIR_BUTTON",
	&"BUILD_COST_ENTRY",
	&"BENCH_DURABILITY",
	&"STRUCTURE_CHARGING_STATION",
	&"ITEM_BASIC_ARMS",
	&"ITEM_BASIC_LEGS",
	&"ITEM_BASIC_CORE",
	&"ERR_NOT_ENOUGH_MATERIALS",
	&"ERR_NO_ROOM_FOR_RESULT",
	&"ERR_PIECE_INTACT",
	&"ERR_PIECE_BROKEN",
	&"ERR_PIECE_NOT_FOUND",
	&"MSG_BASE_FULL",
	&"MSG_NOTHING_TO_REPAIR",
]

var _screen: BenchScreen
var _robot: Robot
var _structures: BaseStructures
var _bench: RepairBench


func before_each() -> void:
	_robot = ROBOT_SCENE.instantiate() as Robot
	add_child_autofree(_robot)
	_robot.set_physics_process(false)
	_structures = _new_structures(load(BASE_GRID_PATH) as BuildGridData)
	_bench = BENCH_SCENE.instantiate() as RepairBench
	add_child_autofree(_bench)
	_screen = SCREEN_SCENE.instantiate() as BenchScreen
	add_child_autofree(_screen)


func _new_structures(grid: BuildGridData) -> BaseStructures:
	var structures: BaseStructures = BaseStructures.new()
	structures.grid_config = grid
	add_child_autofree(structures)
	return structures


func _setup() -> void:
	_screen.setup({
		BenchScreen.CONTEXT_PLAYER: _robot,
		BenchScreen.CONTEXT_BASE: _structures,
		BenchScreen.CONTEXT_BENCH: _bench,
	})


func _recipe() -> RecipeData:
	return DataRegistry.get_recipe(RECIPE_ID)


func _section(section_name: String) -> Node:
	return _screen.get_node("%" + section_name)


func _entries_of(section_name: String) -> Array[BenchEntry]:
	var entries: Array[BenchEntry] = []
	for child: Node in _section(section_name).get_children():
		var entry: BenchEntry = child as BenchEntry
		if entry != null and not entry.is_queued_for_deletion():
			entries.append(entry)
	return entries


func _entry() -> Node:
	return _section("BuildSection").get_node_or_null(String(RECIPE_ID))


func _craft_entry(recipe_id: StringName) -> Node:
	return _section("CraftSection").get_node_or_null(String(recipe_id))


func _repair_entry(piece_uid: String) -> Node:
	return _section("RepairSection").get_node_or_null(piece_uid)


func _button(entry: Node = _entry()) -> Button:
	return entry.get_node("ActionButton") as Button


## Recursive: a stacked row (the memories) keeps its labels in a "Text" column.
func _notice(entry: Node = _entry()) -> Label:
	return _label(entry, "Notice")


func _label(entry: Node, label_name: String) -> Label:
	return entry.find_child(label_name, true, false) as Label


func _nothing_to_repair() -> Label:
	return _screen.get_node("%NothingToRepair") as Label


func _give_cost(recipe: RecipeData = _recipe()) -> void:
	var cost: Dictionary[StringName, int] = CraftingSystem.cost_of(recipe)
	for item_id: StringName in cost:
		_robot.inventory.add(item_id, cost[item_id])


## A crafted piece at durability, put in the robot's inventory.
func _give_piece(piece_id: StringName, durability: int) -> ItemStack:
	var piece: ItemStack = CraftingSystem.create_result(DataRegistry.get_item(piece_id))
	piece.durability = durability
	var offered: Array[ItemStack] = [piece]
	assert_true(_robot.inventory.add_stacks(offered).ok, "test setup: the piece fits")
	return piece


## "Scrap x4, Cables x2" in the current language.
func _cost_text(cost: Dictionary[StringName, int]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for item_id: StringName in cost:
		var item_name: String = TranslationServer.translate(DataRegistry.get_item(item_id).name_key)
		parts.append(TranslationServer.translate(&"BUILD_COST_ENTRY") % [item_name, cost[item_id]])
	return ", ".join(parts)


func _has_text(locale: String, key: StringName) -> bool:
	for translation: Translation in TranslationServer.find_translations(locale, true):
		if not translation.get_message(key).is_empty():
			return true
	return false


# --- Tabs (R-011-21) ----------------------------------------------------------

func test_r_011_21_tabs_open_on_build() -> void:
	_setup()
	var tabs: TabContainer = _screen.get_node("%Tabs") as TabContainer
	assert_eq(tabs.get_tab_count(), TAB_TITLE_KEYS.size(), "Build, Craft, Repair and Memories (R-017-13)")
	assert_eq(_screen.get_current_tab(), BenchScreen.Tab.BUILD, "it opens on Build")
	assert_eq(tabs.current_tab, BenchScreen.Tab.BUILD, "the Build tab is shown")
	for i: int in TAB_TITLE_KEYS.size():
		assert_eq(tabs.get_tab_title(i), tr(TAB_TITLE_KEYS[i]), "tab %d is titled by its key" % i)
	assert_same(tabs.get_child(BenchScreen.Tab.BUILD), _section("BuildSection"), "Build tab")
	assert_same(tabs.get_child(BenchScreen.Tab.CRAFT), _section("CraftSection"), "Craft tab")
	assert_same(tabs.get_child(BenchScreen.Tab.REPAIR), _section("RepairSection"), "Repair tab")
	_screen.show_tab(BenchScreen.Tab.REPAIR)
	assert_eq(_screen.get_current_tab(), BenchScreen.Tab.REPAIR, "show_tab switches tabs")


func test_r_011_21_missing_context_reports_error() -> void:
	_screen.setup({BenchScreen.CONTEXT_PLAYER: _robot})
	assert_push_error("BenchScreen")
	assert_eq(_entries_of("BuildSection").size(), 0, "no build entries")
	assert_eq(_entries_of("CraftSection").size(), 0, "no craft entries")
	assert_eq(_entries_of("RepairSection").size(), 0, "no repair entries")


# --- Build (spec 009 tests, moved from test_build_screen.gd) -----------------

func test_r_009_64_lists_recipes_with_name_and_cost() -> void:
	_setup()
	var structure_recipes: int = 0
	for recipe: RecipeData in DataRegistry.get_catalog().get_recipes():
		if recipe.result_structure != null:
			structure_recipes += 1
	assert_eq(_entries_of("BuildSection").size(), structure_recipes, "one entry per structure recipe (R-012-07)")
	assert_not_null(_entry(), "the charging station is listed")
	if _entry() == null:
		return
	assert_eq(_label(_entry(), "Name").text, "STRUCTURE_CHARGING_STATION", "its name, as a key")
	var scrap_name: String = TranslationServer.translate(&"ITEM_SCRAP")
	var expected: String = TranslationServer.translate(&"BUILD_COST_ENTRY") % [scrap_name, 4]
	assert_eq(_label(_entry(), "Cost").text, expected, "its cost (BALANCE §5.3)")


func test_r_009_64_texts_are_keys() -> void:
	_setup()
	var title: Label = _screen.get_node("%Title") as Label
	assert_eq(title.text, "BENCH_TITLE", "the title is a key")
	assert_eq(_button().text, "BUILD_BUTTON", "the button is a key")
	for locale: String in SUPPORTED_LOCALES:
		for key: StringName in KEYS:
			assert_true(_has_text(locale, key), "%s has a text in %s" % [key, locale])


func test_r_009_39_missing_materials_disables() -> void:
	_setup()
	assert_true(_button().disabled, "nothing to pay with: disabled")
	assert_true(_notice().visible, "with a notice")
	assert_eq(_notice().text, String(CraftingSystem.ERR_NOT_ENOUGH_MATERIALS), "the missing-materials key")
	watch_signals(_robot)
	_button().pressed.emit()
	assert_signal_not_emitted(_robot, "build_requested", "a disabled entry asks for nothing")


func test_r_009_38_full_base_disables_with_notice() -> void:
	var full: BuildGridData = BuildGridData.new()
	full.cell_size_m = 1.0
	full.area_size_cells = Vector2i(1, 1)
	full.reserved_cells = [Vector2i(0, 0)] as Array[Vector2i]
	_structures = _new_structures(full)
	_give_cost()
	_setup()
	assert_true(_button().disabled, "no room: disabled")
	assert_eq(_notice().text, String(BenchBuildSection.MSG_BASE_FULL), "the base-full notice")
	assert_eq(_robot.inventory.count(&"scrap"), 4, "nothing was spent")


func test_r_009_65_pick_requests_placement_without_cost() -> void:
	_give_cost()
	_setup()
	assert_false(_button().disabled, "enough scrap and room: enabled")
	assert_false(_notice().visible, "no notice")
	watch_signals(_robot)
	watch_signals(_screen)
	_button().pressed.emit()
	assert_signal_emit_count(_screen, "close_requested", 1, "the screen closes")
	assert_signal_emit_count(_robot, "build_requested", 1, "and asks to build")
	assert_signal_emitted_with_parameters(_robot, "build_requested", [_robot, _recipe()])
	assert_eq(_robot.inventory.count(&"scrap"), 4, "nothing is charged yet")


# --- Craft (R-011-15, R-011-22, R-011-23) -------------------------------------

func test_r_011_22_craft_lists_item_recipes() -> void:
	_setup()
	assert_eq(_entries_of("CraftSection").size(), PIECE_RECIPE_IDS.size(), "one row per item recipe")
	assert_null(_section("CraftSection").get_node_or_null(String(RECIPE_ID)), "no structure in Craft")
	for recipe_id: StringName in PIECE_RECIPE_IDS:
		var entry: Node = _craft_entry(recipe_id)
		assert_not_null(entry, "%s is listed" % recipe_id)
		if entry == null:
			continue
		var recipe: RecipeData = DataRegistry.get_recipe(recipe_id)
		var icon: TextureRect = entry.get_node("Icon") as TextureRect
		assert_same(icon.texture, recipe.result_item.icon, "%s shows its icon" % recipe_id)
		assert_true(icon.visible, "%s icon visible" % recipe_id)
		assert_eq(_label(entry, "Name").text, String(recipe.result_item.name_key), "%s name key" % recipe_id)
		var expected_cost: String = _cost_text(CraftingSystem.cost_of(recipe))
		assert_eq(_label(entry, "Cost").text, expected_cost, "%s cost (BALANCE §4.3.1)" % recipe_id)
		assert_eq(_button(entry).text, "CRAFT_BUTTON", "%s has a Create button" % recipe_id)
	for entry: BenchEntry in _entries_of("BuildSection"):
		assert_false(PIECE_RECIPE_IDS.has(StringName(entry.name)), "no item recipe in Build")


func test_r_011_23_missing_materials_disables() -> void:
	_setup()
	var entry: Node = _craft_entry(&"basic_arms")
	assert_true(_button(entry).disabled, "nothing to pay with: disabled")
	assert_true(_notice(entry).visible, "with a notice")
	assert_eq(_notice(entry).text, String(CraftingSystem.ERR_NOT_ENOUGH_MATERIALS), "the reason")
	_button(entry).pressed.emit()
	assert_eq(_robot.inventory.count(&"basic_arms"), 0, "a disabled entry creates nothing")


func test_r_011_23_no_room_disables() -> void:
	# 5 slots: scrap, cables and three of iron. Paying the arms empties none of them.
	_robot.inventory.add(&"scrap", 5)
	_robot.inventory.add(&"cables", 3)
	var iron_max: int = DataRegistry.get_item(&"iron").stack_max
	_robot.inventory.add(&"iron", iron_max * (_robot.inventory.get_slot_count() - 2))
	_setup()
	var entry: Node = _craft_entry(&"basic_arms")
	assert_true(_button(entry).disabled, "no slot for the piece: disabled")
	assert_eq(_notice(entry).text, String(CraftingSystem.ERR_NO_ROOM_FOR_RESULT), "the no-room reason")


func test_r_011_15_create_acts_at_once() -> void:
	_give_cost(DataRegistry.get_recipe(&"basic_arms"))
	_setup()
	_screen.show_tab(BenchScreen.Tab.CRAFT)
	var entry: Node = _craft_entry(&"basic_arms")
	assert_false(_button(entry).disabled, "enough materials: enabled")
	assert_false(_notice(entry).visible, "no notice")
	watch_signals(_screen)
	_button(entry).pressed.emit()
	assert_eq(_robot.inventory.count(&"basic_arms"), 1, "the piece is there right after the press")
	assert_eq(_robot.inventory.count(&"scrap"), 0, "scrap paid")
	assert_eq(_robot.inventory.count(&"cables"), 0, "cables paid")
	assert_signal_not_emitted(_screen, "close_requested", "no other step or screen")


# --- Repair (R-011-24) -------------------------------------------------------

func test_r_011_24_lists_damaged_pieces() -> void:
	var damaged: ItemStack = _give_piece(&"basic_arms", 50)
	var intact: ItemStack = _give_piece(&"basic_legs", 100)
	_robot.inventory.add(&"iron", 2)
	_robot.inventory.add(&"cables", 1)
	_setup()
	assert_eq(_entries_of("RepairSection").size(), 1, "only the damaged piece")
	assert_null(_repair_entry(intact.uid), "the intact piece is not listed")
	var entry: Node = _repair_entry(damaged.uid)
	assert_not_null(entry, "the damaged piece is listed by its uid")
	if entry == null:
		return
	var piece: PieceData = DataRegistry.get_item(&"basic_arms") as PieceData
	assert_same((entry.get_node("Icon") as TextureRect).texture, piece.icon, "its icon")
	assert_eq(_label(entry, "Name").text, "ITEM_BASIC_ARMS", "its name key")
	var durability: String = tr(&"BENCH_DURABILITY") % [50, piece.durability_max]
	assert_eq(_label(entry, "Detail").text, durability, "its durability")
	var costs: RepairCostData = DataRegistry.get_catalog().repair_costs
	var expected_cost: String = _cost_text(CraftingSystem.repair_cost(damaged, costs))
	assert_eq(_label(entry, "Cost").text, expected_cost, "its repair cost (BALANCE §4.3.2)")
	assert_eq(_button(entry).text, "REPAIR_BUTTON", "a Repair button")
	assert_false(_button(entry).disabled, "it can be paid")
	assert_false(_nothing_to_repair().visible, "no 'nothing to repair' notice")


func test_r_011_24_cannot_pay_disables() -> void:
	var damaged: ItemStack = _give_piece(&"basic_arms", 20)
	_robot.inventory.add(&"iron", 2)
	_robot.inventory.add(&"cables", 1)
	_setup()
	var entry: Node = _repair_entry(damaged.uid)
	assert_not_null(entry, "the damaged piece is listed")
	if entry == null:
		return
	assert_true(_button(entry).disabled, "the very damaged tier costs more: disabled")
	assert_true(_notice(entry).visible, "with a notice")
	assert_eq(_notice(entry).text, String(CraftingSystem.ERR_NOT_ENOUGH_MATERIALS), "the reason")
	_button(entry).pressed.emit()
	assert_eq(_robot.inventory.get_slots()[0].durability, 20, "a disabled entry repairs nothing")


func test_r_011_24_nothing_to_repair() -> void:
	_setup()
	assert_eq(_entries_of("RepairSection").size(), 0, "no pieces, no rows")
	assert_true(_nothing_to_repair().visible, "the notice says there is nothing to repair")
	assert_eq(_nothing_to_repair().text, "MSG_NOTHING_TO_REPAIR", "as a key")
	_give_piece(&"basic_core", 100)
	assert_eq(_entries_of("RepairSection").size(), 0, "an intact piece is not listed")
	assert_true(_nothing_to_repair().visible, "still nothing to repair")


# --- Refresh, staying open, texts (R-011-25 to R-011-27) ---------------------

func test_r_011_25_updates_on_inventory_change() -> void:
	_setup()
	var arms: Node = _craft_entry(&"basic_arms")
	assert_true(_button().disabled, "Build starts disabled")
	assert_true(_button(arms).disabled, "Create starts disabled")
	_give_cost(DataRegistry.get_recipe(&"basic_arms"))
	assert_false(_button().disabled, "Build follows the inventory")
	assert_false(_notice().visible, "and hides its notice")
	assert_false(_button(arms).disabled, "Create follows the inventory")
	assert_false(_notice(arms).visible, "and hides its notice")
	var damaged: ItemStack = _give_piece(&"basic_legs", 60)
	assert_not_null(_repair_entry(damaged.uid), "Repair lists the new damaged piece")
	assert_false(_nothing_to_repair().visible, "the notice goes")
	assert_true(_button(_repair_entry(damaged.uid)).disabled, "no iron yet: disabled")
	_robot.inventory.add(&"iron", 2)
	assert_false(_button(_repair_entry(damaged.uid)).disabled, "Repair follows the inventory")
	_screen.on_closed()
	_robot.inventory.remove(&"iron", 2)
	assert_false(_button(_repair_entry(damaged.uid)).disabled, "a closed screen no longer follows it")


func test_r_011_26_stays_open_after_craft_and_repair() -> void:
	_give_cost(DataRegistry.get_recipe(&"basic_core"))
	var damaged: ItemStack = _give_piece(&"basic_arms", 50)
	_robot.inventory.add(&"iron", 2)
	_robot.inventory.add(&"cables", 1)
	_setup()
	watch_signals(_screen)
	_button(_craft_entry(&"basic_core")).pressed.emit()
	assert_eq(_robot.inventory.count(&"basic_core"), 1, "the core was created")
	_button(_repair_entry(damaged.uid)).pressed.emit()
	assert_eq(_robot.inventory.get_slots()[_index_of(damaged.uid)].durability, 100, "the arms were repaired")
	assert_signal_not_emitted(_screen, "close_requested", "the screen stays open")
	assert_null(_repair_entry(damaged.uid), "the repaired piece left the list")
	assert_true(_nothing_to_repair().visible, "nothing left to repair")


func test_r_011_27_texts_are_keys_es_en() -> void:
	_give_piece(&"basic_arms", 50)
	_setup()
	assert_eq((_screen.get_node("%Title") as Label).text, "BENCH_TITLE", "the title is a key")
	var entries: Array[BenchEntry] = _entries_of("CraftSection")
	entries.append_array(_entries_of("RepairSection"))
	for entry: BenchEntry in entries:
		var name_label: Label = _label(entry, "Name")
		assert_true(name_label.text.begins_with("ITEM_"), "%s: the name is a key" % entry.name)
		assert_eq(name_label.auto_translate_mode, Node.AUTO_TRANSLATE_MODE_ALWAYS, "and is translated")
		assert_eq(_notice(entry).auto_translate_mode, Node.AUTO_TRANSLATE_MODE_ALWAYS, "notice translated")
		assert_true(_button(entry).text.ends_with("_BUTTON"), "%s: the button is a key" % entry.name)
	for locale: String in SUPPORTED_LOCALES:
		for key: StringName in KEYS:
			assert_true(_has_text(locale, key), "%s has a text in %s" % [key, locale])


func _index_of(piece_uid: String) -> int:
	return InventoryRules.index_of_uid(_robot.inventory.get_slots(), piece_uid)


# --- Wind generator and chests (spec 012) -------------------------------------
# R-012-07 (the bench lists them) and R-012-08 (limit reached disables Build).

const NEW_STRUCTURE_IDS: Array[StringName] = [&"wind_generator", &"storage_chest"]


func _build_entry(recipe_id: StringName) -> Node:
	return _section("BuildSection").get_node_or_null(String(recipe_id))


## Loads placed structures straight into BaseStructures: count of structure_id
## on cells of the first rows (no base is bound in these tests).
func _load_placed(structure_id: StringName, count: int) -> void:
	var placed: Array = []
	for i: int in count:
		placed.append({
			"uid": "%032d" % i,
			"structure_id": String(structure_id),
			"zone_id": SaveFields.vector2i_to_array(DataRegistry.get_base_zone().zone_id),
			"cell": [i * 2, 3],
		})
	assert_true(_structures.load_data(placed).ok, "test setup: %d x %s placed" % [count, structure_id])


func test_r_012_07_build_lists_generator_and_chest() -> void:
	_setup()
	for id: StringName in NEW_STRUCTURE_IDS:
		var entry: Node = _build_entry(id)
		assert_not_null(entry, "%s is listed in Build" % id)
		if entry == null:
			continue
		var recipe: RecipeData = DataRegistry.get_recipe(id)
		assert_eq(_label(entry, "Name").text, String(recipe.result_structure.name_key), "its name, as a key")
		assert_eq(_label(entry, "Cost").text, _cost_text(CraftingSystem.cost_of(recipe)), "its cost")
	assert_true(_has_text("en", &"STRUCTURE_WIND_GENERATOR") and _has_text("es", &"STRUCTURE_STORAGE_CHEST"))


func test_r_012_08_limit_disables_build_with_notice() -> void:
	for id: StringName in NEW_STRUCTURE_IDS:
		_give_cost(DataRegistry.get_recipe(id))
	_load_placed(&"storage_chest", 5)
	_setup()
	var chest: Node = _build_entry(&"storage_chest")
	assert_true(_button(chest).disabled, "five chests: disabled")
	assert_true(_notice(chest).visible, "with a notice")
	assert_eq(_notice(chest).text, String(BaseStructures.MSG_STRUCTURE_LIMIT), "the limit key")
	assert_false(_button(_build_entry(&"wind_generator")).disabled, "the generator can still be built")
	watch_signals(_robot)
	_button(chest).pressed.emit()
	assert_signal_not_emitted(_robot, "build_requested", "a limited entry asks for nothing")


func test_r_012_08_one_generator_is_the_limit() -> void:
	_give_cost(DataRegistry.get_recipe(&"wind_generator"))
	_load_placed(&"wind_generator", 1)
	_setup()
	var generator: Node = _build_entry(&"wind_generator")
	assert_true(_button(generator).disabled, "one generator: disabled")
	assert_eq(_notice(generator).text, String(BaseStructures.MSG_STRUCTURE_LIMIT), "the limit key")
	assert_true(_has_text("en", BaseStructures.MSG_STRUCTURE_LIMIT), "translated in EN")
	assert_true(_has_text("es", BaseStructures.MSG_STRUCTURE_LIMIT), "translated in ES")


func test_r_012_08_limit_checked_before_materials() -> void:
	_load_placed(&"wind_generator", 1)
	_setup()
	assert_eq(
		_notice(_build_entry(&"wind_generator")).text,
		String(BaseStructures.MSG_STRUCTURE_LIMIT),
		"the limit is told before the missing materials"
	)


# --- Closing by tapping outside the panel (spec 012, R-012-46, plan D16) -------
# Real mouse events are pushed to the viewport; the test runner's own panel is
# hidden meanwhile so it does not catch them.

func _push_tap(viewport_position: Vector2) -> void:
	# The GUI places a control added this frame only on the next one.
	await wait_process_frames(1)
	var runner: CanvasLayer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if runner != null:
		runner.visible = false
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = viewport_position
		event.global_position = viewport_position
		get_viewport().push_input(event, true)
	if runner != null:
		runner.visible = true


func _panel() -> Control:
	return _screen.get_node("Center/Panel") as Control


func test_r_012_46_closes_on_outside_tap() -> void:
	_setup()
	assert_true(_screen.closes_on_outside_tap, "this screen closes on an outside tap")
	watch_signals(_screen)
	await _push_tap(Vector2(8, 8))
	assert_signal_emit_count(_screen, "back_requested", 1, "a tap outside the panel asks to go back once")


func test_r_012_46_tap_inside_panel_does_not_close() -> void:
	_setup()
	watch_signals(_screen)
	await wait_process_frames(1)
	await _push_tap(_panel().get_global_rect().get_center())
	assert_signal_not_emitted(_screen, "back_requested", "a tap on the panel is not outside")


func test_r_012_46_panel_stops_the_mouse() -> void:
	assert_eq(_panel().mouse_filter, Control.MOUSE_FILTER_STOP, "the panel stops the mouse")
	assert_eq((_screen.get_node("Center") as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, "centring lets it through")
	assert_eq((_screen.get_node("Backdrop") as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, "the backdrop too")


# --- Equipped pieces (spec 015, R-015-29) -----------------------------------------


func _wear_equipped_legs(hits: int) -> ItemStack:
	for i: int in hits:
		_robot.receive_hit(0.0, null)
	return _robot.equipment.get_piece(PieceData.SlotType.LEGS)


func test_r_015_29_repair_lists_equipped_marked() -> void:
	var legs: ItemStack = _wear_equipped_legs(10)
	var spare: ItemStack = _give_piece(&"basic_arms", 50)
	_robot.inventory.add(&"iron", 2)
	_robot.inventory.add(&"cables", 1)
	_setup()
	var entries: Array[BenchEntry] = _entries_of("RepairSection")
	assert_eq(entries.size(), 2, "the equipped legs and the damaged arms in the inventory")
	if entries.size() != 2:
		return
	assert_eq(String(entries[0].name), legs.uid, "the equipped piece comes first")
	var piece: PieceData = legs.item as PieceData
	var expected: String = "%s · %s" % [tr(&"BENCH_EQUIPPED"), tr(&"BENCH_DURABILITY") % [legs.durability, piece.durability_max]]
	assert_eq(_label(entries[0], "Detail").text, expected, "marked as equipped, with its durability")
	assert_false(_button(entries[0]).disabled, "the inventory can pay")
	assert_eq(String(entries[1].name), spare.uid, "then the inventory's")
	_button(entries[0]).pressed.emit()
	assert_eq(
		_robot.equipment.get_piece(PieceData.SlotType.LEGS).durability, piece.durability_max,
		"the equipped legs were repaired in place"
	)
	# The rebuilt rows are freed on the next frame.
	await wait_process_frames(1)


func test_r_015_29_refreshes_on_wear() -> void:
	_setup()
	assert_eq(_entries_of("RepairSection").size(), 0, "nothing damaged yet")
	var legs: ItemStack = _wear_equipped_legs(1)
	assert_not_null(_repair_entry(legs.uid), "a hit while open lists the worn legs")
	var _taken: Array[ItemStack] = _robot.equipment.take_slots([PieceData.SlotType.LEGS])
	assert_null(_repair_entry(legs.uid), "and an equipment change removes them")
	# The rebuilt rows are freed on the next frame.
	await wait_process_frames(1)


func test_r_015_29_equipped_key_translated() -> void:
	for locale: String in SUPPORTED_LOCALES:
		assert_true(_has_text(locale, &"BENCH_EQUIPPED"), "'%s' has BENCH_EQUIPPED" % locale)


# --- Memories (spec 017) --------------------------------------------------------

const ENGRAM_KEYS: Array[StringName] = [
	&"ENGRAMS_TITLE", &"ENGRAM_EFFECT_MULTIPLY", &"ENGRAM_EFFECT_ADD", &"ENGRAM_SLOT", &"ENGRAM_SLOT_FREE",
	&"ENGRAM_SLOT_CLOSED", &"ENGRAM_SLOT_NO_CORE", &"ENGRAM_SLOT_INACTIVE", &"ENGRAM_INSTALL",
	&"ENGRAM_REPLACE", &"ENGRAM_UNINSTALL", &"ENGRAM_INSTALLED_IN", &"ENGRAM_LOCKED",
	&"ERR_ENGRAM_NOT_LEARNED", &"ERR_ENGRAM_ALREADY_INSTALLED", &"ERR_ENGRAM_SLOT_NOT_ACTIVE",
	&"ERR_ENGRAM_SLOT_EMPTY",
]


func _engram_section() -> BenchEngramSection:
	return _section("EngramSection") as BenchEngramSection


func _reach(level: int) -> void:
	_robot.experience.add_xp(_robot.chassis_levels.get_xp_required(level) - _robot.experience.get_total())


func _engram_entry(engram_id: StringName) -> BenchEntry:
	return _screen.get_node("%EngramList").get_node_or_null(String(engram_id)) as BenchEntry


func _slot_button(slot: int) -> Button:
	return _screen.get_node("%EngramSlots").get_node_or_null("Slot%d" % slot) as Button


func test_r_017_13_engrams_tab_after_repair() -> void:
	_setup()
	var tabs: TabContainer = _screen.get_node("%Tabs") as TabContainer
	assert_eq(BenchScreen.Tab.ENGRAMS, BenchScreen.Tab.REPAIR + 1, "Memories comes after Repair")
	assert_same(tabs.get_child(BenchScreen.Tab.ENGRAMS), _section("EngramSection"), "Memories tab")
	assert_eq(tabs.get_tab_title(BenchScreen.Tab.ENGRAMS), tr(&"ENGRAMS_TITLE"), "titled by its key")


func test_r_017_14_slot_states() -> void:
	_setup()
	var section: BenchEngramSection = _engram_section()
	assert_eq(section.slot_state_text(0), tr(&"ENGRAM_SLOT_CLOSED") % 2, "level 1: slot 1 opens at level 2")
	_reach(2)
	assert_eq(section.slot_state_text(0), tr(&"ENGRAM_SLOT_FREE"), "level 2: slot 1 active and free")
	assert_eq(section.slot_state_text(1), tr(&"ENGRAM_SLOT_CLOSED") % 6, "slot 2 opens at level 6")
	assert_eq(section.slot_state_text(2), tr(&"ENGRAM_SLOT_CLOSED") % 10, "slot 3 opens at level 10")
	assert_true(_bench.install_engram(_robot, 0, &"efficient_cell").ok, "installed")
	var cell_name: String = tr(&"ENGRAM_EFFICIENT_CELL")
	assert_eq(section.slot_state_text(0), cell_name, "active with its memory")
	assert_string_contains(_slot_button(0).text, cell_name, "the slot button shows it")
	assert_true(_robot.unequip(PieceData.SlotType.CORE).ok, "Core off")
	assert_eq(section.slot_state_text(0), "%s · %s" % [cell_name, tr(&"ENGRAM_SLOT_NO_CORE")], "inactive, kept")
	assert_true(_robot.uninstall_engram(0).ok, "freed")
	assert_eq(section.slot_state_text(0), tr(&"ENGRAM_SLOT_NO_CORE"), "free but inactive for lack of a Core")


func test_r_017_14_learned_and_locked_rows() -> void:
	_setup()
	_reach(3)
	var rows: int = _screen.get_node("%EngramList").get_child_count()
	assert_eq(rows, 7, "one row per memory")
	var cell: BenchEntry = _engram_entry(&"efficient_cell")
	var cell_engram: EngramData = DataRegistry.get_engram(&"efficient_cell")
	assert_eq(_label(cell, "Name").text, "ENGRAM_EFFICIENT_CELL", "the name is a key")
	assert_eq(_label(cell, "Detail").text, _engram_section().effect_text(cell_engram), "learned: its effect")
	var locked: BenchEntry = _engram_entry(&"reinforced_fist")
	assert_eq(_label(locked, "Detail").text, tr(&"ENGRAM_LOCKED") % 4, "not learned: the level that teaches it")
	assert_true(_button(locked).disabled, "it cannot be installed")
	assert_eq(_notice(locked).text, "ERR_ENGRAM_NOT_LEARNED", "with the reason")
	assert_false(_button(cell).disabled, "a learned memory can go into the active free slot")


func test_r_017_14_installed_marked() -> void:
	_setup()
	_reach(3)
	_button(_engram_entry(&"efficient_cell")).pressed.emit()
	assert_eq(_robot.engrams.get_installed()[0].id, &"efficient_cell", "the row's button installs it at the bench")
	var cell: BenchEntry = _engram_entry(&"efficient_cell")
	assert_string_contains(_label(cell, "Detail").text, tr(&"ENGRAM_INSTALLED_IN") % 1, "marked as installed")
	assert_eq(_notice(cell).text, "ERR_ENGRAM_ALREADY_INSTALLED", "it cannot go in twice")
	var servos: BenchEntry = _engram_entry(&"agile_servos")
	assert_eq(_button(servos).text, "ENGRAM_REPLACE", "the chosen slot is taken: replace")
	_button(servos).pressed.emit()
	assert_eq(_robot.engrams.get_installed()[0].id, &"agile_servos", "replaced")
	(_screen.get_node("%EngramUninstall") as Button).pressed.emit()
	assert_null(_robot.engrams.get_installed()[0], "removed")
	assert_true((_screen.get_node("%EngramUninstall") as Button).disabled, "nothing left to remove")


func test_r_017_14_select_slot() -> void:
	_setup()
	_reach(6)
	var section: BenchEngramSection = _engram_section()
	assert_eq(section.get_selected_slot(), 0, "the first active slot by default")
	_slot_button(1).pressed.emit()
	assert_eq(section.get_selected_slot(), 1, "a tap on a slot chooses it")
	assert_true(_slot_button(1).button_pressed, "shown as chosen")
	_button(_engram_entry(&"agile_servos")).pressed.emit()
	assert_eq(_robot.engrams.get_installed()[1].id, &"agile_servos", "installed in the chosen slot")
	_slot_button(2).pressed.emit()
	assert_eq(_notice(_engram_entry(&"efficient_cell")).text, "ERR_ENGRAM_SLOT_NOT_ACTIVE", "slot 3 is closed")


func test_r_017_08_effect_lines_from_modifiers() -> void:
	_setup()
	var section: BenchEngramSection = _engram_section()
	var passive: String = tr(&"STAT_NAME_PASSIVE_DRAIN")
	assert_eq(
		section.effect_text(DataRegistry.get_engram(&"efficient_cell")),
		tr(&"ENGRAM_EFFECT_MULTIPLY") % [passive, "-20"], "-20% passive drain"
	)
	assert_eq(
		section.effect_text(DataRegistry.get_engram(&"extended_battery")),
		tr(&"ENGRAM_EFFECT_ADD") % [tr(&"STAT_NAME_MAX_BATTERY"), "+15"], "+15 maximum battery"
	)
	assert_eq(
		section.effect_text(DataRegistry.get_engram(&"reinforced_fist")),
		"%s, %s" % [
			tr(&"ENGRAM_EFFECT_MULTIPLY") % [tr(&"STAT_NAME_ATTACK_DAMAGE"), "+50"],
			tr(&"ENGRAM_EFFECT_MULTIPLY") % [tr(&"STAT_NAME_BATTERY_PER_SWING"), "+20"],
		], "one line per modifier"
	)
	assert_eq(
		section.effect_text(DataRegistry.get_engram(&"reinforced_chassis")),
		tr(&"ENGRAM_EFFECT_ADD") % [tr(&"STAT_NAME_DURABILITY_PER_HIT"), "-1"], "-1 wear per hit"
	)


func test_r_017_08_engram_texts_translated_es_en() -> void:
	for locale: String in SUPPORTED_LOCALES:
		for key: StringName in ENGRAM_KEYS:
			assert_true(_has_text(locale, key), "%s has a '%s' text" % [key, locale])


func test_r_017_14_follows_engrams_while_open() -> void:
	_setup()
	_screen.show_tab(BenchScreen.Tab.ENGRAMS)
	assert_true(_button(_engram_entry(&"efficient_cell")).disabled, "level 1: no active slot")
	_reach(2)
	assert_false(_button(_engram_entry(&"efficient_cell")).disabled, "the level-up opened a slot while open")
	_screen.on_closed()
	assert_false(_robot.engrams.engrams_changed.is_connected(_screen._on_engrams_changed), "disconnected on close")


## The worst case: level 10, every slot shown, the longest memory installed in
## a slot left inactive without a Core, in both languages.
func test_r_017_14_memories_fit_the_screen() -> void:
	var width: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	var locale: String = TranslationServer.get_locale()
	_setup()
	_reach(10)
	assert_true(_robot.install_engram(0, &"agile_servos").ok, "the longest effect installed")
	assert_true(_robot.unequip(PieceData.SlotType.CORE).ok, "Core off: the longest slot state")
	_screen.show_tab(BenchScreen.Tab.ENGRAMS)
	for each: String in SUPPORTED_LOCALES:
		TranslationServer.set_locale(each)
		_engram_section().refresh()
		await wait_process_frames(2)
		var size: Vector2 = _panel().get_combined_minimum_size()
		assert_lte(size.x, float(width), "'%s': the panel fits the screen width" % each)
		assert_lte(size.y, float(height), "'%s': and its height" % each)
	TranslationServer.set_locale(locale)
