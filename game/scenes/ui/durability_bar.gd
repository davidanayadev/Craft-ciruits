class_name DurabilityBar
extends ProgressBar
## A piece's durability bar, filled with the colour of its band (spec 015,
## R-015-32). The one copy of that rule for the equipment panel and the HUD's
## piece indicators (spec 018, R-018-08, plan D10).

@export var display: DurabilityDisplayData
## Fill colour of each DurabilityDisplayData.Band, indexed by its value; presentation.
@export var band_colors: Array[Color] = []


## Shows durability out of maximum with the colour of its band.
func show_durability(durability: int, maximum: int) -> void:
	max_value = maximum
	value = durability
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	var band: DurabilityDisplayData.Band = get_band()
	fill.bg_color = band_colors[band] if band < band_colors.size() else Color.WHITE
	add_theme_stylebox_override(&"fill", fill)


## The band the bar shows now.
func get_band() -> DurabilityDisplayData.Band:
	return display.band_of(roundi(value), roundi(max_value))
