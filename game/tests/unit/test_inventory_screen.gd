extends GutTest
## InventoryScreen (spec 005): one cell per slot with the item's icon and
## quantity, and an empty look for empty slots (R-005-25); it follows
## inventory_changed and never polls (R-005-26); its title is a translation
## key in ES and EN (R-005-30). Headless cannot click Controls (ADR 0002).
## Spec 008: occupied cells can be pressed without taking focus (R-008-38), a
## tap selects a stack and shows the quantity selector (R-008-38), the throw
## button asks the thrower for slot and quantity (R-008-39), it needs a
## selection (R-008-41) and the screen never changes the inventory
## itself (R-008-42).
## Spec 012: a "Use" button for a selected consumable (R-012-25), disabled for
## a material or without selection, that asks the robot to use that slot.
## Spec 014: slots that grow while open get their cells (R-014-13), and the
## slots of the last chassis level fit the 1920x1080 screen (R-014-14).
## Spec 022 (R-022-01 to R-022-21): a header with occupancy instead of a title,
## a fixed action card shaped like the container screen's, tapping only
## selects, a primary button that names Use / Equip / Unequip, a placing mode
## inside the same inventory, back leaves it, refusals show in the card and a
## done move highlights its destination. Headless cannot click Controls (ADR 0002).

const SCREEN_SCENE := preload("res://scenes/ui/inventory_screen.tscn")
const ROBOT_SCENE := preload("res://scenes/entities/robot.tscn")
const UI_MANAGER_SCENE := preload("res://scenes/ui/ui_manager.tscn")
const CONTROLS_PATH := "res://resources/config/controls.tres"
const SCREENS_PATH := "res://resources/ui/screens.tres"
const THROW_KEY := &"INVENTORY_THROW"
const SUPPORTED_LOCALES: PackedStringArray = ["en", "es"]
const SLOT_COUNT := 5
const CHASSIS_LEVELS_PATH := "res://resources/progression/chassis_levels.tres"
const HEADER_KEY := &"CONTAINER_HEADER_INVENTORY"
const HINT_SELECT_KEY := &"CONTAINER_HINT_SELECT"
const HINT_PLACE_KEY := &"CONTAINER_HINT_PLACE"
const SELECTED_KEY := &"CONTAINER_SELECTED"
const PLACE_KEY := &"CONTAINER_PLACE"
const CANCEL_KEY := &"CONTAINER_CANCEL"
const EQUIP_KEY := &"EQUIPMENT_EQUIP"
const UNEQUIP_KEY := &"EQUIPMENT_UNEQUIP"
const DURABILITY_KEY := &"BENCH_DURABILITY"
const MODE_BROWSING := InventoryScreen.Mode.BROWSING
const MODE_PLACING := InventoryScreen.Mode.PLACING
const NO_SELECTION := -1
## The card's controls in the order of R-022-05 (the refusal line comes last).
const CARD_CONTROLS: PackedStringArray = [
	"SelectedIcon", "SelectedLabel", "SelectedDurability", "QuantitySelector",
	"Hint", "PrimaryButton", "PlaceButton", "ThrowButton",
]
const STEP_FRAMES := 2
## Code of the screen and its parts, checked for platform checks (R-022-21).
const SCREEN_SCRIPTS: PackedStringArray = [
	"res://scenes/ui/inventory_screen.gd",
	"res://scenes/ui/inventory_grid.gd",
	"res://scenes/ui/inventory_slot.gd",
	"res://scenes/ui/quantity_selector.gd",
]
const PLATFORM_CHECKS: PackedStringArray = [
	"OS.has_feature", "OS.get_name", "InputEventScreenTouch", "InputEventKey"
]
## Every key of the screen that is not equipment-only (R-022-20).
const SCREEN_KEYS: Array[StringName] = [
	&"CONTAINER_HEADER_INVENTORY", &"CONTAINER_HINT_SELECT", &"CONTAINER_HINT_PLACE", &"CONTAINER_SELECTED",
	&"CONTAINER_PLACE", &"CONTAINER_CANCEL", &"INVENTORY_USE", &"INVENTORY_THROW", &"EQUIPMENT_EQUIP",
	&"EQUIPMENT_UNEQUIP", &"BENCH_DURABILITY", &"ERR_PARTIAL_SWAP", &"ERR_NO_ROOM", &"ERR_NO_FREE_SLOT",
	&"ERR_SLOT_EMPTY", &"ERR_NOT_A_PIECE", &"ERR_BATTERY_FULL",
]

var _inventory: InventoryComponent
var _screen: InventoryScreen
var _grid: InventoryGrid


func before_each() -> void:
	_inventory = InventoryComponent.new()
	add_child_autofree(_inventory)
	_inventory.set_slot_count(SLOT_COUNT)
	_screen = SCREEN_SCENE.instantiate() as InventoryScreen
	add_child_autofree(_screen)
	_grid = _screen.get_node("%Grid") as InventoryGrid


func _setup() -> void:
	_screen.setup({InventoryScreen.CONTEXT_INVENTORY: _inventory})


func _new_thrower() -> Robot:
	var robot: Robot = ROBOT_SCENE.instantiate() as Robot
	add_child_autofree(robot)
	robot.set_physics_process(false)
	return robot


func _setup_with_thrower(robot: Robot) -> void:
	_screen.setup(
		{InventoryScreen.CONTEXT_INVENTORY: _inventory, InventoryScreen.CONTEXT_THROWER: robot}
	)


func _selector() -> QuantitySelector:
	return _screen.get_node("%QuantitySelector") as QuantitySelector


func _selector_slider(selector: QuantitySelector) -> HSlider:
	return selector.get_node("%Slider") as HSlider


func _throw_button() -> Button:
	return _screen.get_node("%ThrowButton") as Button


func _control(unique_name: String) -> Control:
	return _screen.get_node_or_null("%" + unique_name) as Control


func _button(unique_name: String) -> Button:
	return _screen.get_node_or_null("%" + unique_name) as Button


func _label(unique_name: String) -> Label:
	return _screen.get_node_or_null("%" + unique_name) as Label


func _primary() -> Button:
	return _button("PrimaryButton")


func _place() -> Button:
	return _button("PlaceButton")


func _notice() -> Label:
	return _label("Notice")


func _mode() -> InventoryScreen.Mode:
	return _screen.get_mode()


func _selected_index() -> int:
	return _screen.get_selected_index()


func _selected_equipment_slot() -> int:
	return _screen.get_selected_equipment_slot()


func _back() -> bool:
	return _screen.handle_back()


func _expected_header(inventory: InventoryComponent) -> String:
	var used: int = InventoryRules.count_used_slots(inventory.get_slots())
	return tr(HEADER_KEY) % [used, inventory.get_slot_count()]


func _quantities(inventory: InventoryComponent) -> Array[int]:
	var quantities: Array[int] = []
	for stack: ItemStack in inventory.get_slots():
		quantities.append(0 if stack == null else stack.quantity)
	return quantities


func _highlighted() -> Array[int]:
	var indices: Array[int] = []
	var cells: Array[InventorySlotView] = _cells()
	for i: int in cells.size():
		if cells[i].is_highlighted():
			indices.append(i)
	return indices


## Sets the selector to quantity through its own slider.
func _choose(quantity: int) -> void:
	(_selector().get_node("%Slider") as HSlider).value = quantity


func _start_placing(index: int) -> void:
	_cells()[index].pressed.emit()
	_place().pressed.emit()


## One "id x quantity" entry per slot, empty slots as "-".
func _describe(inventory: InventoryComponent) -> Array[String]:
	var lines: Array[String] = []
	for stack: ItemStack in inventory.get_slots():
		lines.append("-" if stack == null else "%s x%d" % [stack.item.id, stack.quantity])
	return lines


func _cells() -> Array[InventorySlotView]:
	var cells: Array[InventorySlotView] = []
	for child: Node in _grid.get_children():
		var cell: InventorySlotView = child as InventorySlotView
		if cell != null and not cell.is_queued_for_deletion():
			cells.append(cell)
	return cells


func _icon(cell: InventorySlotView) -> Texture2D:
	return (cell.get_node("%Icon") as TextureRect).texture


func _quantity(cell: InventorySlotView) -> String:
	return (cell.get_node("%Quantity") as Label).text


func test_r_005_25_one_cell_per_slot_with_icon_and_quantity() -> void:
	_inventory.add(&"scrap", 7)
	_inventory.add(&"iron", 2)
	_setup()
	var cells: Array[InventorySlotView] = _cells()
	assert_eq(cells.size(), SLOT_COUNT, "one cell per slot")
	if cells.size() != SLOT_COUNT:
		return
	assert_same(_icon(cells[0]), DataRegistry.get_item(&"scrap").icon, "slot 0 shows the scrap icon")
	assert_eq(_quantity(cells[0]), "7", "and its quantity")
	assert_same(_icon(cells[1]), DataRegistry.get_item(&"iron").icon, "slot 1 shows the iron icon")
	assert_eq(_quantity(cells[1]), "2", "and its quantity")


func test_r_005_25_empty_cells() -> void:
	_inventory.add(&"scrap", 7)
	_setup()
	var cells: Array[InventorySlotView] = _cells()
	assert_eq(cells.size(), SLOT_COUNT, "one cell per slot")
	for i: int in range(1, cells.size()):
		assert_null(_icon(cells[i]), "empty slot %d has no icon" % i)
		assert_eq(_quantity(cells[i]), "", "empty slot %d has no quantity" % i)


func test_r_005_25_cells_follow_slot_count() -> void:
	_setup()
	assert_eq(_cells().size(), SLOT_COUNT, "one cell per slot")
	_inventory.set_slot_count(SLOT_COUNT + 2)
	assert_eq(_cells().size(), SLOT_COUNT + 2, "new slots get their cells")


