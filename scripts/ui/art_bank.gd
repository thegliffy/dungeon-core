extends RefCounted
class_name ArtBank

static var manifest: Dictionary = {}
static var textures: Dictionary = {}
static var theme: Theme
static var bold: Font


static func setup() -> void:
	if theme != null:
		return
	var file := FileAccess.open("res://art/manifest.json", FileAccess.READ)
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	manifest = parsed
	var font: Font = load("res://art/fonts/DejaVuSans.ttf")
	bold = load("res://art/fonts/DejaVuSans-Bold.ttf")
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 18


static func tex(group: String, key: String) -> Texture2D:
	setup()
	var group_map: Dictionary = manifest.get(group, {})
	var path := str(group_map.get(key, ""))
	if path == "":
		return null
	if not textures.has(path):
		textures[path] = load(path)
	return textures[path]


static func flat(color: Color, radius: int = 10, border: Color = Color(0, 0, 0, 0), width: int = 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	box.border_color = border
	box.border_width_left = width
	box.border_width_right = width
	box.border_width_top = width
	box.border_width_bottom = width
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box
