class_name TowerHeader
extends HBoxContainer
## The top bar's status: the tower's name, then the coins, the day and the elevator's speed, each with its icon.
## Presentation only: every number comes from the snapshot.

var _coins: Label
var _day: Label
var _speed: Label


func _init() -> void:
	add_theme_constant_override("separation", 22)
	var title := Label.new()
	title.name = "tower_title"
	title.text = "Tallyhold"
	UiText.track(title, 28)
	add_child(title)
	_coins = _stat("coin")
	_day = _stat("calendar")
	_speed = _stat("elevator")


func show_snapshot(snapshot: Dictionary) -> void:
	_coins.text = str(int(snapshot.get("coins", 0)))
	_day.text = "Day %d" % int(snapshot.get("day", 0))
	_speed.text = "Speed %d" % int(snapshot.get("elevator_speed", 0))


## The three readouts as shown: coins, day and speed.
func readout() -> Array:
	return [_coins.text, _day.text, _speed.text]


func _stat(icon: String) -> Label:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var picture := TextureRect.new()
	picture.texture = UiIcon.texture(icon)
	picture.custom_minimum_size = Vector2(24, 24)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(picture)
	var label := Label.new()
	UiText.track(label, 24)
	box.add_child(label)
	add_child(box)
	return label
