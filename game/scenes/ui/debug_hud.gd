class_name DebugHud
extends CanvasLayer
## Debug-build-only overlay: shows FPS to measure the mobile budget on a real
## device (constitution P12) and the XP of the player it is bound to, until
## the game HUD shows it (spec 007, R-007-22). Never visible in release builds,
## so its text is exempt from i18n (P11 covers player-visible strings).
## "Fill base" (spec 009) places a structure on every free cell of the base,
## through BaseStructures.place and paying like a player, to measure the
## frame rate with the base full (R-009-22); the saves wait until it ends, so
## it measures placing and not one save per structure (spec 010, plan D17).
## It also shows the world seed and a "New world" button (spec 010, R-010-65);
## SaveFlow does the deleting.
## Spec 014: it shows the chassis level next to the XP (R-014-19), and "Level
## up" adds the XP the player lacks for the next threshold of its table, through
## the real add_xp path (R-014-20), to check the high levels by hand.
## Everything sits in one list, closed at start: on a phone the open overlay
## covered the screens (spec 015 test). Spec 018: it has no button of its own;
## the list shows only while the game menu is open (set_menu_open, wired by
## GameMenuFlow) and only in debug builds: in a release build it is hidden and
## inert (apply_build, R-018-33). Spec 020: the game menu pauses, so the FPS
## sit outside the list, at the top of the screen, shown at all times in debug
## builds to measure while playing (R-020-48).

## "New world" was pressed.
signal new_world_requested

## The hold of the saves while "Fill base" places.
const HOLD_FILL_BASE := &"fill_base"

@onready var _fps_label: Label = %FpsLabel
@onready var _xp_label: Label = %XpLabel
@onready var _level_label: Label = %LevelLabel
@onready var _level_up_button: Button = %LevelUpButton
@onready var _refresh: Timer = %Refresh
@onready var _fill_base_button: Button = %FillBaseButton
@onready var _seed_label: Label = %SeedLabel
@onready var _new_world_button: Button = %NewWorldButton
@onready var _menu: Control = %Menu

var _player: Robot = null
var _structures: BaseStructures = null
var _is_debug: bool = false


func _ready() -> void:
	apply_build(OS.is_debug_build())
	_fill_base_button.pressed.connect(fill_base)
	_level_up_button.pressed.connect(level_up_player)
	_new_world_button.pressed.connect(_on_new_world_button_pressed)


## Debug build: shown (the FPS at all times) and refreshing; release: hidden,
## not refreshing, and the list never opens (R-018-33, R-020-48). _ready() calls it with OS.is_debug_build().
func apply_build(is_debug: bool) -> void:
	_is_debug = is_debug
	visible = is_debug
	_menu.visible = false
	if is_debug:
		_refresh.start()
	else:
		_refresh.stop()


## The list shows while the game menu is open; nothing in a release build.
func set_menu_open(open: bool) -> void:
	_menu.visible = open and _is_debug


## Shows the XP and the chassis level of the given player and follows their changes.
func bind(player: Robot) -> void:
	_player = player
	player.experience.xp_changed.connect(_on_xp_changed)
	player.experience.level_changed.connect(_on_level_changed)
	_on_xp_changed(player.experience.get_total())
	_on_level_changed(player.experience.get_level())


## Adds the XP the bound player lacks for the next level (R-014-20); nothing at
## the last level (add_xp(0) changes nothing) or unbound.
func level_up_player() -> void:
	if _player == null:
		return
	var total: int = _player.experience.get_total()
	_player.experience.add_xp(ChassisLevelSystem.xp_to_next_level(total, _player.chassis_levels))


func show_world_seed(world_seed: int) -> void:
	_seed_label.text = "Seed: %d" % world_seed


## Where "Fill base" places; without it the button does nothing.
func bind_base_structures(structures: BaseStructures) -> void:
	_structures = structures


## Every free cell gets the first structure recipe of the bench; the player
## is given exactly the cost of each one right before paying it.
func fill_base() -> void:
	if _player == null or _structures == null or not _structures.is_bound():
		return
	var recipe: RecipeData = _first_structure_recipe()
	if recipe == null:
		return
	SaveManager.hold_saves(HOLD_FILL_BASE)
	_place_everywhere(recipe)
	SaveManager.release_saves(HOLD_FILL_BASE)


func _place_everywhere(recipe: RecipeData) -> void:
	var area: Vector2i = _structures.grid_config.area_size_cells
	for y: int in area.y:
		for x: int in area.x:
			var cell: Vector2i = Vector2i(x, y)
			if not _structures.can_place(recipe.result_structure, cell):
				continue
			var cost: Dictionary[StringName, int] = CraftingSystem.cost_of(recipe)
			for item_id: StringName in cost:
				_player.inventory.add(item_id, cost[item_id])
			_structures.place(_player, recipe, cell)


func _first_structure_recipe() -> RecipeData:
	for recipe: RecipeData in DataRegistry.get_catalog().get_recipes():
		if recipe.station == RecipeData.Station.WORKBENCH and recipe.result_structure != null:
			return recipe
	return null


func _on_refresh_timeout() -> void:
	_fps_label.text = "FPS: %d" % Engine.get_frames_per_second()


func _on_new_world_button_pressed() -> void:
	new_world_requested.emit()


func _on_xp_changed(total: int) -> void:
	_xp_label.text = "XP: %d" % total


func _on_level_changed(level: int) -> void:
	_level_label.text = "Level: %d" % level