func test_r_008_38_cells_pressable_without_focus() -> void:
	_inventory.add(&"scrap", 7)
	_inventory.add(&"iron", 2)
	_setup()
	watch_signals(_grid)
	var cells: Array[InventorySlotView] = _cells()
	assert_eq(cells.size(), SLOT_COUNT, "one cell per slot")
	for index: int in cells.size():
		# R-022-06 (plan D9): empty cells can be pressed too, to clear the selection.
		assert_false(cells[index].disabled, "cell %d can be pressed, empty or not" % index)
		assert_eq(cells[index].focus_mode, Control.FOCUS_NONE, "cells never take keyboard focus")
	cells[1].pressed.emit()
	assert_signal_emit_count(_grid, "slot_pressed", 1, "pressing an occupied cell reports it")
	assert_signal_emitted_with_parameters(_grid, "slot_pressed", [1])
	cells[3].pressed.emit()
	assert_signal_emit_count(_grid, "slot_pressed", 2, "pressing an empty cell reports it too")
	assert_signal_emitted_with_parameters(_grid, "slot_pressed", [3], 1)


func test_r_008_38_tap_selects_and_shows_selector() -> void:
	var robot: Robot = _new_thrower()
	_inventory.add(&"scrap", 7)
	_inventory.add(&"iron", 2)
	_setup_with_thrower(robot)
	var selector: QuantitySelector = _selector()
	assert_true(selector.visible, "the selector is always there (R-022-03)")
	assert_false(selector.is_editable(), "but not editable before a selection (R-022-04)")
	var cells: Array[InventorySlotView] = _cells()
	cells[1].pressed.emit()
	for index: int in cells.size():
		assert_eq(cells[index].is_selected(), index == 1, "only cell 1 is selected (cell %d)" % index)
	assert_true(selector.visible, "the selector shows")
	assert_true(selector.is_editable(), "and can be used")
	assert_eq(_selector_slider(selector).max_value, 2.0, "its maximum is the stack")
	assert_eq(selector.get_value(), 2, "and it starts at the whole stack")
	cells[0].pressed.emit()
	assert_true(cells[0].is_selected(), "another tap moves the selection")
	assert_false(cells[1].is_selected(), "and clears the previous one")
	assert_eq(selector.get_value(), 7, "with the quantity of that stack")


func test_r_008_39_throw_requests_slot_and_quantity() -> void:
	var robot: Robot = _new_thrower()
	_inventory.add(&"scrap", 7)
	_setup_with_thrower(robot)
	watch_signals(robot)
	watch_signals(_screen)
	_cells()[0].pressed.emit()
	_throw_button().pressed.emit()
	assert_signal_emit_count(robot, "throw_requested", 1, "one request")
	assert_signal_emitted_with_parameters(robot, "throw_requested", [robot, 0, 7], 0)
	var selector: QuantitySelector = _selector()
	(selector.get_node("%MinusButton") as Button).pressed.emit()
	(selector.get_node("%MinusButton") as Button).pressed.emit()
	_throw_button().pressed.emit()
	assert_signal_emit_count(robot, "throw_requested", 2, "a second request")
	assert_signal_emitted_with_parameters(robot, "throw_requested", [robot, 0, 5], 1)
	assert_signal_not_emitted(_screen, "close_requested", "the screen stays open")


func test_r_008_41_throw_disabled_without_selection() -> void:
	var robot: Robot = _new_thrower()
	_inventory.add(&"scrap", 7)
	_setup_with_thrower(robot)
	watch_signals(robot)
	assert_true(_throw_button().disabled, "no selection, no throwing")
	_throw_button().pressed.emit()
	assert_signal_not_emitted(robot, "throw_requested", "nothing is requested")


func test_r_008_41_selection_cleared_when_slot_empties() -> void:
	var robot: Robot = _new_thrower()
	_inventory.add(&"scrap", 7)
	_setup_with_thrower(robot)
	var cells: Array[InventorySlotView] = _cells()
	cells[0].pressed.emit()
	assert_false(_throw_button().disabled, "a selection enables the button")
	_inventory.remove(&"scrap", 3)
	assert_true(cells[0].is_selected(), "a stack that only shrinks stays selected")
	assert_eq(_selector_slider(_selector()).max_value, 4.0, "and the maximum follows it")
	assert_eq(_selector().get_value(), 4, "the value too")
	_inventory.remove(&"scrap", 4)
	for cell: InventorySlotView in cells:
		assert_false(cell.is_selected(), "no cell is selected")
	assert_true(_throw_button().disabled, "the button is disabled")
	assert_true(_selector().visible, "the selector never hides (R-022-03)")
	assert_false(_selector().is_editable(), "it is not editable (R-022-04)")


func test_r_008_42_screen_never_changes_inventory() -> void:
	var robot: Robot = _new_thrower()
	_inventory.add(&"scrap", 7)
	_inventory.add(&"iron", 2)
	_setup_with_thrower(robot)
	var before: Array[String] = _describe(_inventory)
	_cells()[0].pressed.emit()
	_throw_button().pressed.emit()
	_cells()[1].pressed.emit()
	_throw_button().pressed.emit()
	assert_eq(_describe(_inventory), before, "only the owner of the throw changes the inventory")


func test_r_008_42_texts_translated_es_en() -> void:
	var button: Button = _throw_button()
	assert_eq(button.text, String(THROW_KEY), "the button text is a translation key")
	assert_ne(button.auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED, "and it is translated")
	for locale: String in SUPPORTED_LOCALES:
		var translations: Array[Translation] = TranslationServer.find_translations(locale, true)
		assert_eq(translations.size(), 1, "translation file loaded for '%s'" % locale)
		if translations.size() == 1:
			var text: String = translations[0].get_message(THROW_KEY)
			assert_ne(text, "", "'%s' has a text for %s" % [locale, THROW_KEY])


func test_r_005_26_updates_on_inventory_changed() -> void:
	_setup()
	var cells: Array[InventorySlotView] = _cells()
	if cells.is_empty():
		fail_test("the screen has no cells")
		return
	assert_null(_icon(cells[0]), "empty at the start")
	_inventory.add(&"cables", 3)
	assert_same(_icon(cells[0]), DataRegistry.get_item(&"cables").icon, "the icon appears by itself")
	assert_eq(_quantity(cells[0]), "3", "with its quantity")
	_inventory.add(&"cables", 4)
	assert_eq(_quantity(cells[0]), "7", "the quantity follows the inventory")
	_inventory.remove(&"cables", 7)
	assert_null(_icon(cells[0]), "an emptied slot looks empty again")
	assert_eq(_quantity(cells[0]), "", "without quantity")


func test_r_005_26_does_not_poll() -> void:
	_setup()
	assert_false(_screen.is_processing(), "no _process in the screen")
	assert_false(_screen.is_physics_processing(), "no _physics_process in the screen")
	assert_false(_grid.is_processing(), "no _process in the grid")
	assert_false(_grid.is_physics_processing(), "no _physics_process in the grid")


func test_r_005_30_title_key_translated() -> void:
	# R-022-01, question 1: the header with occupancy replaces the title.
	_setup()
	assert_null(_screen.get_node_or_null("%Title"), "no title any more")
	var header: Label = _screen.get_node_or_null("%Header") as Label
	assert_not_null(header, "the header exists")
	if header != null:
		assert_eq(header.text, _expected_header(_inventory), "the header is the translated text")
		assert_eq(header.auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED, "formatted by the screen")
	for locale: String in SUPPORTED_LOCALES:
		var translations: Array[Translation] = TranslationServer.find_translations(locale, true)
		assert_eq(translations.size(), 1, "translation file loaded for '%s'" % locale)
		if translations.size() == 1:
			var text: String = translations[0].get_message(HEADER_KEY)
			assert_ne(text, "", "'%s' has a text for %s" % [locale, HEADER_KEY])


func test_r_005_30_quantities_are_not_translated() -> void:
	_inventory.add(&"scrap", 7)
	_setup()
	var quantity: Label = _cells()[0].get_node("%Quantity") as Label
	assert_eq(quantity.auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED, "a number is not a key")


func test_screen_consumes_touches() -> void:
	# The floating joystick only appears outside HUD controls (R-002-10).
	assert_eq(_screen.mouse_filter, Control.MOUSE_FILTER_STOP, "touches stop at the screen")
	assert_eq(_screen.anchor_right, 1.0, "it covers the whole width")
	assert_eq(_screen.anchor_bottom, 1.0, "and the whole height")


func test_setup_without_inventory_reports_error() -> void:
	_screen.setup({})
	assert_push_error("InventoryScreen")
	assert_eq(_cells().size(), 0, "nothing is shown")


const USE_KEY := &"INVENTORY_USE"


func _use_button() -> Button:
	return _screen.get_node("%PrimaryButton") as Button


func test_r_012_25_use_button_for_consumable() -> void:
	var robot: Robot = _new_thrower()
	var item: ConsumableData = DataRegistry.get_item(&"portable_battery") as ConsumableData
	assert_not_null(item, "the catalog has the portable battery")
	if item == null:
		return
	robot.inventory.add(&"scrap", 2)
	robot.inventory.add(&"portable_battery", 3)
	robot.battery.consume(item.battery_points * 2.0)
	_screen.setup(
		{InventoryScreen.CONTEXT_INVENTORY: robot.inventory, InventoryScreen.CONTEXT_THROWER: robot}
	)
	assert_true(_use_button().disabled, "no selection, no use")
	var cells: Array[InventorySlotView] = _cells()
	cells[1].pressed.emit()
	assert_false(_use_button().disabled, "a selected portable battery enables the button")
	var before: float = robot.battery.get_current()
	_use_button().pressed.emit()
	var stack: ItemStack = robot.inventory.get_slots()[1]
	assert_eq(stack.quantity, 2, "one unit is gone")
	assert_almost_eq(robot.battery.get_current(), before + item.battery_points, 0.01, "the battery rises")
	assert_false(_use_button().disabled, "the stack remains selected and usable")


func test_r_012_25_use_button_asks_the_robot() -> void:
	var robot: Robot = _new_thrower()
	robot.inventory.add(&"portable_battery", 3)
	robot.battery.consume(1.0)
	_screen.setup(
		{InventoryScreen.CONTEXT_INVENTORY: robot.inventory, InventoryScreen.CONTEXT_THROWER: robot}
	)
	watch_signals(robot)
	_cells()[0].pressed.emit()
	_use_button().pressed.emit()
	assert_signal_not_emitted(robot, "use_refused", "a valid use is no refusal")
	var stack: ItemStack = robot.inventory.get_slots()[0]
	assert_eq(stack.quantity, 2, "the request used the selected slot")


