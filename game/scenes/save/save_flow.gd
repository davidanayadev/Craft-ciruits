class_name SaveFlow
extends Node
## The scene side of the save (spec 010, plan D14): starts the game from the
## Profile and the World, holds the saves while the state is in a transition
## (a travel, the death of the local player, R-010-43), shows the save notices
## in the HUD and handles "New world" of the debug HUD. SaveManager decides
## and writes; this node only wires the scene to it. Spec 020: it starts the
## World the main menu asked for, or a new one, and saves on "Save".

## The debug "New world" deleted the World: Main restarts in a new one
## (R-010-65, spec 020 plan D18).
signal new_world_restart_requested

@export var ui_manager: UIManager

var _robot: Robot = null
var _zone_loader: ZoneLoader = null
var _hud: Hud = null
var _blocked: bool = false
## Why creating the requested new World was refused (plan D23); empty otherwise.
var _refused_creation: StringName = &""


## Connects the notices to the HUD first (a damaged file is reported while
## loading), loads the Profile (the robot takes its uuid, R-010-14) and the
## World world_id ("" = the latest), or creates a new one (R-020-03, R-020-14).
## False when a newer file blocks the game (R-010-55): the NoticeScreen is open
## and nothing else may start; or when the new World was refused, for any
## reason (plan D23): get_refused_creation() says why.
func start(
	robot: Robot, hud: Hud, debug_hud: DebugHud, zone_loader: ZoneLoader, world_id: String, new_world: bool
) -> bool:
	_robot = robot
	_zone_loader = zone_loader
	_hud = hud
	SaveManager.save_notice.connect(hud.show_notice)
	var profile: ActionResult = SaveManager.load_profile()
	if _blocks(profile):
		return false
	robot.set_player_uid(SaveManager.get_player_uuid())
	if not _start_world(world_id, new_world):
		return false
	debug_hud.show_world_seed(GameManager.get_world_seed())
	debug_hud.new_world_requested.connect(_on_new_world_requested)
	zone_loader.travel_started.connect(_on_travel_started)
	zone_loader.travel_finished.connect(_on_travel_ended)
	zone_loader.travel_failed.connect(_on_travel_ended)
	EventBus.player_died.connect(_on_player_died)
	EventBus.player_respawned.connect(_on_player_respawned)
	return true


## Loads world_id or creates a new World. A creation refused for any reason
## (plan D23), also the limit met by a requested World that is gone, is kept in
## _refused_creation; a newer file blocks.
func _start_world(world_id: String, new_world: bool) -> bool:
	var world: ActionResult = SaveManager.create_new_world() if new_world else SaveManager.load_game(world_id)
	if not world.ok and (new_world or world.error_key == SaveManager.MSG_WORLD_LIMIT):
		_refused_creation = world.error_key
		# A World begun but not written must not be saved later from the menu.
		SaveManager.close_world()
		return false
	return not _blocks(world)


func is_game_blocked() -> bool:
	return _blocked


## The error key of a refused new World (plan D23); empty when none was refused.
func get_refused_creation() -> StringName:
	return _refused_creation


## "Exit to menu" (R-020-29, R-020-30): saves and, only when it worked,
## SaveManager forgets the World; a failure is already shown (ERR_SAVE_FAILED).
func save_and_close_world() -> ActionResult:
	var saved: ActionResult = SaveManager.save_game(SaveManager.REASON_EXIT_TO_MENU)
	if saved.ok:
		SaveManager.close_world()
	return saved


## "Save" of the game menu (R-020-28): at once; a failure is already shown by
## SaveManager (ERR_SAVE_FAILED).
func save_now() -> ActionResult:
	return SaveManager.save_game(SaveManager.REASON_MANUAL)


## The death hold, for the branch where a respawn was rejected (a bug already
## reported): the robot without battery is saved rather than nothing at all.
func release_death_hold() -> void:
	SaveManager.release_saves(PlayerInput.REASON_DEATH)


## A Main that left (exit to menu) shows no more notices: the menu has its own.
func _exit_tree() -> void:
	SaveManager.release_saves(PlayerInput.REASON_TRAVEL)
	SaveManager.release_saves(PlayerInput.REASON_DEATH)
	if _hud != null and SaveManager.save_notice.is_connected(_hud.show_notice):
		SaveManager.save_notice.disconnect(_hud.show_notice)


## Only a newer file stops the game; any other failure was already reported
## and the game goes on.
func _blocks(result: ActionResult) -> bool:
	if result.ok or result.error_key != SaveManager.MSG_SAVE_NEWER_VERSION:
		return false
	_blocked = true
	ui_manager.open(NoticeScreen.SCREEN_ID, {NoticeScreen.CONTEXT_MESSAGE: result.error_key})
	return true


func _on_travel_started(_zone_id: Vector2i) -> void:
	SaveManager.hold_saves(PlayerInput.REASON_TRAVEL)


func _on_travel_ended(_zone_id: Vector2i) -> void:
	SaveManager.release_saves(PlayerInput.REASON_TRAVEL)


func _on_player_died(player_uid: String) -> void:
	if player_uid == _robot.player_uid:
		SaveManager.hold_saves(PlayerInput.REASON_DEATH)


func _on_player_respawned(player_uid: String) -> void:
	if player_uid == _robot.player_uid:
		SaveManager.release_saves(PlayerInput.REASON_DEATH)


## The World and its backup go; Main starts again in a new one (plan 010 D12,
## spec 020 D18: reloading the current scene would reload the menu). Ignored
## during a travel.
func _on_new_world_requested() -> void:
	if _zone_loader.is_travelling():
		return
	if SaveManager.delete_save().ok:
		new_world_restart_requested.emit()
