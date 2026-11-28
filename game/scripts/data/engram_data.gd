class_name EngramData
extends Resource
## A memory (spec 017): a passive upgrade made of stat modifiers, learned at a
## chassis level and active only while installed in an active Core slot.
## A percentage is a MULTIPLY (1 + p), an absolute change an ADD; never SET,
## which would override the value of the equipped piece (plan 017 D2).

## snake_case and stable forever: saves only hold ids (architecture §8).
@export var id: StringName
## Translation key of the player-visible name (ENGRAM_EFFICIENT_CELL…).
@export var name_key: StringName
## Its row of BALANCE §6.3; the effect text is built from them (plan 017 D22).
@export var modifiers: Array[StatModifier] = []
