class_name SettingsLayer
extends Control
## The modal layer behind the settings panel: it dims the game, centers the panel, and owns its visibility.
## The panel owns focus and returns it to the opener when it closes.

signal remap_requested
signal closed

var _panel: SettingsPanel


func _init(sfx: SfxPlayer, window_state: WindowState, bindings: InputBindings, animation: AnimationSpeed,
		options: UiOptions) -> void:
	name = "settings_layer"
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

	_panel = SettingsPanel.new(sfx, window_state, bindings, animation, options)
	_panel.name = "settings_panel"
	center.add_child(_panel)
	_panel.closed.connect(_on_closed)
	_panel.remap_requested.connect(_on_remap_requested)


func open(return_focus: Control) -> void:
	visible = true
	_panel.open(return_focus)


func close() -> void:
	_panel.close()


## The control that opened Settings, so the Controls screen can return focus there after the panel closes.
func return_focus() -> Control:
	return _panel.return_focus()


func sync_display() -> void:
	_panel.sync_display()


func _on_closed() -> void:
	visible = false
	closed.emit()


func _on_remap_requested() -> void:
	remap_requested.emit()
