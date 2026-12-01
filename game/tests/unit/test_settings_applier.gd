extends GutTest
## SettingsApplier (spec 020, plan D12, D13): applies the device settings at
## once to the audio buses, the root viewport, the shadow atlas, the sun of the
## loaded zone and the joystick. Covers R-020-34, R-020-38, R-020-39 and
## R-020-40 (the wiring). The engine state it changes is restored after each test.

const BASE_SCENE := preload("res://scenes/base/base.tscn")
const OPTIONS_PATH := "res://resources/config/options.tres"
const CONTROLS_PATH := "res://resources/config/controls.tres"
const Quality := OptionsConfigData.Quality
const BUSES: Array[StringName] = [DeviceSettings.BUS_MASTER, DeviceSettings.BUS_MUSIC, DeviceSettings.BUS_SFX]

var _settings: DeviceSettings
var _options: OptionsConfigData
var _applier: SettingsApplier
var _bus_state: Dictionary[StringName, Array] = {}
var _msaa: Viewport.MSAA
var _scale: float
var _scale_mode: Viewport.Scaling3DMode


func before_each() -> void:
	for bus: StringName in BUSES:
		var index: int = AudioServer.get_bus_index(bus)
		_bus_state[bus] = [AudioServer.get_bus_volume_db(index), AudioServer.is_bus_mute(index)]
	var root: Viewport = get_tree().root
	_msaa = root.msaa_3d
	_scale = root.scaling_3d_scale
	_scale_mode = root.scaling_3d_mode
	_settings = SettingsTestSupport.reset()
	_options = load(OPTIONS_PATH) as OptionsConfigData
	_applier = SettingsApplier.new()
	add_child_autofree(_applier)


func after_each() -> void:
	for bus: StringName in BUSES:
		var index: int = AudioServer.get_bus_index(bus)
		var volume: float = _bus_state[bus][0]
		var muted: bool = _bus_state[bus][1]
		AudioServer.set_bus_volume_db(index, volume)
		AudioServer.set_bus_mute(index, muted)
	var root: Viewport = get_tree().root
	root.msaa_3d = _msaa
	root.scaling_3d_scale = _scale
	root.scaling_3d_mode = _scale_mode
	SettingsTestSupport.reset()


func _bus_index(bus: StringName) -> int:
	return AudioServer.get_bus_index(bus)


func _new_zone() -> Zone:
	var zone: Zone = BASE_SCENE.instantiate() as Zone
	add_child_autofree(zone)
	return zone


func test_r_020_38_sets_bus_volume() -> void:
	_settings.set_volume_percent(DeviceSettings.BUS_MASTER, 50)
	_settings.set_volume_percent(DeviceSettings.BUS_MUSIC, 0)
	_applier.bind(_settings)
	var master: int = _bus_index(DeviceSettings.BUS_MASTER)
	assert_almost_eq(AudioServer.get_bus_volume_db(master), SettingsRules.volume_db(50), 0.001, "Master at 50 %")
	assert_false(AudioServer.is_bus_mute(master), "Master not muted")
	assert_true(AudioServer.is_bus_mute(_bus_index(DeviceSettings.BUS_MUSIC)), "Music at 0 is muted")
	assert_false(AudioServer.is_bus_mute(_bus_index(DeviceSettings.BUS_SFX)), "SFX at its default")


func test_r_020_34_follows_changes() -> void:
	_applier.bind(_settings)
	_settings.set_volume_percent(DeviceSettings.BUS_SFX, 0)
	assert_true(AudioServer.is_bus_mute(_bus_index(DeviceSettings.BUS_SFX)), "muted at once")
	_settings.set_volume_percent(DeviceSettings.BUS_SFX, 30)
	var sfx: int = _bus_index(DeviceSettings.BUS_SFX)
	assert_false(AudioServer.is_bus_mute(sfx), "back on")
	assert_almost_eq(AudioServer.get_bus_volume_db(sfx), SettingsRules.volume_db(30), 0.001, "at 30 %")


func test_r_020_39_quality_to_viewport_and_sun() -> void:
	var zone: Zone = _new_zone()
	var loader: ZoneLoader = ZoneLoader.new()
	add_child_autofree(loader)
	_applier.zone_loader = loader
	_applier.bind(_settings)
	loader.zone_loaded.emit(zone)
	_settings.set_quality(Quality.LOW)
	var root: Viewport = get_tree().root
	var low: GraphicsPresetData = _options.get_preset(Quality.LOW)
	assert_eq(root.msaa_3d, low.msaa_3d, "LOW MSAA")
	assert_almost_eq(root.scaling_3d_scale, low.scaling_3d_scale, 0.0001, "LOW 3D scale")
	assert_eq(root.scaling_3d_mode, Viewport.SCALING_3D_MODE_BILINEAR, "bilinear scaling")
	assert_false(zone.get_sun().shadow_enabled, "LOW: the sun casts no shadows")
	_settings.set_quality(Quality.HIGH)
	var high: GraphicsPresetData = _options.get_preset(Quality.HIGH)
	assert_eq(root.msaa_3d, high.msaa_3d, "HIGH MSAA")
	assert_almost_eq(root.scaling_3d_scale, high.scaling_3d_scale, 0.0001, "HIGH 3D scale")
	assert_true(zone.get_sun().shadow_enabled, "HIGH: shadows")
	assert_eq(_applier.get_applied_shadow_atlas_size(), high.shadow_atlas_size, "HIGH shadow atlas")


func test_r_020_39_low_leaves_the_atlas() -> void:
	_settings.set_quality(Quality.MEDIUM)
	_applier.bind(_settings)
	var medium: GraphicsPresetData = _options.get_preset(Quality.MEDIUM)
	assert_eq(_applier.get_applied_shadow_atlas_size(), medium.shadow_atlas_size, "MEDIUM atlas")
	_settings.set_quality(Quality.LOW)
	assert_eq(_applier.get_applied_shadow_atlas_size(), medium.shadow_atlas_size, "without shadows the atlas is not touched")


func test_r_020_39_applies_to_next_zone() -> void:
	var loader: ZoneLoader = ZoneLoader.new()
	add_child_autofree(loader)
	_applier.zone_loader = loader
	_settings.set_quality(Quality.LOW)
	_applier.bind(_settings)
	var zone: Zone = _new_zone()
	assert_true(zone.get_sun().shadow_enabled, "the scene has shadows on")
	loader.zone_loaded.emit(zone)
	assert_false(zone.get_sun().shadow_enabled, "the next zone gets the chosen quality")


func test_r_020_40_sets_joystick_thresholds() -> void:
	var joystick: FloatingJoystick = FloatingJoystick.new()
	joystick.config = load(CONTROLS_PATH) as ControlConfigData
	add_child_autofree(joystick)
	_applier.joystick = joystick
	_applier.bind(_settings)
	_settings.set_run_percent(95)
	assert_almost_eq(joystick.get_thresholds().run, 0.95, 0.0001, "the joystick follows the sensitivity")


func test_r_020_38_unknown_bus_errors() -> void:
	_applier.bind(_settings)
	_settings.changed.emit(&"Voice")
	assert_push_error("Voice")
