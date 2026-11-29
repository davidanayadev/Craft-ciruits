extends GutTest
## The notice list of the HUD across a save and a load (spec 018), in the main
## scene: loading a World emits only state signals, so it adds no notice even
## with low battery, a high level and memories learned (R-018-31), and the list
## lives in memory only: it is not saved and every start begins empty (R-018-32).

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TRAVEL_TIMEOUT_S := 10.0
const SAVED_LEVEL := 6


func before_each() -> void:
	GameManager.clear_visit_counts()
	SaveTestSupport.start_world()


func after_each() -> void:
	GameManager.clear_visit_counts()
	SaveTestSupport.reset()


func _start_main() -> Node:
	var main: Node = MAIN_SCENE.instantiate()
	add_child_autofree(main)
	var loader: ZoneLoader = main.get_node("%ZoneLoader") as ZoneLoader
	if loader.is_travelling():
		await wait_for_signal(loader.travel_finished, TRAVEL_TIMEOUT_S)
	return main


func _hud(main: Node) -> Hud:
	return main.get_node("%Hud") as Hud


func _robot(main: Node) -> Robot:
	return main.get_node("%Robot") as Robot


## A World with a high level, its memories and a low battery, saved; the first
## Main had notices of its own. Returns the Main that loaded it.
func _reload_with_progress() -> Node:
	var first: Node = await _start_main()
	var robot: Robot = _robot(first)
	robot.experience.add_xp(robot.chassis_levels.get_xp_required(SAVED_LEVEL))
	var threshold: float = robot.battery.get_maximum() * robot.battery.config.low_threshold_ratio
	robot.battery.consume(robot.battery.get_current() - threshold + 5.0)
	assert_gt(_hud(first).get_notice_log().get_entries().size(), 0, "the first session had notices")
	assert_true(SaveManager.save_game(SaveManager.REASON_CLOSE).ok, "the World is saved")
	# One Main at a time: a save collects every persistent node of the tree.
	first.queue_free()
	await wait_process_frames(1)
	return await _start_main()


func test_r_018_31_loading_adds_no_notice() -> void:
	var second: Node = await _reload_with_progress()
	var robot: Robot = _robot(second)
	assert_eq(robot.experience.get_level(), SAVED_LEVEL, "the level was loaded")
	assert_gt(robot.engrams.get_learned().size(), 0, "with its memories")
	assert_true(robot.battery.is_low(), "and the low battery")
	assert_eq(_hud(second).get_notice_log().get_entries().size(), 0, "loading added no notice")
	assert_false((_hud(second).get_node("%MenuBadge") as Label).visible, "no badge")


func test_r_018_32_notices_not_saved_and_empty_at_start() -> void:
	var second: Node = await _reload_with_progress()
	var hud: Hud = _hud(second)
	assert_eq(hud.get_notice_log().get_unread_count(), 0, "nothing unread at start")
	assert_eq(hud.get_notice_log().get_entries().size(), 0, "an empty list at start")
	assert_false(hud.is_in_group(&"persistent"), "the HUD is not saved")
	for node: Node in get_tree().get_nodes_in_group(&"persistent"):
		assert_false(hud.is_ancestor_of(node), "%s under the HUD is not saved" % node.name)


## Loading is state only (R-019-10): no SUCCESS, WARNING or INFO toast comes from
## the same setup as R-018-31. FEEDBACK toasts are not expected here, so none shows.
func test_r_019_10_loading_shows_no_toast() -> void:
	var second: Node = await _reload_with_progress()
	assert_true(ToastTestSupport.entries(_hud(second)).is_empty(), "loading raised no toast")
