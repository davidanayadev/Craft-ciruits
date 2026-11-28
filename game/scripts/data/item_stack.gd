class_name ItemStack
extends RefCounted
## A quantity of one item (architecture §9.3). Only the fields used so far:
## the inventory (spec 005), the save (spec 010) and pieces (spec 011), whose
## stacks keep their durability and uid on every path (InventoryRules.add_stack).

var item: ItemData
var quantity: int
## Uses left of a piece; -1 when it does not apply (spec 010 saves it).
var durability: int = -1
## Identity of a unique item (architecture §10.3); empty for plain stacks.
var uid: String = ""
## A stack of a box roll or an enemy drop whose loot XP was not given yet
## (spec 017, plan D16). LootSystem sets it; InventoryRules, InventoryComponent
## and the save loaders keep, move or clear it, never multiplying it.
var unclaimed_loot: bool = false


func _init(p_item: ItemData, p_quantity: int) -> void:
	item = p_item
	quantity = p_quantity


## Same item, quantity, durability, uid and loot mark; never shares state with the original.
func copy() -> ItemStack:
	var other: ItemStack = ItemStack.new(item, quantity)
	other.durability = durability
	other.uid = uid
	other.unclaimed_loot = unclaimed_loot
	return other
