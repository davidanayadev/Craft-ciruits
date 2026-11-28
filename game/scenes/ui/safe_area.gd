class_name SafeArea
extends Control
## Keeps the HUD controls inside the device's safe area (cut-outs, rounded
## corners; spec 018, R-018-05). The only place that asks the display about it,
## in the UI layer (P8). Full screen and IGNORE, like the HUD root: it never
## stops a touch, so the joystick and the attack click still get them.


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


## The rect, in viewport units, the HUD may use. A window that does not fill
## its screen (PC in a window) or an empty safe area → the whole viewport;
## else the safe area's margins inside the screen, scaled from window pixels
## to viewport units. Pure, so it is testable without a device.
static func fit_rect(
	safe_rect: Rect2, screen_rect: Rect2, window_rect: Rect2, viewport_size: Vector2
) -> Rect2:
	var whole: Rect2 = Rect2(Vector2.ZERO, viewport_size)
	if not safe_rect.has_area() or not window_rect.has_area():
		return whole
	if not window_rect.is_equal_approx(screen_rect):
		return whole
	var scale: Vector2 = viewport_size / window_rect.size
	var top_left: Vector2 = (safe_rect.position - screen_rect.position).max(Vector2.ZERO)
	var bottom_right: Vector2 = (screen_rect.end - safe_rect.end).max(Vector2.ZERO)
	return Rect2(top_left * scale, viewport_size - (top_left + bottom_right) * scale)


func _fit() -> void:
	var screen: int = DisplayServer.window_get_current_screen()
	var screen_rect: Rect2 = Rect2(
		DisplayServer.screen_get_position(screen), DisplayServer.screen_get_size(screen)
	)
	var window_rect: Rect2 = Rect2(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
	apply_rect(fit_rect(safe, screen_rect, window_rect, get_viewport_rect().size))


## Places itself on rect, in viewport units, keeping its full-screen anchors.
func apply_rect(rect: Rect2) -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	offset_left = rect.position.x
	offset_top = rect.position.y
	offset_right = rect.end.x - viewport_size.x
	offset_bottom = rect.end.y - viewport_size.y
