extends GutTest
## MainMenu (spec 020 §3.1, plan D1-D3, D7, D24, D25): the buttons it shows
## for the Worlds of the store, starting a game through change_scene, the world
## list, deleting with confirmation, options, back and quit. Covers R-020-01 to
## R-020-09, R-020-12, R-020-14, R-020-17, R-020-21, R-020-36 and R-020-47.
## change_scene is a SceneSwitchDouble that only records: no Main ever starts here.

const MENU_SCENE := preload("res://scenes/menu/main_menu.tscn")
const OPTIONS_PATH := "res://resources/config/options.tres"
const CONTROLS_PATH := "res://resources/config/controls.tres"
const OLD_SEED := 11
const NEW_SEED := 22

var _store: MemorySaveStore
var _double: SceneSwitchDouble
var _menu: MainMenu
var _quits: int = 0


func before_each() -> void:
	_store = SaveTestSupport.reset()
	SettingsTestSupport.reset()
	_quits = 0


func after_each() -> void:
	if _double != null:
		_double.free_switched()
	_double = null
	SaveTestSupport.reset()
	SettingsTestSupport.reset()


func _record_quit() -> void:
	_quits += 1


## Opens the menu as the main scene would, with a recording change_scene.
func _open_menu(notice: StringName = &"") -> void:
	_menu = MENU_SCENE.instantiate() as MainMenu
	_double = SceneSwitchDouble.new(self, _menu)
	_double.adds_next = false
	_menu.change_scene = _double.as_callable()
	_menu.start_notice = notice
	add_child_autofree(_menu)
	SaveManager.quit_action = _record_quit


func _ui() -> UIManager:
	return _menu.get_node("%UIManager") as UIManager


func _press(unique_name: String) -> void:
	(_menu.get_node("%" + unique_name) as Button).pressed.emit()


func _started() -> Main:
	return _double.switched[0] as Main if _double.switched.size() == 1 else null


## Worlds written through SaveManager, then forgotten as at start-up.
func _worlds(count: int, full_game: bool = false) -> Array[String]:
	if full_game:
		var store: FakeStore = FakeStore.new()
		store.entitlements.append(DataRegistry.get_catalog().world_limits.full_game_entitlement)
		GameManager.use_entitlement_store(store)
	SaveManager.load_profile()
	var ids: Array[String] = []
	for index: int in count:
		SaveManager.create_world(OLD_SEED + index)
		ids.append(GameManager.get_world_id())
		# Later Worlds are saved later: saved_at decides "the latest".
		_store_saved_at(ids[index], 1000 + index)
	SaveManager.close_world()
	return ids


func _store_saved_at(world_id: String, saved_at: int) -> void:
	var file: String = "world_" + world_id
	var document: Dictionary = SaveCodec.decode(_store.get_bytes(file, ISaveStore.Copy.MAIN))
	document[SaveDocuments.KEY_SAVED_AT] = saved_at
	_store.put(file, ISaveStore.Copy.MAIN, SaveCodec.encode(document))


func _newer_world() -> void:
	var ids: Array[String] = _worlds(1)
	var file: String = "world_" + ids[0]
	var document: Dictionary = SaveCodec.decode(_store.get_bytes(file, ISaveStore.Copy.MAIN))
	document[SaveMigrations.VERSION_KEY] = SaveMigrations.WORLD_VERSION + 1
	_store.put(file, ISaveStore.Copy.MAIN, SaveCodec.encode(document))


func _world_list() -> WorldListScreen:
	for child: Node in _ui().get_children():
		var screen: WorldListScreen = child as WorldListScreen
		if screen != null and not screen.is_queued_for_deletion():
			return screen
	return null


func _confirm() -> ConfirmScreen:
	for child: Node in _ui().get_children():
		var screen: ConfirmScreen = child as ConfirmScreen
		if screen != null and not screen.is_queued_for_deletion():
			return screen
	return null


func test_r_020_01_no_world_until_play() -> void:
	_worlds(1)
	_open_menu()
	assert_eq(get_tree().get_nodes_in_group(Robot.PLAYER_GROUP).size(), 0, "no robot")
	assert_eq(get_tree().get_nodes_in_group(SonarTargetComponent.GROUP).size(), 0, "no enemy, box or item")
	assert_eq(GameManager.get_world_id(), "", "no World applied")
	assert_false(SaveManager.has_world(), "nothing loaded")
	assert_eq(_double.switched.size(), 0, "nothing started")


func test_r_020_02_continue_first_and_starts_latest() -> void:
	var ids: Array[String] = _worlds(2, true)
	_open_menu()
	assert_eq(_menu.get_visible_buttons(), [MainMenu.BUTTON_CONTINUE, MainMenu.BUTTON_WORLDS, MainMenu.BUTTON_OPTIONS, MainMenu.BUTTON_QUIT] as Array[StringName])
	_press("ContinueButton")
	var main: Main = _started()
	assert_not_null(main, "a Main is started")
	if main != null:
		assert_eq(main.start_world_id, ids[1], "the World with the latest save")
		assert_false(main.start_new_world, "not a new one")
		assert_eq(main.change_scene, _menu.change_scene, "it gets the menu's change_scene (D3)")


