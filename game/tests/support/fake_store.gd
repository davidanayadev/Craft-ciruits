class_name FakeStore
extends IStore
## A store whose entitlements the test chooses (spec 020, plan D6): proves
## that the maximum of Worlds follows the entitlement and not the code.

var entitlements: Array[StringName] = []


func has_entitlement(entitlement_id: StringName) -> bool:
	return entitlements.has(entitlement_id)


func purchase(sku: StringName) -> void:
	purchase_finished.emit.call_deferred(sku, ActionResult.failure(LocalStore.ERR_STORE_DEMO))


func restore() -> void:
	restore_finished.emit.call_deferred(ActionResult.success())
