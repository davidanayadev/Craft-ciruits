extends GutTest
## DroppedItem (spec 008): it holds stacks with uid, zone, local position and
## drop time (R-008-10), moving stacks in and out never creates or loses items
## (R-008-11), its data is JSON only (R-008-17) and a reset leaves nothing of
## the previous use (R-008-18). Spec 011: its data carries the durability and
## uid of each stack (R-011-10). Spec 015: it is a container, interacting only
## announces opened and never takes (R-015-45), its prompt is PROMPT_OPEN in
## Spanish and English (R-008-12 as adjusted by spec 015), a partial take keeps
## the rest and the drop time (R-015-48) and its data carries the slot count
## (R-015-55).
## Spec 018: it shows the minutes and seconds it has left (R-018-36).

const DROPPED_ITEM_SCENE := preload("res://scenes/entities/dropped_item.tscn")
const PROMPT_OPEN := &"PROMPT_OPEN"
const SUPPORTED_LOCALES: PackedStringArray = ["en", "es"]
const UID := "abc123"
const ZONE := Vector2i(2, -3)
const LOCAL_POSITION := Vector3(1.5, 0.0, -4.25)
const DROPPED_AT := 1700000000
const SLOTS := 6


func _new_item(slot_count: int = SLOTS) -> DroppedItem:
	var item: DroppedItem = DROPPED_ITEM_SCENE.instantiate() as DroppedItem
	add_child_autofree(item)
	item.setup(UID, ZONE, LOCAL_POSITION, DROPPED_AT, slot_count)
	return item


func _interactable(item: DroppedItem) -> InteractableComponent:
	return item.get_node("%Interactable") as InteractableComponent


## A node with an InventoryComponent child, like the robot.
func _new_interactor(slot_count: int) -> Node3D:
	var interactor: Node3D = Node3D.new()
	add_child_autofree(interactor)
	var inventory: InventoryComponent = InventoryComponent.new()
	interactor.add_child(inventory)
	inventory.set_slot_count(slot_count)
	return interactor


func _inventory_of(interactor: Node3D) -> InventoryComponent:
	return InventoryComponent.find_in(interactor)


func _totals(inventory: InventoryComponent) -> Dictionary[StringName, int]:
	var totals: Dictionary[StringName, int] = {}
	for stack: ItemStack in inventory.get_slots():
		if stack != null:
			totals[stack.item.id] = totals.get(stack.item.id, 0) + stack.quantity
	return totals


func _slot_ids(inventory: InventoryComponent) -> Array[StringName]:
	var ids: Array[StringName] = []
	for stack: ItemStack in inventory.get_slots():
		if stack != null:
			ids.append(stack.item.id)
	return ids


func _fill_three(item: DroppedItem) -> void:
	var contents: InventoryComponent = item.get_contents()
	contents.add(&"scrap", 3)
	contents.add(&"iron", 2)
	contents.add(&"cables", 1)


func _assert_json_types(value: Variant, path: String) -> void:
	match typeof(value):
		TYPE_STRING, TYPE_INT, TYPE_FLOAT, TYPE_BOOL:
			pass
		TYPE_ARRAY:
			var array: Array = value
			for i: int in array.size():
				_assert_json_types(array[i], "%s[%d]" % [path, i])
		TYPE_DICTIONARY:
			var dictionary: Dictionary = value
			for key: Variant in dictionary:
				assert_eq(typeof(key), TYPE_STRING, "%s: keys are strings" % path)
				_assert_json_types(dictionary[key], "%s.%s" % [path, key])
		_:
			fail_test("%s: type %d is not JSON" % [path, typeof(value)])


func test_r_008_10_holds_stacks_uid_zone_and_time() -> void:
	var item: DroppedItem = _new_item(4)
	item.get_contents().add(&"scrap", 7)
	assert_eq(item.uid, UID, "uid")
	assert_eq(item.zone_id, ZONE, "zone")
	assert_eq(item.local_position, LOCAL_POSITION, "position local to the zone")
	assert_eq(item.dropped_at_unix, DROPPED_AT, "drop time")
	assert_eq(item.get_contents().get_slot_count(), 4, "slot count from setup")
	var expected: Dictionary[StringName, int] = {&"scrap": 7}
	assert_eq(_totals(item.get_contents()), expected, "the stacks it holds")


