extends Control
class_name GridView

var floors: Array = []
var floor_index: int = 0
var selected: Vector2i = Vector2i(-1, -1)
var marks: Array = []
var tokens: Array = []
var core_hp: int = 0
var boss_tier: int = 1
var boss_name: String = ""
var banner_text: String = ""
var banner_floor: int = -1
var banner_col: int = -1
var banner_row: int = -1
var preview_col: int = -1
var preview_row: int = -1
var preview_span: int = 0
var preview_ok: bool = false
var preview_pinned: bool = false
var sparkle: bool = false

const TILE := 96


func _ready() -> void:
	custom_minimum_size = Vector2(Pathing.COLS * TILE, Pathing.ROWS * TILE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func cell_center_global(col: int, row: int) -> Vector2:
	var local := Vector2(float(col * TILE) + float(TILE) * 0.5, float(row * TILE) + float(TILE) * 0.5)
	return get_global_transform() * local


func token_at_global(point: Vector2) -> int:
	var local: Vector2 = get_global_transform().affine_inverse() * point
	var best := -1
	var best_d := 28.0
	for i in tokens.size():
		var token: Dictionary = tokens[i]
		if int(token["floor"]) != floor_index:
			continue
		var at: Vector2 = token["pos"]
		var dist := local.distance_to(at)
		if dist <= best_d:
			best = i
			best_d = dist
	return best


func cell_at_global(point: Vector2) -> Vector2i:
	var local: Vector2 = get_global_transform().affine_inverse() * point
	var col := int(floor(local.x / float(TILE)))
	var row := int(floor(local.y / float(TILE)))
	if col < 0 or row < 0 or col >= Pathing.COLS or row >= Pathing.ROWS:
		return Vector2i(-1, -1)
	return Vector2i(col, row)


func sync_tokens(entries: Array) -> void:
	var next: Array = []
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var dest := _token_point(int(entry["col"]), int(entry["row"]), i, entries.size())
		var start := dest
		if i < tokens.size() and int(tokens[i]["floor"]) == int(entry.get("floor", floor_index)):
			start = tokens[i]["pos"]
		next.append({
			"pos": start,
			"dest": dest,
			"cls": str(entry["cls"]),
			"hp": float(entry["hp"]),
			"floor": int(entry.get("floor", floor_index)),
		})
	tokens = next
	queue_redraw()


func clear_tokens() -> void:
	tokens.clear()
	queue_redraw()


func _process(delta: float) -> void:
	var moving := false
	for token in tokens:
		var pos: Vector2 = token["pos"]
		var dest: Vector2 = token["dest"]
		if pos.distance_to(dest) > 0.5:
			token["pos"] = pos.lerp(dest, minf(1.0, delta * 12.0))
			moving = true
	if moving:
		queue_redraw()


func _draw() -> void:
	var drawn := {}
	for row in Pathing.ROWS:
		for col in Pathing.COLS:
			var cell := Pathing.cell_of(floors, floor_index, col, row)
			if not cell.is_empty() and int(cell.get("span", 1)) > 1:
				var akey := "%d,%d" % [int(cell.get("anchor_col", col)), int(cell.get("anchor_row", row))]
				if not drawn.has(akey):
					drawn[akey] = true
					var anchor := Pathing.cell_of(floors, floor_index, int(cell.get("anchor_col", col)), int(cell.get("anchor_row", row)))
					_draw_block(anchor if not anchor.is_empty() else cell, int(cell.get("anchor_col", col)), int(cell.get("anchor_row", row)))
				continue
			var origin := Vector2(col * TILE, row * TILE)
			var kind := str(cell.get("kind", "empty")) if not cell.is_empty() else "empty"
			var tile_tex := ArtBank.tex("tiles", kind if kind != "" else "empty")
			if tile_tex != null:
				draw_texture_rect(tile_tex, Rect2(origin, Vector2(TILE, TILE)), false)
			else:
				draw_rect(Rect2(origin + Vector2(4, 4), Vector2(TILE - 8, TILE - 8)), Color("2a2230"))
			var content := str(cell.get("content", ""))
			if content != "":
				var icon_key := str(Catalog.design(content).get("icon", ""))
				var icon := ArtBank.tex("icons", icon_key)
				if icon != null:
					draw_texture_rect(icon, Rect2(origin + Vector2(16, 14), Vector2(64, 64)), false)
				var tier := int(Catalog.design(content).get("tier", 1))
				if tier > 1:
					draw_string(ArtBank.bold, origin + Vector2(62, 24), "II", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("fff4d2"))
				var stars := int(cell.get("stars", 0))
				if stars > 0:
					var mark := ""
					for _s in stars:
						mark += "★"
					draw_rect(Rect2(origin + Vector2(4, 4), Vector2(8 + 16 * stars, 20)), Color(0.07, 0.04, 0.1, 0.88))
					draw_string(ArtBank.bold, origin + Vector2(6, 20), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f0c14a"))
			if kind == "boss":
				var boss_icon := ArtBank.tex("icons", "warden")
				if boss_icon != null:
					draw_texture_rect(boss_icon, Rect2(origin + Vector2(16, 8), Vector2(64, 58)), false)
				var label := "II" if boss_tier >= 2 else "I"
				if boss_name != "":
					label = boss_name
					draw_rect(Rect2(origin + Vector2(2, 68), Vector2(TILE - 4, 26)), Color(0.07, 0.04, 0.1, 0.92))
					draw_string(ArtBank.bold, origin + Vector2(2, 87), label, HORIZONTAL_ALIGNMENT_CENTER, TILE - 4, 13, Color("f0c14a"))
				else:
					draw_string(ArtBank.bold, origin + Vector2(6, 86), label, HORIZONTAL_ALIGNMENT_LEFT, 84, 14, Color("fff4d2"))
			if kind == "core":
				draw_string(ArtBank.bold, origin + Vector2(8, 88), str(core_hp), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("f4ecdc"))
			var build_left := float(cell.get("build", 0.0))
			var build_total := float(cell.get("build_total", 0.0))
			if build_left > 0.0 and build_total > 0.0:
				var frac := clampf(1.0 - build_left / build_total, 0.0, 1.0)
				draw_rect(Rect2(origin + Vector2(8, 78), Vector2(TILE - 16, 10)), Color(0.05, 0.03, 0.08, 0.9))
				draw_rect(Rect2(origin + Vector2(8, 78), Vector2((TILE - 16) * frac, 10)), Color("f0c14a"))
			if selected.x == col and selected.y == row:
				draw_rect(Rect2(origin + Vector2(3, 3), Vector2(TILE - 6, TILE - 6)), Color(1, 0.85, 0.4, 0.35), false, 4)
			if marks.has(Vector2i(col, row)):
				draw_rect(Rect2(origin + Vector2(6, 6), Vector2(TILE - 12, TILE - 12)), Color(0.5, 1, 0.7, 0.45), false, 3)
	for token in tokens:
		if int(token["floor"]) != floor_index:
			continue
		var tex := ArtBank.tex("tokens", str(token["cls"]))
		var at: Vector2 = token["pos"]
		if tex != null:
			draw_texture_rect(tex, Rect2(at - Vector2(16, 16), Vector2(32, 32)), false)
		var ratio: float = token["hp"]
		draw_rect(Rect2(at + Vector2(-14, 16), Vector2(28, 4)), Color(0, 0, 0, 0.65))
		draw_rect(Rect2(at + Vector2(-14, 16), Vector2(28 * ratio, 4)), Color("8ddea0"))
	if preview_span >= 2 and preview_col >= 0:
		var ghost := Vector2(preview_col * TILE, preview_row * TILE)
		var ghost_size := Vector2(TILE * preview_span, TILE * preview_span)
		var fill := Color(0.25, 0.85, 0.4, 0.38) if preview_ok else Color(0.9, 0.22, 0.18, 0.4)
		var edge := Color(0.55, 1.0, 0.65, 0.95) if preview_ok else Color(1.0, 0.45, 0.4, 0.95)
		draw_rect(Rect2(ghost, ghost_size), fill)
		draw_rect(Rect2(ghost + Vector2(3, 3), ghost_size - Vector2(6, 6)), edge, false, 4)
	if banner_text != "" and banner_floor == floor_index and banner_col >= 0:
		var origin := Vector2(banner_col * TILE, banner_row * TILE)
		var label_w := 84.0
		draw_rect(Rect2(origin + Vector2(6, 28), Vector2(label_w, 22)), Color(0.05, 0.08, 0.05, 0.92))
		draw_string(ArtBank.bold, origin + Vector2(6, 46), banner_text, HORIZONTAL_ALIGNMENT_CENTER, label_w, 16, Color("b6f2c4"))
		if sparkle:
			for dot in [Vector2(18, 22), Vector2(70, 18), Vector2(44, 14), Vector2(28, 58), Vector2(62, 54)]:
				draw_circle(origin + dot, 3.5, Color("f0c14a"))


func _draw_block(cell: Dictionary, col: int, row: int) -> void:
	var span := maxi(1, int(cell.get("span", 1)))
	var origin := Vector2(col * TILE, row * TILE)
	var size := Vector2(TILE * span, TILE * span)
	var kind := str(cell.get("kind", "room"))
	var fill := Color("2a2230")
	var edge := Color("7d6b9a")
	if kind == "boss":
		fill = Color("3a1820")
		edge = Color("e0a040")
	elif kind == "stairs":
		fill = Color("243044")
		edge = Color("8fb4d4")
	elif kind == "room":
		fill = Color("241c30")
		edge = Color("b7a0d4")
	draw_rect(Rect2(origin + Vector2(4, 4), size - Vector2(8, 8)), fill)
	draw_rect(Rect2(origin + Vector2(4, 4), size - Vector2(8, 8)), edge, false, 6 if kind == "boss" else 4)
	var content := str(cell.get("content", ""))
	if kind == "boss":
		var boss_icon := ArtBank.tex("icons", "warden")
		if boss_icon != null:
			draw_texture_rect(boss_icon, Rect2(origin + size * 0.5 - Vector2(36, 48), Vector2(72, 72)), false)
		var label := boss_name if boss_name != "" else ("Warden II" if boss_tier >= 2 else "Warden")
		draw_rect(Rect2(origin + Vector2(8, size.y - 34), Vector2(size.x - 16, 26)), Color(0.07, 0.04, 0.1, 0.92))
		draw_string(ArtBank.bold, origin + Vector2(8, size.y - 14), label, HORIZONTAL_ALIGNMENT_CENTER, size.x - 16, 16, Color("f0c14a"))
	elif content != "":
		var icon := ArtBank.tex("icons", str(Catalog.design(content).get("icon", "")))
		if icon != null:
			draw_texture_rect(icon, Rect2(origin + size * 0.5 - Vector2(32, 36), Vector2(64, 64)), false)
	var build_left := float(cell.get("build", 0.0))
	var build_total := float(cell.get("build_total", 0.0))
	if build_left > 0.0 and build_total > 0.0:
		var frac := clampf(1.0 - build_left / build_total, 0.0, 1.0)
		draw_rect(Rect2(origin + Vector2(12, size.y - 22), Vector2(size.x - 24, 12)), Color(0.05, 0.03, 0.08, 0.9))
		draw_rect(Rect2(origin + Vector2(12, size.y - 22), Vector2((size.x - 24) * frac, 12)), Color("f0c14a"))


func _token_point(col: int, row: int, index: int, count: int) -> Vector2:
	var center := Vector2(col * TILE + TILE * 0.5, row * TILE + TILE * 0.42)
	if count <= 1:
		return center
	var span := minf(64.0, 18.0 * float(count - 1))
	var x := -span * 0.5 + (span * float(index) / float(count - 1))
	return center + Vector2(x, 8 if index % 2 else -6)
