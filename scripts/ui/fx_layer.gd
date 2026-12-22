extends Control
class_name FxLayer

# Transient cell-space cosmetics for GridView (build pops + floating effects).
# Lives as a child of the grid so it inherits scale/position, and redraws only
# itself each animation frame — the full 90-tile grid no longer repaints just
# because a pop pulse or a "+5" float is decaying (issue #10, Android fps).

var pops: Dictionary = {}
var effects: Array = []
var shake_kick := Vector2.ZERO

const TILE := 96


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func push_pop(col: int, row: int, life := 0.45) -> void:
	pops["%d,%d" % [col, row]] = life
	queue_redraw()


func _process(delta: float) -> void:
	var busy := false
	if not pops.is_empty():
		var drop: Array = []
		for key in pops.keys():
			var left := float(pops[key]) - delta
			if left > 0.0:
				pops[key] = left
			else:
				drop.append(key)
		for key in drop:
			pops.erase(key)
		busy = true
	if not effects.is_empty():
		var alive: Array = []
		for item in effects:
			var fx: Dictionary = item
			fx["life"] = float(fx.get("life", 0.0)) - delta
			if float(fx["life"]) > 0.0:
				var at: Vector2 = fx["at"]
				fx["at"] = at + Vector2(0, -28.0 * delta)
				alive.append(fx)
		effects = alive
		busy = true
	if busy:
		queue_redraw()


func _draw() -> void:
	if pops.is_empty() and effects.is_empty():
		return
	draw_set_transform(shake_kick, 0.0, Vector2.ONE)
	for key in pops.keys():
		var parts := str(key).split(",")
		var origin := Vector2(int(parts[0]) * TILE, int(parts[1]) * TILE)
		var pop := float(pops[key])
		var pulse := 1.0 + 0.12 * (pop / 0.45)
		draw_rect(Rect2(origin + Vector2(8, 8) * (2.0 - pulse), Vector2(TILE - 16, TILE - 16) * pulse), Color(0.94, 0.76, 0.29, 0.28 * pop / 0.45), false, 3)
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
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
