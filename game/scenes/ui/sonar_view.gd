class_name SonarView
extends Control
## The HUD's sonar (spec 018): a circle with the player in green at its centre
## (R-018-15). A pulse draws a sweep from the centre to the edge and the marks
## of that moment, red for enemies and yellow for loot, which stay where they
## were and fade out (R-018-18); while the cooldown runs an arc shows how much
## is left (R-018-17). It processes only while it animates and reads no game
## state (R-018-04). A tap or click on it only reports pressed: the HUD sends it
## to PlayerInput, and the touch never reaches the joystick (R-018-20).

## The sonar was tapped or clicked.
signal pressed

## Seconds the sweep takes from the centre to the edge; UI time, not balance.
@export var sweep_s: float = 0.6
## Presentation colours.
@export var background_color: Color = Color(0.02, 0.1, 0.06, 0.65)
@export var ring_color: Color = Color(0.3, 0.9, 0.5, 0.8)
@export var player_color: Color = Color(0.3, 1.0, 0.45, 1.0)
@export var enemy_color: Color = Color(0.95, 0.2, 0.15, 1.0)
@export var loot_color: Color = Color(1.0, 0.85, 0.15, 1.0)
@export var cooldown_color: Color = Color(1.0, 1.0, 1.0, 0.45)
## Radius of a mark and of the player dot, in pixels; presentation.
@export var mark_radius: float = 9.0

var _marks: Array[Vector2] = []
var _mark_categories: Array[SonarContact.Category] = []
var _sweep_left: float = 0.0
var _fade_s: float = 0.0
var _fade_left: float = 0.0
var _cooldown_left: float = 0.0
var _cooldown_total: float = 0.0


func _ready() -> void:
	set_process(false)


func _gui_input(event: InputEvent) -> void:
	# A touch arrives as an emulated left click, so only that is read: once per tap.
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		accept_event()
		pressed.emit()


func _process(delta: float) -> void:
	advance(delta)


## Marks every contact where it was at the pulse, converted by SonarRules, and
## starts the sweep and the fade (R-018-18).
func show_pulse(
	contacts: Array[SonarContact], origin: Vector3, camera_yaw: float, range_m: float, fade_s: float
) -> void:
	_marks.clear()
	_mark_categories.clear()
	for contact: SonarContact in contacts:
		var point: Vector2 = SonarRules.to_sonar_point(contact.world_position, origin, camera_yaw, range_m)
		_marks.append(point.limit_length(1.0))
		_mark_categories.append(contact.category)
	_sweep_left = sweep_s
	_fade_s = fade_s
	_fade_left = fade_s
	set_process(true)
	queue_redraw()


## Shows the cooldown left as an arc; 0 hides it (R-018-17).
func show_cooldown(remaining_s: float, total_s: float) -> void:
	_cooldown_left = remaining_s
	_cooldown_total = total_s
	queue_redraw()


## Advances the sweep and the fade by delta seconds; _process calls it while
## animating, and it stops processing when both end.
func advance(delta: float) -> void:
	_sweep_left = maxf(_sweep_left - delta, 0.0)
	_fade_left = maxf(_fade_left - delta, 0.0)
	if not is_animating():
		_marks.clear()
		_mark_categories.clear()
		set_process(false)
	queue_redraw()


func is_animating() -> bool:
	return _sweep_left > 0.0 or _fade_left > 0.0


## Mark points in sonar radii (-1..1, -y = top); for tests.
func get_marks() -> Array[Vector2]:
	return _marks.duplicate()


## Alpha of the marks now: 1 at the pulse, 0 when the fade ends.
func get_mark_alpha() -> float:
	return _fade_left / _fade_s if _fade_s > 0.0 else 0.0


## Fraction of the cooldown left, 0 when ready.
func get_cooldown_fraction() -> float:
	return _cooldown_left / _cooldown_total if _cooldown_total > 0.0 else 0.0


func _draw() -> void:
	var centre: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5
	draw_circle(centre, radius, background_color)
	draw_arc(centre, radius - 1.0, 0.0, TAU, 64, ring_color, 2.0)
	if _sweep_left > 0.0 and sweep_s > 0.0:
		draw_arc(centre, radius * (1.0 - _sweep_left / sweep_s), 0.0, TAU, 64, ring_color, 3.0)
	var alpha: float = get_mark_alpha()
	for index: int in _marks.size():
		var colour: Color = enemy_color if _mark_categories[index] == SonarContact.Category.ENEMY else loot_color
		colour.a *= alpha
		draw_circle(centre + _marks[index] * (radius - mark_radius), mark_radius, colour)
	draw_circle(centre, mark_radius, player_color)
	var fraction: float = get_cooldown_fraction()
	if fraction > 0.0:
		draw_arc(centre, radius - 6.0, -PI * 0.5, -PI * 0.5 + TAU * fraction, 48, cooldown_color, 6.0)
