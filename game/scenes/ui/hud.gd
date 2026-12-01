class_name Hud
extends Control
## In-game HUD (spec 018 layout, R-018-01): at the top left the game menu
## button "•••" with its unread badge and a status panel with the battery bar
## and number (spec 003), the chassis level and its progress (R-018-10) and one
## indicator per equipment slot (R-018-08); the sonar at the top right
## (R-018-15); the toasts at the top centre (spec 019); the attack button large at
## the bottom right (spec 007) with the consumables button next to it
## (R-018-11) and the "Interact" button above them, shown only while the local
## player has an interaction target and its input is not blocked (spec 004,
## R-005-27); the storage button at the bottom centre (spec 005). The screen
## edges flash red when the player is hit (spec 007). An "Edit base" button
## under the menu button shows only while the base is loaded (spec 009,
## R-009-59). Every control sits inside the device's safe area (R-018-05).
## Every notice goes through show_notice (spec 019): the facts of the game
## (battery low, a piece broke, a level, a memory, a Core slot; R-018-26 to
## R-018-30), the answers to the player's own actions and the save notices.
## Its severity, from notice_catalog, decides whether it enters the notice list
## of the game menu and whether it shows as a toast. The battery bar turns
## orange while the battery is low, following battery_changed (R-015-43).
## It only listens to the signals of the local player it is bound to and never
## reads state in _process (architecture §9.5, R-018-04).

## The player asked to interact through the HUD button (touch or mouse).
signal interact_pressed
## The player asked for the storage: the HUD button or the open_storage action.
signal storage_pressed
## The HUD attack button went down or up (touch or mouse).
signal attack_held_changed(held: bool)
## The player pressed "Edit base" (spec 009).
signal edit_base_pressed
## The player pressed the game menu button "•••" (R-018-23).
signal menu_pressed
## The player tapped the sonar (R-018-16).
signal sonar_pressed
## The player pressed the consumables button (R-018-11).
signal consumable_pressed

const MSG_GAME_SAVED := &"MSG_GAME_SAVED"
const MSG_PIECE_BROKEN := &"MSG_PIECE_BROKEN"
const HUD_LEVEL := &"HUD_LEVEL"
const NOTICE_BATTERY_LOW := &"NOTICE_BATTERY_LOW"
const NOTICE_LEVEL_UP := &"NOTICE_LEVEL_UP"
const NOTICE_ENGRAM_LEARNED := &"NOTICE_ENGRAM_LEARNED"
const NOTICE_CORE_SLOT_OPENED := &"NOTICE_CORE_SLOT_OPENED"
## Accessibility name of each icon-only control, by node name (R-018-06).
const ACCESSIBILITY_KEYS: Dictionary[StringName, StringName] = {
	&"GameMenuButton": &"HUD_MENU",
	&"Sonar": &"HUD_SONAR",
	&"AttackButton": &"HUD_ATTACK",
	&"ConsumablesButton": &"HUD_CONSUMABLES",
	&"StorageButton": &"HUD_STORAGE",
	&"ArmsIndicator": &"EQUIPMENT_SLOT_ARMS",
	&"LegsIndicator": &"EQUIPMENT_SLOT_LEGS",
	&"CoreIndicator": &"EQUIPMENT_SLOT_CORE",
}

## Fill of the battery bar while the battery is low (R-015-43); presentation.
## The same resource as the WARNING toast accent (plan 019 D8).
@export var low_battery_fill: StyleBox
## The severity of every notice (R-019-02).
@export var notice_catalog: NoticeCatalogData
## The size of the notice list (R-018-24).
@export var control_config: ControlConfigData
## Tint of the consumables button with nothing to use (R-018-12); presentation.
@export var empty_consumables_tint: Color = Color(1.0, 1.0, 1.0, 0.4)

var _has_target: bool = false
var _input_blocked: bool = false
var _player: Robot = null
var _notices: NoticeLog = null
## The last two level_changed values: level_up comes right after one (plan D13).
var _level: int = ChassisLevelData.FIRST_LEVEL
var _level_before: int = ChassisLevelData.FIRST_LEVEL
var _total_xp: int = 0

@onready var _battery_bar: ProgressBar = %BatteryBar
@onready var _battery_label: Label = %BatteryLabel
@onready var _level_label: Label = %LevelLabel
@onready var _level_bar: ProgressBar = %LevelBar
@onready var _indicators: Array[PieceIndicator] = [%ArmsIndicator, %LegsIndicator, %CoreIndicator]
@onready var _menu_button: Button = %GameMenuButton
@onready var _menu_badge: Label = %MenuBadge
@onready var _sonar_view: SonarView = %Sonar
@onready var _interact_button: Button = %InteractButton
@onready var _storage_button: Button = %StorageButton
@onready var _consumables_button: Button = %ConsumablesButton
@onready var _consumables_count: Label = %ConsumablesCount
@onready var _toast_stack: ToastStack = %ToastStack
@onready var _attack_button: AttackButton = %AttackButton
@onready var _damage_flash: DamageFlash = %DamageFlash
@onready var _edit_base_button: Button = %EditBaseButton


