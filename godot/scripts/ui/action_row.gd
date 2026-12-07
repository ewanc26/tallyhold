class_name ActionRow
extends HBoxContainer
## A sidebar action: its button, and a cost chip beside it. Each priced action reads its price from the snapshot
## under the path in COST_KEYS, so a price change or a short purse shows at once. Presentation only.

## Button node name -> the path to its price in the snapshot's "costs": [floors, kind], [shops, kind], or one key.
const COST_KEYS := {
	"place_home_button": ["floors", "home"],
	"place_park_button": ["floors", "park"],
	"place_office_button": ["floors", "office"],
	"place_cafe_button": ["shops", "cafe"],
	"upgrade_elevator_button": ["elevator_upgrade"],
	"restock_shop_button": ["restock"],
}

## Button node name -> its pixel icon, drawn by tools/asset_export/ui_art.py. Actions without one keep plain text.
const ICONS := {
	"place_home_button": "home",
	"place_park_button": "park",
	"place_office_button": "office",
	"place_cafe_button": "cafe",
	"upgrade_elevator_button": "elevator",
	"restock_shop_button": "crate",
	"staff_office_button": "staff",
	"end_day_button": "hourglass",
}
const ICON_SCALE := 2

static var _priced: Array[ActionRow] = []
var _chip: CostChip
var _path: Array = []


## Puts `button` in a row with its cost chip. Unpriced actions get an empty chip space so the buttons stay aligned.
static func wrap(button: Button) -> ActionRow:
	var row := ActionRow.new()
	row.name = "%s_row" % button.name
	row.add_theme_constant_override("separation", 6)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ICONS.has(String(button.name)):
		button.icon = icon_texture(ICONS[String(button.name)])
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.expand_icon = false
	row.add_child(button)
	row._chip = CostChip.new()
	row.add_child(row._chip)
	if COST_KEYS.has(String(button.name)):
		row._path = COST_KEYS[String(button.name)]
		_priced.append(row)
		row.tree_exited.connect(func() -> void: _priced.erase(row))
	else:
		row._chip.visible = false
	return row


## The named icon at ICON_SCALE, with nearest-neighbour filtering so the pixels stay square.
static func icon_texture(icon_name: String) -> Texture2D:
	var image := (load("res://assets/ui/icon_%s.png" % icon_name) as Texture2D).get_image()
	image.resize(image.get_width() * ICON_SCALE, image.get_height() * ICON_SCALE, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)


## Shows each priced action's cost and whether the snapshot's coins cover it.
static func show_costs(snapshot: Dictionary) -> void:
	var coins := int(snapshot.get("coins", 0))
	var costs: Dictionary = snapshot.get("costs", {})
	for row in _priced.duplicate():
		if not is_instance_valid(row):
			continue
		var cost := _cost_of(costs, row._path)
		row._chip.set_cost(cost, coins >= cost)


func chip() -> CostChip:
	return _chip


static func _cost_of(costs: Dictionary, path: Array) -> int:
	var node: Variant = costs
	for key in path:
		if typeof(node) != TYPE_DICTIONARY:
			return 0
		node = (node as Dictionary).get(key, 0)
	return int(node) if typeof(node) in [TYPE_INT, TYPE_FLOAT] else 0
