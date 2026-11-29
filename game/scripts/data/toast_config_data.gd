class_name ToastConfigData
extends Resource
## The toasts of the HUD (spec 019): how many show at once, their sizes and a
## style per severity that shows a toast (R-019-04 to R-019-06). UI values, not
## balance: documented in docs/systems/ui.md.

## Toasts on screen at once; the rest wait (R-019-06).
@export var max_visible: int = 0
## Width of the stack and of each toast.
@export var width: float = 0.0
## Gap between stacked toasts.
@export var separation: int = 0
## Size of the toast text.
@export var font_size: int = 0
## INFO has none: it never shows as a toast (spec 019 §3).
@export var styles: Dictionary[NoticeCatalogData.Severity, ToastStyleData] = {}


## A severity without a style → push_error and null.
func get_style(severity: NoticeCatalogData.Severity) -> ToastStyleData:
	if not styles.has(severity):
		push_error("ToastConfigData: no style for severity %s." % NoticeCatalogData.Severity.keys()[severity])
		return null
	return styles[severity]