func test_r_012_25_use_button_refusal_reaches_the_robot_signal() -> void:
	var robot: Robot = _new_thrower()
	robot.inventory.add(&"portable_battery", 3)
	_screen.setup(
		{InventoryScreen.CONTEXT_INVENTORY: robot.inventory, InventoryScreen.CONTEXT_THROWER: robot}
	)
	watch_signals(robot)
	_cells()[0].pressed.emit()
	_use_button().pressed.emit()
	assert_signal_emitted_with_parameters(robot, "use_refused", [ConsumableRules.ERR_BATTERY_FULL])
	var stack: ItemStack = robot.inventory.get_slots()[0]
	assert_eq(stack.quantity, 3, "a full battery spends nothing")


func test_r_012_25_use_button_disabled_for_material() -> void:
	var robot: Robot = _new_thrower()
	robot.inventory.add(&"scrap", 7)
	robot.battery.consume(10.0)
	_screen.setup(
		{InventoryScreen.CONTEXT_INVENTORY: robot.inventory, InventoryScreen.CONTEXT_THROWER: robot}
	)
	watch_signals(robot)
	_cells()[0].pressed.emit()
	assert_true(_use_button().disabled, "a material cannot be used")
	_use_button().pressed.emit()
	assert_signal_not_emitted(robot, "use_refused", "pressing it asks for nothing")
	var stack: ItemStack = robot.inventory.get_slots()[0]
	assert_eq(stack.quantity, 7, "nothing changes")


func test_r_012_25_use_button_follows_selection() -> void:
	var robot: Robot = _new_thrower()
	robot.inventory.add(&"scrap", 7)
	robot.inventory.add(&"portable_battery", 2)
	_screen.setup(
		{InventoryScreen.CONTEXT_INVENTORY: robot.inventory, InventoryScreen.CONTEXT_THROWER: robot}
	)
	var cells: Array[InventorySlotView] = _cells()
	cells[1].pressed.emit()
	assert_false(_use_button().disabled, "enabled on the battery")
	cells[0].pressed.emit()
	assert_true(_use_button().disabled, "disabled when the selection moves to a material")


func test_r_012_25_use_key_translated() -> void:
	var button: Button = _use_button()
	assert_not_null(button, "%PrimaryButton exists")
	if button == null:
		return
	assert_eq(button.text, String(USE_KEY), "the button text is a translation key")
	assert_ne(button.auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED, "and it is translated")
	for locale: String in SUPPORTED_LOCALES:
		var translations: Array[Translation] = TranslationServer.find_translations(locale, true)
		assert_eq(translations.size(), 1, "translation file loaded for '%s'" % locale)
		if translations.size() == 1:
			var text: String = translations[0].get_message(USE_KEY)
			assert_ne(text, "", "'%s' has a text for %s" % [locale, USE_KEY])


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


# --- Spec 014: chassis level --------------------------------------------------


## A Control of the design size of project.godot at the origin: headless GUT
## has a 64x64 window whose visible rect is not the design size (plan 014 §5.1).
func _design_host() -> Control:
	var width: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	var host: Control = Control.new()
	host.position = Vector2.ZERO
	host.size = Vector2(width, height)
	add_child_autofree(host)
	return host


func _last_level_slots() -> int:
	var levels: ChassisLevelData = load(CHASSIS_LEVELS_PATH) as ChassisLevelData
	return levels.get_inventory_slots(levels.get_level_count())


## Every cell inside the screen, apart from the others and stopping the mouse.
func _assert_cells_fit(cells: Array[InventorySlotView], screen_rect: Rect2, label: String) -> void:
	for index: int in cells.size():
		var rect: Rect2 = cells[index].get_global_rect()
		assert_true(rect.size.x > 0.0 and rect.size.y > 0.0, "%s cell %d is laid out (%s)" % [label, index, rect])
		assert_true(screen_rect.encloses(rect), "%s cell %d %s inside %s" % [label, index, rect, screen_rect])
		assert_eq(cells[index].mouse_filter, Control.MOUSE_FILTER_STOP, "%s cell %d takes taps and clicks" % [label, index])
		for other: int in range(index + 1, cells.size()):
			assert_false(rect.intersects(cells[other].get_global_rect()), "%s cells %d and %d apart" % [label, index, other])


func test_r_014_13_new_slots_shown_while_open() -> void:
	_inventory.add(&"scrap", 7)
	_setup()
	var slots: int = _last_level_slots()
	_inventory.set_slot_count(slots)
	var cells: Array[InventorySlotView] = _cells()
	assert_eq(cells.size(), slots, "a cell for every slot, without reopening")
	if cells.size() == slots:
		assert_eq(_quantity(cells[0]), "7", "the stack stays in its cell")
		assert_null(_icon(cells[slots - 1]), "the new cells are empty")


func test_r_014_14_last_level_slots_fit_screen() -> void:
	var host: Control = _design_host()
	var screen: InventoryScreen = SCREEN_SCENE.instantiate() as InventoryScreen
	host.add_child(screen)
	_inventory.set_slot_count(_last_level_slots())
	screen.setup({InventoryScreen.CONTEXT_INVENTORY: _inventory})
	await wait_process_frames(2)
	var grid: InventoryGrid = screen.get_node("%Grid") as InventoryGrid
	var cells: Array[InventorySlotView] = []
	for child: Node in grid.get_children():
		if child is InventorySlotView and not child.is_queued_for_deletion():
			cells.append(child as InventorySlotView)
	assert_eq(cells.size(), _last_level_slots(), "one cell per slot of the last level")
	var screen_rect: Rect2 = Rect2(Vector2.ZERO, host.size)
	var panel_rect: Rect2 = (screen.get_node("Center/Panel") as Control).get_global_rect()
	assert_true(screen_rect.encloses(panel_rect), "the panel fits")
	_assert_cells_fit(cells, screen_rect, "inventory")
	var card: Control = screen.get_node_or_null("%ActionCard") as Control
	assert_not_null(card, "the card exists")
	if card != null:
		assert_true(panel_rect.encloses(card.get_global_rect()), "the card fits inside the panel (R-022-19)")
	assert_eq(screen.find_children("*", "ScrollContainer", true, false).size(), 0, "nothing scrolls")


# --- Spec 015: equipment panel ------------------------------------------------
# The robot's own inventory is the screen's, as when Main opens it.

const EQUIPMENT_KEYS: Array[StringName] = [
	&"EQUIPMENT_TITLE", &"EQUIPMENT_SLOT_ARMS", &"EQUIPMENT_SLOT_LEGS", &"EQUIPMENT_SLOT_CORE",
	&"EQUIPMENT_NO_ARMS", &"EQUIPMENT_NO_LEGS", &"EQUIPMENT_NO_CORE", &"EQUIPMENT_EQUIP",
	&"EQUIPMENT_UNEQUIP", &"STAT_ATTACK_DAMAGE", &"STAT_ATTACKS_PER_SECOND", &"STAT_BATTERY_PER_SWING",
	&"STAT_WALK_SPEED", &"STAT_RUN_SPEED", &"STAT_CANNOT_RUN", &"STAT_WALK_DRAIN", &"STAT_PASSIVE_DRAIN",
	&"STAT_MAX_BATTERY", &"ERR_NOT_A_PIECE", &"ERR_NO_FREE_SLOT", &"ERR_SLOT_EMPTY",
]

var _robot: Robot = null


func _setup_robot() -> void:
	_robot = _new_thrower()
	_screen.setup(
		{InventoryScreen.CONTEXT_INVENTORY: _robot.inventory, InventoryScreen.CONTEXT_THROWER: _robot}
	)


func _equipment_panel() -> EquipmentPanel:
	return _screen.get_node("%EquipmentPanel") as EquipmentPanel


func _slot_button(slot_name: String) -> Button:
	return _equipment_panel().get_node("%" + slot_name + "Button") as Button


func _slot_bar(slot_name: String) -> DurabilityBar:
	return _equipment_panel().get_node("%" + slot_name + "Bar") as DurabilityBar


func _equip_button() -> Button:
	return _screen.get_node("%PrimaryButton") as Button


func _stat_line(key: StringName) -> Label:
	return _equipment_panel().get_node("%StatsList").get_node_or_null(String(key)) as Label


func _give_robot(piece_id: StringName, durability: int) -> int:
	var piece: ItemStack = CraftingSystem.create_result(DataRegistry.get_item(piece_id))
	piece.durability = durability
	var offered: Array[ItemStack] = [piece]
	assert_true(_robot.inventory.add_stacks(offered).ok, "test setup: the piece fits")
	return InventoryRules.index_of_uid(_robot.inventory.get_slots(), piece.uid)


func _press_cell(index: int) -> void:
	_cells()[index].pressed.emit()


func test_r_015_31_three_slots_icon_and_name() -> void:
	_setup_robot()
	assert_true(_equipment_panel().visible, "the panel is shown with the robot")
	var legs: PieceData = DataRegistry.get_item(&"basic_legs") as PieceData
	assert_eq(_slot_button("Legs").text, String(legs.name_key), "the name of the legs")
	assert_same(_slot_button("Legs").icon, legs.icon, "the icon of the legs")
	var core: PieceData = DataRegistry.get_item(&"basic_core") as PieceData
	assert_eq(_slot_button("Core").text, String(core.name_key), "the name of the Core")
	assert_eq((_equipment_panel().get_node("%ArmsTitle") as Label).text, "EQUIPMENT_SLOT_ARMS", "slot titles are keys")


func test_r_015_31_no_piece_states() -> void:
	_setup_robot()
	assert_eq(_slot_button("Arms").text, "EQUIPMENT_NO_ARMS", "one arm")
	assert_null(_slot_button("Arms").icon, "no icon")
	assert_false(_slot_bar("Arms").visible, "no bar")
	assert_true(_robot.unequip(PieceData.SlotType.LEGS).ok, "legs off")
	assert_true(_robot.unequip(PieceData.SlotType.CORE).ok, "Core off")
	assert_eq(_slot_button("Legs").text, "EQUIPMENT_NO_LEGS", "no legs")
	assert_eq(_slot_button("Core").text, "EQUIPMENT_NO_CORE", "no Core")


