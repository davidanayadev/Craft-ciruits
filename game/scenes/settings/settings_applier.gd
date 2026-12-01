class_name SettingsApplier
extends Node
## Applies DeviceSettings at once (spec 020, R-020-34): bus volumes (R-020-38),
## the quality preset to the root viewport, the shadow atlas and the sun of the
## loaded zone (R-020-39), the joystick thresholds (R-020-40). In MainMenu and
## in Main; both optional exports are set only in Main.

## Its zone_loaded gives the zone whose sun follows the quality.
@export var zone_loader: ZoneLoader
@export var joystick: FloatingJoystick

var _settings: DeviceSettings = null
## The last zone seen; its sun follows every quality change.
var _zone: Zone = null
## RenderingServer has no getter for the atlas size.
var _applied_atlas_size: int = 0


## Applies everything once and follows settings.changed.
func bind(settings: DeviceSettings) -> void:
	if _settings != null and _settings.changed.is_connected(_on_changed):
		_settings.changed.disconnect(_on_changed)
	_settings = settings
	_settings.changed.connect(_on_changed)
	if zone_loader != null:
		_zone = zone_loader.get_current_zone()
		if not zone_loader.zone_loaded.is_connected(_on_zone_loaded):
			zone_loader.zone_loaded.connect(_on_zone_loaded)
	for bus: StringName in [DeviceSettings.BUS_MASTER, DeviceSettings.BUS_MUSIC, DeviceSettings.BUS_SFX]:
		_apply_bus(bus)
	_apply_quality()
	_apply_joystick()


## The last atlas size given to RenderingServer; 0 before any; for tests.
func get_applied_shadow_atlas_size() -> int:
	return _applied_atlas_size


func _on_changed(key: StringName) -> void:
	match key:
		DeviceSettings.KEY_QUALITY:
			_apply_quality()
		DeviceSettings.KEY_RUN_PERCENT:
			_apply_joystick()
		_:
			_apply_bus(key)


## 0 mutes the bus; any other value sets its volume (R-020-38).
func _apply_bus(bus: StringName) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	if index < 0:
		push_error("SettingsApplier: the audio bus '%s' does not exist in the bus layout." % bus)
		return
	var percent: int = _settings.get_volume_percent(bus)
	AudioServer.set_bus_mute(index, SettingsRules.is_muted(percent))
	if not SettingsRules.is_muted(percent):
		AudioServer.set_bus_volume_db(index, SettingsRules.volume_db(percent))


## Viewport and atlas now; the sun of the zone now and of every zone loaded later.
func _apply_quality() -> void:
	var preset: GraphicsPresetData = _settings.get_graphics_preset()
	if preset == null:
		return
	var root: Viewport = get_tree().root
	root.msaa_3d = preset.msaa_3d
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale = preset.scaling_3d_scale
	if preset.shadows_enabled:
		RenderingServer.directional_shadow_atlas_set_size(preset.shadow_atlas_size, true)
		_applied_atlas_size = preset.shadow_atlas_size
	_apply_sun()


func _apply_sun() -> void:
	if _zone == null or not is_instance_valid(_zone):
		return
	var preset: GraphicsPresetData = _settings.get_graphics_preset()
	var sun: DirectionalLight3D = _zone.get_sun()
	if sun == null:
		push_error("SettingsApplier: the zone '%s' has no %%Sun." % _zone.name)
		return
	sun.shadow_enabled = preset != null and preset.shadows_enabled


func _apply_joystick() -> void:
	if joystick != null:
		joystick.set_thresholds(_settings.get_joystick_thresholds())


func _on_zone_loaded(zone: Zone) -> void:
	_zone = zone
	_apply_sun()
