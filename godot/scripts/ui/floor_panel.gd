class_name FloorPanel
extends RefCounted
## Builds the panel for one floor from a snapshot entry. Every floor gets the generic panel: it names the kind, so an
## unknown kind still reads clearly. A park also shows its fountain. Each resident on the floor walks if they have a
## job, else stands idle. Every field is read with a default, so a partial or unexpected entry never crashes the view.

## The fountain is the park fixture's style 2, as set in data/animations/amenity.json. Art, not timing.
const FOUNTAIN_STYLE := 2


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
	kind_line.text = "Kind: %s" % kind
	box.add_child(kind_line)

	var jobs := int(floor_data.get("jobs", 0))
	var filled := int(floor_data.get("filled", 0))
	var stock := int(floor_data.get("stock", 0))
	var demand := int(floor_data.get("demand", 0))
	var is_office := bool(floor_data.get("is_office", jobs > 0))
	var is_shop := bool(floor_data.get("is_shop", kind not in ["home", "office", "park", "unknown"]))
	if is_office:
		var office_line := Label.new()
		office_line.text = "Jobs: %d / %d filled" % [filled, jobs]
		box.add_child(office_line)
	if is_shop:
		var shop_line := Label.new()
		shop_line.text = "Stock: %d   Demand: %d" % [stock, demand]
		box.add_child(shop_line)

	if kind == "park":
		box.add_child(_fountain())

	for r in residents:
		if typeof(r) != TYPE_DICTIONARY or int(r.get("home_floor_id", -1)) != floor_id:
			continue
		var row := HBoxContainer.new()
		var resident_id := int(r.get("id", -1))
		row.add_child(_figure(r, resident_id))
		var line := Label.new()
		var satisfaction := int(r.get("satisfaction", 0))
		var job_floor_id := int(r.get("job_floor_id", -1))
		var job_text := "job: floor %d" % job_floor_id if job_floor_id >= 0 else "job: none"
		line.text = "Resident %d  satisfaction %d  %s  %s" % [resident_id, satisfaction, status_icon(satisfaction), job_text]
		row.add_child(line)
		box.add_child(row)
	return panel


## A resident with a job floor is on their way to work, so they walk. Everyone else stands still.
static func _figure(resident: Dictionary, resident_id: int) -> ClipPlayer:
	var figure := ClipPlayer.new()
	var commuting := int(resident.get("job_floor_id", -1)) >= 0
	figure.setup("citizen.walk" if commuting else "citizen.idle", resident_id)
	return figure


## The park's fountain: the fountain style of the park fixture, animated over the fixture itself.
static func _fountain() -> ClipPlayer:
	var fountain := ClipPlayer.new()
	var clip_data := SpriteSheet.clip("amenity.fountain_water")
	var strips: Array = clip_data.get("strips", [])
	var row := 0
	if not strips.is_empty():
		row = SpriteSheet.row_with_style(strips[0], "amenity", FOUNTAIN_STYLE)
	fountain.setup("amenity.fountain_water", row)
	return fountain


## Status is shown with a symbol as well as colour, so it reads without colour (brief section 4).
static func status_icon(satisfaction: int) -> String:
	if satisfaction >= 60:
		return "[+] content"
	if satisfaction >= 40:
		return "[=] settled"
	return "[!] unhappy"


static func _display_name(kind: String) -> String:
	return kind.replace("_", " ").capitalize()