func test_r_015_31_panel_hidden_without_robot() -> void:
	_setup()
	assert_false(_equipment_panel().visible, "no robot, no equipment")
	assert_true(_equip_button().visible, "the primary button never hides (R-022-03)")
	assert_true(_equip_button().disabled, "but it is disabled without a robot")


func test_r_015_32_bar_color_follows_band() -> void:
	_setup_robot()
	var panel: EquipmentPanel = _equipment_panel()
	assert_eq(panel.get_band(PieceData.SlotType.LEGS), DurabilityDisplayData.Band.GREEN, "new legs: green")
	var fill: StyleBoxFlat = _slot_bar("Legs").get_theme_stylebox(&"fill") as StyleBoxFlat
	assert_eq(fill.bg_color, _slot_bar("Legs").band_colors[DurabilityDisplayData.Band.GREEN], "painted green")
	for i: int in 10:
		_robot.receive_hit(0.0, null)
	assert_eq(panel.get_band(PieceData.SlotType.LEGS), DurabilityDisplayData.Band.YELLOW, "50: yellow")
	fill = _slot_bar("Legs").get_theme_stylebox(&"fill") as StyleBoxFlat
	assert_eq(fill.bg_color, _slot_bar("Legs").band_colors[DurabilityDisplayData.Band.YELLOW], "painted yellow")
	for i: int in 5:
		_robot.receive_hit(0.0, null)
	assert_eq(panel.get_band(PieceData.SlotType.LEGS), DurabilityDisplayData.Band.RED, "25: red")


func test_r_015_33_shows_stats_and_follows() -> void:
	_setup_robot()
	assert_not_null(_stat_line(&"STAT_ATTACK_DAMAGE"), "damage line")
	var one_arm: String = tr(&"STAT_ATTACK_DAMAGE") % roundi(_robot.stats.get_stat(StatIds.ATTACK_DAMAGE))
	assert_eq(_stat_line(&"STAT_ATTACK_DAMAGE").text, one_arm, "the damage of one arm")
	var keys: Array[StringName] = [
		&"STAT_ATTACKS_PER_SECOND", &"STAT_BATTERY_PER_SWING", &"STAT_WALK_SPEED", &"STAT_RUN_SPEED",
		&"STAT_WALK_DRAIN", &"STAT_PASSIVE_DRAIN", &"STAT_MAX_BATTERY",
	]
	for key: StringName in keys:
		assert_not_null(_stat_line(key), "a line for %s" % key)
	var slot: int = _give_robot(&"basic_arms", 100)
	assert_true(_robot.equip(slot).ok, "arms on while open")
	await wait_process_frames(1)
	var arms: String = tr(&"STAT_ATTACK_DAMAGE") % roundi(_robot.stats.get_stat(StatIds.ATTACK_DAMAGE))
	assert_eq(_stat_line(&"STAT_ATTACK_DAMAGE").text, arms, "the damage follows stats_changed")


func test_r_015_33_no_legs_cannot_run_text() -> void:
	_setup_robot()
	assert_true(_robot.unequip(PieceData.SlotType.LEGS).ok, "legs off")
	await wait_process_frames(1)
	assert_false(_stat_line(&"STAT_RUN_SPEED").visible, "no running speed")
	var line: Label = _equipment_panel().get_node("%StatsList").get_node_or_null("StatCannotRun") as Label
	assert_not_null(line, "a cannot-run line")
	if line != null:
		assert_true(line.visible, "shown")
		assert_eq(line.text, tr(&"STAT_CANNOT_RUN"), "its text")
	assert_true(_robot.equip(0).ok, "legs on again")
	assert_true(_stat_line(&"STAT_RUN_SPEED").visible, "the running speed is back")
	assert_false(line.visible, "and the cannot-run line hides")


func test_r_015_34_piece_offers_equip() -> void:
	_setup_robot()
	var slot: int = _give_robot(&"basic_arms", 100)
	assert_true(_equip_button().disabled, "nothing selected: disabled")
	_press_cell(slot)
	assert_false(_equip_button().disabled, "a piece selected: enabled")
	assert_eq(_equip_button().text, "EQUIPMENT_EQUIP", "it says Equip")
	_equip_button().pressed.emit()
	assert_not_null(_robot.equipment.get_piece(PieceData.SlotType.ARMS), "the robot equipped it")
	assert_true(_robot.inventory.is_empty(), "it left the inventory")


func test_r_015_34_material_does_not_offer_equip() -> void:
	_setup_robot()
	_robot.inventory.add(&"scrap", 3)
	_press_cell(0)
	assert_true(_equip_button().disabled, "a material cannot be equipped")


func test_r_015_34_slot_offers_unequip() -> void:
	_setup_robot()
	_slot_button("Legs").pressed.emit()
	assert_eq(_equip_button().text, "EQUIPMENT_UNEQUIP", "it says Unequip")
	assert_false(_equip_button().disabled, "enabled")
	assert_true(_slot_button("Legs").button_pressed, "the slot is shown selected")
	_equip_button().pressed.emit()
	assert_null(_robot.equipment.get_piece(PieceData.SlotType.LEGS), "the legs came off")
	assert_eq(_robot.inventory.count(&"basic_legs"), 1, "into the inventory")
	_slot_button("Arms").pressed.emit()
	assert_true(_equip_button().disabled, "an empty slot offers nothing")
	assert_false(_slot_button("Arms").button_pressed, "and the empty slot is not left marked (R-022-08)")


func test_r_015_34_one_selection_at_a_time() -> void:
	_setup_robot()
	var slot: int = _give_robot(&"basic_arms", 100)
	_press_cell(slot)
	_slot_button("Core").pressed.emit()
	var selection: Control = _cells()[slot].get_node("%Selection") as Control
	assert_false(selection.visible, "the inventory selection is cleared")
	_press_cell(slot)
	assert_false(_slot_button("Core").button_pressed, "the equipment selection is cleared")


func test_r_015_34_refusal_shows_reason() -> void:
	_setup_robot()
	for i: int in _robot.inventory.get_slot_count():
		_robot.inventory.add(&"scrap", DataRegistry.get_item(&"scrap").stack_max)
	_slot_button("Legs").pressed.emit()
	_equip_button().pressed.emit()
	var notice: Label = _screen.get_node("%Notice") as Label
	assert_true(notice.visible, "a notice")
	assert_eq(notice.text, String(EquipmentComponent.ERR_NO_FREE_SLOT), "with the reason key")
	assert_not_null(_robot.equipment.get_piece(PieceData.SlotType.LEGS), "nothing changed")


func test_r_015_35_panel_fits_screen() -> void:
	var host: Control = _design_host()
	var screen: InventoryScreen = SCREEN_SCENE.instantiate() as InventoryScreen
	host.add_child(screen)
	_robot = _new_thrower()
	_robot.inventory.set_slot_count(_last_level_slots())
	screen.setup({InventoryScreen.CONTEXT_INVENTORY: _robot.inventory, InventoryScreen.CONTEXT_THROWER: _robot})
	await wait_process_frames(2)
	var screen_rect: Rect2 = Rect2(Vector2.ZERO, host.size)
	var panel: Control = screen.get_node("Center/Panel") as Control
	assert_true(screen_rect.encloses(panel.get_global_rect()), "the panel fits: %s" % panel.get_global_rect())
	var equipment: EquipmentPanel = screen.get_node("%EquipmentPanel") as EquipmentPanel
	assert_true(panel.get_global_rect().encloses(equipment.get_global_rect()), "the equipment is inside the one panel")
	var card: Control = screen.get_node_or_null("%ActionCard") as Control
	assert_not_null(card, "the card exists")
	if card != null:
		assert_true(panel.get_global_rect().encloses(card.get_global_rect()), "the card is inside the panel (R-022-19)")
		for unique_name: String in CARD_CONTROLS:
			var part: Control = screen.get_node_or_null("%" + unique_name) as Control
			assert_not_null(part, "%s exists" % unique_name)
			if part != null:
				assert_true(screen_rect.encloses(part.get_global_rect()), "%s fits the screen" % unique_name)
	var grid: InventoryGrid = screen.get_node("%Grid") as InventoryGrid
	var cells: Array[InventorySlotView] = []
	for child: Node in grid.get_children():
		if child is InventorySlotView and not child.is_queued_for_deletion():
			cells.append(child as InventorySlotView)
	assert_eq(cells.size(), _last_level_slots(), "one cell per slot of the last level")
	_assert_cells_fit(cells, screen_rect, "inventory with equipment")
	assert_eq(screen.find_children("*", "ScrollContainer", true, false).size(), 0, "nothing scrolls")
	for slot_name: String in ["Arms", "Legs", "Core"]:
		var button: Button = equipment.get_node("%" + slot_name + "Button") as Button
		assert_eq(button.mouse_filter, Control.MOUSE_FILTER_STOP, "%s takes taps and clicks" % slot_name)
		assert_true(button.size.y > 0.0, "%s is laid out" % slot_name)


func test_r_015_36_keys_translated_es_en() -> void:
	for locale: String in SUPPORTED_LOCALES:
		var translations: Array[Translation] = TranslationServer.find_translations(locale, true)
		assert_eq(translations.size(), 1, "translation file loaded for %s" % locale)
		if translations.size() != 1:
			continue
		for key: StringName in EQUIPMENT_KEYS:
			assert_ne(translations[0].get_message(key), "", "%s has a text for %s" % [locale, key])


func test_r_015_52_card_shows_durability() -> void:
	_setup_robot()
	var slot: int = _give_robot(&"basic_arms", 72)
	_press_cell(slot)
	var detail: Label = _screen.get_node("%SelectedDurability") as Label
	assert_true(detail.visible, "the card shows the durability")
	var maximum: int = (DataRegistry.get_item(&"basic_arms") as PieceData).durability_max
	assert_eq(detail.text, tr(&"BENCH_DURABILITY") % [72, maximum], "as current/maximum")
	_robot.inventory.add(&"scrap", 1)
	_press_cell(slot + 1)
	assert_true(detail.visible, "the line never hides (R-022-03, plan D8)")
	assert_eq(detail.text, "", "a material shows none")


