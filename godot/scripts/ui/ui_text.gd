class_name UiText
extends RefCounted
## Scalable interface text. Every font size the interface sets goes through track(), so one text-size choice from
## UiOptions resizes the labels that already exist, not only the ones built afterwards. Unset text follows the
## theme default, which bind() scales too. Presentation only; the simulation never reads these sizes.

const DEFAULT_FONT_SIZE := 16

static var _percent := 100
static var _tracked: Array = []
static var _theme: Theme


## Puts the theme on `root` so unset text follows the scale, and follows the options' text size from now on.
static func bind(root: Control, options: UiOptions) -> void:
	_theme = Theme.new()
	root.theme = _theme
	options.changed.connect(func() -> void: set_percent(options.text_scale_percent()))
	set_percent(options.text_scale_percent())


## Sets a control's font size to `base` at the current scale, and keeps it at that scale when the scale changes.
static func track(control: Control, base: int) -> void:
	_tracked.append([control, base])
	control.add_theme_font_size_override("font_size", font(base))


## The size `base` becomes at the current scale.
static func font(base: int) -> int:
	return roundi(base * _percent / 100.0)


static func percent() -> int:
	return _percent


## Applies a new scale to the theme and every tracked control, and forgets controls that were freed.
static func set_percent(percent: int) -> void:
	_percent = percent
	if _theme != null:
		_theme.default_font_size = font(DEFAULT_FONT_SIZE)
	var live: Array = []
	for entry in _tracked:
		if is_instance_valid(entry[0]):
			(entry[0] as Control).add_theme_font_size_override("font_size", font(int(entry[1])))
			live.append(entry)
	_tracked = live
