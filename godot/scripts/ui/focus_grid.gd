class_name FocusGrid
extends RefCounted
## Sets explicit focus neighbours for controls laid out in rows, so the d-pad and left stick move predictably.
## Each control points at the neighbour in each direction. Where there is no control in a direction, it points
## at itself, so focus cannot escape the set. All controls must already be in the same scene tree.


static func link_rows(rows: Array) -> void:
	for r in rows.size():
		var row: Array = rows[r]
		var above: Array = rows[r - 1] if r > 0 else []
		var below: Array = rows[r + 1] if r < rows.size() - 1 else []
		for c in row.size():
			var control: Control = row[c]
			control.focus_neighbor_left = _path(control, _at(row, c - 1))
			control.focus_neighbor_right = _path(control, _at(row, c + 1))
			control.focus_neighbor_top = _path(control, _at(above, c))
			control.focus_neighbor_bottom = _path(control, _at(below, c))


static func _path(from: Control, to: Control) -> NodePath:
	return from.get_path_to(to if to != null else from)


static func _at(items: Array, index: int) -> Control:
	if index < 0 or index >= items.size():
		return null
	return items[index]
