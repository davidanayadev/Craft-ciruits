class_name LoadingScreen
extends Control
## Covers the game while ZoneLoader travels (spec 009, R-009-07). It lasts as
## long as the load, with no minimum. Like TransferScreen it is not a UIManager
## screen: Escape and "back" must not close it, and it swallows every touch
## while it shows (R-020-45). Spec 020: a progress bar that never goes back
## (R-020-42) and a random tip, never the last one shown (R-020-43).
## Placeholder look until ACTION_PLAN 4.4.

@export var tips: LoadingTipsData

## randomize()d in _ready; tests replace it with a seeded one.
var rng: RandomNumberGenerator = null

## The last tip shown. Static: Main (and this screen) is freed on "Exit to
## menu" (plan D16); presentation memory, not game state.
static var _last_tip: int = -1

var _progress: float = 0.0
var _tip_key: StringName = &""

@onready var _bar: ProgressBar = %ProgressBar
@onready var _tip: Label = %Tip


func _ready() -> void:
	visible = false
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()


## Tests only: forgets the last tip.
static func reset_last_tip() -> void:
	_last_tip = -1


## Shows at 0 % with a new tip (R-020-42, R-020-43).
func show_loading() -> void:
	_set_shown_progress(0.0)
	_pick_tip()
	visible = true


func hide_loading() -> void:
	visible = false


func is_showing() -> bool:
	return visible


## Clamped to [0, 1]; never below what is shown (R-020-42).
func set_progress(ratio: float) -> void:
	_set_shown_progress(maxf(_progress, clampf(ratio, 0.0, 1.0)))


func get_progress() -> float:
	return _progress


## Empty when there are no tips.
func get_tip_key() -> StringName:
	return _tip_key


func _set_shown_progress(ratio: float) -> void:
	_progress = ratio
	_bar.value = ratio * _bar.max_value


func _pick_tip() -> void:
	var count: int = tips.tips.size() if tips != null else 0
	var index: int = TipRules.next_index(count, _last_tip, rng)
	_tip_key = tips.tips[index] if index >= 0 else &""
	_last_tip = index
	_tip.text = String(_tip_key)
