extends GutTest
## The game menu in the main scene (spec 018): the HUD button "•••" opens the
## GameMenuScreen through UIManager, which blocks the robot without pausing the
## game, in every build, and a second press closes it (R-018-23); the debug list
## follows the menu, only in debug builds (R-018-33).
## Spec 020 (T-020-11): the menu pauses the game by freezing World (R-020-23
## to R-020-27), opens on pause, back and going to the background (R-020-27,
## R-020-32) and opens the options on top (R-020-33).

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TRAVEL_TIMEOUT_S := 10.0
const GREEN_ZONE_ID := Vector2i(0, 0)
const GENERATOR_RECIPE_PATH := "res://resources/recipes/wind_generator.tres"
const GENERATOR_CELL := Vector2i(1, 2)
const FAKE_NOW := 1_800_000_000
const PAUSE_SECONDS := 30
const FROZEN_FRAMES := 20

var _main: Main
var _store: MemorySaveStore
var _hud: Hud
var _robot: Robot
var _ui_manager: UIManager
var _debug_hud: DebugHud


func before_each() -> void:
	GameManager.clear_visit_counts()
	_store = SaveTestSupport.start_world()
	_main = MAIN_SCENE.instantiate() as Main
	add_child_autofree(_main)
	_hud = _main.get_node("%Hud") as Hud
	_robot = _main.get_node("%Robot") as Robot
	_ui_manager = _main.get_node("%UIManager") as UIManager
	_debug_hud = _main.get_node("%DebugHud") as DebugHud
	var loader: ZoneLoader = _main.get_node("%ZoneLoader") as ZoneLoader
	if loader.is_travelling():
		await wait_for_signal(loader.travel_finished, TRAVEL_TIMEOUT_S)


func after_each() -> void:
	GameManager.clear_visit_counts()
	SaveTestSupport.reset()


func _debug_list() -> Control:
	return _debug_hud.get_node("%Menu") as Control


func test_r_018_23_menu_opens_through_ui_manager_and_blocks() -> void:
	_hud.menu_pressed.emit()
	assert_true(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "the game menu is open")
	assert_true(_robot.player_input.is_input_blocked(), "the robot is blocked")
	assert_false(get_tree().paused, "the tree is never paused")
	# Spec 020 (R-020-23) replaces "the robot keeps processing": the menu now
	# freezes World, as a travel does.
	assert_false(_robot.can_process(), "the World is frozen while the menu is open")


func test_r_018_23_second_press_closes() -> void:
	_hud.menu_pressed.emit()
	_hud.menu_pressed.emit()
	assert_false(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "closed")
	assert_false(_robot.player_input.is_input_blocked(), "the robot is free again")
	_hud.menu_pressed.emit()
	assert_true(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "and opens again")


func test_r_018_23_menu_button_in_release_too() -> void:
	_debug_hud.apply_build(false)
	var button: Button = _hud.get_node("%GameMenuButton") as Button
	assert_true(button.is_visible_in_tree(), "the button shows in a release build")
	button.pressed.emit()
	assert_true(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "and opens the menu")
	assert_false(_debug_list().visible, "without the debug tools")


func test_r_018_23_opening_reads_the_notices() -> void:
	_hud.get_notice_log().add(Hud.NOTICE_BATTERY_LOW)
	_hud.menu_pressed.emit()
	assert_eq(_hud.get_notice_log().get_unread_count(), 0, "read on opening")
	assert_false((_hud.get_node("%MenuBadge") as Label).visible, "the badge hides")


func test_r_018_33_debug_list_follows_menu() -> void:
	_debug_hud.apply_build(true)
	assert_false(_debug_list().visible, "closed with the menu closed")
	_hud.menu_pressed.emit()
	assert_true(_debug_list().visible, "shown with the menu")
	_ui_manager.close_all()
	assert_false(_debug_list().visible, "hidden by any path that closes the menu")



