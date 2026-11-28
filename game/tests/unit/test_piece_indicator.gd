extends GutTest
## PieceIndicator (spec 018): an equipment slot in the HUD, the icon of the
## piece and its durability bar, or the dimmed outline of the slot (R-018-08).

const INDICATOR_SCENE := preload("res://scenes/ui/piece_indicator.tscn")
const LEGS_PATH := "res://resources/pieces/basic_legs.tres"

var _indicator: PieceIndicator
var _legs: PieceData


func before_each() -> void:
	_indicator = INDICATOR_SCENE.instantiate() as PieceIndicator
	_indicator.empty_icon = PlaceholderTexture2D.new()
	add_child_autofree(_indicator)
	_legs = load(LEGS_PATH) as PieceData


func _piece(durability: int) -> ItemStack:
	var stack: ItemStack = ItemStack.new(_legs, 1)
	stack.durability = durability
	return stack


func test_r_018_08_with_piece_shows_icon_and_bar() -> void:
	_indicator.show_piece(_piece(_legs.durability_max))
	var icon: TextureRect = _indicator.get_node("%Icon") as TextureRect
	assert_eq(icon.texture, _legs.icon, "the piece's icon")
	assert_true(_indicator.get_bar().visible, "the bar")
	assert_eq(_indicator.get_bar().max_value, float(_legs.durability_max), "out of its maximum")
	assert_eq(_indicator.get_bar().get_band(), DurabilityDisplayData.Band.GREEN, "new: green")
	assert_false(_indicator.is_empty(), "not empty")


func test_r_018_08_durability_changes_the_band() -> void:
	_indicator.show_piece(_piece(_legs.durability_max))
	_indicator.show_durability(_legs.durability_max / 4)
	assert_eq(_indicator.get_bar().get_band(), DurabilityDisplayData.Band.RED, "a quarter: red")


func test_r_018_08_empty_slot_shows_dim_outline() -> void:
	_indicator.show_piece(_piece(_legs.durability_max))
	_indicator.show_piece(null)
	var icon: TextureRect = _indicator.get_node("%Icon") as TextureRect
	assert_eq(icon.texture, _indicator.empty_icon, "the slot outline")
	assert_lt(icon.modulate.a, 1.0, "dimmed")
	assert_false(_indicator.get_bar().visible, "no bar")
	assert_true(_indicator.is_empty(), "empty")
	_indicator.show_durability(10)
	assert_false(_indicator.get_bar().visible, "a durability with no piece shows nothing")
