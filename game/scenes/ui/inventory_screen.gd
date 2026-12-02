class_name InventoryScreen
extends UIScreen
## The player's inventory (R-005-24, R-005-25). Spec 022 gives it the layout of
## the container screen (spec 013): a header with the occupancy over the grid
## (R-022-01), the EquipmentPanel of spec 015 beside it (R-022-02) and a fixed
## action card below (R-022-03 to R-022-05). One selection at a time, an
## inventory slot or an equipment slot (R-022-08), and a tap only selects
## (R-022-06). The primary button names the action that applies: "Use",
## "Equip" or "Unequip" (R-022-10); "Place…" enters a placing mode where a tap
## on a slot moves the chosen quantity inside the same inventory (R-022-13);
## "Drop" asks the robot to drop it (R-022-12). Back leaves the placing mode
## first (R-022-15). The screen only asks the robot and the InventoryComponent:
## it never changes the inventory or the equipment itself (R-022-11, R-022-18).
## _refresh_card() is the only method that paints the card (plan 022 §1).

const SCREEN_ID := &"inventory"
## InventoryComponent of the player.
const CONTEXT_INVENTORY := &"inventory"
## Robot that uses, equips, unequips and drops; optional (plan 022 D5).
const CONTEXT_THROWER := &"thrower"
const NO_SELECTION := -1

const _HEADER_KEY := &"CONTAINER_HEADER_INVENTORY"
const _HINT_SELECT_KEY := &"CONTAINER_HINT_SELECT"
const _HINT_PLACE_KEY := &"CONTAINER_HINT_PLACE"
const _SELECTED_KEY := &"CONTAINER_SELECTED"
const _DURABILITY_KEY := &"BENCH_DURABILITY"
const _PLACE_KEY := &"CONTAINER_PLACE"
const _CANCEL_KEY := &"CONTAINER_CANCEL"

## BROWSING: a tap selects. PLACING: a tap on a slot moves the selection there.
enum Mode { BROWSING, PLACING }
enum _Primary { USE, EQUIP, UNEQUIP }

## Texts of the primary button, indexed by _Primary (plan 022 D4).
const _PRIMARY_KEYS: Array[StringName] = [&"INVENTORY_USE", &"EQUIPMENT_EQUIP", &"EQUIPMENT_UNEQUIP"]

## Source of move_highlight_s, the destination highlight (BALANCE §11).
@export var controls: ControlConfigData

var _inventory: InventoryComponent = null
var _thrower: Robot = null
var _mode: Mode = Mode.BROWSING
var _selected_index: int = NO_SELECTION
## The selected equipment slot, or NO_SELECTION.
var _selected_slot: int = NO_SELECTION

@onready var _header: Label = %Header
@onready var _grid: InventoryGrid = %Grid
@onready var _equipment_panel: EquipmentPanel = %EquipmentPanel
@onready var _selected_icon: TextureRect = %SelectedIcon
@onready var _selected_label: Label = %SelectedLabel
@onready var _selected_durability: Label = %SelectedDurability
@onready var _quantity_selector: QuantitySelector = %QuantitySelector
@onready var _hint: Label = %Hint
@onready var _primary_button: Button = %PrimaryButton
@onready var _place_button: Button = %PlaceButton
@onready var _throw_button: Button = %ThrowButton
@onready var _notice: Label = %Notice


func _ready() -> void:
	if controls == null:
		push_error("InventoryScreen: controls must be assigned; moves will not be highlighted.")
	_grid.slot_pressed.connect(_on_grid_slot_pressed)
	_equipment_panel.slot_pressed.connect(_select_equipment_slot)
	_primary_button.pressed.connect(_on_primary_pressed)
	_place_button.pressed.connect(_on_place_pressed)
	_throw_button.pressed.connect(_on_throw_pressed)


## Missing or wrong type → push_error, nothing shown.
func setup(context: Dictionary) -> void:
	var inventory: InventoryComponent = context.get(CONTEXT_INVENTORY) as InventoryComponent
	if inventory == null:
		push_error("InventoryScreen: the context has no '%s' InventoryComponent." % CONTEXT_INVENTORY)
		return
	_inventory = inventory
	_thrower = context.get(CONTEXT_THROWER) as Robot
	_grid.bind(inventory)
	# Empty slots clear the selection or receive a placing move (plan 022 D9).
	_grid.set_empty_cells_pressable(true)
	# After the grid's own connection, so the cells are already repainted.
	inventory.inventory_changed.connect(_on_inventory_changed)
	_equipment_panel.visible = _thrower != null
	if _thrower != null:
		_equipment_panel.bind(_thrower.equipment, _thrower.stats)
		_thrower.equipment.equipment_changed.connect(_on_equipment_changed)
		_thrower.equipment.durability_changed.connect(_on_durability_changed)
	_select(NO_SELECTION)
	_refresh_header()


