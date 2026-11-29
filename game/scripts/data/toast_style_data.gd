class_name ToastStyleData
extends Resource
## How a toast of one severity looks and lasts (spec 019, R-019-04, R-019-05).
## UI values, not balance: documented in docs/systems/ui.md.

## Seconds the toast stays on screen (R-019-04).
@export var duration_s: float = 0.0
## Shape of the severity: the colour never goes alone (R-019-05).
@export var icon: Texture2D
## Translation key of the icon's accessibility name (R-019-12).
@export var icon_accessibility_key: StringName = &""
## Colour of the severity (R-019-05); WARNING's is alert_fill.tres.
@export var accent: StyleBox
