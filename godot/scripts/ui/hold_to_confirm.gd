class_name HoldToConfirm
extends Button
## A button for destructive actions. It emits confirmed only after its hold action has been held for the time in
## data/input/default_bindings.json (holdToConfirmMs). Releasing early cancels and resets. The text shows progress,
## so the state reads without colour. Once it fires, it needs a release before it can fire again.
## A press counts when this control has focus and the hold action is down, or when the pointer is down on it.

signal confirmed

@export var hold_action: StringName = &"ui_accept"
@export var prompt := "Hold to confirm":
	set(value):
		prompt = value
		_update_text()

var hold_ms := 0
var _held_ms := 0
var _holding := false
var _spent := false
var _pointer_down := false


func _init() -> void:
	hold_ms = InputDefaults.hold_to_confirm_ms()
	focus_mode = Control.FOCUS_ALL
	_update_text()


func _ready() -> void:
	button_down.connect(func() -> void: _pointer_down = true)
	button_up.connect(func() -> void: _pointer_down = false)


func _process(delta: float) -> void:
	if _is_pressed():
		if not _holding and not _spent:
			begin_hold()
		tick(roundi(delta * 1000.0))
	elif _holding or _spent:
		end_hold()


func begin_hold() -> void:
	if _spent:
		return
	_holding = true
	_held_ms = 0
	_update_text()


## Advances the hold by delta_ms while it is running. Fires once the total reaches hold_ms.
func tick(delta_ms: int) -> void:
	if not _holding:
		return
	_held_ms = mini(hold_ms, _held_ms + delta_ms)
	_update_text()
	if _held_ms >= hold_ms:
		_holding = false
		_spent = true
		_held_ms = 0
		_update_text()
		confirmed.emit()


## Cancels the hold and clears the one-shot state, so the next press starts again from zero.
func end_hold() -> void:
	_holding = false
	_spent = false
	_held_ms = 0
	_update_text()


func _is_pressed() -> bool:
	return _pointer_down or (has_focus() and Input.is_action_pressed(hold_action))


func _update_text() -> void:
	if _holding:
		text = "%s  %d%%" % [prompt, _held_ms * 100 / maxi(hold_ms, 1)]
	else:
		text = "%s (hold %.1f s)" % [prompt, hold_ms / 1000.0]