func on_closed() -> void:
	if _thrower == null:
		return
	_equipment_panel.unbind()
	var equipment: EquipmentComponent = _thrower.equipment
	if equipment.equipment_changed.is_connected(_on_equipment_changed):
		equipment.equipment_changed.disconnect(_on_equipment_changed)
	if equipment.durability_changed.is_connected(_on_durability_changed):
		equipment.durability_changed.disconnect(_on_durability_changed)


## In PLACING: leaves the mode, keeps the selection, returns true. Otherwise
## false, so UIManager closes the screen (R-022-15).
func handle_back() -> bool:
	if _mode != Mode.PLACING:
		return false
	_set_mode(Mode.BROWSING)
	return true


func get_mode() -> Mode:
	return _mode


## The selected inventory slot, or NO_SELECTION.
func get_selected_index() -> int:
	return _selected_index


## The selected equipment slot, or NO_SELECTION.
func get_selected_equipment_slot() -> int:
	return _selected_slot


## Selects an inventory slot and clears the equipment one (R-022-08).
func _select(index: int) -> void:
	_set_selection(index, NO_SELECTION)


## An occupied slot selects its piece; the selected one or an empty one clears
## the selection (plan 022 D3). Ignored while placing (R-022-14, D6).
func _select_equipment_slot(slot: int) -> void:
	if _mode == Mode.PLACING or _thrower == null:
		return
	var piece: ItemStack = _thrower.equipment.get_piece(slot as PieceData.SlotType)
	if piece == null or slot == _selected_slot:
		_select(NO_SELECTION)
		return
	_set_selection(NO_SELECTION, slot)


## A new selection, or none, hides the notice of an earlier refusal and ends
## the placing mode. The selector starts at the whole stack (R-022-06).
func _set_selection(index: int, slot: int) -> void:
	_notice.visible = false
	_selected_index = index
	_selected_slot = slot
	_mode = Mode.BROWSING
	_quantity_selector.set_maximum(maxi(_selected_quantity(), QuantitySelector.MINIMUM))
	_refresh_card()


## Entering or leaving the mode hides a refusal that no longer applies.
func _set_mode(mode: Mode) -> void:
	_mode = mode
	_notice.visible = false
	_refresh_card()


## BROWSING: a stack selects, the selected one or an empty one clears, another
## switches (R-022-06). PLACING: the origin cancels, any other slot receives the
## move (R-022-13).
func _on_grid_slot_pressed(index: int) -> void:
	var is_origin: bool = index == _selected_index
	if _mode == Mode.PLACING:
		if is_origin:
			_set_mode(Mode.BROWSING)
		else:
			_place_at(index)
		return
	var empty: bool = _inventory.get_slots()[index] == null
	_select(NO_SELECTION if is_origin or empty else index)


## Inside one inventory the only slot that receives is the destination, also
## in a swap (plan 022 D2). A refusal keeps the selection and the mode (R-022-17).
func _place_at(index: int) -> void:
	var result: ActionResult = _inventory.move_to_slot(
		_selected_index, _inventory, index, _quantity_selector.get_value()
	)
	if not result.ok:
		_show_refusal(result)
		return
	_select(NO_SELECTION)
	_flash([index])


func _on_place_pressed() -> void:
	if _selected_index == NO_SELECTION:
		return
	_set_mode(Mode.BROWSING if _mode == Mode.PLACING else Mode.PLACING)


## The robot uses, equips or unequips; the screen never changes either side
## itself (R-022-11). A refused use is shown by use_refused only (R-022-17).
func _on_primary_pressed() -> void:
	if _thrower == null or _primary_button.disabled:
		return
	match _primary_action():
		_Primary.USE:
			_thrower.request_use_consumable(_selected_index)
		_Primary.EQUIP:
			_report_equipment(_thrower.equip(_selected_index))
		_Primary.UNEQUIP:
			_report_equipment(_thrower.unequip(_selected_slot as PieceData.SlotType))


## A done equip or unequip clears the selection; a refusal shows why (R-022-16, R-022-17).
func _report_equipment(result: ActionResult) -> void:
	if not result.ok:
		_show_refusal(result)
		return
	_select(NO_SELECTION)


func _on_throw_pressed() -> void:
	if _thrower == null or _throw_button.disabled:
		return
	_thrower.request_throw(_selected_index, _quantity_selector.get_value())


func _show_refusal(result: ActionResult) -> void:
	_notice.text = String(result.error_key)
	_notice.visible = true


