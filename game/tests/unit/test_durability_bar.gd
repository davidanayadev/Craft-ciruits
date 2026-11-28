extends GutTest
## DurabilityBar (spec 018, plan D10): the one durability colour rule of the
## equipment panel and the HUD (R-018-08), with the bands of BALANCE §4.1 from
## durability_display.tres (R-015-32).

const BAR_SCENE := preload("res://scenes/ui/durability_bar.tscn")

var _bar: DurabilityBar


func before_each() -> void:
	_bar = BAR_SCENE.instantiate() as DurabilityBar
	add_child_autofree(_bar)


func _fill() -> Color:
	var fill: StyleBoxFlat = _bar.get_theme_stylebox(&"fill") as StyleBoxFlat
	return fill.bg_color if fill != null else Color.BLACK


func test_r_018_08_bands_follow_display_data() -> void:
	_bar.show_durability(100, 100)
	assert_eq(_bar.get_band(), DurabilityDisplayData.Band.GREEN, "new: green")
	_bar.show_durability(50, 100)
	assert_eq(_bar.get_band(), DurabilityDisplayData.Band.YELLOW, "half: yellow")
	_bar.show_durability(25, 100)
	assert_eq(_bar.get_band(), DurabilityDisplayData.Band.RED, "a quarter: red")
	assert_eq(_bar.get_band(), _bar.display.band_of(25, 100), "the rule of DurabilityDisplayData")


func test_r_018_08_colours_of_each_band() -> void:
	assert_eq(_bar.band_colors.size(), 3, "one colour per band")
	for durability: int in [100, 50, 10]:
		_bar.show_durability(durability, 100)
		assert_eq(_fill(), _bar.band_colors[_bar.get_band()], "painted with its band at %d" % durability)


func test_r_018_08_value_and_maximum() -> void:
	_bar.show_durability(30, 60)
	assert_eq(_bar.value, 30.0, "value")
	assert_eq(_bar.max_value, 60.0, "maximum")
	assert_eq(_bar.mouse_filter, Control.MOUSE_FILTER_IGNORE, "decoration: it stops no touch")
