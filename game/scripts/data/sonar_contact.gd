class_name SonarContact
extends RefCounted
## One mark of a sonar pulse (spec 018): what kind of thing and where it was at
## the moment of the pulse; the mark never follows it (R-018-18).

## What a sonar target is (R-018-19); here, in the data layer, so data does not
## depend on a component.
enum Category { ENEMY, LOOT }

var category: Category
var world_position: Vector3


func _init(contact_category: Category = Category.ENEMY, at: Vector3 = Vector3.ZERO) -> void:
	category = contact_category
	world_position = at
