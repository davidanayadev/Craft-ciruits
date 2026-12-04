extends GutTest
## UiSounds (spec 023): ui_click on enabled buttons under its root, never on a
## disabled or a silent one (R-023-24), and ui_open when a screen enters,
## including the game menu (R-023-25); one connection per button (plan D16).

const REAL_CATALOG_PATH := "res://resources/audio/audio_catalog.tres"
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const UI_MANAGER_SCENE := preload("res://scenes/ui/ui_manager.tscn")
const SCREENS_PATH := "res://resources/ui/screens.tres"
## Above GUT's own interface, so the simulated click reaches the test's button.
const TOP_LAYER := 128
const BUTTON_POSITION := Vector2(100.0, 100.0)
const BUTTON_SIZE := Vector2(120.0, 60.0)

var _root: Control
var _button: Button


func before_each() -> void:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 44100
	var data: PackedByteArray = PackedByteArray()
	data.resize(44100 * 2 * 60)
	stream.data = data
	var catalog: AudioCatalog = AudioCatalog.new()
	for id: StringName in [AudioIds.UI_CLICK, AudioIds.UI_OPEN]:
		var sound: SoundData = SoundData.new()
		sound.id = id
		sound.stream = stream
		sound.bus = DeviceSettings.BUS_SFX
		sound.plays_while_frozen = true
		catalog.sounds.append(sound)
	catalog.config = AudioConfigData.new()
	catalog.config.sfx_voices = 32
	AudioManager.use_catalog(catalog)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = TOP_LAYER
	add_child_autofree(layer)
	_root = Control.new()
	_root.size = Vector2(800.0, 600.0)
	layer.add_child(_root)
	_button = _new_button()
	_root.add_child(_button)


func after_each() -> void:
	AudioManager.use_catalog(load(REAL_CATALOG_PATH) as AudioCatalog)


func _new_button() -> Button:
	var button: Button = Button.new()
	button.position = BUTTON_POSITION
	button.size = BUTTON_SIZE
	return button


func _start_sounds() -> UiSounds:
	var sounds: UiSounds = UiSounds.new()
	sounds.root = _root
	_root.add_child(sounds)
	return sounds


func _count(id: StringName) -> int:
	return AudioManager.get_playing_sfx().count(id)


## A real left click on the button through the viewport, as a player's.
func _click(button: Button) -> void:
	await wait_process_frames(1)
	var at: Vector2 = button.get_global_rect().get_center()
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	get_viewport().push_input(motion, true)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		get_viewport().push_input(event, true)


func test_r_023_24_enabled_button_clicks() -> void:
	_start_sounds()
	await _click(_button)
	assert_eq(_count(AudioIds.UI_CLICK), 1, "a click on an enabled button sounds once")


func test_r_023_24_disabled_button_silent() -> void:
	_start_sounds()
	_button.disabled = true
	await _click(_button)
	assert_eq(_count(AudioIds.UI_CLICK), 0, "a disabled button sounds nothing")


func test_r_023_24_attack_button_silent() -> void:
	var silent: Button = _new_button()
	silent.add_to_group(UiSounds.SILENT_GROUP)
	_root.add_child(silent)
	_start_sounds()
	silent.pressed.emit()
	assert_eq(_count(AudioIds.UI_CLICK), 0, "a silent button sounds through its action")
	var hud: Hud = HUD_SCENE.instantiate() as Hud
	var attack: Node = hud.get_node("%AttackButton")
	assert_true(attack.is_in_group(UiSounds.SILENT_GROUP), "the HUD attack button is silent")
	hud.free()


func test_r_023_24_button_added_later_clicks() -> void:
	_start_sounds()
	var later: Button = _new_button()
	_root.add_child(later)
	later.pressed.emit()
	assert_eq(_count(AudioIds.UI_CLICK), 1, "a button that enters later clicks")


func test_r_023_24_button_reentering_clicks_once() -> void:
	_start_sounds()
	_root.remove_child(_button)
	_root.add_child(_button)
	_button.pressed.emit()
	assert_eq(_count(AudioIds.UI_CLICK), 1, "one click, not one per entry")


func test_r_023_24_button_outside_root_silent() -> void:
	_start_sounds()
	var outside: Button = _new_button()
	add_child_autofree(outside)
	outside.pressed.emit()
	assert_eq(_count(AudioIds.UI_CLICK), 0, "only buttons under its root")


func test_r_023_25_screen_open_sounds_once() -> void:
	_start_sounds()
	var screen: UIScreen = UIScreen.new()
	_root.add_child(screen)
	assert_eq(_count(AudioIds.UI_OPEN), 1, "a screen that enters sounds once")


func test_r_023_25_game_menu_open_sounds() -> void:
	var manager: UIManager = UI_MANAGER_SCENE.instantiate() as UIManager
	manager.catalog = load(SCREENS_PATH) as UIScreenCatalog
	_root.add_child(manager)
	_start_sounds()
	manager.open(GameMenuScreen.SCREEN_ID, {GameMenuScreen.CONTEXT_NOTICES: NoticeLog.new(1)})
	assert_eq(_count(AudioIds.UI_OPEN), 1, "the game menu opening sounds")


func test_r_023_25_no_open_sound_at_start() -> void:
	_root.add_child(UIScreen.new())
	_start_sounds()
	assert_eq(_count(AudioIds.UI_OPEN), 0, "a screen already open at start-up is not an opening")
