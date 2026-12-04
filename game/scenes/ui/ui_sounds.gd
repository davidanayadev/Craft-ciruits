class_name UiSounds
extends Node
## Interface sounds under one root (spec 023, plan D9): ui_click when an enabled
## button is pressed (R-023-24) and ui_open when a screen enters (R-023-25). It
## follows SceneTree.node_added, so neither UIManager nor any button carries
## audio code. A disabled button never emits pressed, so it never sounds.

## Buttons that sound through their own action (the attack button, R-023-24).
const SILENT_GROUP := &"silent_buttons"

## Only nodes under root: Main's UI CanvasLayer, MainMenu itself.
@export var root: Node


## The buttons already under root click; the screens already open at start-up
## do not sound as opened (plan D16).
func _ready() -> void:
	if root == null:
		push_error("UiSounds '%s': root must be assigned." % name)
		return
	get_tree().node_added.connect(_on_node_added)
	for button: Node in root.find_children("*", "BaseButton", true, false):
		_connect_button(button as BaseButton)


func _on_node_added(node: Node) -> void:
	if not root.is_ancestor_of(node):
		return
	if node is BaseButton:
		_connect_button(node as BaseButton)
	elif node is UIScreen:
		AudioManager.play_sfx(AudioIds.UI_OPEN)


## node_added comes again each time a node re-enters the tree: one connection (plan D16).
func _connect_button(button: BaseButton) -> void:
	if button.is_in_group(SILENT_GROUP) or button.pressed.is_connected(_on_button_pressed):
		return
	button.pressed.connect(_on_button_pressed)


func _on_button_pressed() -> void:
	AudioManager.play_sfx(AudioIds.UI_CLICK)
