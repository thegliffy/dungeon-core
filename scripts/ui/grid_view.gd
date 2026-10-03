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
var effects: Array = []
var shake := 0.0
var pops: Dictionary = {}
var celebrate := 0.0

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
	var counts := {}
	for entry in entries:
		var key := "%d:%d,%d" % [int(entry.get("floor", floor_index)), int(entry["col"]), int(entry["row"])]
		counts[key] = int(counts.get(key, 0)) + 1
	var seen := {}
	var next: Array = []
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var key := "%d:%d,%d" % [int(entry.get("floor", floor_index)), int(entry["col"]), int(entry["row"])]
		var index := int(seen.get(key, 0))
		seen[key] = index + 1
		var crowd := int(counts[key])
		var dest := _token_point(int(entry["col"]), int(entry["row"]), index, crowd)
		var start := dest
		if i < tokens.size() and int(tokens[i]["floor"]) == int(entry.get("floor", floor_index)):
			start = tokens[i]["pos"]
		next.append({
			"pos": start,
			"dest": dest,
			"cls": str(entry["cls"]),
			"hp": float(entry["hp"]),
			"floor": int(entry.get("floor", floor_index)),
			"crowd": crowd,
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
		if pos.distance_to(dest) > 0.6:
			token["pos"] = pos.move_toward(dest, 420.0 * delta)
			moving = true
	if shake > 0.0:
		shake = maxf(0.0, shake - delta * 18.0)
		moving = true
	if celebrate > 0.0:
		celebrate = maxf(0.0, celebrate - delta)
		moving = true
	var alive: Array = []
	for item in effects:
		var fx: Dictionary = item
		fx["life"] = float(fx.get("life", 0.0)) - delta
		if float(fx["life"]) > 0.0:
			var at: Vector2 = fx["at"]
			fx["at"] = at + Vector2(0, -28.0 * delta)
			alive.append(fx)
	if effects.size() != alive.size():
		moving = true
	effects = alive
	var drop: Array = []
	for key in pops.keys():
		var left := float(pops[key]) - delta
		if left > 0.0:
			pops[key] = left
		else:
			drop.append(key)
		moving = true
	for key in drop:
		pops.erase(key)
	if moving:
		queue_redraw()


func push_fx(fx: Dictionary) -> void:
	var kind := str(fx.get("type", ""))
	var at := Vector2(int(fx.get("col", 0)) * TILE + TILE * 0.5, int(fx.get("row", 0)) * TILE + TILE * 0.35)
	var text := str(fx.get("text", ""))
	var amount := _last_number(text)
	if kind == "build":
		pops["%d,%d" % [int(fx.get("col", 0)), int(fx.get("row", 0))]] = 0.45
		effects.append({"kind": "pop", "at": at, "life": 0.45, "color": Color("f0c14a"), "text": ""})
	elif kind == "chest" or kind == "loot" or bool(fx.get("sparkle", false)):
		effects.append({"kind": "spark", "at": at, "life": 0.7, "color": Color("f0c14a"), "text": ""})
		if kind == "loot":
			effects.append({"kind": "float", "at": at, "life": 0.8, "color": Color("8ddea0"), "text": "loot"})
	elif kind == "cast":
		var gain := amount if amount > 0 else int(fx.get("mana", 0))
		effects.append({"kind": "float", "at": at, "life": 0.75, "color": Color("7eb6ff"), "text": "+%d" % gain})
	elif kind == "trap":
		effects.append({"kind": "flash", "at": at, "life": 0.28, "color": Color(0.9, 0.25, 0.22, 0.55), "text": ""})
		if amount > 0:
			effects.append({"kind": "float", "at": at + Vector2(0, -8), "life": 0.7, "color": Color("e07070"), "text": "-%d" % amount})
		if text.find("cuts") >= 0:
			effects.append({"kind": "puff", "at": at, "life": 0.45, "color": Color("c4b8ae"), "text": ""})
			shake = maxf(shake, 7.0)
		elif amount >= 12:
			shake = maxf(shake, 4.0)
	elif kind == "fight" or kind == "log" or kind == "core":
		if text.find("hits") >= 0 and amount > 0:
			effects.append({"kind": "float", "at": at, "life": 0.7, "color": Color("e07070"), "text": "-%d" % amount})
			effects.append({"kind": "flash", "at": at, "life": 0.16, "color": Color(1, 1, 1, 0.35), "text": ""})
			if amount >= 12:
				shake = maxf(shake, 5.0)
		if text.find("cuts") >= 0 or text.find("dies") >= 0:
			effects.append({"kind": "puff", "at": at, "life": 0.5, "color": Color("d9cfc4"), "text": ""})
			shake = maxf(shake, 8.0)
	elif kind == "rank":
		celebrate = 1.1
		shake = maxf(shake, 3.0)
	queue_redraw()


func _last_number(text: String) -> int:
	var acc := ""
	var found := ""
	for i in text.length():
		var ch := text.substr(i, 1)
		if ch >= "0" and ch <= "9":
			acc += ch
		elif acc != "":
			found = acc
			acc = ""
	if acc != "":
		found = acc
	if found == "":
		return 0
	return int(found)


func _draw() -> void:
	var kick := Vector2.ZERO
	if shake > 0.2:
		kick = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake
	draw_set_transform(kick, 0.0, Vector2.ONE)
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
			draw_rect(Rect2(origin + Vector2(1, 1), Vector2(TILE - 2, TILE - 2)), Color("1a1220"), false, 2)
			var pop := float(pops.get("%d,%d" % [col, row], 0.0))
			if pop > 0.0:
				var pulse := 1.0 + 0.12 * (pop / 0.45)
				draw_rect(Rect2(origin + Vector2(8, 8) * (2.0 - pulse), Vector2(TILE - 16, TILE - 16) * pulse), Color(0.94, 0.76, 0.29, 0.28 * pop / 0.45), false, 3)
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
		var crowd := int(token.get("crowd", 1))
		var span := 22.0 if crowd >= 4 else 32.0
		if tex != null:
			draw_texture_rect(tex, Rect2(at - Vector2(span, span) * 0.5, Vector2(span, span)), false)
		else:
			draw_circle(at, span * 0.35, Color("f4ecdc"))
		var ratio: float = token["hp"]
		draw_rect(Rect2(at + Vector2(-span * 0.45, span * 0.5), Vector2(span * 0.9, 4)), Color(0, 0, 0, 0.65))
		draw_rect(Rect2(at + Vector2(-span * 0.45, span * 0.5), Vector2(span * 0.9 * ratio, 4)), Color("8ddea0"))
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
	for item in effects:
		var fx: Dictionary = item
		var at: Vector2 = fx["at"]
		var life := float(fx.get("life", 0.0))
		var color: Color = fx.get("color", Color.WHITE)
		var ekind := str(fx.get("kind", ""))
		if ekind == "float" and str(fx.get("text", "")) != "":
			color.a = clampf(life / 0.75, 0.0, 1.0)
			draw_string(ArtBank.bold, at + Vector2(-28, 0), str(fx["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, color)
		elif ekind == "flash":
			color.a = life
			draw_circle(at, 18.0 + (0.3 - life) * 40.0, color)
		elif ekind == "puff":
			color.a = life
			draw_circle(at, 10.0 + (0.5 - life) * 46.0, color)
			draw_circle(at + Vector2(-10, -6), 6.0 + (0.5 - life) * 20.0, color)
		elif ekind == "spark" or ekind == "pop":
			for n in 5:
				var ang := float(n) * 1.25 + life
				draw_circle(at + Vector2(cos(ang), sin(ang)) * (18.0 + (0.7 - life) * 28.0), 3.2, Color("f0c14a"))
	if celebrate > 0.0:
		var core := Vector2(Pathing.CORE_COL * TILE + TILE * 0.5, Pathing.CORE_ROW * TILE + TILE * 0.5)
		draw_arc(core, 20.0 + (1.1 - celebrate) * 70.0, 0, TAU, 24, Color(0.94, 0.76, 0.29, celebrate), 4.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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
	var center := Vector2(col * TILE + TILE * 0.5, row * TILE + TILE * 0.46)
	if count <= 1:
		return center
	if count <= 3:
		var span := minf(68.0, 24.0 * float(count - 1))
		var x := -span * 0.5 + span * float(index) / float(maxi(1, count - 1))
		return center + Vector2(x, 0)
	var top := (count + 1) >> 1
	var row_i := 0 if index < top else 1
	var cols := top if row_i == 0 else count - top
	var i := index if row_i == 0 else index - top
	var span2 := minf(62.0, 22.0 * float(maxi(1, cols - 1)))
	var x2 := 0.0 if cols <= 1 else -span2 * 0.5 + span2 * float(i) / float(cols - 1)
	var y2 := -14.0 if row_i == 0 else 12.0
	return center + Vector2(x2, y2)
