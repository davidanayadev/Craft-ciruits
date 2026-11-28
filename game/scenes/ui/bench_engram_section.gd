class_name BenchEngramSection
extends VBoxContainer
## Memories tab of the bench screen (spec 017, plan D21): one button per Core
## slot with its state, an "Uninstall" button for the chosen slot, and one row
## per memory in level order. A learned memory shows its effect lines and the
## slot it is installed in; its button installs it into the chosen slot (or
## replaces what that slot holds), disabled with the reason of
## EngramRules.check_install. A memory not learned yet shows the level that
## teaches it (R-017-14). It only asks the bench (R-017-13); the screen calls
## refresh() on the player's engrams_changed, equipment_changed and
## level_changed, never _process.

const SLOT_KEY := &"ENGRAM_SLOT"
const SLOT_FREE_KEY := &"ENGRAM_SLOT_FREE"
const SLOT_CLOSED_KEY := &"ENGRAM_SLOT_CLOSED"
const SLOT_NO_CORE_KEY := &"ENGRAM_SLOT_NO_CORE"
const SLOT_INACTIVE_KEY := &"ENGRAM_SLOT_INACTIVE"
const INSTALL_KEY := &"ENGRAM_INSTALL"
const REPLACE_KEY := &"ENGRAM_REPLACE"
const INSTALLED_IN_KEY := &"ENGRAM_INSTALLED_IN"
const LOCKED_KEY := &"ENGRAM_LOCKED"
const EFFECT_MULTIPLY_KEY := &"ENGRAM_EFFECT_MULTIPLY"
const EFFECT_ADD_KEY := &"ENGRAM_EFFECT_ADD"
## STAT_NAME_<STAT ID IN CAPITALS>, one per StatIds constant (plan 017 D22).
const STAT_NAME_KEY_FORMAT := "STAT_NAME_%s"
## Slot buttons are named SLOT_NAME_PREFIX + index.
const SLOT_NAME_PREFIX := "Slot"
const SLOT_FONT_SIZE := 32
## Minimum only: the width comes from the bar, the height grows with a wrapped state.
const SLOT_BUTTON_SIZE := Vector2(0, 120)
const NO_SLOT := -1

var _player: Robot = null
var _bench: RepairBench = null
var _selected_slot: int = NO_SLOT

@onready var _slots: HBoxContainer = %EngramSlots
@onready var _uninstall: Button = %EngramUninstall
@onready var _list: VBoxContainer = %EngramList


func _ready() -> void:
	_uninstall.pressed.connect(_on_uninstall_pressed)


func setup(player: Robot, bench: RepairBench) -> void:
	_player = player
	_bench = bench
	_selected_slot = NO_SLOT
	refresh()


## Rebuilds the slot buttons and the rows from the player's current state.
func refresh() -> void:
	if _player == null:
		return
	_selected_slot = _valid_selection(_selected_slot)
	_rebuild_slots()
	_uninstall.disabled = _selected_engram() == null
	_rebuild_rows()


## Chooses the slot the install buttons act on; one that does not exist is ignored.
func select_slot(slot: int) -> void:
	if slot < 0 or slot >= _player.engrams.get_slot_count():
		push_error("BenchEngramSection: slot %d does not exist." % slot)
		return
	_selected_slot = slot
	refresh()


func get_selected_slot() -> int:
	return _selected_slot


## One translated line per modifier, joined by ", " (plan 017 D22).
func effect_text(engram: EngramData) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for modifier: StatModifier in engram.modifiers:
		lines.append(_effect_line(modifier))
	return ", ".join(lines)


## Text of slot's state (R-017-14): its memory (and why it does not count, if
## it does not), free, closed until a level, or inactive for lack of a Core.
func slot_state_text(slot: int) -> String:
	var engram: EngramData = _player.engrams.get_installed()[slot]
	var active: bool = slot < _player.get_active_engram_slots()
	if engram != null:
		return tr(engram.name_key) if active else "%s · %s" % [tr(engram.name_key), _inactive_reason()]
	if active:
		return tr(SLOT_FREE_KEY)
	if slot >= _open_slots():
		return tr(SLOT_CLOSED_KEY) % _player.chassis_levels.get_core_slot_level(slot)
	return _inactive_reason()


## The current selection when it still exists; else slot 0, the first active
## one when any is (active slots are 0..n-1, plan 017 D8).
func _valid_selection(slot: int) -> int:
	var count: int = _player.engrams.get_slot_count()
	if slot >= 0 and slot < count:
		return slot
	if count == 0:
		return NO_SLOT
	return 0