func test_r_015_52_grid_has_no_bars() -> void:
	_setup_robot()
	var _slot: int = _give_robot(&"basic_arms", 50)
	for cell: InventorySlotView in _cells():
		assert_eq(cell.find_children("*", "ProgressBar", true, false).size(), 0, "no durability bar in the grid")


func test_r_015_53_bar_updates_while_open() -> void:
	_setup_robot()
	var before: float = _slot_bar("Legs").value
	_robot.receive_hit(0.0, null)
	assert_lt(_slot_bar("Legs").value, before, "the bar went down without reopening")
	var durability: int = _robot.equipment.get_piece(PieceData.SlotType.LEGS).durability
	assert_eq(_slot_bar("Legs").value, float(durability), "to the durability")


func test_r_015_53_broken_shows_no_piece_state() -> void:
	_setup_robot()
	_slot_button("Legs").pressed.emit()
	for i: int in 20:
		_robot.receive_hit(0.0, null)
	assert_null(_robot.equipment.get_piece(PieceData.SlotType.LEGS), "the legs broke")
	assert_eq(_slot_button("Legs").text, "EQUIPMENT_NO_LEGS", "the no-piece state")
	assert_false(_slot_bar("Legs").visible, "no bar")
	assert_true(_equip_button().disabled, "the broken slot is no longer offered")


# --- Spec 017: memories in the listed stats -----------------------------------


func test_r_017_26_panel_shows_engram_effect() -> void:
	_setup_robot()
	_robot.experience.add_xp(_robot.chassis_levels.get_xp_required(2))
	var before: String = _stat_line(&"STAT_PASSIVE_DRAIN").text
	assert_true(_robot.install_engram(0, &"efficient_cell").ok, "efficient cell installed")
	await wait_process_frames(1)
	var expected: String = tr(&"STAT_PASSIVE_DRAIN") % _robot.stats.get_stat(StatIds.PASSIVE_DRAIN)
	assert_eq(_stat_line(&"STAT_PASSIVE_DRAIN").text, expected, "the line follows the memory")
	assert_ne(_stat_line(&"STAT_PASSIVE_DRAIN").text, before, "and changed (0.10 → 0.08)")


# --- Spec 022: fixed action card ----------------------------------------------


func _hint_text() -> String:
	return _label("Hint").text


## The screen on a design-size host with the robot's own inventory at that many
## slots, so the layout is real (plan 014 §5.1). Replaces _screen and _grid.
func _open_laid_out(slots: int = SLOT_COUNT) -> void:
	var host: Control = _design_host()
	_screen = SCREEN_SCENE.instantiate() as InventoryScreen
	host.add_child(_screen)
	_grid = _screen.get_node("%Grid") as InventoryGrid
	_robot = _new_thrower()
	_robot.inventory.set_slot_count(slots)
	_screen.setup(
		{InventoryScreen.CONTEXT_INVENTORY: _robot.inventory, InventoryScreen.CONTEXT_THROWER: _robot}
	)
	await wait_process_frames(STEP_FRAMES)


## Position and size of the panel, the card and each control of the card.
func _layout() -> Dictionary:
	var rects: Dictionary = {
		"Panel": _panel().get_global_rect(),
		"ActionCard": _control("ActionCard").get_global_rect(),
		"NoticeLine": (_control("Notice").get_parent() as Control).get_global_rect(),
	}
	for unique_name: String in CARD_CONTROLS:
		rects[unique_name] = _control(unique_name).get_global_rect()
	return rects


## Opens the screen on the robot's own inventory with one portable battery
## stack (slot 0), a piece (slot 1) and scrap (slot 2).
func _setup_robot_with_stacks() -> void:
	_setup_robot()
	_robot.inventory.add(&"portable_battery", 3)
	var _piece_slot: int = _give_robot(&"basic_arms", 72)
	_robot.inventory.add(&"scrap", 7)


## One uid per equipment slot, "-" for an empty one (the robot starts with one arm).
func _equipped_uids() -> Array[String]:
	var uids: Array[String] = []
	for piece: ItemStack in _robot.equipment.get_pieces():
		uids.append("-" if piece == null else piece.uid)
	return uids


func _open_with_manager(context: Dictionary) -> UIManager:
	var manager: UIManager = UI_MANAGER_SCENE.instantiate() as UIManager
	manager.catalog = load(SCREENS_PATH) as UIScreenCatalog
	add_child_autofree(manager)
	_screen = manager.open(InventoryScreen.SCREEN_ID, context) as InventoryScreen
	assert_not_null(_screen, "the manager opens the screen")
	if _screen != null:
		_grid = _screen.get_node("%Grid") as InventoryGrid
	return manager


# R-022-01 ---------------------------------------------------------------------


func test_r_022_01_header_shows_occupancy() -> void:
	_inventory.add(&"scrap", 7)
	_inventory.add(&"iron", 2)
	_setup()
	var header: Label = _label("Header")
	assert_not_null(header, "the header exists")
	if header == null:
		return
	assert_eq(header.text, tr(HEADER_KEY) % [2, SLOT_COUNT], "used over total slots")
	assert_null(_screen.get_node_or_null("%Title"), "the title is gone")


func test_r_022_01_header_above_grid() -> void:
	await _open_laid_out()
	var header: Label = _label("Header")
	assert_not_null(header, "the header exists")
	if header != null:
		assert_lte(header.get_global_rect().end.y, _grid.get_global_rect().position.y + 0.5, "the header is over the grid")


func test_r_022_01_header_follows_changes() -> void:
	_setup()
	var header: Label = _label("Header")
	if header == null:
		fail_test("the header does not exist")
		return
	assert_eq(header.text, tr(HEADER_KEY) % [0, SLOT_COUNT], "empty at the start")
	_inventory.add(&"scrap", 7)
	assert_eq(header.text, tr(HEADER_KEY) % [1, SLOT_COUNT], "picking up shows")
	_inventory.add(&"scrap", 1)
	assert_eq(header.text, tr(HEADER_KEY) % [1, SLOT_COUNT], "a merge uses no new slot")
	_inventory.remove(&"scrap", 8)
	assert_eq(header.text, tr(HEADER_KEY) % [0, SLOT_COUNT], "throwing shows")
	_inventory.set_slot_count(SLOT_COUNT + 2)
	assert_eq(header.text, tr(HEADER_KEY) % [0, SLOT_COUNT + 2], "a level-up changes the total while open")
	assert_eq(header.text, _expected_header(_inventory), "the header is the screen's formatting")


# R-022-02 ---------------------------------------------------------------------


func test_r_022_02_equipment_panel_inside_panel() -> void:
	await _open_laid_out()
	var equipment: EquipmentPanel = _equipment_panel()
	assert_true(equipment.visible, "the panel is shown with the robot")
	assert_true(_panel().is_ancestor_of(equipment), "inside the same panel")
	assert_true(_panel().is_ancestor_of(_grid), "as the grid")
	assert_gte(equipment.get_global_rect().position.x, _grid.get_global_rect().end.x - 0.5, "beside the grid, not under it")


# R-022-03 ---------------------------------------------------------------------


func test_r_022_03_card_nodes_exist() -> void:
	_setup_robot()
	for unique_name: String in CARD_CONTROLS + PackedStringArray(["ActionCard", "Notice", "Header"]):
		assert_not_null(_screen.get_node_or_null("%" + unique_name), "%%%s exists" % unique_name)
	for removed: String in ["Title", "ThrowControls", "UseButton", "EquipButton", "SelectedDetail"]:
		assert_null(_screen.get_node_or_null("%" + removed), "%%%s is gone" % removed)


func test_r_022_03_card_below_grid_and_equipment() -> void:
	await _open_laid_out()
	var card: Rect2 = _control("ActionCard").get_global_rect()
	assert_gte(card.position.y, _grid.get_global_rect().end.y - 0.5, "the card is under the grid")
	assert_gte(card.position.y, _equipment_panel().get_global_rect().end.y - 0.5, "and under the equipment")
	assert_true(_panel().get_global_rect().encloses(card), "inside the panel")


func test_r_022_03_card_keeps_its_size() -> void:
	await _open_laid_out()
	_robot.inventory.add(&"portable_battery", 3)
	var piece_slot: int = _give_robot(&"basic_arms", 72)
	_robot.inventory.add(&"scrap", 7)
	await wait_process_frames(STEP_FRAMES)
	var baseline: Dictionary = _layout()
	for unique_name: String in baseline:
		var rect: Rect2 = baseline[unique_name]
		assert_gt(rect.size.x, 0.0, "%s is laid out" % unique_name)
	var steps: Array[Callable] = [
		func() -> void: _press_cell(0),
		func() -> void: _press_cell(piece_slot),
		func() -> void: _press_cell(piece_slot + 1),
		func() -> void: _slot_button("Legs").pressed.emit(),
		func() -> void: _press_cell(0),
		func() -> void: _place().pressed.emit(),
		func() -> void: _place().pressed.emit(),
		func() -> void: _press_cell(0),
	]
	for index: int in steps.size():
		steps[index].call()
		await wait_process_frames(STEP_FRAMES)
		assert_eq(_layout(), baseline, "nothing moves or resizes at step %d (mode %s)" % [index, _mode()])
	for locale: String in SUPPORTED_LOCALES:
		var previous: String = TranslationServer.get_locale()
		TranslationServer.set_locale(locale)
		for index: int in steps.size():
			steps[index].call()
			await wait_process_frames(STEP_FRAMES)
			assert_eq(_layout(), baseline, "nothing moves in '%s' at step %d" % [locale, index])
		TranslationServer.set_locale(previous)


func test_r_022_03_controls_never_hide() -> void:
	_setup_robot_with_stacks()
	var states: Array[Callable] = [
		func() -> void: pass,
		func() -> void: _press_cell(0),
		func() -> void: _press_cell(1),
		func() -> void: _press_cell(2),
		func() -> void: _slot_button("Legs").pressed.emit(),
		func() -> void: _press_cell(0),
		func() -> void: _place().pressed.emit(),
	]
	var names: PackedStringArray = CARD_CONTROLS + PackedStringArray(["ActionCard"])
	for index: int in states.size():
		states[index].call()
		for unique_name: String in names:
			var control: Control = _control(unique_name)
			assert_not_null(control, "%s exists" % unique_name)
			if control != null:
				assert_true(control.is_visible_in_tree(), "%s stays visible in state %d" % [unique_name, index])


