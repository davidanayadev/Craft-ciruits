class_name ToastTestSupport
extends RefCounted
## What the toasts of a HUD show (spec 019), for tests that read notices on
## screen: the texts of the visible views and the severities of the shown
## toasts, both top to bottom.


static func texts(hud: Hud) -> Array[String]:
	var result: Array[String] = []
	for child: Node in _stack(hud).get_children():
		var view: ToastView = child as ToastView
		if view != null and view.visible:
			result.append((view.get_node("%Text") as Label).text)
	return result


static func severities(hud: Hud) -> Array[NoticeCatalogData.Severity]:
	var result: Array[NoticeCatalogData.Severity] = []
	for entry: ToastEntry in _stack(hud).get_shown():
		result.append(entry.severity)
	return result


## The shown toasts, top to bottom (key, args, count).
static func entries(hud: Hud) -> Array[ToastEntry]:
	return _stack(hud).get_shown()


## Runs the toasts' clock past the longest duration: every toast leaves.
static func expire_all(hud: Hud) -> void:
	var stack: ToastStack = _stack(hud)
	var longest: float = 0.0
	for style: ToastStyleData in stack.config.styles.values():
		longest = maxf(longest, style.duration_s)
	while not stack.get_shown().is_empty():
		stack.advance(longest)


static func _stack(hud: Hud) -> ToastStack:
	return hud.get_node("%ToastStack") as ToastStack
