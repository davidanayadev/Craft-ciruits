class_name WorldLimitData
extends Resource
## How many Worlds the player may hold (spec 020, R-020-13). Not balance but
## the business model (SPECS §23.1): the demo holds one, the unlock every one.

const NO_LIMIT := -1

@export var demo_max_worlds: int = 0
## NO_LIMIT: as many as the player wants.
@export var full_game_max_worlds: int = NO_LIMIT
## The IStore entitlement that lifts the demo's maximum.
@export var full_game_entitlement: StringName = &""
