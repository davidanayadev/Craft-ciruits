class_name SonarTargetComponent
extends Node3D
## Marks its owner as something the sonar can show (spec 018, R-018-19): the
## entity declares its own category, so the sonar never names an entity class.
## It joins GROUP while in the tree; a pooled entity out of the tree is not in it.

const GROUP := &"sonar_targets"

@export var category: SonarContact.Category = SonarContact.Category.ENEMY
## Optional: a dead owner is not detectable.
@export var health: HealthComponent


func _enter_tree() -> void:
	add_to_group(GROUP)


func _exit_tree() -> void:
	remove_from_group(GROUP)


## In the tree, not queued for deletion and, with health, alive.
func is_detectable() -> bool:
	if not is_inside_tree() or is_queued_for_deletion():
		return false
	return health == null or not health.is_dead()
