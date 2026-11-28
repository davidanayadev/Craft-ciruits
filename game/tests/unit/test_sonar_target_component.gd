extends GutTest
## SonarTargetComponent (spec 018): an entity declares itself as a sonar target
## with its category (R-018-19). Only targets in the tree are in its group, and
## a dead owner is not detectable.

const SCENES: Dictionary[String, SonarContact.Category] = {
	"res://scenes/entities/zombie.tscn": SonarContact.Category.ENEMY,
	"res://scenes/entities/hostile_robot.tscn": SonarContact.Category.ENEMY,
	"res://scenes/entities/loot_box.tscn": SonarContact.Category.LOOT,
	"res://scenes/entities/dropped_item.tscn": SonarContact.Category.LOOT,
}


func _target(category: SonarContact.Category) -> SonarTargetComponent:
	var target: SonarTargetComponent = SonarTargetComponent.new()
	target.category = category
	return target


func test_r_018_19_joins_group_only_in_tree() -> void:
	var target: SonarTargetComponent = _target(SonarContact.Category.LOOT)
	assert_false(target.is_in_group(SonarTargetComponent.GROUP), "not in the group out of the tree")
	assert_false(target.is_detectable(), "not detectable out of the tree")
	add_child(target)
	assert_true(target.is_in_group(SonarTargetComponent.GROUP), "in the group in the tree")
	assert_true(target.is_detectable(), "detectable")
	remove_child(target)
	assert_false(
		get_tree().get_nodes_in_group(SonarTargetComponent.GROUP).has(target),
		"a pooled target out of the tree is not found"
	)
	target.free()


func test_r_018_19_dead_owner_not_detectable() -> void:
	var health: HealthComponent = HealthComponent.new()
	add_child_autofree(health)
	health.reset(10)
	var target: SonarTargetComponent = _target(SonarContact.Category.ENEMY)
	target.health = health
	add_child_autofree(target)
	assert_true(target.is_detectable(), "alive")
	health.take_damage(10)
	assert_false(target.is_detectable(), "dead")


func test_r_018_19_queued_for_deletion_not_detectable() -> void:
	var target: SonarTargetComponent = _target(SonarContact.Category.LOOT)
	add_child(target)
	target.queue_free()
	assert_false(target.is_detectable(), "queued for deletion")


func test_r_018_19_entity_scenes_declare_their_category() -> void:
	for path: String in SCENES:
		var scene: PackedScene = load(path) as PackedScene
		assert_not_null(scene, "%s loads" % path)
		if scene == null:
			continue
		var root: Node = scene.instantiate()
		var targets: Array[Node] = root.find_children("*", "SonarTargetComponent", true, false)
		assert_eq(targets.size(), 1, "%s has one sonar target" % path)
		if targets.size() == 1:
			var target: SonarTargetComponent = targets[0] as SonarTargetComponent
			assert_eq(target.category, SCENES[path], "%s category" % path)
			if SCENES[path] == SonarContact.Category.ENEMY:
				assert_not_null(target.health, "%s: an enemy's target knows its health" % path)
		root.free()
