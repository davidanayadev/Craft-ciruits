extends GutTest
## WorldListScreen and WorldRow (spec 020 §3.2, plan D5, D6, D26): a row per
## World with its name and date, newest first, the notice of a newer World,
## "New world" disabled with its text at the maximum, and requests only.
## Covers R-020-11, R-020-12, R-020-15, R-020-18 and R-020-47 (closing).

const SCREEN_SCENE := preload("res://scenes/menu/world_list_screen.tscn")
const MENU_SCREENS_PATH := "res://resources/ui/menu_screens.tres"

var _store: MemorySaveStore
var _screen: WorldListScreen


func before_each() -> void:
	_store = SaveTestSupport.reset()
	SaveManager.load_profile()


func after_each() -> void:
	SaveTestSupport.reset()


func _open() -> void:
	_screen = SCREEN_SCENE.instantiate() as WorldListScreen
	add_child_autofree(_screen)
	_screen.setup({})
	watch_signals(_screen)


## A World written with a save time and a number; returns its id.
func _put_world(saved_at: int, number: int, newer: bool = false) -> String:
	SaveManager.create_world(number)
	var world_id: String = GameManager.get_world_id()
	SaveManager.close_world()
	var file: String = "world_" + world_id
	var document: Dictionary = SaveCodec.decode(_store.get_bytes(file, ISaveStore.Copy.MAIN))
	document[SaveDocuments.KEY_SAVED_AT] = saved_at
	document[SaveDocuments.KEY_NUMBER] = number
	if newer:
		document[SaveMigrations.VERSION_KEY] = SaveMigrations.WORLD_VERSION + 1
	_store.put(file, ISaveStore.Copy.MAIN, SaveCodec.encode(document))
	return world_id


func _label(row: WorldRow, unique_name: String) -> Label:
	return row.get_node("%" + unique_name) as Label


func _button(node: Node, unique_name: String) -> Button:
	return node.get_node("%" + unique_name) as Button


func test_r_020_11_rows_show_name_and_date() -> void:
	_put_world(1_000_000, 1)
	_put_world(2_000_000, 2)
	_open()
	var rows: Array[WorldRow] = _screen.get_rows()
	assert_eq(rows.size(), 2, "a row per World")
	if rows.size() != 2:
		return
	var offset: int = GameManager.get_time_service().utc_offset_minutes()
	assert_eq(_label(rows[0], "NameLabel").text, tr(&"WORLD_NAME_NUMBER") % 2, "newest first: World 2")
	assert_eq(_label(rows[0], "DateLabel").text, WorldListRules.format_saved_at(2_000_000, offset), "its date")
	assert_eq(_label(rows[1], "NameLabel").text, tr(&"WORLD_NAME_NUMBER") % 1, "then World 1")


func test_r_020_12_play_requests_that_world() -> void:
	var world_id: String = _put_world(1_000, 1)
	_open()
	_button(_screen.get_rows()[0], "PlayButton").pressed.emit()
	assert_signal_emitted_with_parameters(_screen, "play_requested", [world_id])


func test_r_020_17_delete_requests_discard() -> void:
	var world_id: String = _put_world(1_000, 1)
	_open()
	_button(_screen.get_rows()[0], "DeleteButton").pressed.emit()
	assert_signal_emitted(_screen, "discard_requested")
	var parameters: Array = get_signal_parameters(_screen, "discard_requested")
	var world: WorldSummary = parameters[0]
	assert_eq(world.world_id, world_id, "that World")
	assert_eq(_store.list_world_ids().size(), 1, "the list deletes nothing itself")


func test_r_020_15_new_disabled_with_text() -> void:
	_put_world(1_000, 1)
	_open()
	assert_true(_button(_screen, "NewWorldButton").disabled, "the demo holds one World")
	var limit: Label = _screen.get_node("%LimitLabel") as Label
	assert_true(limit.visible, "and says why")
	assert_eq(limit.text, String(SaveManager.MSG_WORLD_LIMIT))


func test_r_020_15_new_enabled_below_max() -> void:
	_open()
	assert_false(_button(_screen, "NewWorldButton").disabled, "no World: one can be created")
	assert_false((_screen.get_node("%LimitLabel") as Label).visible, "no text")
	_button(_screen, "NewWorldButton").pressed.emit()
	assert_signal_emitted(_screen, "new_world_requested")


func test_r_020_18_newer_row_shows_notice() -> void:
	_put_world(1_000, 1, true)
	_open()
	var row: WorldRow = _screen.get_rows()[0]
	assert_true(_label(row, "NewerLabel").visible, "the notice of R-010-55")
	assert_eq(_label(row, "NewerLabel").text, String(SaveManager.MSG_SAVE_NEWER_VERSION))
	assert_false(_button(row, "PlayButton").visible, "not playable")
	assert_true(_button(row, "DeleteButton").visible, "but it can be set aside")


func test_r_020_17_refresh_after_discard() -> void:
	var world_id: String = _put_world(1_000, 1)
	_open()
	SaveManager.discard_world(world_id)
	_screen.refresh()
	assert_eq(_screen.get_rows().size(), 0, "the row goes")
	assert_false(_button(_screen, "NewWorldButton").disabled, "and creating is possible again")


func test_r_020_47_back_and_outside_close() -> void:
	_open()
	_button(_screen, "BackButton").pressed.emit()
	assert_signal_emitted(_screen, "close_requested", "Back")
	assert_true(_screen.closes_on_outside_tap, "a tap outside")


func test_r_020_47_menu_catalog() -> void:
	var catalog: UIScreenCatalog = load(MENU_SCREENS_PATH) as UIScreenCatalog
	for screen_id: StringName in [WorldListScreen.SCREEN_ID, OptionsScreen.SCREEN_ID, ConfirmScreen.SCREEN_ID]:
		assert_true(catalog.screens.has(screen_id), "%s is in menu_screens.tres" % screen_id)
