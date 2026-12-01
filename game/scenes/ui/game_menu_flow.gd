class_name GameMenuFlow
extends Node
## The game menu of the local player (spec 018), like StructureUseFlow: the HUD
## button "•••" opens the GameMenuScreen through UIManager with the HUD's
## notices, and a second press closes it (R-018-23). While it is open the debug
## list of DebugHud shows next to it, only in debug builds (R-018-33).
## Spec 020: it is the pause. It says when it opens and closes (Main freezes
## World), relays "Save" and "Exit to menu", and opens the options on top; the
## options always close before the menu does, so the World never runs with
## them open (plan D9). The debug list sits on a higher CanvasLayer, so it
## hides while the options are on top and shows again when they close.

## State: emitted on open and on close by any path, after the options closed.
signal menu_open_changed(open: bool)
signal save_requested
signal exit_to_menu_requested

@export var ui_manager: UIManager

var _hud: Hud = null
var _debug_hud: DebugHud = null
var _settings: DeviceSettings = null
## The open menu; null when closed.
var _screen: GameMenuScreen = null
## The options it opened on top; null when closed.
var _options: UIScreen = null


## The options screen opens with settings.
func bind(hud: Hud, debug_hud: DebugHud, settings: DeviceSettings) -> void:
	_hud = hud
	_debug_hud = debug_hud
	_settings = settings
	hud.menu_pressed.connect(_on_menu_pressed)


func is_menu_open() -> bool:
	return _screen != null


## Opens it when closed (pause, back, background); no-op when open.
func open_menu() -> void:
	if _screen == null:
		_open()


func _on_menu_pressed() -> void:
	if _screen != null:
		_close_menu()
	else:
		_open()


func _open() -> void:
	_screen = ui_manager.open(
		GameMenuScreen.SCREEN_ID, {GameMenuScreen.CONTEXT_NOTICES: _hud.get_notice_log()}
	) as GameMenuScreen
	if _screen == null:
		return
	_screen.closed.connect(_on_menu_closed)
	_screen.continue_pressed.connect(_close_menu)
	_screen.save_pressed.connect(save_requested.emit)
	_screen.options_pressed.connect(_open_options)
	_screen.exit_to_menu_pressed.connect(exit_to_menu_requested.emit)
	_debug_hud.set_menu_open(true)
	menu_open_changed.emit(true)


## The options first, so the menu closes last.
func _close_menu() -> void:
	_close_options()
	if _screen != null:
		ui_manager.close(_screen)


func _open_options() -> void:
	if _options != null:
		return
	_options = ui_manager.open(OptionsScreen.SCREEN_ID, {OptionsScreen.CONTEXT_SETTINGS: _settings})
	if _options != null:
		_options.closed.connect(_on_options_closed)
		_debug_hud.set_menu_open(false)


func _close_options() -> void:
	if _options != null:
		ui_manager.close(_options)


func _on_options_closed() -> void:
	_options = null
	_debug_hud.set_menu_open(_screen != null)


## Any path closes it: the button again, "Continue", a tap outside, back, a
## death, a travel. Options left above it close first.
func _on_menu_closed() -> void:
	_close_options()
	_screen = null
	_debug_hud.set_menu_open(false)
	menu_open_changed.emit(false)
