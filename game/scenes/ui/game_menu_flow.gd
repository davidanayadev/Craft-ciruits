class_name GameMenuFlow
extends Node
## The game menu of the local player (spec 018), like StructureUseFlow: the HUD
## button "•••" opens the GameMenuScreen through UIManager with the HUD's
## notices, and a second press closes it (R-018-23). While it is open the debug
## list of DebugHud shows next to it, only in debug builds (R-018-33).

@export var ui_manager: UIManager

var _hud: Hud = null
var _debug_hud: DebugHud = null
## The open menu; null when closed.
var _screen: UIScreen = null


func bind(hud: Hud, debug_hud: DebugHud) -> void:
	_hud = hud
	_debug_hud = debug_hud
	hud.menu_pressed.connect(_on_menu_pressed)


func is_menu_open() -> bool:
	return _screen != null


func _on_menu_pressed() -> void:
	if _screen != null:
		ui_manager.close(_screen)
		return
	_screen = ui_manager.open(
		GameMenuScreen.SCREEN_ID, {GameMenuScreen.CONTEXT_NOTICES: _hud.get_notice_log()}
	)
	if _screen == null:
		return
	_screen.closed.connect(_on_menu_closed)
	_debug_hud.set_menu_open(true)


## Any path closes it: the button again, a tap outside, back, a death.
func _on_menu_closed() -> void:
	_screen = null
	_debug_hud.set_menu_open(false)
