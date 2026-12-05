class_name FloorPanel
extends RefCounted
## Builds the panel for one floor from a snapshot entry. Every floor gets the generic panel today:
## no floor kind has special art yet. The panel names the kind, so an unknown kind still reads clearly.
## Each resident on the floor shows its idle clip. Every field is read with a default, so a partial or unexpected entry never crashes the view.


static func build(floor_data: Dictionary, residents: Array) -> PanelContainer:
	var floor_id := int(floor_data.get("id", -1))
	var kind := str(floor_data.get("kind", "unknown"))

	var panel := PanelContainer.new()
	panel.name = "floor_%d" % floor_id
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	panel.add_child(box)

	var title := Label.new()
	title.text = "Floor %d: %s  (%d / %d)" % [
		floor_id, _display_name(kind), int(floor_data.get("occupants", 0)), int(floor_data.get("capacity", 0))]
	box.add_child(title)

	var kind_line := Label.new()
	kind_line.text = "Kind: %s  (generic panel)" % kind
	box.add_child(kind_line)

	for r in residents:
		if typeof(r) != TYPE_DICTIONARY or int(r.get("home_floor_id", -1)) != floor_id:
			continue
		var row := HBoxContainer.new()
		var resident_id := int(r.get("id", -1))
		var figure := ClipPlayer.new()
		figure.setup("citizen.idle", resident_id)
		row.add_child(figure)
		var line := Label.new()
		var satisfaction := int(r.get("satisfaction", 0))
		line.text = "Resident %d  satisfaction %d  %s" % [resident_id, satisfaction, status_icon(satisfaction)]
		row.add_child(line)
		box.add_child(row)
	return panel


## Status is shown with a symbol as well as colour, so it reads without colour (brief section 4).
static func status_icon(satisfaction: int) -> String:
	if satisfaction >= 60:
		return "[+] content"
	if satisfaction >= 40:
		return "[=] settled"
	return "[!] unhappy"


static func _display_name(kind: String) -> String:
	return kind.replace("_", " ").capitalize()