func test_r_008_11_drop_and_pick_up_keep_totals() -> void:
	var scrap_max: int = DataRegistry.get_item(&"scrap").stack_max
	var source: InventoryComponent = InventoryComponent.new()
	add_child_autofree(source)
	source.set_slot_count(5)
	# Scrap makes a full stack and a partial one; cables a second partial stack.
	source.add(&"scrap", scrap_max + 5)
	source.add(&"iron", 3)
	source.add(&"cables", 7)
	var before: Dictionary[StringName, int] = _totals(source)
	var item: DroppedItem = _new_item(source.get_slot_count())
	var every_slot: Array[int] = []
	every_slot.assign(range(source.get_slot_count()))
	assert_true(item.get_contents().take_from(source, every_slot).ok, "everything fits the item")
	assert_true(source.is_empty(), "the source gave everything")
	assert_eq(_totals(item.get_contents()), before, "the item holds exactly what was dropped")
	var picker: Node3D = _new_interactor(5)
	var picker_slots: Array[int] = []
	picker_slots.assign(range(item.get_contents().get_slot_count()))
	assert_true(_inventory_of(picker).take_from(item.get_contents(), picker_slots).ok, "the picker takes it")
	assert_eq(_totals(_inventory_of(picker)), before, "the picker gets exactly the same")
	assert_true(item.get_contents().is_empty(), "nothing left on the ground")


func test_r_008_12_prompt_is_open() -> void:
	var item: DroppedItem = _new_item()
	var interactable: InteractableComponent = _interactable(item)
	assert_not_null(interactable, "it has an interactable")
	assert_eq(interactable.prompt_key, PROMPT_OPEN, "the prompt is PROMPT_OPEN")
	assert_true(interactable.enabled, "enabled after setup")


func test_r_008_12_prompt_translated_es_en() -> void:
	for locale: String in SUPPORTED_LOCALES:
		var translations: Array[Translation] = TranslationServer.find_translations(locale, true)
		assert_eq(translations.size(), 1, "translation file loaded for '%s'" % locale)
		if translations.size() == 1:
			var text: String = translations[0].get_message(PROMPT_OPEN)
			assert_ne(text, "", "'%s' has a text for %s" % [locale, PROMPT_OPEN])


func test_r_015_45_interact_opens_never_takes() -> void:
	var item: DroppedItem = _new_item()
	_fill_three(item)
	var opener: Node3D = _new_interactor(5)
	watch_signals(item)
	_interactable(item).interact(opener)
	assert_signal_emit_count(item, "opened", 1, "opened once per interaction")
	var parameters: Array = get_signal_parameters(item, "opened")
	var emitter: DroppedItem = parameters[0]
	var who: Node3D = parameters[1]
	assert_same(emitter, item, "it passes itself")
	assert_same(who, opener, "and the opener")
	var expected: Dictionary[StringName, int] = {&"scrap": 3, &"iron": 2, &"cables": 1}
	assert_eq(_totals(item.get_contents()), expected, "the contents are unchanged")
	assert_true(_inventory_of(opener).is_empty(), "the opener got nothing")
	assert_true(_interactable(item).enabled, "still interactable")
	_interactable(item).interact(opener)
	assert_signal_emit_count(item, "opened", 2, "every interaction announces it")


func test_r_015_45_empty_item_still_opens() -> void:
	var item: DroppedItem = _new_item()
	watch_signals(item)
	_interactable(item).interact(_new_interactor(5))
	assert_signal_emit_count(item, "opened", 1, "an empty item is opened too")
	assert_true(_interactable(item).enabled, "and stays interactable")