func _rebuild_slots() -> void:
	_free_children(_slots)
	for slot: int in _player.engrams.get_slot_count():
		var button: Button = Button.new()
		button.name = "%s%d" % [SLOT_NAME_PREFIX, slot]
		button.text = "%s\n%s" % [tr(SLOT_KEY) % (slot + 1), slot_state_text(slot)]
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.toggle_mode = true
		button.button_pressed = slot == _selected_slot
		button.focus_mode = Control.FOCUS_NONE
		# The slots share the bar's width and wrap a long state instead of widening the screen.
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = SLOT_BUTTON_SIZE
		button.add_theme_font_size_override(&"font_size", SLOT_FONT_SIZE)
		button.pressed.connect(select_slot.bind(slot))
		_slots.add_child(button)


func _rebuild_rows() -> void:
	_free_children(_list)
	var learned: Array[EngramData] = _player.engrams.get_learned()
	var levels: ChassisLevelData = _player.chassis_levels
	for level: int in range(ChassisLevelData.FIRST_LEVEL, levels.get_level_count() + 1):
		var engram: EngramData = levels.get_engram(level)
		if engram != null:
			_add_row(engram, level, _is_learned(learned, engram))


func _add_row(engram: EngramData, level: int, learned: bool) -> void:
	var entry: BenchEntry = BenchEntry.new()
	entry.name = String(engram.id)
	entry.stacked = true
	var no_cost: Dictionary[StringName, int] = {}
	var button_key: StringName = REPLACE_KEY if _selected_engram() != null else INSTALL_KEY
	entry.setup(null, engram.name_key, _row_detail(engram, level, learned), no_cost, button_key)
	entry.set_blocked(_check(engram).error_key)
	entry.pressed.connect(_on_install_pressed.bind(engram.id))
	_list.add_child(entry)


func _row_detail(engram: EngramData, level: int, learned: bool) -> String:
	if not learned:
		return tr(LOCKED_KEY) % level
	var detail: String = effect_text(engram)
	var slot: int = _player.engrams.get_installed().find(engram)
	if slot != -1:
		detail = "%s · %s" % [detail, tr(INSTALLED_IN_KEY) % (slot + 1)]
	return detail


## The rule for engram and the chosen slot; with no slot at all, the slot is not active.
func _check(engram: EngramData) -> ActionResult:
	if _selected_slot == NO_SLOT:
		return ActionResult.failure(EngramRules.ERR_ENGRAM_SLOT_NOT_ACTIVE)
	return EngramRules.check_install(
		_player.engrams.get_learned(), _player.engrams.get_installed(), _selected_slot, engram,
		_player.get_active_engram_slots()
	)


func _effect_line(modifier: StatModifier) -> String:
	var stat_name: String = tr(STAT_NAME_KEY_FORMAT % String(modifier.stat).to_upper())
	if modifier.op == StatModifier.Op.MULTIPLY:
		return tr(EFFECT_MULTIPLY_KEY) % [stat_name, _signed(roundi((modifier.value - 1.0) * 100.0))]
	return tr(EFFECT_ADD_KEY) % [stat_name, _signed(modifier.value)]


## "+15", "-1", "+0.5": whole numbers without decimals (plan 017 §7).
static func _signed(value: float) -> String:
	var text: String = str(roundi(value)) if is_equal_approx(value, roundf(value)) else String.num(value)
	return "+" + text if value > 0.0 else text


func _inactive_reason() -> String:
	var core: ItemStack = _player.equipment.get_piece(PieceData.SlotType.CORE)
	return tr(SLOT_NO_CORE_KEY) if core == null else tr(SLOT_INACTIVE_KEY)


func _open_slots() -> int:
	return _player.chassis_levels.get_open_core_slots(_player.experience.get_level())


func _selected_engram() -> EngramData:
	if _selected_slot == NO_SLOT:
		return null
	return _player.engrams.get_installed()[_selected_slot]


static func _is_learned(learned: Array[EngramData], engram: EngramData) -> bool:
	for each: EngramData in learned:
		if each.id == engram.id:
			return true
	return false


## Freed later: the refresh may come from the pressed signal of one of them.
static func _free_children(parent: Node) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


func _on_install_pressed(engram_id: StringName) -> void:
	if _selected_slot == NO_SLOT:
		return
	if _check(_player.engrams.catalog.get_engram(engram_id)).ok:
		_bench.install_engram(_player, _selected_slot, engram_id)


func _on_uninstall_pressed() -> void:
	if _selected_engram() != null:
		_bench.uninstall_engram(_player, _selected_slot)