func _ready() -> void:
	_notices = NoticeLog.new(_max_notices())
	_notices.changed.connect(_update_badge)
	_update_badge()
	_interact_button.pressed.connect(interact_pressed.emit)
	_storage_button.pressed.connect(storage_pressed.emit)
	_attack_button.held_changed.connect(attack_held_changed.emit)
	_edit_base_button.pressed.connect(edit_base_pressed.emit)
	_menu_button.pressed.connect(menu_pressed.emit)
	_sonar_view.pressed.connect(sonar_pressed.emit)
	_consumables_button.pressed.connect(consumable_pressed.emit)
	if notice_catalog == null:
		push_error("Hud '%s': notice_catalog must be assigned; every notice is FEEDBACK." % name)
	EventBus.game_saved.connect(_on_game_saved)
	_apply_accessibility_names()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_accessibility_names()
		if _player != null:
			_show_level()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"open_storage"):
		storage_pressed.emit()
		get_viewport().set_input_as_handled()


## Hooks the HUD to the local player. Its state existed before the HUD, so the
## current state is painted once through the same handlers (R-018-09).
func bind(player: Robot) -> void:
	_player = player
	_bind_battery(player.battery)
	player.interactor.target_changed.connect(_on_target_changed)
	_on_target_changed(player.interactor.get_target())
	player.inventory.overflowed.connect(_on_inventory_overflowed)
	player.inventory.inventory_changed.connect(_on_inventory_changed)
	_on_inventory_changed()
	player.use_refused.connect(_on_use_refused)
	player.player_input.blocked_changed.connect(_on_input_blocked_changed)
	_on_input_blocked_changed(player.player_input.is_input_blocked())
	_bind_equipment(player.equipment)
	_bind_progress(player.experience, player.engrams)
	_bind_sonar(player.sonar)


## The notices of this session (R-018-24); the game menu shows them.
func get_notice_log() -> NoticeLog:
	return _notices


## The one entry of every notice (spec 019, plan D1): its severity decides the
## list (R-019-03) and the toast (R-019-04, R-019-09). Args come translated by
## the caller (plan 012 D18); the toast shows tr(key) % args.
func show_notice(message_key: StringName, args: Array = []) -> void:
	var severity: NoticeCatalogData.Severity = _severity_of(message_key)
	if NoticeRules.goes_to_list(severity):
		_notices.add(message_key, args)
	if NoticeRules.shows_toast(severity, _notices.is_reading()):
		_toast_stack.show_toast(message_key, args, severity)


## Drops shown and waiting toasts; the list keeps its notices (R-019-11).
func clear_toasts() -> void:
	_toast_stack.clear()


## The button exists only while the base is the loaded zone (R-009-59).
func set_edit_base_available(available: bool) -> void:
	_edit_base_button.visible = available


## Flashes the screen edges red for duration_s seconds (R-007-25).
func flash_damage(duration_s: float) -> void:
	_damage_flash.flash(duration_s)


## Whole number shown to the player: rounded up, so it never reads 0 while any
## charge remains.
static func display_value(current: float) -> int:
	return ceili(current)


func _severity_of(key: StringName) -> NoticeCatalogData.Severity:
	if notice_catalog == null:
		return NoticeCatalogData.Severity.FEEDBACK
	return notice_catalog.get_severity(key)


func _max_notices() -> int:
	if control_config == null:
		push_error("Hud '%s': control_config must be assigned." % name)
		return 1
	return control_config.max_notices


func _bind_battery(battery: BatteryComponent) -> void:
	battery.battery_changed.connect(_on_battery_changed)
	battery.battery_low.connect(show_notice.bind(NOTICE_BATTERY_LOW))
	_on_battery_changed(battery.get_current(), battery.get_maximum())


func _bind_equipment(equipment: EquipmentComponent) -> void:
	equipment.equipment_changed.connect(_on_equipment_changed)
	equipment.durability_changed.connect(_on_durability_changed)
	equipment.piece_broken.connect(_on_piece_broken)
	_on_equipment_changed()


func _bind_progress(experience: ExperienceComponent, engrams: EngramComponent) -> void:
	experience.level_changed.connect(_on_level_changed)
	experience.xp_changed.connect(_on_xp_changed)
	experience.level_up.connect(_on_level_up)
	engrams.engram_learned.connect(_on_engram_learned)
	_level = experience.get_level()
	_level_before = _level
	_total_xp = experience.get_total()
	_show_level()


