class_name CostChip
extends Control
## A coin and its price, drawn in pixels beside a sidebar action. Gold when the player can pay, dimmed when they
## cannot. Presentation only: the price comes from the snapshot.

const CELL := 3.0
const COIN_ROWS := [
	" ooo ",
	"ogggo",
	"oglgo",
	"ogggo",
	" ooo ",
]
const GOLD := Color(0.98, 0.78, 0.25)
const LIGHT := Color(1.0, 0.93, 0.6)
const DARK := Color(0.55, 0.34, 0.08)
const DIM := Color(0.5, 0.5, 0.55)

var _cost := 0
var _affordable := true


func _init() -> void:
	custom_minimum_size = Vector2(72, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiText.track(self, 16)


func set_cost(cost: int, affordable: bool) -> void:
	_cost = cost
	_affordable = affordable
	queue_redraw()


func cost() -> int:
	return _cost


func affordable() -> bool:
	return _affordable


func _draw() -> void:
	var font := get_theme_font("font")
	var font_size := get_theme_font_size("font_size")
	var tint := 1.0 if _affordable else 0.5
	var top := (size.y - CELL * COIN_ROWS.size()) / 2.0
	for y in COIN_ROWS.size():
		var row: String = COIN_ROWS[y]
		for x in row.length():
			var colour := _coin_colour(row[x])
			if colour.a == 0.0:
				continue
			draw_rect(Rect2(x * CELL, top + y * CELL, CELL, CELL), colour * Color(tint, tint, tint, 1.0))
	var text := str(_cost)
	var baseline := top + CELL * COIN_ROWS.size() / 2.0 + font_size * 0.35
	var text_colour := GOLD if _affordable else DIM
	draw_string(font, Vector2(CELL * 5 + 6, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_colour)


static func _coin_colour(cell: String) -> Color:
	match cell:
		"o":
			return DARK
		"g":
			return GOLD
		"l", "L":
			return LIGHT
	return Color(0, 0, 0, 0)
