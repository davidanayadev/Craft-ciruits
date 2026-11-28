class_name XpRewardData
extends Resource
## XP of the sources that are not kills (BALANCE §6.2, spec 017). The XP of a
## kill stays in each EnemyData.

## Crafting a piece at the bench (R-017-34); structures give none.
@export var craft_piece: int = 0
## Repairing a piece, equipped or in the inventory (R-017-35).
@export var repair_piece: int = 0
## Once per looted stack (R-017-36).
@export var loot_stack: int = 0
