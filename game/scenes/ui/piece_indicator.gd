class_name PieceIndicator
extends VBoxContainer
## One equipment slot in the HUD (spec 018, R-018-08): the icon of the piece
## and its DurabilityBar, the same colour rule as the equipment panel; without
## a piece, the dimmed outline of its slot and no bar. Presentation only: the
## HUD tells it what to show.

## Outline of the slot when nothing is equipped.
@export var empty_icon: Texture2D
## Tint of the empty outline; presentation.
@export var empty_tint: Color = Color(1.0, 1.0, 1.0, 0.35)

var _maximum: int = 0

@onready var _icon: TextureRect = %Icon
@onready var _bar: DurabilityBar = %Bar


## null shows the empty slot.
func show_piece(piece: ItemStack) -> void:
	if piece == null:
		_maximum = 0
		_icon.texture = empty_icon
		_icon.modulate = empty_tint
		_bar.visible = false
		return
	var data: PieceData = piece.item as PieceData
	_maximum = data.durability_max
	_icon.texture = data.icon
	_icon.modulate = Color.WHITE
	_bar.visible = true
	_bar.show_durability(piece.durability, _maximum)


## The durability of the piece shown; nothing while the slot is empty.
func show_durability(durability: int) -> void:
	if _maximum <= 0:
		return
	_bar.show_durability(durability, _maximum)


func get_bar() -> DurabilityBar:
	return _bar


func is_empty() -> bool:
	return _maximum <= 0
