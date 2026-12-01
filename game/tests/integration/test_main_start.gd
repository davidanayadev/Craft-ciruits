extends GutTest
## How Main starts a game (spec 020, plan D2, D3): the World the main menu
## asked for, a new one, or the latest; the loading screen covers it until the
## robot stands in its zone. Covers R-020-03, R-020-10, R-020-12 (Main's side).
## A file of its own: test_main_scene starts its Main in before_each.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TRAVEL_TIMEOUT_S := 10.0
const FIRST_SEED := 111
const SECOND_SEED := 222

var _store: MemorySaveStore
var _main: Main


func before_each() -> void:
	GameManager.clear_visit_counts()
	_store = SaveTestSupport.reset()


func after_each() -> void:
	GameManager.clear_visit_counts()
	SaveTestSupport.reset()


## Instantiates Main with what the menu would set before it enters the tree.
func _start(world_id: String, new_world: bool) -> void:
	_main = MAIN_SCENE.instantiate() as Main
	_main.start_world_id = world_id
	_main.start_new_world = new_world
	add_child_autofree(_main)


func _loader() -> ZoneLoader:
	return _main.get_node("%ZoneLoader") as ZoneLoader


func _await_travel() -> void:
	if _loader().is_travelling():
		await wait_for_signal(_loader().travel_finished, TRAVEL_TIMEOUT_S)


## Two Worlds written with a full-game store; returns their ids, oldest first.
func _two_worlds() -> Array[String]:
	var store: FakeStore = FakeStore.new()
	store.entitlements.append(DataRegistry.get_catalog().world_limits.full_game_entitlement)
	GameManager.use_entitlement_store(store)
	SaveManager.load_profile()
	SaveManager.create_world(FIRST_SEED)
	var first: String = GameManager.get_world_id()
	SaveManager.create_world(SECOND_SEED)
	var second: String = GameManager.get_world_id()
	# Both are written within the same second: their save times are set apart.
	_set_saved_at(first, 1000)
	_set_saved_at(second, 2000)
	SaveManager.close_world()
	return [first, second]


func _set_saved_at(world_id: String, saved_at: int) -> void:
	var file: String = "world_" + world_id
	var document: Dictionary = SaveCodec.decode(_store.get_bytes(file, ISaveStore.Copy.MAIN))
	document[SaveDocuments.KEY_SAVED_AT] = saved_at
	_store.put(file, ISaveStore.Copy.MAIN, SaveCodec.encode(document))


func test_r_020_03_new_world_starts_in_base() -> void:
	_start("", true)
	await _await_travel()
	assert_true(SaveManager.has_world(), "a World is played")
	assert_eq(_store.list_world_ids().size(), 1, "written at once")
	assert_eq(_store.list_world_ids()[0], GameManager.get_world_id(), "the new one")
	assert_eq(GameManager.get_world_number(), 1, "World 1")
	assert_true(_loader().get_current_zone() is BaseZone, "it starts in the base")


func test_r_020_12_starts_requested_world() -> void:
	var ids: Array[String] = _two_worlds()
	_start(ids[0], false)
	await _await_travel()
	assert_eq(GameManager.get_world_id(), ids[0], "the requested World, not the latest")
	assert_eq(GameManager.get_world_seed(), FIRST_SEED, "with its seed")
	assert_eq(_store.list_world_ids().size(), 2, "the other one untouched")


func test_r_020_02_empty_id_starts_latest() -> void:
	var ids: Array[String] = _two_worlds()
	_start("", false)
	await _await_travel()
	assert_eq(GameManager.get_world_id(), ids[1], "the latest saved")


func test_r_020_10_loading_covers_until_in_zone() -> void:
	var ids: Array[String] = _two_worlds()
	_start(ids[0], false)
	var loading: LoadingScreen = _main.get_node("%LoadingScreen") as LoadingScreen
	assert_true(loading.is_showing(), "covered from the first frame Main is in the tree")
	assert_true(_loader().is_travelling(), "while it travels")
	await _await_travel()
	assert_false(loading.is_showing(), "gone once the robot stands in its zone")
	assert_not_null(_loader().get_current_zone(), "a zone is loaded")
	assert_eq(loading.get_progress(), 1.0, "the bar reached the end")


