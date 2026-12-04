class_name MainMenu
extends Control
## The main scene (spec 020 §3.1, plan D1): "Continue", "Play", "Worlds",
## "Options" and "Quit" over a background of the base. It loads no zone and no
## World: it reads the Profile and the World headers only (R-020-01). It opens
## the world list, the options and the confirmation through its own UIManager,
## shows save notices as toasts (plan D25) and starts a game by switching to a
## Main that knows which World to start (plan D2, D3).
## Spec 023: it asks for the menu track when it shows (R-023-09); its UiSounds
## clicks its buttons and sounds its screens.

const BUTTON_CONTINUE := &"continue"
const BUTTON_PLAY := &"play"
const BUTTON_WORLDS := &"worlds"
const BUTTON_OPTIONS := &"options"
const BUTTON_QUIT := &"quit"
const _BACKGROUND_NAME_KEY := &"MENU_BACKGROUND"
const _CONFIRM_DELETE := &"CONFIRM_DELETE_WORLD"
const _CONFIRM_SET_ASIDE := &"CONFIRM_SET_ASIDE_WORLD"

## main.tscn, loaded with the menu (plan D2).
@export var game_scene: PackedScene
## Severity of each notice (spec 019): only FEEDBACK reaches the menu.
@export var notice_catalog: NoticeCatalogData

## get_tree().change_scene_to_node unless set before _ready (plan D3).
var change_scene: Callable
## A notice key to show once the menu is up (plan D23); empty for none.
var start_notice: StringName = &""

## A newer Profile: only "Options" and "Quit" (R-020-09).
var _blocked: bool = false
var _settings: DeviceSettings = null
var _world_list: WorldListScreen = null

@onready var _buttons: Dictionary[StringName, Button] = {
	BUTTON_CONTINUE: %ContinueButton,
	BUTTON_PLAY: %PlayButton,
	BUTTON_WORLDS: %WorldsButton,
	BUTTON_OPTIONS: %OptionsButton,
	BUTTON_QUIT: %QuitButton,
}
@onready var _background: TextureRect = %Background
@onready var _blocked_label: Label = %BlockedLabel
@onready var _ui_manager: UIManager = %UIManager
@onready var _toast_stack: ToastStack = %ToastStack
@onready var _settings_applier: SettingsApplier = %SettingsApplier


func _ready() -> void:
	if not change_scene.is_valid():
		change_scene = get_tree().change_scene_to_node
	_settings = GameManager.get_settings()
	_settings.ensure_loaded()
	_settings_applier.bind(_settings)
	_background.accessibility_name = tr(_BACKGROUND_NAME_KEY)
	_connect_buttons()
	AudioManager.play_music(AudioIds.TRACK_MENU)
	# Before anything is read: a damaged file is reported while reading (D25).
	SaveManager.save_notice.connect(_show_notice)
	var profile: ActionResult = SaveManager.load_profile()
	_blocked = not profile.ok and profile.error_key == SaveManager.MSG_SAVE_NEWER_VERSION
	_refresh()
	if not start_notice.is_empty():
		_show_notice(start_notice)


func _exit_tree() -> void:
	if SaveManager.save_notice.is_connected(_show_notice):
		SaveManager.save_notice.disconnect(_show_notice)


## The ids of the buttons on screen, in order (R-020-02 to R-020-06); for tests.
func get_visible_buttons() -> Array[StringName]:
	var visible_ids: Array[StringName] = []
	for id: StringName in _buttons:
		if _buttons[id].visible:
			visible_ids.append(id)
	return visible_ids


func is_blocked() -> bool:
	return _blocked


func _connect_buttons() -> void:
	_buttons[BUTTON_CONTINUE].pressed.connect(_on_continue_pressed)
	_buttons[BUTTON_PLAY].pressed.connect(_start.bind("", true))
	_buttons[BUTTON_WORLDS].pressed.connect(_open_world_list)
	_buttons[BUTTON_OPTIONS].pressed.connect(_open_options)
	_buttons[BUTTON_QUIT].pressed.connect(SaveManager.quit_game)


## "Continue" with a playable World, else "Play" with none; "Worlds" with any
## (R-020-02 to R-020-04). Only newer Worlds: "Worlds" alone (plan D24).
func _refresh() -> void:
	_blocked_label.visible = _blocked
	var worlds: Array[WorldSummary] = []
	if not _blocked:
		worlds = SaveManager.list_worlds()
	_buttons[BUTTON_CONTINUE].visible = WorldListRules.latest_playable(worlds) != null
	_buttons[BUTTON_PLAY].visible = not _blocked and worlds.is_empty()
	_buttons[BUTTON_WORLDS].visible = not worlds.is_empty()


func _on_continue_pressed() -> void:
	var latest: WorldSummary = WorldListRules.latest_playable(SaveManager.list_worlds())
	if latest == null:
		push_error("MainMenu: \"Continue\" without a playable World.")
		_refresh()
		return
	_start(latest.world_id, false)


## Main loads the World in its own _ready, behind its loading screen (D2); it
## gets this change_scene, so a test never reaches the real one (D3).
func _start(world_id: String, new_world: bool) -> void:
	var main: Main = game_scene.instantiate() as Main
	main.start_world_id = world_id
	main.start_new_world = new_world
	main.change_scene = change_scene
	var error: Variant = change_scene.call(main)
	if error is int and error != OK:
		push_error("MainMenu: the game could not start (%s)." % error_string(error as int))
		main.queue_free()


func _open_world_list() -> void:
	_world_list = _ui_manager.open(WorldListScreen.SCREEN_ID) as WorldListScreen
	if _world_list == null:
		return
	_world_list.play_requested.connect(_start.bind(false))
	_world_list.new_world_requested.connect(_start.bind("", true))
	_world_list.discard_requested.connect(_confirm_discard)
	_world_list.closed.connect(_on_world_list_closed)


## Closing the list shows the menu as the Worlds left say (R-020-21).
func _on_world_list_closed() -> void:
	_world_list = null
	_refresh()


func _open_options() -> void:
	_ui_manager.open(OptionsScreen.SCREEN_ID, {OptionsScreen.CONTEXT_SETTINGS: _settings})


## "Delete" asks first, naming the World (R-020-17); a newer one is set aside
## and its text says so (plan D7).
func _confirm_discard(world: WorldSummary) -> void:
	var confirm: ConfirmScreen = _ui_manager.open(ConfirmScreen.SCREEN_ID, {
		ConfirmScreen.CONTEXT_MESSAGE: _CONFIRM_DELETE if world.playable else _CONFIRM_SET_ASIDE,
		ConfirmScreen.CONTEXT_ARGS: [WorldRow.world_name(world)],
	}) as ConfirmScreen
	if confirm != null:
		confirm.answered.connect(_on_discard_answered.bind(world.world_id))


func _on_discard_answered(confirmed: bool, world_id: String) -> void:
	if not confirmed:
		return
	SaveManager.discard_world(world_id)
	if _world_list != null:
		_world_list.refresh()


## FEEDBACK notices show as toasts; there is no notice list here (plan D25).
func _show_notice(message_key: StringName) -> void:
	var severity: NoticeCatalogData.Severity = NoticeCatalogData.Severity.FEEDBACK
	if notice_catalog != null:
		severity = notice_catalog.get_severity(message_key)
	if NoticeRules.shows_toast(severity, false):
		_toast_stack.show_toast(message_key, [], severity)