func test_r_015_45_opener_without_inventory_still_opens() -> void:
	var item: DroppedItem = _new_item()
	_fill_three(item)
	watch_signals(item)
	var bare: Node3D = Node3D.new()
	add_child_autofree(bare)
	_interactable(item).interact(bare)
	assert_signal_emit_count(item, "opened", 1, "it only announces")
	var expected: Dictionary[StringName, int] = {&"scrap": 3, &"iron": 2, &"cables": 1}
	assert_eq(_totals(item.get_contents()), expected, "nothing changes")


func test_r_015_48_partial_take_keeps_rest_and_time() -> void:
	var item: DroppedItem = _new_item()
	item.get_contents().add(&"scrap", 3)
	item.get_contents().add(&"iron", 2)
	var picker: Node3D = _new_interactor(1)
	var inventory: InventoryComponent = _inventory_of(picker)
	watch_signals(inventory)
	var every_slot: Array[int] = []
	every_slot.assign(range(item.get_contents().get_slot_count()))
	inventory.take_from(item.get_contents(), every_slot)
	var taken: Dictionary[StringName, int] = {&"scrap": 3}
	assert_eq(_totals(inventory), taken, "what fits enters")
	var rest: Dictionary[StringName, int] = {&"iron": 2}
	assert_eq(_totals(item.get_contents()), rest, "the rest stays")
	assert_eq(item.dropped_at_unix, DROPPED_AT, "the drop time does not change")
	assert_true(_interactable(item).enabled, "still interactable")
	assert_signal_emitted(inventory, "overflowed", "the player's inventory reports it")


func test_r_015_55_to_data_has_slot_count() -> void:
	var item: DroppedItem = _new_item(4)
	item.get_contents().add(&"scrap", 3)
	var data: Dictionary = item.to_data()
	var slot_count: int = data["slot_count"]
	assert_eq(slot_count, 4, "empty slots are counted")
	var stacks: Array = data["stacks"]
	assert_eq(stacks.size(), 1, "one stack")
	var parsed: Variant = JSON.parse_string(JSON.stringify(data))
	var parsed_data: Dictionary = parsed
	var parsed_count: float = parsed_data["slot_count"]
	assert_eq(int(parsed_count), 4, "it survives JSON")


func test_r_008_17_data_is_json_only() -> void:
	var item: DroppedItem = _new_item()
	_fill_three(item)
	var data: Dictionary = item.to_data()
	var keys: Array = data.keys()
	keys.sort()
	var expected_keys: Array = ["dropped_at", "position", "slot_count", "stacks", "uid", "zone_id"]
	assert_eq(keys, expected_keys, "the keys of the spec")
	var uid: String = data["uid"]
	assert_eq(uid, UID, "uid")
	var zone: Array = data["zone_id"]
	assert_eq(zone.size(), 2, "zone_id is [x, y]")
	var position: Array = data["position"]
	assert_eq(position.size(), 3, "position is [x, y, z]")
	var stacks: Array = data["stacks"]
	assert_eq(stacks.size(), 3, "one entry per stack")
	for entry: Dictionary in stacks:
		var item_id: Variant = entry["item_id"]
		assert_eq(typeof(item_id), TYPE_STRING, "item_id is a String")
		assert_true(entry.has("quantity"), "stacks carry a quantity")
	_assert_json_types(data, "data")
	var text: String = JSON.stringify(data)
	var parsed: Variant = JSON.parse_string(text)
	assert_true(parsed != null, "the text parses")
	# JSON reads every number back as a float, so the round trip is compared
	# value by value and not as text.
	var parsed_data: Dictionary = parsed
	var parsed_uid: String = parsed_data["uid"]
	var parsed_time: float = parsed_data["dropped_at"]
	var original_time: int = data["dropped_at"]
	assert_eq(parsed_uid, uid, "the round trip keeps the uid")
	assert_eq(int(parsed_time), original_time, "and the drop time")
	var parsed_stacks: Array = parsed_data["stacks"]
	assert_eq(parsed_stacks.size(), stacks.size(), "and every stack")
	var first: Dictionary = parsed_stacks[0]
	var first_id: String = first["item_id"]
	var first_quantity: float = first["quantity"]
	var original_first: Dictionary = stacks[0]
	var original_quantity: int = original_first["quantity"]
	assert_eq(first_id, "scrap", "first stack in slot order")
	assert_eq(int(first_quantity), original_quantity, "with its quantity")