func test_r_020_02_only_newer_world_shows_worlds_only() -> void:
	_newer_world()
	_open_menu()
	assert_eq(_menu.get_visible_buttons(), [MainMenu.BUTTON_WORLDS, MainMenu.BUTTON_OPTIONS, MainMenu.BUTTON_QUIT] as Array[StringName], "D24")


func test_r_020_03_play_without_worlds_creates() -> void:
	_open_menu()
	assert_eq(_menu.get_visible_buttons(), [MainMenu.BUTTON_PLAY, MainMenu.BUTTON_OPTIONS, MainMenu.BUTTON_QUIT] as Array[StringName])
	_press("PlayButton")
	var main: Main = _started()
	assert_not_null(main, "a Main is started")
	if main != null:
		assert_true(main.start_new_world, "it creates a new World")
	assert_eq(_store.list_world_ids().size(), 0, "created by Main, not by the menu (D2)")


func test_r_020_04_worlds_button_only_with_worlds() -> void:
	_open_menu()
	assert_false(MainMenu.BUTTON_WORLDS in _menu.get_visible_buttons(), "no Worlds, no button")
	_worlds(1)
	var other: MainMenu = MENU_SCENE.instantiate() as MainMenu
	other.change_scene = _double.as_callable()
	add_child_autofree(other)
	assert_true(MainMenu.BUTTON_WORLDS in other.get_visible_buttons(), "with a World")
	(other.get_node("%WorldsButton") as Button).pressed.emit()
	assert_true((other.get_node("%UIManager") as UIManager).is_open(WorldListScreen.SCREEN_ID), "opens the list")


func test_r_020_05_options_opens_and_returns() -> void:
	_open_menu()
	_press("OptionsButton")
	assert_true(_ui().is_open(OptionsScreen.SCREEN_ID), "Options opens")
	_ui().notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false(_ui().is_modal_open(), "back returns to the menu")
	assert_eq(_menu.get_visible_buttons(), [MainMenu.BUTTON_PLAY, MainMenu.BUTTON_OPTIONS, MainMenu.BUTTON_QUIT] as Array[StringName])


func test_r_020_06_quit_runs_quit_action() -> void:
	_open_menu()
	_press("QuitButton")
	assert_eq(_quits, 1, "the game closes")


func test_r_020_07_back_does_nothing_on_menu() -> void:
	_open_menu()
	_ui().notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	var event: InputEventAction = InputEventAction.new()
	event.action = &"pause"
	event.pressed = true
	Input.parse_input_event(event)
	await wait_process_frames(2)
	Input.action_release(&"pause")
	assert_false(_ui().is_modal_open(), "nothing opens")
	assert_eq(_quits, 0, "nothing closes the game")
	assert_eq(_double.switched.size(), 0, "nothing starts")


func test_r_020_07_back_closes_screen_on_top() -> void:
	_worlds(1)
	_open_menu()
	_press("WorldsButton")
	_ui().notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false(_ui().is_modal_open(), "back closes the list")


func test_r_020_08_background_has_texture() -> void:
	_open_menu()
	var background: TextureRect = _menu.get_node("%Background") as TextureRect
	assert_not_null(background.texture, "an image of the base with the robot")
	assert_eq(background.texture.resource_path, "res://assets/textures/ui/main_menu_background.png")
	assert_eq(background.accessibility_name, tr(&"MENU_BACKGROUND"), "with a translated description")


func test_r_020_09_newer_profile_only_options_and_quit() -> void:
	var profile: ProfileData = ProfileData.create_new()
	var document: Dictionary = SaveDocuments.build_profile(profile)
	document[SaveMigrations.VERSION_KEY] = SaveMigrations.PROFILE_VERSION + 1
	_store.put("profile", ISaveStore.Copy.MAIN, SaveCodec.encode(document))
	_open_menu()
	assert_true(_menu.is_blocked(), "blocked")
	assert_eq(_menu.get_visible_buttons(), [MainMenu.BUTTON_OPTIONS, MainMenu.BUTTON_QUIT] as Array[StringName], "only these")
	var label: Label = _menu.get_node("%BlockedLabel") as Label
	assert_true(label.visible, "the notice of R-010-55")
	assert_eq(label.text, String(SaveManager.MSG_SAVE_NEWER_VERSION))
	assert_push_error("newer version")


func test_r_020_12_list_play_starts_that_world() -> void:
	var ids: Array[String] = _worlds(2, true)
	_open_menu()
	_press("WorldsButton")
	_world_list().play_requested.emit(ids[0])
	var main: Main = _started()
	assert_not_null(main, "a Main is started")
	if main != null:
		assert_eq(main.start_world_id, ids[0], "the chosen World, not the latest")