func test_r_022_03_without_robot_actions_disabled() -> void:
	_inventory.add(&"scrap", 7)
	_setup()
	assert_false(_equipment_panel().visible, "no robot, no equipment panel")
	_press_cell(0)
	assert_true(_primary().visible, "the primary button stays")
	assert_true(_primary().disabled, "but cannot be used without a robot")
	assert_true(_throw_button().visible, "the drop button stays")
	assert_true(_throw_button().disabled, "but cannot be used without a robot")
	assert_true(_place().visible, "place stays")
	assert_false(_place().disabled, "and works without a robot (plan D5)")
	assert_true(_selector().visible, "the selector stays")
	var with_thrower: InventoryScreen = SCREEN_SCENE.instantiate() as InventoryScreen
	add_child_autofree(with_thrower)
	with_thrower.setup(
		{InventoryScreen.CONTEXT_INVENTORY: _inventory, InventoryScreen.CONTEXT_THROWER: _new_thrower()}
	)
	assert_true((with_thrower.get_node("%ThrowButton") as Button).visible, "with a robot it shows too")


# R-022-04 ---------------------------------------------------------------------


func test_r_022_04_card_without_selection() -> void:
	_setup_robot_with_stacks()
	var hint: Label = _label("Hint")
	assert_eq(hint.text, String(HINT_SELECT_KEY), "tap a stack")
	assert_ne(hint.auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED, "and it is translated")
	assert_true(_selector().visible, "the selector is visible")
	assert_false(_selector().is_editable(), "but not editable")
	for button: Button in [_primary(), _place(), _throw_button()]:
		assert_true(button.visible, "%s is visible" % button.name)
		assert_true(button.disabled, "%s is disabled" % button.name)
	assert_eq(_primary().text, String(USE_KEY), "the primary button says Use")
	assert_eq(_selected_index(), NO_SELECTION, "no inventory selection")
	assert_eq(_selected_equipment_slot(), NO_SELECTION, "no equipment selection")


# R-022-05 ---------------------------------------------------------------------


func test_r_022_05_card_order() -> void:
	_setup_robot()
	var card: Control = _control("ActionCard")
	assert_not_null(card, "the card exists")
	if card == null:
		return
	var nodes: Array[Node] = card.find_children("*", "", true, false)
	var previous: int = -1
	var names: PackedStringArray = CARD_CONTROLS + PackedStringArray(["Notice"])
	for unique_name: String in names:
		var control: Control = _control(unique_name)
		assert_true(card.is_ancestor_of(control), "%s is in the card" % unique_name)
		var position: int = nodes.find(control)
		assert_gt(position, previous, "%s comes after the previous control" % unique_name)
		previous = position


func test_r_022_05_card_shows_icon_name_quantity() -> void:
	_inventory.add(&"scrap", 7)
	_setup()
	_press_cell(0)
	var scrap: ItemData = DataRegistry.get_item(&"scrap")
	assert_same((_control("SelectedIcon") as TextureRect).texture, scrap.icon, "the icon")
	assert_eq(_label("SelectedLabel").text, tr(SELECTED_KEY) % [tr(scrap.name_key), 7], "name and quantity")


# R-022-06 ---------------------------------------------------------------------


func test_r_022_06_tap_selects_whole_stack() -> void:
	_inventory.add(&"scrap", 7)
	_inventory.add(&"iron", 2)
	_setup()
	_press_cell(1)
	assert_eq(_selected_index(), 1, "that slot")
	var cells: Array[InventorySlotView] = _cells()
	for index: int in cells.size():
		assert_eq(cells[index].is_selected(), index == 1, "only cell 1 is highlighted (cell %d)" % index)
	assert_eq(_selector().get_value(), 2, "the selector starts at the whole stack")
	assert_eq(_selector_slider(_selector()).max_value, 2.0, "with the stack as maximum")
	assert_true(_selector().is_editable(), "and can be used")
	assert_eq(_hint_text(), "", "the hint is empty with a selection")


func test_r_022_06_tap_again_clears() -> void:
	_inventory.add(&"scrap", 7)
	_setup()
	_press_cell(0)
	_press_cell(0)
	assert_eq(_selected_index(), NO_SELECTION, "cleared")
	assert_false(_cells()[0].is_selected(), "the cell no longer shows it")
	assert_eq(_hint_text(), String(HINT_SELECT_KEY), "the hint is back")
	assert_null((_control("SelectedIcon") as TextureRect).texture, "no item in the card")
	assert_false(_selector().is_editable(), "the selector is disabled")


func test_r_022_06_tap_empty_clears() -> void:
	_inventory.add(&"scrap", 7)
	_setup()
	_press_cell(0)
	_press_cell(3)
	assert_eq(_selected_index(), NO_SELECTION, "an empty slot clears the selection")
	assert_false(_cells()[0].is_selected(), "the cell no longer shows it")
	assert_false(_cells()[3].is_selected(), "and the empty one is not selected")
	assert_true(_throw_button().disabled, "nothing to drop")


func test_r_022_06_tap_other_switches() -> void:
	_inventory.add(&"scrap", 7)
	_inventory.add(&"iron", 2)
	_setup()
	_press_cell(0)
	_press_cell(1)
	assert_eq(_selected_index(), 1, "the other stack")
	assert_false(_cells()[0].is_selected(), "the first one is no longer selected")
	assert_eq(_selector().get_value(), 2, "the selector follows")
	assert_eq(_selector_slider(_selector()).max_value, 2.0, "and its maximum")


func test_r_022_06_tap_never_changes_anything() -> void:
	_setup_robot_with_stacks()
	watch_signals(_robot)
	var items: Array[String] = _describe(_robot.inventory)
	var equipped: Array[String] = _equipped_uids()
	for round_index: int in 2:
		for index: int in _cells().size():
			_press_cell(index)
		_slot_button("Legs").pressed.emit()
		_slot_button("Arms").pressed.emit()
		_slot_button("Core").pressed.emit()
	assert_eq(_describe(_robot.inventory), items, "the inventory is the same")
	assert_eq(_equipped_uids(), equipped, "and so is the equipment")
	assert_signal_not_emitted(_robot, "throw_requested", "nothing was thrown")
	assert_signal_not_emitted(_robot, "use_refused", "nothing was used")


# R-022-07: test_r_015_52_card_shows_durability and test_r_015_52_grid_has_no_bars.


# R-022-08 ---------------------------------------------------------------------


func test_r_022_08_equipment_slot_selects_piece() -> void:
	_setup_robot_with_stacks()
	_press_cell(0)
	_slot_button("Legs").pressed.emit()
	var legs: PieceData = DataRegistry.get_item(&"basic_legs") as PieceData
	var worn: ItemStack = _robot.equipment.get_piece(PieceData.SlotType.LEGS)
	assert_eq(_selected_equipment_slot(), int(PieceData.SlotType.LEGS), "the legs slot")
	assert_eq(_selected_index(), NO_SELECTION, "the inventory selection is cleared")
	assert_same((_control("SelectedIcon") as TextureRect).texture, legs.icon, "the piece's icon")
	assert_eq(_label("SelectedLabel").text, tr(SELECTED_KEY) % [tr(legs.name_key), 1], "name and quantity 1")
	assert_eq(_label("SelectedDurability").text, tr(DURABILITY_KEY) % [worn.durability, legs.durability_max], "durability")
	assert_false(_selector().is_editable(), "no selector")
	assert_true(_place().disabled, "no place")
	assert_true(_throw_button().disabled, "no drop")
	assert_false(_primary().disabled, "the primary button is enabled")
	assert_true(_slot_button("Legs").button_pressed, "the slot looks selected")


func test_r_022_08_empty_equipment_slot_clears() -> void:
	_setup_robot_with_stacks()
	_press_cell(0)
	_slot_button("Arms").pressed.emit()
	assert_eq(_selected_index(), NO_SELECTION, "an empty equipment slot clears the inventory selection")
	assert_eq(_selected_equipment_slot(), NO_SELECTION, "and selects nothing")
	assert_false(_slot_button("Arms").button_pressed, "the empty slot is not marked")
	_slot_button("Legs").pressed.emit()
	_slot_button("Arms").pressed.emit()
	assert_eq(_selected_equipment_slot(), NO_SELECTION, "it also clears an equipment selection")
	assert_false(_slot_button("Legs").button_pressed, "the legs are no longer marked")
	assert_eq(_hint_text(), String(HINT_SELECT_KEY), "the hint is back")


func test_r_022_08_tap_again_clears() -> void:
	_setup_robot()
	_slot_button("Legs").pressed.emit()
	_slot_button("Legs").pressed.emit()
	assert_eq(_selected_equipment_slot(), NO_SELECTION, "tapping it again clears")
	assert_false(_slot_button("Legs").button_pressed, "not marked")


# R-022-09 ---------------------------------------------------------------------


func test_r_022_09_card_follows_stack() -> void:
	_inventory.add(&"scrap", 7)
	_setup()
	_press_cell(0)
	var scrap: ItemData = DataRegistry.get_item(&"scrap")
	_inventory.remove(&"scrap", 3)
	assert_eq(_label("SelectedLabel").text, tr(SELECTED_KEY) % [tr(scrap.name_key), 4], "the quantity follows")
	assert_eq(_selector_slider(_selector()).max_value, 4.0, "and the maximum")
	assert_eq(_selector().get_value(), 4, "and the value")
	_place().pressed.emit()
	assert_eq(_mode(), MODE_PLACING, "placing")
	_inventory.remove(&"scrap", 4)
	assert_eq(_selected_index(), NO_SELECTION, "the selection is cleared")
	assert_eq(_mode(), MODE_BROWSING, "the placing mode ends")
	assert_false(_cells()[1].is_target_marked(), "the outlines go")
	assert_eq(_hint_text(), String(HINT_SELECT_KEY), "the hint is back")