func _bind_sonar(sonar: SonarComponent) -> void:
	sonar.pulsed.connect(_on_sonar_pulsed)
	sonar.cooldown_changed.connect(_sonar_view.show_cooldown)
	if sonar.config != null:
		_sonar_view.show_cooldown(sonar.get_cooldown_left(), sonar.config.cooldown_s)


func _on_battery_changed(current: float, maximum: float) -> void:
	_battery_bar.max_value = maximum
	_battery_bar.value = current
	_battery_label.text = str(display_value(current))
	# A state signal: right after a load, a recharge or a new maximum too (R-015-43).
	if _player != null and _player.battery.is_low():
		_battery_bar.add_theme_stylebox_override(&"fill", low_battery_fill)
	else:
		_battery_bar.remove_theme_stylebox_override(&"fill")


func _on_equipment_changed() -> void:
	var pieces: Array[ItemStack] = _player.equipment.get_pieces()
	for slot: int in mini(pieces.size(), _indicators.size()):
		_indicators[slot].show_piece(pieces[slot])


func _on_durability_changed(slot: PieceData.SlotType, durability: int) -> void:
	_indicators[slot].show_durability(durability)


## The name of a piece that no longer exists comes with the signal (plan 015
## D10).
func _on_piece_broken(_piece_uid: String, _slot: PieceData.SlotType, piece: PieceData) -> void:
	show_notice(MSG_PIECE_BROKEN, [tr(piece.name_key)])


func _on_level_changed(level: int) -> void:
	_level_before = _level
	_level = level
	_show_level()


func _on_xp_changed(total: int) -> void:
	_total_xp = total
	_show_level()


func _show_level() -> void:
	_level_label.text = tr(HUD_LEVEL) % _level
	_level_bar.value = ChassisLevelSystem.level_progress(_total_xp, _level, _player.chassis_levels)


## level_changed came right before, so _level_before is the level before this
## gain: one notice per Core slot it opened, from the table (R-018-30), then the
## level, so the list (newest first) shows the level above its rewards
## (R-018-28, plan D13). The memories came earlier, from the robot.
func _on_level_up(new_level: int) -> void:
	var opened: int = _player.chassis_levels.get_core_slots_opened(_level_before, new_level)
	for i: int in opened:
		show_notice(NOTICE_CORE_SLOT_OPENED)
	show_notice(NOTICE_LEVEL_UP, [new_level])


func _on_engram_learned(engram: EngramData) -> void:
	show_notice(NOTICE_ENGRAM_LEARNED, [tr(engram.name_key)])


## How many consumables the inventory holds; dimmed at 0 but still pressable,
## so the press shows the refusal (R-018-12, plan D9).
func _on_inventory_changed() -> void:
	var count: int = ConsumableRules.count_consumables(_player.inventory.get_slots())
	_consumables_count.text = str(count)
	_consumables_button.modulate = Color.WHITE if count > 0 else empty_consumables_tint


func _on_sonar_pulsed(_cost: float, origin: Vector3, contacts: Array[SonarContact]) -> void:
	var config: SonarConfigData = _player.sonar.config
	_sonar_view.show_pulse(contacts, origin, _player.get_camera_yaw(), config.range_m, config.mark_fade_s)


func _update_badge() -> void:
	var unread: int = _notices.get_unread_count()
	_menu_badge.visible = unread > 0
	_menu_badge.text = str(unread)


func _apply_accessibility_names() -> void:
	for node_name: StringName in ACCESSIBILITY_KEYS:
		var control: Control = get_node_or_null("%" + String(node_name)) as Control
		if control != null:
			control.accessibility_name = tr(ACCESSIBILITY_KEYS[node_name])


func _on_target_changed(target: InteractableComponent) -> void:
	_has_target = target != null
	if target != null:
		# A translation key: the button translates its own text.
		_interact_button.text = String(target.prompt_key)
	_update_interact_button()


func _update_interact_button() -> void:
	_interact_button.visible = _has_target and not _input_blocked


## A blocked robot cannot interact (a screen, a death, a travel), so the
## button is not offered.
func _on_input_blocked_changed(blocked: bool) -> void:
	_input_blocked = blocked
	_update_interact_button()


func _on_inventory_overflowed(_leftovers: Array[ItemStack]) -> void:
	show_notice(InventoryComponent.MSG_INVENTORY_FULL)


## The HUD is drawn over the screens, so a refusal from the inventory's "Use"
## button shows here too (spec 012, plan D19).
func _on_use_refused(error_key: StringName) -> void:
	show_notice(error_key)


## Only the save of a recharge is announced; the others are silent (R-010-62).
func _on_game_saved(reason: StringName) -> void:
	if reason == SaveManager.REASON_RECHARGED or reason == SaveManager.REASON_MANUAL:
		show_notice(MSG_GAME_SAVED)
