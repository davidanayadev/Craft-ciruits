class_name ToastView
extends PanelContainer
## One toast of the HUD (spec 019): the accent and icon of its severity, the
## icon's accessibility name, its text and "×N" when it arrived more than once
## (R-019-05, R-019-07). Translates again when the language changes
## (R-019-12); its args came translated (plan 012 D18) and stay as they are.
## Presentation only: ToastStack tells it what to show. Never takes input.

const TOAST_REPEAT := &"TOAST_REPEAT"

var _entry: ToastEntry = null
var _style: ToastStyleData = null

@onready var _accent: Panel = %Accent
@onready var _icon: TextureRect = %Icon
@onready var _text: Label = %Text
@onready var _count: Label = %Count


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_render()


func show_entry(entry: ToastEntry, style: ToastStyleData) -> void:
	_entry = entry
	_style = style
	_accent.add_theme_stylebox_override(&"panel", style.accent)
	_icon.texture = style.icon
	_render()
	visible = true


func set_font_size(font_size: int) -> void:
	_text.add_theme_font_size_override(&"font_size", font_size)
	_count.add_theme_font_size_override(&"font_size", font_size)


func _render() -> void:
	if _entry == null:
		return
	_text.text = tr(_entry.key) if _entry.args.is_empty() else tr(_entry.key) % _entry.args
	_count.visible = _entry.count > 1
	_count.text = tr(TOAST_REPEAT) % _entry.count
	_icon.accessibility_name = tr(_style.icon_accessibility_key)