func _rect_of(control: Control) -> Rect2:
	return control.get_global_rect()


func test_r_020_48_fps_shown_while_paused() -> void:
	_debug_hud.apply_build(true)
	var fps: Label = _debug_hud.get_node("%FpsLabel") as Label
	assert_true(fps.is_visible_in_tree(), "the FPS show while playing")
	_hud.menu_pressed.emit()
	assert_true(_is_frozen(), "the game menu pauses")
	assert_true(fps.is_visible_in_tree(), "and the FPS stay")
	await wait_process_frames(2)
	var rect: Rect2 = _rect_of(fps)
	for unique: String in ["%StatusPanel", "%Sonar", "%GameMenuButton"]:
		assert_false(rect.intersects(_rect_of(_hud.get_node(unique) as Control)), "it covers no %s" % unique)
	assert_false(rect.intersects(_rect_of(_menu_screen().get_node("%Panel") as Control)), "nor the menu panel")
	assert_false(rect.intersects(_rect_of(_debug_list())), "nor the debug list")


# --- Spec 019: with the list on screen the facts raise no toast ---------------


func test_r_019_09_menu_open_hides_fact_toasts() -> void:
	_hud.menu_pressed.emit()
	assert_true(_hud.get_notice_log().is_reading(), "the menu shows the list")
	_hud.show_notice(Hud.NOTICE_BATTERY_LOW)
	_hud.show_notice(Hud.NOTICE_LEVEL_UP, [2])
	assert_true(ToastTestSupport.entries(_hud).is_empty(), "no fact toast with the menu open")
	assert_eq(_hud.get_notice_log().get_entries().size(), 2, "both are in the list")
	assert_eq(_hud.get_notice_log().get_unread_count(), 0, "already read")
	_hud.show_notice(&"MSG_INVENTORY_FULL")
	assert_eq(ToastTestSupport.entries(_hud).size(), 1, "a FEEDBACK notice still shows")
	assert_eq(ToastTestSupport.severities(_hud)[0], NoticeCatalogData.Severity.FEEDBACK, "as a FEEDBACK toast")
	_ui_manager.close_all()
	ToastTestSupport.expire_all(_hud)
	assert_true(ToastTestSupport.entries(_hud).is_empty(), "closing the menu brings no toast for the earlier facts")
	assert_eq(_hud.get_notice_log().get_unread_count(), 0, "and nothing turns unread")


# --- Spec 020: pause -----------------------------------------------------------


func _world() -> Node3D:
	return _main.get_node("%World") as Node3D


func _is_frozen() -> bool:
	return _world().process_mode == Node.PROCESS_MODE_DISABLED


func _loader() -> ZoneLoader:
	return _main.get_node("%ZoneLoader") as ZoneLoader


func _flow() -> GameMenuFlow:
	return _main.get_node("%GameMenuFlow") as GameMenuFlow


func _menu_screen() -> GameMenuScreen:
	for child: Node in _ui_manager.get_children():
		var screen: GameMenuScreen = child as GameMenuScreen
		if screen != null and not screen.is_queued_for_deletion():
			return screen
	return null


func _travel_to(zone_id: Vector2i) -> void:
	_loader().travel_to(zone_id)
	await wait_for_signal(_loader().travel_finished, TRAVEL_TIMEOUT_S)


func _send_pause() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = &"pause"
	event.pressed = true
	Input.parse_input_event(event)
	await wait_process_frames(2)
	var release: InputEventAction = InputEventAction.new()
	release.action = &"pause"
	release.pressed = false
	Input.parse_input_event(release)
	await wait_process_frames(1)


func test_r_020_23_menu_freezes_world() -> void:
	await _travel_to(GREEN_ZONE_ID)
	var zombie: Enemy = (_loader().get_current_zone() as FarmZone).get_zombies()[0]
	_hud.menu_pressed.emit()
	assert_true(_is_frozen(), "World is frozen")
	var charge: float = _robot.battery.get_current()
	var position: Vector3 = zombie.global_position
	await wait_physics_frames(FROZEN_FRAMES)
	assert_eq(_robot.battery.get_current(), charge, "the battery does not drain")
	assert_eq(zombie.global_position, position, "the zombie does not move")
	assert_false(zombie.can_process(), "nor think")
	assert_false(get_tree().paused, "the tree is never paused")


