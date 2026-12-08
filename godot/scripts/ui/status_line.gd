class_name StatusLine
extends HBoxContainer
## The line under the tower: what the last command or day said. A done command shows a check, a refusal shows a
## warning, and a plain note shows no icon. Presentation only.

const TONE_ICONS := {"done": "check", "refused": "warning"}

var _icon: TextureRect
var _label: Label


func _init() -> void:
	name = "message_label"
	add_theme_constant_override("separation", 8)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(24, 24)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.visible = false
	add_child(_icon)
	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_label)


## Shows `text`, with the icon for `tone` ("done" or "refused") or none for any other tone.
func show_message(text: String, tone: String = "") -> void:
	_label.text = text
	_icon.visible = TONE_ICONS.has(tone)
	if _icon.visible:
		_icon.texture = UiIcon.texture(TONE_ICONS[tone])


func text() -> String:
	return _label.text


func icon_visible() -> bool:
	return _icon.visible