func test_r_020_29_change_scene_set_before_ready_stays() -> void:
	SaveManager.load_profile()
	SaveManager.create_world(FIRST_SEED)
	var double: SceneSwitchDouble = SceneSwitchDouble.new(self, null)
	_main = MAIN_SCENE.instantiate() as Main
	_main.change_scene = double.as_callable()
	add_child_autofree(_main)
	assert_eq(_main.change_scene, double.as_callable(), "a double given before _ready is kept")
	await _await_travel()


func test_r_020_29_change_scene_defaults_to_the_tree() -> void:
	SaveManager.load_profile()
	SaveManager.create_world(FIRST_SEED)
	_start("", false)
	assert_true(_main.change_scene.is_valid(), "set in _ready")
	assert_eq(_main.change_scene.get_method(), &"change_scene_to_node", "the real scene change")
	await _await_travel()


func test_r_020_14_refused_creation_returns_to_menu() -> void:
	SaveManager.load_profile()
	SaveManager.create_world(FIRST_SEED)
	var kept: String = GameManager.get_world_id()
	var kept_bytes: PackedByteArray = _store.get_bytes("world_" + kept, ISaveStore.Copy.MAIN)
	SaveManager.close_world()
	var double: SceneSwitchDouble = SceneSwitchDouble.new(self, null)
	double.adds_next = false
	_main = MAIN_SCENE.instantiate() as Main
	_main.start_new_world = true
	_main.change_scene = double.as_callable()
	add_child_autofree(_main)
	await wait_process_frames(2)
	assert_eq(double.switched.size(), 1, "back to the menu")
	var menu: MainMenu = double.switched[0] as MainMenu if double.switched.size() == 1 else null
	assert_not_null(menu, "a MainMenu")
	if menu != null:
		assert_eq(menu.start_notice, SaveManager.MSG_WORLD_LIMIT, "that says why")
	assert_false(SaveManager.has_world(), "no World is played")
	assert_eq(_store.list_world_ids(), PackedStringArray([kept]), "the other World stays")
	assert_eq(_store.get_bytes("world_" + kept, ISaveStore.Copy.MAIN), kept_bytes, "untouched")
	assert_push_error("limit")
	double.free_switched()


func test_r_020_31_new_game_starts_without_notices() -> void:
	SaveManager.load_profile()
	SaveManager.create_world(FIRST_SEED)
	_main = MAIN_SCENE.instantiate() as Main
	var double: SceneSwitchDouble = SceneSwitchDouble.new(self, _main)
	_main.change_scene = double.as_callable()
	add_child_autofree(_main)
	await _await_travel()
	var hud: Hud = _main.get_node("%Hud") as Hud
	hud.show_notice(Hud.NOTICE_LEVEL_UP, [2])
	assert_eq(hud.get_notice_log().get_entries().size(), 1, "test setup: a notice in the list")
	(_main.get_node("%GameMenuFlow") as GameMenuFlow).exit_to_menu_requested.emit()
	await wait_process_frames(2)
	var menu: MainMenu = double.get_current() as MainMenu
	assert_not_null(menu, "in the main menu")
	(menu.get_node("%ContinueButton") as Button).pressed.emit()
	await wait_process_frames(2)
	_main = double.get_current() as Main
	assert_not_null(_main, "a new game")
	await _await_travel()
	var new_hud: Hud = _main.get_node("%Hud") as Hud
	assert_eq(new_hud.get_notice_log().get_entries().size(), 0, "the list starts empty")
	assert_eq(ToastTestSupport.entries(new_hud).size(), 0, "and no toast")
	double.free_current()
	await wait_process_frames(2)