func test_r_022_09_equipped_piece_gone_clears() -> void:
	_setup_robot()
	_slot_button("Legs").pressed.emit()
	assert_true(_robot.unequip(PieceData.SlotType.LEGS).ok, "the legs leave by another path")
	assert_eq(_selected_equipment_slot(), NO_SELECTION, "the selection is cleared")
	assert_true(_primary().disabled, "nothing to offer")
	_slot_button("Core").pressed.emit()
	var core: ItemStack = _robot.equipment.get_piece(PieceData.SlotType.CORE)
	var wear: float = _robot.stats.get_stat(StatIds.DURABILITY_PER_HIT)
	for i: int in ceili(core.durability / wear):
		_robot.receive_hit(0.0, null)
	assert_null(_robot.equipment.get_piece(PieceData.SlotType.CORE), "the Core broke")
	assert_eq(_selected_equipment_slot(), NO_SELECTION, "a broken piece clears the selection")


func test_r_022_09_equipped_durability_follows() -> void:
	_setup_robot()
	_slot_button("Legs").pressed.emit()
	var legs: PieceData = DataRegistry.get_item(&"basic_legs") as PieceData
	var before: int = _robot.equipment.get_piece(PieceData.SlotType.LEGS).durability
	_robot.receive_hit(0.0, null)
	var after: int = _robot.equipment.get_piece(PieceData.SlotType.LEGS).durability
	assert_lt(after, before, "the hit wore the legs")
	assert_eq(_label("SelectedDurability").text, tr(DURABILITY_KEY) % [after, legs.durability_max], "the card follows")


# R-022-10 ---------------------------------------------------------------------


func test_r_022_10_primary_names_action() -> void:
	_setup_robot_with_stacks()
	_press_cell(0)
	assert_eq(_primary().text, String(USE_KEY), "a consumable: Use")
	assert_false(_primary().disabled, "enabled")
	_press_cell(1)
	assert_eq(_primary().text, String(EQUIP_KEY), "a piece: Equip")
	assert_false(_primary().disabled, "enabled")
	_press_cell(2)
	assert_eq(_primary().text, String(USE_KEY), "a material: Use")
	assert_true(_primary().disabled, "disabled")
	_slot_button("Legs").pressed.emit()
	assert_eq(_primary().text, String(UNEQUIP_KEY), "an occupied equipment slot: Unequip")
	assert_false(_primary().disabled, "enabled")
	_slot_button("Legs").pressed.emit()
	assert_eq(_primary().text, String(USE_KEY), "nothing: Use")
	assert_true(_primary().disabled, "disabled")
	assert_ne(_primary().auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED, "and translated")


# R-022-11 ---------------------------------------------------------------------


func test_r_022_11_primary_only_asks_the_robot() -> void:
	_setup_robot_with_stacks()
	_robot.battery.consume(_robot.battery.get_current())
	assert_true(_robot.battery.is_depleted(), "test setup: a depleted robot refuses everything")
	var items: Array[String] = _describe(_robot.inventory)
	var equipped: Array[String] = _equipped_uids()
	_press_cell(0)
	_primary().pressed.emit()
	_press_cell(1)
	_primary().pressed.emit()
	_slot_button("Legs").pressed.emit()
	_primary().pressed.emit()
	assert_eq(_describe(_robot.inventory), items, "the screen changed no inventory by itself")
	assert_eq(_equipped_uids(), equipped, "nor the equipment")


# R-022-12 ---------------------------------------------------------------------


func test_r_022_12_drop_disabled_for_equipment_and_none() -> void:
	_setup_robot_with_stacks()
	watch_signals(_robot)
	assert_true(_throw_button().disabled, "nothing selected")
	_throw_button().pressed.emit()
	_slot_button("Legs").pressed.emit()
	assert_true(_throw_button().disabled, "an equipment slot selected")
	_throw_button().pressed.emit()
	assert_signal_not_emitted(_robot, "throw_requested", "nothing is requested")
	_press_cell(2)
	assert_false(_throw_button().disabled, "a stack selected")


# R-022-13 ---------------------------------------------------------------------


func test_r_022_13_place_mode() -> void:
	_inventory.add(&"scrap", 7)
	_setup()
	_start_placing(0)
	assert_eq(_mode(), MODE_PLACING, "placing mode")
	for cell: InventorySlotView in _cells():
		assert_true(cell.is_target_marked(), "every slot is outlined")
		assert_false(cell.disabled, "and can be tapped, empty or not")
	assert_eq(_hint_text(), String(HINT_PLACE_KEY), "tap the destination")
	assert_eq(_place().text, String(CANCEL_KEY), "the button turns into cancel")
	assert_false(_place().disabled, "and can be pressed")


func test_r_022_13_place_splits_into_empty() -> void:
	_inventory.add(&"scrap", 7)
	_setup()
	_press_cell(0)
	_choose(3)
	_place().pressed.emit()
	_press_cell(3)
	assert_eq(_quantities(_inventory), [4, 0, 0, 3, 0] as Array[int], "the chosen quantity in the chosen slot")
	assert_eq(_mode(), MODE_BROWSING, "the mode ends")
	assert_eq(_selected_index(), NO_SELECTION, "the selection is cleared")
	assert_false(_cells()[1].is_target_marked(), "the outlines go")
	assert_eq(_place().text, String(PLACE_KEY), "the button is place again")


func test_r_022_13_place_merges_same_item() -> void:
	_inventory.add(&"scrap", 5)
	assert_true(_inventory.move_to_slot(0, _inventory, 2, 2).ok, "test setup: two units apart")
	_setup()
	_start_placing(2)
	_press_cell(0)
	assert_eq(_quantities(_inventory), [5, 0, 0, 0, 0] as Array[int], "added to the stack of the same item")
	assert_eq(_mode(), MODE_BROWSING, "the mode ends")


func test_r_022_13_place_swaps_whole_stacks() -> void:
	_inventory.add(&"scrap", 4)
	_inventory.add(&"iron", 2)
	_setup()
	_start_placing(0)
	_press_cell(1)
	assert_eq(_inventory.get_slots()[0].item.id, &"iron", "the iron took the first slot")
	assert_eq(_inventory.get_slots()[1].item.id, &"scrap", "the scrap took the second")
	assert_eq(_quantities(_inventory), [2, 4, 0, 0, 0] as Array[int], "with their quantities")


func test_r_022_13_cancel_keeps_selection() -> void:
	_inventory.add(&"scrap", 7)
	_setup()
	_start_placing(0)
	_place().pressed.emit()
	assert_eq(_mode(), MODE_BROWSING, "cancel leaves the mode")
	assert_eq(_selected_index(), 0, "keeping the selection")
	assert_eq(_place().text, String(PLACE_KEY), "the button is place again")
	assert_false(_cells()[1].is_target_marked(), "the outlines go")
	assert_eq(_quantities(_inventory), [7, 0, 0, 0, 0] as Array[int], "nothing moved")


func test_r_022_13_tap_origin_cancels() -> void:
	_inventory.add(&"scrap", 7)
	_setup()
	_start_placing(0)
	_press_cell(0)
	assert_eq(_mode(), MODE_BROWSING, "tapping the origin leaves the mode")
	assert_eq(_selected_index(), 0, "keeping the selection")
	assert_eq(_quantities(_inventory), [7, 0, 0, 0, 0] as Array[int], "nothing moved")


func test_r_022_13_place_needs_a_selection() -> void:
	_inventory.add(&"scrap", 7)
	_setup()
	assert_true(_place().disabled, "no selection, no placing")
	_place().pressed.emit()
	assert_eq(_mode(), MODE_BROWSING, "the mode does not start")


# R-022-14 ---------------------------------------------------------------------


func test_r_022_14_other_controls_disabled_while_placing() -> void:
	_setup_robot_with_stacks()
	watch_signals(_robot)
	var items: Array[String] = _describe(_robot.inventory)
	_start_placing(0)
	assert_true(_selector().visible, "the selector is not hidden")
	assert_false(_selector().is_editable(), "but disabled")
	assert_true(_primary().disabled, "the primary button is disabled")
	assert_true(_throw_button().disabled, "so is drop")
	_primary().pressed.emit()
	_throw_button().pressed.emit()
	assert_signal_not_emitted(_robot, "throw_requested", "nothing is dropped")
	assert_eq(_describe(_robot.inventory), items, "nothing is used")


func test_r_022_14_equipment_ignores_taps_while_placing() -> void:
	_setup_robot_with_stacks()
	_start_placing(0)
	_slot_button("Legs").pressed.emit()
	assert_eq(_selected_equipment_slot(), NO_SELECTION, "no equipment selection")
	assert_eq(_selected_index(), 0, "the inventory selection stays")
	assert_eq(_mode(), MODE_PLACING, "and so does the mode")
	assert_false(_slot_button("Legs").button_pressed, "the slot is not marked")
	assert_true(_primary().disabled, "the primary button stays disabled")


# R-022-15 ---------------------------------------------------------------------


func test_r_022_15_back_leaves_place_mode() -> void:
	_inventory.add(&"scrap", 7)
	_setup()
	assert_false(_back(), "without the mode, back closes the screen")
	_start_placing(0)
	assert_true(_back(), "in the mode, back is handled by the screen")
	assert_eq(_mode(), MODE_BROWSING, "and leaves the mode")
	assert_eq(_selected_index(), 0, "keeping the selection")
	assert_false(_back(), "a second back closes the screen")


func test_r_022_15_outside_tap_leaves_place_mode() -> void:
	_inventory.add(&"scrap", 7)
	var manager: UIManager = _open_with_manager({InventoryScreen.CONTEXT_INVENTORY: _inventory})
	if _screen == null:
		return
	_start_placing(0)
	_screen.back_requested.emit()
	assert_true(manager.is_modal_open(), "a tap outside does not close the screen in placing mode")
	assert_eq(_mode(), MODE_BROWSING, "it leaves the mode")
	assert_eq(_selected_index(), 0, "keeping the selection")
	_screen.back_requested.emit()
	assert_false(manager.is_modal_open(), "outside the mode it closes the screen")


func test_r_022_15_close_top_closes_while_placing() -> void:
	_inventory.add(&"scrap", 7)
	var manager: UIManager = _open_with_manager({InventoryScreen.CONTEXT_INVENTORY: _inventory})
	if _screen == null:
		return
	_start_placing(0)
	manager.close_top()
	assert_false(manager.is_modal_open(), "the storage button closes the screen even while placing")


# R-022-16 ---------------------------------------------------------------------


