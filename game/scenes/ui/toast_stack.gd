class_name ToastStack
extends VBoxContainer
## The toasts of the HUD (spec 019, R-019-04, R-019-06): owns a ToastQueue and
## paints its shown toasts top to bottom into config.max_visible views made
## once (plan D5). Processes only while there are toasts, like DamageFlash, and
## never reads game state. Never takes input (R-019-08).

const VIEW_SCENE := preload("res://scenes/ui/toast_view.tscn")

@export var config: ToastConfigData

var _queue: ToastQueue = null
var _views: Array[ToastView] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(false)
	if config == null:
		push_error("ToastStack '%s': config must be assigned." % name)
		config = ToastConfigData.new()
	_queue = ToastQueue.new(config.max_visible)
	_queue.changed.connect(_render)
	custom_minimum_size.x = config.width
	add_theme_constant_override(&"separation", config.separation)
	for i: int in maxi(config.max_visible, 1):
		var view: ToastView = VIEW_SCENE.instantiate() as ToastView
		add_child(view)
		view.set_font_size(config.font_size)
		_views.append(view)


func _process(delta: float) -> void:
	advance(delta)


## No style for the severity → push_error (from get_style), nothing shown.
func show_toast(key: StringName, args: Array, severity: NoticeCatalogData.Severity) -> void:
	var style: ToastStyleData = config.get_style(severity)
	if style == null:
		return
	_queue.push(key, args, severity, style.duration_s)
	set_process(not _queue.is_empty())


func clear() -> void:
	_queue.clear()
	set_process(false)


## Called by _process; public so tests drive the time, like DamageFlash.advance.
func advance(delta: float) -> void:
	_queue.advance(delta)
	if _queue.is_empty():
		set_process(false)


## Top to bottom.
func get_shown() -> Array[ToastEntry]:
	return _queue.get_shown()


func _render() -> void:
	var shown: Array[ToastEntry] = _queue.get_shown()
	for i: int in _views.size():
		if i < shown.size():
			_views[i].show_entry(shown[i], config.get_style(shown[i].severity))
		else:
			_views[i].visible = false
