class_name BuildPicker
extends RefCounted
## The build-menu selection: every floor kind discovered from the data, in sorted order.

var _kinds: Array[String] = []
var _index := 0


func _init() -> void:
	_kinds = BuildKinds.discover()


func selected() -> String:
	if _kinds.is_empty():
		return "home"
	return _kinds[clampi(_index, 0, _kinds.size() - 1)]


## The kind the build button will place, by name: "Build park".
func text() -> String:
	return "Build %s" % selected()


## The kind `offset` steps from the selection, wrapping, so the cycle buttons can name their target.
func neighbour(offset: int) -> String:
	if _kinds.is_empty():
		return selected()
	return _kinds[posmod(_index + offset, _kinds.size())]


## Moves the selection by `step` kinds, wrapping at either end.
func move(step: int) -> void:
	if not _kinds.is_empty():
		_index = posmod(_index + step, _kinds.size())


## Writes the labels and icon onto the three buttons, in order: the cycle back, the build, and the cycle forward.
func apply(buttons: Array[Button]) -> void:
	buttons[0].text = "< %s" % neighbour(-1)
	buttons[1].text = text()
	buttons[2].text = "%s >" % neighbour(1)
	var icon_name := selected()
	if ResourceLoader.exists("res://assets/ui/icon_%s.png" % icon_name):
		buttons[1].icon = UiIcon.texture(icon_name)
		buttons[1].icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	else:
		buttons[1].icon = null
	var row := buttons[1].get_parent() as ActionRow
	if row != null:
		row.set_price_path(["build", selected()])