func test_r_022_16_controls_config_assigned() -> void:
	var expected: ControlConfigData = load(CONTROLS_PATH) as ControlConfigData
	var assigned: ControlConfigData = _screen.controls
	assert_not_null(assigned, "the screen has the controls config")
	if assigned != null:
		assert_eq(assigned.move_highlight_s, expected.move_highlight_s, "the highlight duration of BALANCE §11")


func test_r_022_16_place_clears_and_highlights_destination() -> void:
	var duration: float = (load(CONTROLS_PATH) as ControlConfigData).move_highlight_s
	_inventory.add(&"scrap", 7)
	_inventory.add(&"iron", 2)
	_setup()
	_press_cell(0)
	_choose(3)
	_place().pressed.emit()
	_press_cell(3)
	assert_eq(_selected_index(), NO_SELECTION, "a done move clears the selection")
	assert_eq(_highlighted(), [3] as Array[int], "the slot that received it lights up")
	_cells()[3].advance_highlight(duration)
	assert_eq(_highlighted(), [] as Array[int], "for the duration of BALANCE §11")
	_start_placing(1)
	_press_cell(0)
	assert_eq(_inventory.get_slots()[0].item.id, &"iron", "a swap")
	assert_eq(_highlighted(), [0] as Array[int], "only the destination lights up, not the origin")


func test_r_022_16_equip_clears_selection() -> void:
	_setup_robot()
	var slot: int = _give_robot(&"basic_arms", 100)
	_press_cell(slot)
	_primary().pressed.emit()
	assert_not_null(_robot.equipment.get_piece(PieceData.SlotType.ARMS), "equipped")
	assert_eq(_selected_index(), NO_SELECTION, "equipping clears the selection")
	_slot_button("Arms").pressed.emit()
	_primary().pressed.emit()
	assert_null(_robot.equipment.get_piece(PieceData.SlotType.ARMS), "unequipped")
	assert_eq(_selected_equipment_slot(), NO_SELECTION, "unequipping clears the selection")
	assert_false(_slot_button("Arms").button_pressed, "the slot is not marked")


func test_r_022_16_use_keeps_selection_on_rest() -> void:
	_setup_robot()
	var item: ConsumableData = DataRegistry.get_item(&"portable_battery") as ConsumableData
	_robot.inventory.add(&"portable_battery", 3)
	_robot.battery.consume(item.battery_points * 2.0)
	_press_cell(0)
	_primary().pressed.emit()
	assert_eq(_robot.inventory.count(&"portable_battery"), 2, "one unit was used")
	assert_eq(_selected_index(), 0, "the selection stays on the rest")
	assert_eq(_selector_slider(_selector()).max_value, 2.0, "with the new total as maximum")
	assert_eq(_selector().get_value(), 2, "and the value")
	assert_eq(_label("SelectedLabel").text, tr(SELECTED_KEY) % [tr(item.name_key), 2], "and the card")
	assert_false(_primary().disabled, "so another can be used")


func test_r_022_16_drop_keeps_selection_on_rest() -> void:
	_setup_robot()
	# Stands in for the spawner, which takes the thrown quantity out of the inventory.
	_robot.throw_requested.connect(
		func(_thrower: Robot, slot_index: int, quantity: int) -> void:
			var amounts: Array[int] = []
			amounts.resize(_robot.inventory.get_slot_count())
			amounts.fill(0)
			amounts[slot_index] = quantity
			assert_true(_robot.inventory.remove_from_slots(amounts).ok, "the stand-in removes the quantity")
	)
	_robot.inventory.add(&"scrap", 7)
	_press_cell(0)
	_choose(3)
	_throw_button().pressed.emit()
	assert_eq(_robot.inventory.count(&"scrap"), 4, "three were thrown")
	assert_eq(_selected_index(), 0, "the selection stays on the rest")
	assert_eq(_selector_slider(_selector()).max_value, 4.0, "with the new total as maximum")
	assert_eq(_selector().get_value(), 4, "and the value")


# R-022-17 ---------------------------------------------------------------------


func test_r_022_17_place_refusal_in_card() -> void:
	_inventory.add(&"scrap", 4)
	_inventory.add(&"iron", 1)
	_setup()
	assert_false(_notice().visible, "no notice at the start")
	_press_cell(0)
	_choose(2)
	_place().pressed.emit()
	_press_cell(1)
	assert_true(_notice().visible, "the refusal shows in the card")
	assert_eq(_notice().text, String(InventoryRules.ERR_PARTIAL_SWAP), "only whole stacks swap")
	assert_eq(_mode(), MODE_PLACING, "the mode stays to try another slot")
	assert_eq(_selected_index(), 0, "and the selection too")
	assert_eq(_quantities(_inventory), [4, 1, 0, 0, 0] as Array[int], "nothing moved")
	assert_true((_control("ActionCard") as Node).is_ancestor_of(_notice()), "the notice lives in the card")
	_press_cell(3)
	assert_false(_notice().visible, "a move that works hides the notice")


func test_r_022_17_equip_refusal_keeps_selection() -> void:
	_setup_robot()
	for i: int in _robot.inventory.get_slot_count():
		_robot.inventory.add(&"scrap", DataRegistry.get_item(&"scrap").stack_max)
	_slot_button("Legs").pressed.emit()
	_primary().pressed.emit()
	assert_true(_notice().visible, "a notice")
	assert_eq(_notice().text, String(EquipmentComponent.ERR_NO_FREE_SLOT), "with the reason key")
	assert_eq(_selected_equipment_slot(), int(PieceData.SlotType.LEGS), "the selection stays")


func test_r_022_17_use_refusal_not_in_card() -> void:
	_setup_robot()
	_robot.inventory.add(&"portable_battery", 3)
	watch_signals(_robot)
	_press_cell(0)
	_primary().pressed.emit()
	assert_signal_emitted_with_parameters(_robot, "use_refused", [ConsumableRules.ERR_BATTERY_FULL])
	assert_false(_notice().visible, "the refusal is not repeated in the card")
	assert_eq(_robot.inventory.count(&"portable_battery"), 3, "nothing was spent")


func test_r_022_17_new_selection_hides_reason() -> void:
	_setup_robot()
	for i: int in _robot.inventory.get_slot_count():
		_robot.inventory.add(&"scrap", DataRegistry.get_item(&"scrap").stack_max)
	_slot_button("Legs").pressed.emit()
	_primary().pressed.emit()
	assert_true(_notice().visible, "refused")
	_press_cell(0)
	assert_false(_notice().visible, "another selection hides the notice")


# R-022-18 ---------------------------------------------------------------------


func test_r_022_18_place_keeps_piece_uid_and_durability() -> void:
	var piece: ItemStack = CraftingSystem.create_result(DataRegistry.get_item(&"basic_arms"))
	piece.durability = 37
	var offered: Array[ItemStack] = [piece]
	assert_true(_inventory.add_stacks(offered).ok, "test setup: the piece fits")
	var uid: String = piece.uid
	_setup()
	_start_placing(0)
	_press_cell(4)
	assert_null(_inventory.get_slots()[0], "the origin is empty")
	var moved: ItemStack = _inventory.get_slots()[4]
	assert_not_null(moved, "the piece arrived")
	if moved != null:
		assert_eq(moved.uid, uid, "the same uid")
		assert_eq(moved.durability, 37, "and durability")


# R-022-20 ---------------------------------------------------------------------


func test_r_022_20_keys_translated_es_en() -> void:
	for locale: String in SUPPORTED_LOCALES:
		var translations: Array[Translation] = TranslationServer.find_translations(locale, true)
		assert_eq(translations.size(), 1, "translation file loaded for '%s'" % locale)
		if translations.size() != 1:
			continue
		for key: StringName in SCREEN_KEYS:
			assert_ne(translations[0].get_message(key), "", "'%s' has a text for %s" % [locale, key])
		var header: String = translations[0].get_message(HEADER_KEY)
		assert_true(header.contains("%d/%d"), "the header of '%s' has used/total" % locale)


func test_r_022_20_texts_not_left_as_keys() -> void:
	var previous: String = TranslationServer.get_locale()
	for locale: String in SUPPORTED_LOCALES:
		TranslationServer.set_locale(locale)
		var translations: Array[Translation] = TranslationServer.find_translations(locale, true)
		if translations.size() != 1:
			fail_test("translation file missing for '%s'" % locale)
			continue
		_screen = SCREEN_SCENE.instantiate() as InventoryScreen
		add_child_autofree(_screen)
		_grid = _screen.get_node("%Grid") as InventoryGrid
		var inventory: InventoryComponent = InventoryComponent.new()
		add_child_autofree(inventory)
		inventory.set_slot_count(SLOT_COUNT)
		inventory.add(&"scrap", 7)
		_screen.setup({InventoryScreen.CONTEXT_INVENTORY: inventory})
		_press_cell(0)
		var scrap: ItemData = DataRegistry.get_item(&"scrap")
		var header: String = translations[0].get_message(HEADER_KEY) % [1, SLOT_COUNT]
		assert_eq(_label("Header").text, header, "the header in '%s'" % locale)
		var name_text: String = translations[0].get_message(scrap.name_key)
		var selected: String = translations[0].get_message(SELECTED_KEY) % [name_text, 7]
		assert_eq(_label("SelectedLabel").text, selected, "the name and quantity in '%s'" % locale)
		assert_false(_label("Header").text.contains("CONTAINER_"), "the header is no key in '%s'" % locale)
		assert_false(_label("SelectedLabel").text.contains("CONTAINER_"), "the name is no key in '%s'" % locale)
	TranslationServer.set_locale(previous)
	for unique_name: String in ["Hint", "PrimaryButton", "PlaceButton", "ThrowButton", "Notice"]:
		var control: Control = _control(unique_name)
		assert_not_null(control, "%s exists" % unique_name)
		if control != null:
			assert_ne(control.auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED, "%s is translated" % unique_name)


# R-022-21 ---------------------------------------------------------------------


func test_r_022_21_no_platform_checks() -> void:
	for path: String in SCREEN_SCRIPTS:
		var code: String = FileAccess.get_file_as_string(path)
		assert_ne(code, "", "%s is readable" % path)
		for check: String in PLATFORM_CHECKS:
			assert_false(code.contains(check), "%s has no %s" % [path, check])
