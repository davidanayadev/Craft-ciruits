class_name GameMenuScreen
extends UIScreen
## The game menu (spec 018), opened by the HUD button "•••" through UIManager,
## which blocks the robot without pausing (R-018-23). It lists the notices of
## the session, newest first, with their translated text (R-018-24); opening it
## reads them all, and one that arrives while it is open arrives read
## (R-018-25). Spec 020: "Continue", "Save", "Options" and "Exit to menu"
## above the list, over a dark overlay that covers the 3D world (R-020-22);
## the buttons only emit, GameMenuFlow decides.

signal continue_pressed
signal save_pressed
signal options_pressed
signal exit_to_menu_pressed

const SCREEN_ID := &"game_menu"
## The HUD's NoticeLog.
const CONTEXT_NOTICES := &"notices"

## Font size of a notice row; presentation.
@export var row_font_size: int = 30

var _notices: NoticeLog = null

@onready var _list: VBoxContainer = %NoticeList
@onready var _empty_label: Label = %EmptyLabel


func _ready() -> void:
	(%ContinueButton as Button).pressed.connect(continue_pressed.emit)
	(%SaveButton as Button).pressed.connect(save_pressed.emit)
	(%OptionsButton as Button).pressed.connect(options_pressed.emit)
	(%ExitButton as Button).pressed.connect(exit_to_menu_pressed.emit)


func setup(context: Dictionary) -> void:
	_notices = context.get(CONTEXT_NOTICES) as NoticeLog
	if _notices == null:
		push_error("GameMenuScreen '%s': opened without a NoticeLog." % name)
		return
	_notices.set_reading(true)
	_notices.mark_all_read()
	_notices.changed.connect(_refresh)
	_refresh()


func on_closed() -> void:
	if _notices == null:
		return
	_notices.set_reading(false)
	_notices.changed.disconnect(_refresh)
	_notices = null


## Texts of the rows, newest first; for tests.
func get_lines() -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for child: Node in _list.get_children():
		if not child.is_queued_for_deletion():
			lines.append((child as Label).text)
	return lines


func _refresh() -> void:
	for child: Node in _list.get_children():
		child.queue_free()
	var entries: Array[NoticeEntry] = _notices.get_entries()
	_empty_label.visible = entries.is_empty()
	for entry: NoticeEntry in entries:
		_list.add_child(_row(entry))


## The arguments came translated (plan 012 D18), so the row is not translated again.
func _row(entry: NoticeEntry) -> Label:
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = tr(entry.key) if entry.args.is_empty() else tr(entry.key) % entry.args
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", row_font_size)
	return label
