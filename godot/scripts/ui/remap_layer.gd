class_name RemapLayer
extends Control
## The modal layer behind the Controls screen: it dims the game, centers the panel and owns its visibility.
## RemapPanel owns focus and returns it to the opener when it closes.

signal closed

var _panel: RemapPanel


func _init(sfx: SfxPlayer, bindings: InputBindings) -> void:
	name = "remap_layer"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = RemapPanel.new(sfx, bindings)
	_panel.name = "remap_panel"
	center.add_child(_panel)
	_panel.closed.connect(_on_closed)


func open(return_focus: Control) -> void:
	visible = true
	_panel.open(return_focus)


func close() -> void:
	_panel.close()


func _on_closed() -> void:
	visible = false
	closed.emit()