func test_r_020_23_attack_in_pause_does_not_swing_on_resume() -> void:
	watch_signals(_robot.melee)
	_hud.menu_pressed.emit()
	_hud.attack_held_changed.emit(true)
	_hud.attack_held_changed.emit(false)
	_hud.menu_pressed.emit()
	assert_false(_is_frozen(), "running again")
	await wait_physics_frames(5)
	assert_signal_not_emitted(_robot.melee, "swing_started", "the tap on the paused game never swings")


func test_r_020_24_inventory_does_not_freeze() -> void:
	(_hud.get_node("%StorageButton") as Button).pressed.emit()
	assert_true(_ui_manager.is_open(InventoryScreen.SCREEN_ID), "the inventory is open")
	assert_false(_is_frozen(), "World keeps running")
	var charge: float = _robot.battery.get_current()
	await wait_physics_frames(FROZEN_FRAMES)
	assert_lt(_robot.battery.get_current(), charge, "the battery keeps draining")


func test_r_020_25_real_clocks_count_while_paused() -> void:
	var clock: FakeTimeService = FakeTimeService.new()
	clock.now = FAKE_NOW
	var spawner: DroppedItemSpawner = _main.get_node("%DroppedItems") as DroppedItemSpawner
	spawner.time_service = clock
	var structures: BaseStructures = _main.get_node("%BaseStructures") as BaseStructures
	structures.time_service = clock
	var generator_uid: String = _place_generator(structures)
	var seconds_before: int = structures.seconds_to_next_battery(generator_uid)
	_robot.inventory.add(&"scrap", 1)
	var slot: int = _slot_of(&"scrap")
	assert_true(spawner.drop_from_slot(_robot.inventory, slot, 1, _robot.global_position).ok, "test setup: an item on the ground")
	_hud.menu_pressed.emit()
	clock.now += spawner.config.lifetime_s + PAUSE_SECONDS
	await wait_physics_frames(5)
	assert_eq(spawner.get_items().size(), 1, "nothing is checked while frozen")
	_hud.menu_pressed.emit()
	spawner.discard_expired_now()
	assert_eq(spawner.get_items().size(), 0, "the next check discards what expired during the pause")
	assert_lt(structures.seconds_to_next_battery(generator_uid), seconds_before, "the generator produced meanwhile")


func _slot_of(item_id: StringName) -> int:
	var slots: Array[ItemStack] = _robot.inventory.get_slots()
	for index: int in slots.size():
		if slots[index] != null and slots[index].item.id == item_id:
			return index
	return -1


func _place_generator(structures: BaseStructures) -> String:
	var recipe: RecipeData = load(GENERATOR_RECIPE_PATH) as RecipeData
	var cost: Dictionary[StringName, int] = CraftingSystem.cost_of(recipe)
	for item_id: StringName in cost:
		assert_true(_robot.inventory.add(item_id, cost[item_id]).ok, "test setup: %s" % item_id)
	assert_true(structures.place(_robot, recipe, GENERATOR_CELL).ok, "test setup: generator placed")
	return structures.structure_at(GENERATOR_CELL)


func test_r_020_26_every_close_path_unfreezes() -> void:
	var paths: Dictionary[String, Callable] = {
		"Continue": func() -> void: (_menu_screen().get_node("%ContinueButton") as Button).pressed.emit(),
		"menu button": func() -> void: _hud.menu_pressed.emit(),
		"back": func() -> void: _ui_manager.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST),
		"tap outside": func() -> void: _menu_screen().back_requested.emit(),
	}
	for path: String in paths:
		watch_signals(_flow())
		_hud.menu_pressed.emit()
		assert_true(_is_frozen(), "%s: frozen while open" % path)
		paths[path].call()
		assert_false(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "%s closes the menu" % path)
		assert_false(_is_frozen(), "%s: World runs again" % path)
		assert_signal_emitted_with_parameters(_flow(), "menu_open_changed", [false])


