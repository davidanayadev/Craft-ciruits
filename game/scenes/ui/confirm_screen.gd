class_name ConfirmScreen
extends UIScreen
## A yes/no question (spec 020, plan D7, D26): "Delete World N?" in the world
## list. It answers once and then asks to close; "No", back, Escape and a tap
## outside are all a "no" (R-020-17, R-020-47).

## Once, then the screen asks to close. Back or a tap outside → false.
signal answered(confirmed: bool)

const SCREEN_ID := &"confirm"
## Translation key of the question.
const CONTEXT_MESSAGE := &"message"
## Arguments of the question, already translated (plan 012 D18).
const CONTEXT_ARGS := &"args"

var _answered: bool = false

@onready var _message: Label = %Message
@onready var _yes_button: Button = %YesButton
@onready var _no_button: Button = %NoButton


func _ready() -> void:
	_yes_button.pressed.connect(_answer.bind(true))
	_no_button.pressed.connect(_answer.bind(false))


func setup(context: Dictionary) -> void:
	var message_key: StringName = context.get(CONTEXT_MESSAGE, &"")
	if message_key.is_empty():
		push_error("ConfirmScreen '%s': opened without a message key." % name)
		return
	var args: Array = context.get(CONTEXT_ARGS, [])
	_message.text = tr(message_key) if args.is_empty() else tr(message_key) % args


## Closed without an answer (back, Escape, a tap outside): a "no".
func on_closed() -> void:
	if not _answered:
		_answered = true
		answered.emit(false)


func _answer(confirmed: bool) -> void:
	if _answered:
		return
	_answered = true
	answered.emit(confirmed)
	close_requested.emit()