func test_r_008_18_reset_leaves_nothing() -> void:
	var item: DroppedItem = _new_item()
	_fill_three(item)
	item.reset()
	assert_true(item.get_contents().is_empty(), "no stacks")
	assert_eq(item.get_contents().get_slot_count(), 0, "no slots")
	assert_eq(item.uid, "", "no uid")
	assert_eq(item.zone_id, Vector2i.ZERO, "zone cleared")
	assert_eq(item.local_position, Vector3.ZERO, "position cleared")
	assert_eq(item.dropped_at_unix, 0, "time cleared")
	assert_false(_interactable(item).enabled, "not interactable")
	item.setup("other", Vector2i(1, 1), Vector3.ONE, 5, 2)
	assert_eq(item.get_contents().get_slot_count(), 2, "a new use with another slot count")
	assert_true(item.get_contents().is_empty(), "starts empty")
	assert_true(_interactable(item).enabled, "interactable again")


# --- Pieces (spec 011) --------------------------------------------------------

func test_r_011_10_to_data_has_durability_and_uid() -> void:
	var item: DroppedItem = _new_item()
	var piece: ItemStack = CraftingSystem.create_result(DataRegistry.get_item(&"basic_arms"))
	piece.durability = 40
	var offered: Array[ItemStack] = [ItemStack.new(DataRegistry.get_item(&"scrap"), 3), piece]
	assert_true(item.get_contents().add_stacks(offered).ok, "both stacks enter")
	var data: Dictionary = item.to_data()
	var stacks: Array = data["stacks"]
	assert_eq(stacks.size(), 2, "one entry per stack")
	if stacks.size() != 2:
		return
	var material: Dictionary = stacks[0]
	var material_durability: int = material["durability"]
	var material_uid: String = material["uid"]
	assert_eq(material_durability, -1, "a material has no durability")
	assert_eq(material_uid, "", "a material has no uid")
	var saved_piece: Dictionary = stacks[1]
	var piece_durability: int = saved_piece["durability"]
	var piece_uid: String = saved_piece["uid"]
	assert_eq(piece_durability, 40, "the piece's durability")
	assert_eq(piece_uid, piece.uid, "the piece's uid")
	_assert_json_types(data, "data")



func test_r_017_38_mark_in_data() -> void:
	var item: DroppedItem = _new_item()
	var loot: ItemStack = ItemStack.new(DataRegistry.get_item(&"scrap"), 3)
	loot.unclaimed_loot = true
	var offered: Array[ItemStack] = [loot, ItemStack.new(DataRegistry.get_item(&"iron"), 1)]
	assert_true(item.get_contents().add_stacks(offered).ok, "both stacks enter")
	var stacks: Array = item.to_data()["stacks"]
	var marked: Dictionary = stacks[0]
	var plain: Dictionary = stacks[1]
	var saved_mark: bool = marked.get("unclaimed_loot", false)
	assert_true(saved_mark, "the looted stack is saved as such")
	assert_false(plain.has("unclaimed_loot"), "a plain stack has no field")


func _time_left_label(item: DroppedItem) -> Label3D:
	return item.get_node("%TimeLeft") as Label3D


func test_r_018_36_shows_time_left() -> void:
	var item: DroppedItem = _new_item()
	var label: Label3D = _time_left_label(item)
	item.show_time_left(299)
	assert_eq(label.text, tr(DroppedItem.TIME_LEFT_KEY) % [4, 59], "minutes and seconds")
	item.show_time_left(-3)
	assert_eq(label.text, tr(DroppedItem.TIME_LEFT_KEY) % [0, 0], "never negative")
	assert_eq(label.billboard, BaseMaterial3D.BILLBOARD_ENABLED, "it faces the camera")
	assert_eq(label.auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED, "the text comes formatted")
	item.reset()
	assert_eq(label.text, "", "a pooled item shows nothing")
