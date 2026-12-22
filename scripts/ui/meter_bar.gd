extends Control
class_name MeterBar

var caption := ""
var header := ""
var value := 0
var max_value := 100
var fill := Color("8a64d6")
var track := Color("221c2e")
var marks: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(96, 56)


func set_meter(next_caption: String, next_value: int, next_max: int, next_fill: Color, next_marks: Array = [], next_header: String = "") -> void:
	caption = next_caption
	header = next_header
	value = next_value
	max_value = maxi(1, next_max)
	fill = next_fill
	marks = next_marks
	queue_redraw()


func _draw() -> void:
	if size.x < 4.0 or size.y < 8.0:
		return
	var font: Font = ArtBank.bold if ArtBank.bold != null else ThemeDB.fallback_font
	# Always reserve the header strip so every meter's fill track lines up with
	# its neighbours, whether or not it carries a header/marks. Standardizes the
	# top HUD bars (Interest/Danger/XP) instead of one sitting taller than the rest.
	var top := 14.0
	if header != "":
		draw_string(font, Vector2(0, 12), header, HORIZONTAL_ALIGNMENT_LEFT, size.x, 11, Color("b3a394"))
	var bar := Rect2(0, top, size.x, maxf(16.0, size.y - top))
	draw_rect(bar, track, true)
	var span := clampf(float(value) / float(max_value), 0.0, 1.0)
	if span > 0.0:
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * span, bar.size.y)), fill, true)
	draw_rect(bar, Color("f4ecdc"), false, 1.0)
	var label_right := size.x
	var pending: Array = []
	for mark in marks:
		var info: Dictionary = mark
		var at := clampf(float(int(info.get("at", 0))) / float(max_value), 0.0, 1.0)
		var x := bar.position.x + bar.size.x * at
		var color: Color = info.get("color", Color("f0c14a"))
		draw_line(Vector2(x, bar.position.y), Vector2(x, bar.position.y + bar.size.y), color, 2.0)
		var label := str(info.get("label", ""))
		if label != "":
			pending.append({"label": label, "color": color})
	pending.reverse()
	for item in pending:
		var info: Dictionary = item
		var label := str(info.get("label", ""))
		var color: Color = info.get("color", Color("f0c14a"))
		var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		label_right -= width
		draw_string(font, Vector2(maxf(0.0, label_right), 12), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
		label_right -= 6.0
	var text_size := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	var text_pos := bar.position + Vector2((bar.size.x - text_size.x) * 0.5, (bar.size.y + text_size.y) * 0.5 - 2.0)
	draw_string(font, text_pos + Vector2(1, 1), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("1a1220"))
	draw_string(font, text_pos, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f4ecdc"))
