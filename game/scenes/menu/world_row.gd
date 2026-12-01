class_name WorldRow
extends PanelContainer
## One World of the world list (spec 020, R-020-11, R-020-18): its name, the
## date of its last save and its two buttons; a World of a newer version shows
## the notice of R-010-55 and only "Delete". It only emits.

signal play_pressed(world_id: String)
signal delete_pressed(world: WorldSummary)

const NAME_KEY := &"WORLD_NAME_NUMBER"

var _world: WorldSummary = null

@onready var _name_label: Label = %NameLabel
@onready var _date_label: Label = %DateLabel
@onready var _newer_label: Label = %NewerLabel
@onready var _play_button: Button = %PlayButton
@onready var _delete_button: Button = %DeleteButton


func _ready() -> void:
	_play_button.pressed.connect(_on_play_pressed)
	_delete_button.pressed.connect(_on_delete_pressed)


## date_text is already formatted (WorldListRules.format_saved_at).
func show_world(world: WorldSummary, date_text: String) -> void:
	_world = world
	_name_label.text = world_name(world)
	_date_label.text = date_text
	_newer_label.visible = not world.playable
	_play_button.visible = world.playable


func get_world() -> WorldSummary:
	return _world


## "World N", translated (spec question 15).
static func world_name(world: WorldSummary) -> String:
	return TranslationServer.translate(NAME_KEY) % world.number


func _on_play_pressed() -> void:
	play_pressed.emit(_world.world_id)


func _on_delete_pressed() -> void:
	delete_pressed.emit(_world)