func _flash(indices: Array[int]) -> void:
	if controls == null:
		return
	_grid.flash_slots(indices, controls.move_highlight_s)


## A selected stack that is gone clears the selection and the placing mode;
## one that only changed keeps it, with the selector at its new size (R-022-09).
func _on_inventory_changed() -> void:
	_refresh_header()
	if _selected_index == NO_SELECTION:
		_refresh_card()
		return
	if _selected_quantity() == 0:
		_select(NO_SELECTION)
	else:
		_quantity_selector.set_maximum(_selected_quantity())
		_refresh_card()


## A selected slot that emptied (unequipped, broken, death) loses the selection.
func _on_equipment_changed() -> void:
	if _selected_slot != NO_SELECTION and _selected_piece() == null:
		_select(NO_SELECTION)
	else:
		_refresh_card()


## The robot can be hit while the screen is open (plan 022 D11).
func _on_durability_changed(_slot: PieceData.SlotType, _durability: int) -> void:
	_refresh_card()


func _refresh_header() -> void:
	var used: int = InventoryRules.count_used_slots(_inventory.get_slots())
	_header.text = tr(_HEADER_KEY) % [used, _inventory.get_slot_count()]


## Paints the whole card and the marks of the grid and the equipment panel from
## the mode and the selection. Nothing is hidden or shown (R-022-03).
func _refresh_card() -> void:
	var placing: bool = _mode == Mode.PLACING
	_grid.set_selected_index(_selected_index)
	_grid.set_targets_marked(placing)
	_equipment_panel.set_selected_slot(_selected_slot)
	_refresh_selection_row(_shown_stack())
	_refresh_action_row(placing)


func _refresh_selection_row(shown: ItemStack) -> void:
	_selected_icon.texture = shown.item.icon if shown != null else null
	_selected_label.text = (
		tr(_SELECTED_KEY) % [tr(shown.item.name_key), shown.quantity] if shown != null else ""
	)
	var piece: PieceData = shown.item as PieceData if shown != null else null
	_selected_durability.text = (
		tr(_DURABILITY_KEY) % [shown.durability, piece.durability_max] if piece != null else ""
	)


func _refresh_action_row(placing: bool) -> void:
	var has_stack: bool = _selected_stack() != null
	_hint.text = String(_hint_key(_shown_stack() != null, placing))
	_quantity_selector.set_editable(has_stack and not placing)
	var primary: _Primary = _primary_action()
	_primary_button.text = String(_PRIMARY_KEYS[primary])
	_primary_button.disabled = placing or not _primary_enabled(primary)
	_place_button.text = String(_CANCEL_KEY if placing else _PLACE_KEY)
	_place_button.disabled = not has_stack
	_throw_button.disabled = placing or not has_stack or _thrower == null


func _hint_key(has_selection: bool, placing: bool) -> StringName:
	if placing:
		return _HINT_PLACE_KEY
	return &"" if has_selection else _HINT_SELECT_KEY


## Presentation, not a game rule (plan 022 D4): an equipment slot unequips, a
## piece equips, anything else shows "Use".
func _primary_action() -> _Primary:
	if _selected_slot != NO_SELECTION:
		return _Primary.UNEQUIP
	var stack: ItemStack = _selected_stack()
	if stack != null and stack.item is PieceData:
		return _Primary.EQUIP
	return _Primary.USE


## Only with the robot; "Use" only for a consumable (R-022-10, plan 022 D5).
func _primary_enabled(primary: _Primary) -> bool:
	if _thrower == null:
		return false
	match primary:
		_Primary.UNEQUIP:
			return _selected_piece() != null
		_Primary.EQUIP:
			return true
	var stack: ItemStack = _selected_stack()
	return stack != null and stack.item is ConsumableData


## The selected inventory stack or the selected equipped piece; null when none.
func _shown_stack() -> ItemStack:
	return _selected_piece() if _selected_slot != NO_SELECTION else _selected_stack()


## The stack of the selected inventory slot; null when none, empty or gone.
func _selected_stack() -> ItemStack:
	if _inventory == null or _selected_index == NO_SELECTION:
		return null
	var slots: Array[ItemStack] = _inventory.get_slots()
	if _selected_index < 0 or _selected_index >= slots.size():
		return null
	return slots[_selected_index]


## The piece in the selected equipment slot; null when none.
func _selected_piece() -> ItemStack:
	if _thrower == null or _selected_slot == NO_SELECTION:
		return null
	return _thrower.equipment.get_piece(_selected_slot as PieceData.SlotType)


## 0 when the selected slot is empty or gone.
func _selected_quantity() -> int:
	var stack: ItemStack = _selected_stack()
	return 0 if stack == null else stack.quantity
