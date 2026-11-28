extends Node
## Autoload "EventBus": global facts that interest systems with no relation to
## each other (architecture §5, §7). The list of events is closed: a new one
## needs its row in architecture §7. It holds no state (a test guards it). No
## class_name: it would clash with the autoload name.
## Signals are declared here and emitted by whoever owns the fact, hence the
## unused_signal annotations.

## An enemy died after a player's hit. Emitted by the enemy, once per life.
@warning_ignore("unused_signal")
signal enemy_killed(enemy_id: StringName, killer_uid: String)
## The world's ruleset reacted to a player's death: its inventory has already
## fallen. Emitted by DeathController, once per death (spec 008).
@warning_ignore("unused_signal")
signal player_died(player_uid: String)
## The player is back with battery. Emitted by DeathController.
@warning_ignore("unused_signal")
signal player_respawned(player_uid: String)
## A zone finished loading and the players stand in it. Emitted by ZoneLoader,
## once per travel, also the first one at start-up (spec 009). Spec 010 saves on
## entering the base.
@warning_ignore("unused_signal")
signal zone_changed(zone_id: Vector2i)
## A structure was placed in the base and its cost charged. Emitted by
## BaseStructures, once per placement (spec 009).
@warning_ignore("unused_signal")
signal structure_built(structure_uid: String)
## The World was written to disk. Emitted by SaveManager, once per save,
## with the reason that asked for it (spec 010, R-010-44).
@warning_ignore("unused_signal")
signal game_saved(reason: StringName)
## A placed structure moved to another cell. Emitted by BaseStructures, once
## per move (spec 010); the save listens.
@warning_ignore("unused_signal")
signal structure_moved(structure_uid: String)
## A player recharged at a charging station. Emitted by the station (spec 009);
## spec 010 saves on it.
@warning_ignore("unused_signal")
signal player_recharged(player_uid: String)
## A player crafted an item at the bench and paid it. Emitted by RepairBench,
## once per craft (spec 011); the save listens.
@warning_ignore("unused_signal")
signal item_crafted(recipe_id: StringName, player_uid: String)
## A player repaired a piece at the bench and paid it. Emitted by RepairBench,
## once per repair (spec 011); the save listens.
@warning_ignore("unused_signal")
signal piece_repaired(piece_uid: String, player_uid: String)
## A player took batteries from a wind generator. Emitted by BaseStructures,
## once per collection that moved any (spec 012); the save listens (R-012-44).
@warning_ignore("unused_signal")
signal batteries_collected(structure_uid: String, player_uid: String)
## A player closed a chest's screen after its contents changed. Emitted by
## StructureUseFlow (spec 012); the save listens (R-012-44).
@warning_ignore("unused_signal")
signal chest_closed(structure_uid: String, player_uid: String)
## A player installed (engram_id) or freed (&"") a Core slot at the bench.
## Emitted by RepairBench, once per change (spec 017); the save listens (R-017-20).
@warning_ignore("unused_signal")
signal engram_slot_set(slot: int, engram_id: StringName, player_uid: String)
## A looted stack reached a player's inventory for the first time. Emitted by
## Robot, once per stack (spec 017); the progression listens (R-017-36).
@warning_ignore("unused_signal")
signal loot_claimed(item_id: StringName, player_uid: String)
