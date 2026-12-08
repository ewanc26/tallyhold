class_name UiIcon
extends RefCounted
## The pixel icons exported from tools/asset_export/ui_art.py, scaled by a whole number so every pixel stays square.

const SCALE := 2


## The named icon (ui/icon_<name>.png) at SCALE, with nearest-neighbour filtering.
static func texture(icon_name: String) -> Texture2D:
	var image := (load("res://assets/ui/icon_%s.png" % icon_name) as Texture2D).get_image()
	image.resize(image.get_width() * SCALE, image.get_height() * SCALE, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)
