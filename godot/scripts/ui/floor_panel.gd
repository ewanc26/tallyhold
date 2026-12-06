class_name FloorPanel
extends RefCounted
## Builds the view for one floor from a snapshot entry: a room with no text on it (see FloorRoom). Every field is read
## with a default, so a partial or unexpected entry never crashes the view.


static func build(floor_data: Dictionary, residents: Array) -> Control:
	return FloorRoom.new(floor_data, residents)