func test_r_020_26_menu_button_with_options_on_top() -> void:
	var order: Array[String] = []
	_flow().menu_open_changed.connect(func(open: bool) -> void:
		order.append("menu %s, options %s" % [open, _ui_manager.is_open(OptionsScreen.SCREEN_ID)]))
	_hud.menu_pressed.emit()
	(_menu_screen().get_node("%OptionsButton") as Button).pressed.emit()
	assert_true(_ui_manager.is_open(OptionsScreen.SCREEN_ID), "options on top")
	assert_true(_is_frozen(), "still frozen")
	_hud.menu_pressed.emit()
	assert_false(_ui_manager.is_modal_open(), "both close")
	assert_false(_is_frozen(), "and World runs")
	assert_eq(order, ["menu true, options false", "menu false, options false"] as Array[String], "after both")


func test_r_020_27_pause_opens_menu() -> void:
	await _send_pause()
	assert_true(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "Escape opens the game menu")
	assert_true(_is_frozen(), "paused")
	await _send_pause()
	assert_false(_ui_manager.is_modal_open(), "Escape again closes it")
	_ui_manager.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_true(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "Android back opens it too")


func test_r_020_27_not_while_travelling() -> void:
	_loader().travel_to(GREEN_ZONE_ID)
	_ui_manager.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false(_ui_manager.is_modal_open(), "back during a travel opens nothing")
	_main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_false(_ui_manager.is_modal_open(), "nor going to the background")
	await wait_for_signal(_loader().travel_finished, TRAVEL_TIMEOUT_S)


func test_r_020_27_not_while_dead() -> void:
	_robot.battery.consume(_robot.battery.get_current())
	await wait_process_frames(2)
	_ui_manager.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false(_ui_manager.is_modal_open(), "back during the transfer opens nothing")
	_main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_false(_ui_manager.is_modal_open(), "nor going to the background")


func test_r_020_32_background_opens_menu() -> void:
	_main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_true(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "paused on return")
	assert_true(_is_frozen(), "frozen")
	_main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_true(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "a second time keeps it open")


func test_r_020_32_background_over_inventory() -> void:
	(_hud.get_node("%StorageButton") as Button).pressed.emit()
	_main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_true(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "the menu opens on top of the inventory")
	assert_true(_is_frozen(), "and the game is paused")


func test_r_020_33_options_from_game_menu() -> void:
	_hud.menu_pressed.emit()
	(_menu_screen().get_node("%OptionsButton") as Button).pressed.emit()
	assert_true(_ui_manager.is_open(OptionsScreen.SCREEN_ID), "Options opens over the menu")
	_ui_manager.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_false(_ui_manager.is_open(OptionsScreen.SCREEN_ID), "back closes Options")
	assert_true(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "and returns to the menu (R-020-47)")
	assert_true(_is_frozen(), "still paused")


func test_r_020_33_options_hide_debug_list() -> void:
	_debug_hud.apply_build(true)
	_hud.menu_pressed.emit()
	(_menu_screen().get_node("%OptionsButton") as Button).pressed.emit()
	assert_false(_debug_list().visible, "the debug list (a higher layer) never covers Options")
	_ui_manager.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_true(_debug_list().visible, "back on the menu, it shows again")
	(_menu_screen().get_node("%OptionsButton") as Button).pressed.emit()
	_hud.menu_pressed.emit()
	assert_false(_debug_list().visible, "closing both leaves it hidden")


# --- Spec 020: "Save" (R-020-28)-------------------------------------------------


