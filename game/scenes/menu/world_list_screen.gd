class_name WorldListScreen
extends UIScreen
## The world list of the main menu (spec 020 §3.2): a row per World, newest
## first, with its name and date (R-020-11), "New world" disabled with its text
## at the maximum (R-020-15) and "Back" (plan D26). It only emits requests:
## MainMenu starts, confirms and discards.

signal play_requested(world_id: String)
signal discard_requested(world: WorldSummary)
signal new_world_requested

const SCREEN_ID := &"world_list"
const ROW_SCENE := preload("res://scenes/menu/world_row.tscn")

@onready var _rows: VBoxContainer = %Rows
@onready var _new_button: Button = %NewWorldButton
@onready var _limit_label: Label = %LimitLabel
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_new_button.pressed.connect(new_world_requested.emit)
	_back_button.pressed.connect(close_requested.emit)


func setup(_context: Dictionary) -> void:
	refresh()


## Lists again from SaveManager (after a discard).
func refresh() -> void:
	# Freed at the end of the frame, in the tree: refresh may run inside a row's signal.
	for row: Node in _rows.get_children():
		row.queue_free()
	var offset_minutes: int = GameManager.get_time_service().utc_offset_minutes()
	var worlds: Array[WorldSummary] = SaveManager.list_worlds()
	for world: WorldSummary in worlds:
		var row: WorldRow = ROW_SCENE.instantiate() as WorldRow
		_rows.add_child(row)
		row.show_world(world, WorldListRules.format_saved_at(world.saved_at_unix, offset_minutes))
		row.play_pressed.connect(play_requested.emit)
		row.delete_pressed.connect(discard_requested.emit)
	var can_create: bool = WorldListRules.can_create(worlds.size(), SaveManager.get_max_worlds())
	_new_button.disabled = not can_create
	_limit_label.visible = not can_create


## The rows on screen, newest first; for tests.
func get_rows() -> Array[WorldRow]:
	var rows: Array[WorldRow] = []
	for child: Node in _rows.get_children():
		if not child.is_queued_for_deletion():
			rows.append(child as WorldRow)
	return rows
