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


func text() -> String:
	return "Build selected: %s" % selected()


func select_previous() -> String:
	if not _kinds.is_empty():
		_index = posmod(_index - 1, _kinds.size())
	return text()


func select_next() -> String:
	if not _kinds.is_empty():
		_index = posmod(_index + 1, _kinds.size())
	return text()