func _press_save() -> void:
	_hud.menu_pressed.emit()
	(_menu_screen().get_node("%SaveButton") as Button).pressed.emit()


func test_r_020_28_save_writes_and_toasts() -> void:
	var writes: int = _store.write_count
	watch_signals(EventBus)
	_press_save()
	assert_eq(_store.write_count, writes + 1, "saved at once")
	assert_signal_emitted_with_parameters(EventBus, "game_saved", [SaveManager.REASON_MANUAL])
	assert_true(ToastTestSupport.texts(_hud).has(tr(Hud.MSG_GAME_SAVED)), "\"Game saved\" shows")
	assert_true(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "the menu stays open")


func test_r_020_28_failed_save_shows_error() -> void:
	_store.fail_writes = true
	_press_save()
	assert_true(ToastTestSupport.texts(_hud).has(tr(SaveManager.ERR_SAVE_FAILED)), "the save error shows")
	assert_false(ToastTestSupport.texts(_hud).has(tr(Hud.MSG_GAME_SAVED)), "never \"Game saved\"")
	assert_push_error("could not be saved")
	_store.fail_writes = false


# --- Spec 020: "Exit to menu" (R-020-29, R-020-30) -------------------------------


func test_r_020_29_exit_saves_and_switches_to_menu() -> void:
	var double: SceneSwitchDouble = SceneSwitchDouble.new(self, _main)
	_main.change_scene = double.as_callable()
	var writes: int = _store.write_count
	watch_signals(EventBus)
	_hud.menu_pressed.emit()
	(_menu_screen().get_node("%ExitButton") as Button).pressed.emit()
	assert_eq(_store.write_count, writes + 1, "saved first")
	assert_signal_emitted_with_parameters(EventBus, "game_saved", [SaveManager.REASON_EXIT_TO_MENU])
	assert_eq(double.switched.size(), 1, "one scene change")
	assert_true(double.switched[0] is MainMenu, "to the main menu")
	await wait_process_frames(3)
	assert_false(is_instance_valid(_main), "Main is freed whole")
	assert_eq(get_tree().get_nodes_in_group(Robot.PLAYER_GROUP).size(), 0, "no robot left")
	assert_eq(get_tree().get_nodes_in_group(SonarTargetComponent.GROUP).size(), 0, "no enemy, box or item left")
	var persistent: Array[Node] = get_tree().get_nodes_in_group(SaveDocuments.PERSISTENT_GROUP)
	assert_eq(persistent, [GameManager] as Array[Node], "no owner of the game left but GameManager")
	assert_eq(GameManager.get_world_id(), "", "GameManager forgot the World")
	assert_false(SaveManager.has_world(), "SaveManager too")
	assert_true(is_instance_valid(double.get_current()) and double.get_current().is_inside_tree(), "the menu shows")
	double.free_current()


func test_r_020_30_failed_exit_save_stays() -> void:
	var double: SceneSwitchDouble = SceneSwitchDouble.new(self, _main)
	_main.change_scene = double.as_callable()
	_store.fail_writes = true
	_hud.menu_pressed.emit()
	(_menu_screen().get_node("%ExitButton") as Button).pressed.emit()
	assert_eq(double.switched.size(), 0, "no scene change")
	assert_true(_ui_manager.is_open(GameMenuScreen.SCREEN_ID), "the game menu stays open")
	assert_true(SaveManager.has_world(), "the World is still played")
	assert_true(ToastTestSupport.texts(_hud).has(tr(SaveManager.ERR_SAVE_FAILED)), "with the save error")
	assert_push_error("could not be saved")
	_store.fail_writes = false


func test_r_020_32_not_during_travel() -> void:
	_loader().travel_to(GREEN_ZONE_ID)
	_main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_false(_ui_manager.is_modal_open(), "going to the background during a travel opens nothing")
	await wait_for_signal(_loader().travel_finished, TRAVEL_TIMEOUT_S)
	assert_false(_is_frozen(), "and the game runs after it")
