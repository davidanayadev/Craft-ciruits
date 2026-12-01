class_name OptionsConfigData
extends Resource
## Ranges, steps, defaults and quality presets of the options screen (spec
## 020 §3.4, BALANCE §11 "Opciones"). What the player chooses is stored apart
## in user://settings.cfg (architecture §10.2). The default joystick
## sensitivity is derived from controls.tres, never copied here (plan D10).

enum Quality { LOW, MEDIUM, HIGH }

@export var volume_min: int = 0
@export var volume_max: int = 0
@export var volume_step: int = 1
@export var volume_default: int = 0
@export var run_percent_min: int = 0
@export var run_percent_max: int = 0
@export var run_percent_step: int = 1
@export var default_quality: Quality = Quality.MEDIUM
@export var presets: Dictionary[Quality, GraphicsPresetData] = {}


## Missing → push_error and null.
func get_preset(quality: Quality) -> GraphicsPresetData:
	if not presets.has(quality):
		push_error("OptionsConfigData: no preset for quality %s." % Quality.keys()[quality])
		return null
	return presets[quality]