func test_r_020_14_list_new_world_starts_a_new_one() -> void:
	_worlds(1, true)
	_open_menu()
	_press("WorldsButton")
	_world_list().new_world_requested.emit()
	var main: Main = _started()
	assert_not_null(main, "a Main is started")
	if main != null:
		assert_true(main.start_new_world, "a new World")


func test_r_020_17_confirm_names_world() -> void:
	_worlds(1)
	_open_menu()
	_press("WorldsButton")
	_world_list().discard_requested.emit(SaveManager.list_worlds()[0])
	var confirm: ConfirmScreen = _confirm()
	assert_not_null(confirm, "asks first")
	if confirm != null:
		var text: String = (confirm.get_node("%Message") as Label).text
		assert_eq(text, tr(&"CONFIRM_DELETE_WORLD") % [tr(&"WORLD_NAME_NUMBER") % 1], "names World 1")


func test_r_020_17_cancel_changes_nothing() -> void:
	var ids: Array[String] = _worlds(1)
	_open_menu()
	_press("WorldsButton")
	_world_list().discard_requested.emit(SaveManager.list_worlds()[0])
	(_confirm().get_node("%NoButton") as Button).pressed.emit()
	assert_eq(_store.list_world_ids(), PackedStringArray(ids), "the World stays")
	assert_eq(_world_list().get_rows().size(), 1, "and its row")


func test_r_020_17_confirm_deletes() -> void:
	_worlds(1)
	_open_menu()
	_press("WorldsButton")
	_world_list().discard_requested.emit(SaveManager.list_worlds()[0])
	(_confirm().get_node("%YesButton") as Button).pressed.emit()
	assert_eq(_store.list_world_ids().size(), 0, "deleted")
	assert_eq(_world_list().get_rows().size(), 0, "the list is refreshed")


func test_r_020_21_closing_list_refreshes_menu() -> void:
	_worlds(1)
	_open_menu()
	_press("WorldsButton")
	_world_list().discard_requested.emit(SaveManager.list_worlds()[0])
	(_confirm().get_node("%YesButton") as Button).pressed.emit()
	(_world_list().get_node("%BackButton") as Button).pressed.emit()
	assert_false(_ui().is_modal_open(), "back in the menu")
	assert_eq(_menu.get_visible_buttons(), [MainMenu.BUTTON_PLAY, MainMenu.BUTTON_OPTIONS, MainMenu.BUTTON_QUIT] as Array[StringName], "\"Play\" again")


func test_r_020_36_settings_applied_before_menu() -> void:
	var settings: DeviceSettings = SettingsTestSupport.reset()
	settings.set_volume_percent(DeviceSettings.BUS_MUSIC, 0)
	settings.save()
	# Fresh settings on the same file, as at the next start of the game.
	GameManager.use_settings(DeviceSettings.new(
		SettingsTestSupport.TEST_PATH, load(OPTIONS_PATH) as OptionsConfigData, load(CONTROLS_PATH) as ControlConfigData
	))
	var music: int = AudioServer.get_bus_index(DeviceSettings.BUS_MUSIC)
	var was_muted: bool = AudioServer.is_bus_mute(music)
	_open_menu()
	assert_true(AudioServer.is_bus_mute(music), "settings.cfg was read and applied when the menu showed")
	AudioServer.set_bus_mute(music, was_muted)


func test_r_020_47_screens_return_to_opener() -> void:
	_worlds(1)
	_open_menu()
	_press("WorldsButton")
	_world_list().discard_requested.emit(SaveManager.list_worlds()[0])
	assert_not_null(_confirm(), "the confirmation over the list")
	_ui().notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_null(_confirm(), "back closes the confirmation")
	assert_not_null(_world_list(), "and returns to the list")
	_ui().notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false(_ui().is_modal_open(), "back again returns to the menu")


func test_r_020_19_set_aside_notice_as_toast() -> void:
	_store.put("world_bad", ISaveStore.Copy.MAIN, "{broken".to_utf8_buffer())
	_open_menu()
	var stack: ToastStack = _menu.get_node("%ToastStack") as ToastStack
	var keys: Array[StringName] = []
	for entry: ToastEntry in stack.get_shown():
		keys.append(entry.key)
	assert_true(keys.has(SaveManager.MSG_WORLD_SET_ASIDE), "the damaged World is reported as a toast")
	assert_push_error("damaged")


func test_r_020_14_start_notice_shows_once_up() -> void:
	_open_menu(SaveManager.MSG_WORLD_LIMIT)
	var stack: ToastStack = _menu.get_node("%ToastStack") as ToastStack
	assert_eq(stack.get_shown().size(), 1, "one toast")
	if stack.get_shown().size() == 1:
		assert_eq(stack.get_shown()[0].key, SaveManager.MSG_WORLD_LIMIT, "the refused creation's key (D23)")


## Spec 023 (R-023-09): the menu asks for its track when it shows.
func test_r_023_09_main_menu_asks_menu_track() -> void:
	AudioManager.stop_all()
	_open_menu()
	assert_eq(AudioManager.get_current_track(), AudioIds.TRACK_MENU, "the menu track plays")
	AudioManager.stop_all()
