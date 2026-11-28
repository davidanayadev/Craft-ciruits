class_name NoticeEntry
extends RefCounted
## One notice of the game menu list (spec 018): a translation key, its
## arguments already translated (plan 012 D18) and whether it was read.

var key: StringName
var args: Array
var read: bool


func _init(notice_key: StringName = &"", notice_args: Array = [], is_read: bool = false) -> void:
	key = notice_key
	args = notice_args
	read = is_read
