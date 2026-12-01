class_name SceneSwitchDouble
extends RefCounted
## The change_scene of tests (spec 020, plan D3): imitates
## SceneTree.change_scene_to_node as verified in Godot 4.7.2 (the outgoing
## scene leaves the tree at once and is freed; the new one enters at the end
## of the frame) under a node of the test, so the GUT scene is never replaced.

## Every scene given to change(), in order.
var switched: Array[Node] = []
## False: the new scene is only recorded, never added (a menu test that must
## not start a Main); free_switched() frees what was recorded.
var adds_next: bool = true

var _parent: Node
var _current: Node


## parent: where the new scenes go; current: the scene that leaves first.
func _init(parent: Node, current: Node) -> void:
	_parent = parent
	_current = current


func change(next: Node) -> Error:
	if _current != null and is_instance_valid(_current):
		if _current.is_inside_tree():
			_current.get_parent().remove_child(_current)
		_current.queue_free()
	_current = next
	switched.append(next)
	if adds_next:
		_parent.add_child.call_deferred(next)
	return OK


func as_callable() -> Callable:
	return change


## The scene now in place; the test frees it at the end.
func get_current() -> Node:
	return _current


func free_current() -> void:
	if _current != null and is_instance_valid(_current):
		_current.queue_free()
	_current = null


## Frees every recorded scene that never entered the tree.
func free_switched() -> void:
	for node: Node in switched:
		if is_instance_valid(node) and not node.is_inside_tree():
			node.free()
	switched.clear()
