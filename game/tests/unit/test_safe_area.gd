extends GutTest
## SafeArea (spec 018, R-018-05): the HUD keeps its controls inside the safe
## area the device reports; on a PC window nothing is cut. The rect is a pure
## function of the display's numbers.

const VIEWPORT := Vector2(1920.0, 1080.0)


func test_r_018_05_window_not_filling_screen_is_not_cut() -> void:
	var screen: Rect2 = Rect2(0.0, 0.0, 2560.0, 1440.0)
	var safe: Rect2 = Rect2(0.0, 0.0, 2560.0, 1400.0)  # taskbar
	var window: Rect2 = Rect2(100.0, 100.0, 1280.0, 720.0)
	assert_eq(SafeArea.fit_rect(safe, screen, window, VIEWPORT), Rect2(Vector2.ZERO, VIEWPORT), "whole viewport")


func test_r_018_05_full_screen_margins_scaled_to_viewport() -> void:
	# A 2400x1080 phone in landscape with a 120 px cut-out on the left.
	var screen: Rect2 = Rect2(0.0, 0.0, 2400.0, 1080.0)
	var safe: Rect2 = Rect2(120.0, 0.0, 2280.0, 1080.0)
	var viewport: Vector2 = Vector2(2133.3333, 960.0)
	var rect: Rect2 = SafeArea.fit_rect(safe, screen, screen, viewport)
	var scale: float = viewport.x / screen.size.x
	assert_almost_eq(rect.position.x, 120.0 * scale, 0.01, "left margin in viewport units")
	assert_almost_eq(rect.position.y, 0.0, 0.01, "no top margin")
	assert_almost_eq(rect.end.x, viewport.x, 0.01, "no right margin")
	assert_almost_eq(rect.end.y, viewport.y, 0.01, "no bottom margin")


func test_r_018_05_margins_on_every_side() -> void:
	var screen: Rect2 = Rect2(0.0, 0.0, 1920.0, 1080.0)
	var safe: Rect2 = Rect2(40.0, 10.0, 1840.0, 1050.0)
	var rect: Rect2 = SafeArea.fit_rect(safe, screen, screen, VIEWPORT)
	assert_eq(rect, Rect2(40.0, 10.0, 1840.0, 1050.0), "same units: the safe area itself")


func test_r_018_05_empty_safe_area_is_not_cut() -> void:
	var screen: Rect2 = Rect2(0.0, 0.0, 1920.0, 1080.0)
	assert_eq(SafeArea.fit_rect(Rect2(), screen, screen, VIEWPORT), Rect2(Vector2.ZERO, VIEWPORT), "headless or unknown")


func test_r_018_05_stops_no_touch() -> void:
	var area: SafeArea = SafeArea.new()
	add_child_autofree(area)
	assert_eq(area.mouse_filter, Control.MOUSE_FILTER_IGNORE, "decoration")
	area.apply_rect(Rect2(Vector2(40.0, 0.0), area.get_viewport_rect().size - Vector2(40.0, 0.0)))
	assert_eq(area.offset_left, 40.0, "moved in from the left")
	assert_eq(area.offset_right, 0.0, "not from the right")
