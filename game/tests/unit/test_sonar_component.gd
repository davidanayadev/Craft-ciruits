extends GutTest
## SonarComponent (spec 018): the robot's pulse and its cooldown. Everything
## comes by parameter (input blocked, battery depleted, candidates), so it runs
## without a robot. Covers R-018-16, R-018-17, R-018-18 (contacts), R-018-19
## and R-018-21 (ready after reset).

const SONAR_PATH := "res://resources/config/sonar.tres"
const SONAR_SCRIPTS: PackedStringArray = [
	"res://scripts/components/sonar_component.gd",
	"res://scripts/components/sonar_target_component.gd",
	"res://scripts/systems/sonar_rules.gd",
	"res://scripts/data/sonar_contact.gd",
	"res://scenes/ui/sonar_view.gd",
]
const FORBIDDEN_NAMES: PackedStringArray = ["Enemy", "LootBox", "DroppedItem", "Zone"]

var _sonar: SonarComponent
var _config: SonarConfigData
var _no_candidates: Array[Node] = []


func before_each() -> void:
	_config = load(SONAR_PATH) as SonarConfigData
	_sonar = SonarComponent.new()
	_sonar.config = _config
	add_child_autofree(_sonar)


func _target(category: SonarContact.Category, at: Vector3) -> SonarTargetComponent:
	var target: SonarTargetComponent = SonarTargetComponent.new()
	target.category = category
	add_child_autofree(target)
	target.global_position = at
	return target


func _pulse() -> ActionResult:
	return _sonar.request_pulse(Vector3.ZERO, _no_candidates, false, false)


func test_r_018_16_pulse_starts_cooldown_and_reports_cost() -> void:
	watch_signals(_sonar)
	assert_true(_sonar.is_ready(), "a new sonar is ready")
	assert_true(_pulse().ok, "the pulse leaves")
	assert_signal_emitted(_sonar, "pulsed", "the fact")
	var params: Array = get_signal_parameters(_sonar, "pulsed")
	var cost: float = params[0]
	assert_eq(cost, _config.pulse_cost, "the pulse cost of BALANCE §11")
	assert_false(_sonar.is_ready(), "the cooldown started")
	assert_eq(_sonar.get_cooldown_left(), _config.cooldown_s, "the full cooldown")


func test_r_018_17_no_pulse_on_cooldown_blocked_or_depleted() -> void:
	watch_signals(_sonar)
	assert_false(_sonar.request_pulse(Vector3.ZERO, _no_candidates, true, false).ok, "blocked")
	assert_false(_sonar.request_pulse(Vector3.ZERO, _no_candidates, false, true).ok, "depleted")
	assert_signal_not_emitted(_sonar, "pulsed", "no pulse while blocked or depleted")
	assert_true(_sonar.is_ready(), "a refused pulse starts no cooldown")
	_pulse()
	_sonar.tick(_config.cooldown_s * 0.5)
	var again: ActionResult = _pulse()
	assert_false(again.ok, "on cooldown")
	assert_eq(again.error_key, ActionResult.ERR_INVALID_REQUEST, "no message key (R-018-17)")
	assert_signal_emit_count(_sonar, "pulsed", 1, "only the first pulse")
	_sonar.tick(_config.cooldown_s)
	assert_true(_pulse().ok, "ready again")


func test_r_018_17_cooldown_changed_while_running() -> void:
	_pulse()
	watch_signals(_sonar)
	_sonar.tick(1.0)
	assert_signal_emitted_with_parameters(
		_sonar, "cooldown_changed", [_config.cooldown_s - 1.0, _config.cooldown_s]
	)
	_sonar.tick(_config.cooldown_s)
	assert_signal_emitted_with_parameters(_sonar, "cooldown_changed", [0.0, _config.cooldown_s])
	var count: int = get_signal_emit_count(_sonar, "cooldown_changed")
	_sonar.tick(1.0)
	assert_signal_emit_count(_sonar, "cooldown_changed", count, "nothing once ready")


func test_r_018_18_contacts_in_range_by_category() -> void:
	var origin: Vector3 = Vector3(2.0, 0.0, 2.0)
	var near_enemy: SonarTargetComponent = _target(
		SonarContact.Category.ENEMY, origin + Vector3(5.0, 0.0, 0.0)
	)
	var near_loot: SonarTargetComponent = _target(
		SonarContact.Category.LOOT, origin + Vector3(0.0, 1.0, -8.0)
	)
	var far_enemy: SonarTargetComponent = _target(
		SonarContact.Category.ENEMY, origin + Vector3(_config.range_m + 1.0, 0.0, 0.0)
	)
	var other: Node = Node.new()
	add_child_autofree(other)
	var candidates: Array[Node] = [near_enemy, near_loot, far_enemy, other]
	watch_signals(_sonar)
	_sonar.request_pulse(origin, candidates, false, false)
	var params: Array = get_signal_parameters(_sonar, "pulsed")
	var pulse_origin: Vector3 = params[1]
	assert_eq(pulse_origin, origin, "the origin of the pulse")
	var contacts: Array[SonarContact] = params[2]
	assert_eq(contacts.size(), 2, "only sonar targets in range")
	if contacts.size() != 2:
		return
	assert_eq(contacts[0].category, SonarContact.Category.ENEMY, "the enemy")
	assert_eq(contacts[0].world_position, near_enemy.global_position, "where it was")
	assert_eq(contacts[1].category, SonarContact.Category.LOOT, "the loot")


func test_r_018_18_dead_target_not_marked() -> void:
	var health: HealthComponent = HealthComponent.new()
	add_child_autofree(health)
	health.reset(5)
	health.take_damage(5)
	var dead: SonarTargetComponent = _target(SonarContact.Category.ENEMY, Vector3(1.0, 0.0, 0.0))
	dead.health = health
	var candidates: Array[Node] = [dead]
	watch_signals(_sonar)
	_sonar.request_pulse(Vector3.ZERO, candidates, false, false)
	var contacts: Array[SonarContact] = get_signal_parameters(_sonar, "pulsed")[2]
	assert_eq(contacts.size(), 0, "a dead enemy is not marked")


func test_r_018_19_sources_do_not_name_entity_classes() -> void:
	var regex: RegEx = RegEx.new()
	for path: String in SONAR_SCRIPTS:
		var script: GDScript = load(path) as GDScript
		assert_not_null(script, "%s loads" % path)
		if script == null:
			continue
		for word: String in FORBIDDEN_NAMES:
			regex.compile("\\b%s\\b" % word)
			assert_null(regex.search(script.source_code), "%s never names '%s'" % [path, word])


func test_r_018_21_reset_makes_it_ready() -> void:
	_pulse()
	watch_signals(_sonar)
	_sonar.reset()
	assert_true(_sonar.is_ready(), "ready after a reset")
	assert_signal_emitted_with_parameters(_sonar, "cooldown_changed", [0.0, _config.cooldown_s])
	_sonar.reset()
	assert_signal_emit_count(_sonar, "cooldown_changed", 1, "an idle reset says nothing")


func test_r_018_21_missing_config_reports_error() -> void:
	var sonar: SonarComponent = SonarComponent.new()
	add_child_autofree(sonar)
	assert_push_error("config")
	assert_false(
		sonar.request_pulse(Vector3.ZERO, _no_candidates, false, false).ok, "no pulse without config"
	)
